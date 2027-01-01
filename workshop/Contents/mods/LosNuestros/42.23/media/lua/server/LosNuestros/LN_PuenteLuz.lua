-- Adaptador, parte de la luz. LOS ya enciende la linterna de quien la lleve encima y con carga, y ya sabe
-- cuánto se ve según la luz de cada casilla, pero solo lo aplica entre personas: a los zombis los ven
-- igual de noche. Además, nadie busca una linterna, nunca se gasta la pila y Enhanced manda a pelear
-- contra cualquier zombi de la base aunque nadie lo vea. LN_Luz decide; aquí están las piezas.

require "LosNuestros/LN_PuenteRefugio"
require "LosNuestros/LN_PuenteCombate"
require "LosNuestros/LN_PuenteRonda"
require "LosNuestros/LN_PuenteDespensa"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local ALUMBRA = 8       -- Alcance mínimo: deja fuera mecheros y velas.
local PILA = "Base.Battery"
local PIDE = "lnLinterna" -- Clave del encargo en la lista de LOS.
local VISTA = 12        -- Hasta dónde ve LOS a un zombi.
local ENCIMA, OIDO = 4, 7 -- A esa distancia se le nota aunque no se vea; más lejos, si viene por ellos.
local CLARO = 0.5       -- Luz de una casilla para llamarla iluminada, de 0 a 1.
local MARGEN = 8        -- El mismo que usa Enhanced para defender la base.
local ALCANCE = 40
local BUSCAR = 14
local PESO = 0.42       -- Por debajo de cualquier trabajo y por encima del ocio.
local DESCANSO, SIN_SITIO, YA_VE = 180000, 120000, 20000

-- Linternas ---------------------------------------------------------------------------------

local function linterna(it)
    return instanceof(it, "DrainableComboItem") and it:canBeActivated() and it:getLightStrength() > 0 and it:getLightDistance() >= ALUMBRA
end
local function conCarga(it) return it:getCurrentUsesFloat() > 0 end
local function sirve(it) return linterna(it) and conCarga(it) end
local function pila(it) return it:getFullType() == PILA and conCarga(it) end

local function cuerpo(id)
    local npc = los().Bodies.byId[id]
    if npc and not npc:isDead() then return npc end
    return nil
end

--- "lista", "sinPila", "sin" o nil si no está en el mundo.
function Puente.linterna(id)
    if not Puente.tiene("linternas") then return nil end
    local npc = cuerpo(id)
    if not npc then return nil end
    local inv = npc:getInventory()
    if inv:getFirstEvalRecurse(sirve) then return "lista" end
    return inv:getFirstEvalRecurse(linterna) and "sinPila" or "sin"
end

--- Cambia la pila gastada si lleva una de repuesto.
function Puente.cambiarPila(id)
    local npc = cuerpo(id)
    local inv = npc and npc:getInventory()
    local apagada, nueva = inv and inv:getFirstEvalRecurse(linterna), inv and inv:getFirstEvalRecurse(pila)
    if not apagada or not nueva then return false end
    apagada:setCurrentUsesFloat(nueva:getCurrentUsesFloat())
    nueva:getContainer():Remove(nueva)
    return true
end

-- Enhanced solo enciende la que va en la mano o colgada, y la que va suelta la devuelve al almacén por inútil.
local SITIOS = { { "Walkie Belt Right", "SmallBeltRight" }, { "Walkie Belt Left", "SmallBeltLeft" }, { "Webbing Left Walkie", "WebbingLeft" }, { "Webbing Right Walkie", "WebbingRight" } }

--- Cuelga del cinturón la linterna que lleva, y descuelga la que ya no tiene encima.
function Puente.colgarLinterna(id)
    local npc = cuerpo(id)
    if not npc or not Puente.tiene("linternas") then return false end
    local inv, libre = npc:getInventory(), nil
    for _, s in ipairs(SITIOS) do
        local it = npc:getAttachedItem(s[1])
        if it and linterna(it) and it:getContainer() ~= inv then
            npc:removeAttachedItem(it)
            it = nil
        end
        if it and sirve(it) then return true end
        if not it and not libre then libre = s end
    end
    local it = inv:getFirstEvalRecurse(sirve)
    if not it or not libre or npc:isEquipped(it) or it:getAttachedToModel() ~= nil then return it ~= nil end
    if it:getContainer() ~= inv then
        it:getContainer():Remove(it)
        inv:AddItem(it)
    end
    npc:setAttachedItem(libre[1], it)
    it:setAttachedSlot(-1)
    it:setAttachedSlotType(libre[2])
    it:setAttachedToModel(libre[1])
    return true
end

--- Diez minutos de luz. El juego solo gasta la que se lleva en la mano, y ellos no la llevan.
function Puente.gastarPila(id)
    local npc = cuerpo(id)
    local it = npc and npc:getInventory():getFirstEvalRecurse(sirve)
    if it then it:setCurrentUsesFloat(math.max(0, it:getCurrentUsesFloat() - it:getUseDelta())) end
end

-- Lo que le sirve de un contenedor: una linterna con carga o, si ya tiene una apagada, una pila.
local function deAqui(npc, c)
    -- Quien ya ve viene por la pila de su radio.
    local it = Puente.linterna(los().idOf(npc)) ~= "lista" and c:getFirstEvalRecurse(sirve) or nil
    if not it and (npc:getInventory():getFirstEvalRecurse(linterna) or Puente.radioSinPila(los().idOf(npc))) then it = c:getFirstEvalRecurse(pila) end
    if it and npc:getInventory():hasRoomFor(npc, it) and it:getUnequippedWeight() <= los().Storage.carryRoom(npc) then return it end
    return nil
end

--- Linternas con carga en el almacén.
function Puente.linternasGuardadas()
    local f = Puente.despensa(getSpecificPlayer(0))
    return f and f.linternas or 0
end
Puente.contarTambien("linternas", sirve)

--- Pone o quita "linternas" en lo que el grupo busca cuando sale.
function Puente.pedirLinternas(si)
    los().groupWant(PIDE, LN.T("Linterna_Pedido"), si == true)
end

--- Suma la linterna a lo que cada uno toma del almacén y a lo que conserva. quiere() -> boolean.
function Puente.repartirLinternas(quiere)
    if not Puente.tiene("linternas") then return end
    local L = los()
    local St = L.Storage
    L.wantTests[PIDE] = sirve
    if St.lnLinternas then return end
    St.lnLinternas = true
    local needs, picks, source = St.needs, St.resupplyPicks, St.resupplySource
    local function falta(npc)
        local id = L.idOf(npc)
        return id ~= nil and Puente.esNuestro(id) and (quiere() and Puente.linterna(id) ~= "lista" or LN.Config.valor("RadioSola") and Puente.radioSinPila(id))
    end
    St.needs = function(npc)
        local t = needs(npc)
        local ok, si = LN.cada("Pedir linterna", falta, npc)
        if ok and si then
            t = t or {}
            t.lnLuz = 1
        end
        return t
    end
    St.resupplyPicks = function(npc, c, que)
        local t = picks(npc, c, que)
        if que.lnLuz then
            local ok, it = LN.cada("Tomar linterna", deAqui, npc, c)
            if ok and it then t[#t + 1] = it end
        end
        return t
    end
    -- Al vaciar la mochila, LOS guarda todo lo que no es equipo suyo, y para él la linterna no lo es.
    local kitKind = L.Tidy.kitKind
    L.Tidy.kitKind = function(it, todo)
        local k = kitKind(it, todo)
        if k == nil and quiere() and linterna(it) then return PIDE end
        return k
    end
    local function buscar(npc, evita, alcance)
        for _, e in ipairs(St.containers()) do
            if e.sq and not (evita and evita[e.c]) and IsoUtils.DistanceTo(npc:getX(), npc:getY(), e.sq:getX() + 0.5, e.sq:getY() + 0.5) <= (alcance or ALCANCE) then
                local it = deAqui(npc, e.c)
                if it then return e, it end
            end
        end
        return nil
    end
    St.resupplySource = function(npc, que, evita, alcance)
        local o, c, sq, t, puerta = source(npc, que, evita, alcance)
        if o or not que.lnLuz then return o, c, sq, t, puerta end
        local ok, e, it = LN.cada("Buscar linterna", buscar, npc, evita, alcance)
        if ok and e then return e.obj, e.c, e.sq, { it } end
        return nil
    end
end

-- Vista a oscuras ---------------------------------------------------------------------------

function Puente.esNoche() return los().isDark() == true end

local function contraNosotros(zombi)
    local victima = los().targetOf(zombi)
    if victima == nil then return false end
    if victima == getSpecificPlayer(0) then return true end
    local id = los().idOf(victima)
    return id ~= nil and Puente.esNuestro(id)
end

-- Si a esa distancia y con esa luz puede notar al zombi.
local function nota(npc, zombi)
    local L, d = los(), npc:DistTo(zombi)
    if d <= ENCIMA or (d <= OIDO and L.targetOf(zombi) == npc) then return true end
    local alcanza = L.sightReach(npc, zombi, VISTA)
    return alcanza >= VISTA or d <= alcanza
end

--- activa() -> boolean. Mientras lo sea, la oscuridad también cuenta con los zombis.
function Puente.verSegunLuz(activa)
    if not Puente.tiene("vista") then return end
    local L = los()
    if L.lnVista then return end
    L.lnVista = true
    local original = L.canSee
    L.canSee = function(a, b)
        if activa() and a ~= getSpecificPlayer(0) and instanceof(b, "IsoZombie") then
            local ok, si = LN.cada("Ver a oscuras", nota, a, b)
            if ok and not si then return false end
        end
        return original(a, b)
    end
end

-- Prudencia ---------------------------------------------------------------------------------

local function clara(sq, npc) return sq ~= nil and los().lightAt(sq, npc) >= CLARO end

--- Zombis en la base o a su alrededor.
function Puente.zombisJuntoABase()
    local L, t = los(), {}
    if not L.Auto.hasBase() then return t end
    local lista = getCell():getZombieList()
    for i = 0, lista:size() - 1 do
        local z = lista:get(i)
        if not z:isDead() and L.Auto.isNearBase(z:getX(), z:getY(), MARGEN) and not L.notOneOfTheDead(z) then t[#t + 1] = z end
    end
    return t
end

--- Si alguno de esos zombis es asunto suyo: lo tiene encima, viene por el grupo o está a la luz.
function Puente.leIncumbe(id, zombis)
    local npc = cuerpo(id)
    if not npc then return false end
    for _, z in ipairs(zombis) do
        local d = npc:DistTo(z)
        if d <= ENCIMA or contraNosotros(z) or (d <= VISTA and clara(z:getSquare(), npc) and los().canSee(npc, z)) then return true end
    end
    return false
end

--- Que Enhanced no lo mande a pelear. Usa su "Evitar", sin tocar el que hayas puesto tú ni el del refugio.
function Puente.prudente(id, si)
    local rec = los().Records.get(id)
    if not rec then return end
    if si and not rec.losAutoAvoid then rec.losAutoAvoid, rec.lnPrudente = true, true
    elseif not si and rec.lnPrudente then rec.losAutoAvoid, rec.lnPrudente = nil, nil end
end

function Puente.esPrudente(id)
    local rec = los().Records.get(id)
    return rec ~= nil and rec.lnPrudente == true
end

-- Zonas a oscuras ---------------------------------------------------------------------------

local LADO, MITAD, CASI_TODA, MIRAR_MS = 8, 4, 0.8, 30000

--- De noche, si hay luz en una casilla. nil de día o si no está cargada.
function Puente.iluminado(p)
    local sq = Puente.esNoche() and getCell():getGridSquare(p.x, p.y, p.z)
    if not sq then return nil end
    return clara(sq, getSpecificPlayer(0))
end

-- Se cuenta por cuadros de ocho casillas.
Puente.ronda("oscuras", {
    cada = MIRAR_MS, quiere = function(pedida, ahora) return Puente.esNoche() and ahora - pedida < MIRAR_MS end,
    empezar = function() return { j = getSpecificPlayer(0), cuadros = {} } end,
    mirar = function(v, sq)
        if not v.j or not sq:isFree(false) then return end
        local cx, cy, z = math.floor(sq:getX() / LADO), math.floor(sq:getY() / LADO), sq:getZ()
        local k = (cx * 65536 + cy) * 128 + z
        local q = v.cuadros[k]
        if not q then
            q = { x = cx * LADO + MITAD, y = cy * LADO + MITAD, z = z, n = 0, oscuras = 0 }
            v.cuadros[k] = q
        end
        q.n = q.n + 1
        if not clara(sq, v.j) then q.oscuras = q.oscuras + 1 end
    end,
    acabar = function(v)
        local t = { total = 0, lista = {} }
        for _, q in pairs(v.cuadros) do
            -- Un cuadro con pocas casillas libres es un borde o un armario: no dice nada.
            if q.n >= LADO then
                t.total = t.total + 1
                if q.oscuras >= q.n * CASI_TODA then t.lista[#t.lista + 1] = q end
            end
        end
        return t
    end,
})

--- De noche, qué parte de la base está a oscuras: { oscuras, total, lugar }. lugar: el centro del cuadro más cercano.
function Puente.zonasOscuras(jugador)
    if not Puente.tiene("zonas") or not Puente.esNoche() then return nil end
    local v, mejor = Puente.deRonda("oscuras"), nil
    if not v or v.total == 0 then return nil end
    local t = { oscuras = #v.lista, total = v.total }
    for _, q in ipairs(v.lista) do
        local d = IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), q.x, q.y)
        if not mejor or d < mejor then mejor, t.lugar = d, { x = q.x, y = q.y, z = q.z, distancia = math.floor(d + 0.5) } end
    end
    return t
end

-- Ir a donde hay luz ------------------------------------------------------------------------

-- La casilla iluminada y libre más cercana dentro de la base, mejor bajo techo.
local function sitioClaro(npc)
    local L, celda = los(), getCell()
    local x, y, z = math.floor(npc:getX()), math.floor(npc:getY()), math.floor(npc:getZ())
    local fuera = nil
    for r = 1, BUSCAR do
        for dx = -r, r do
            for dy = -r, r do
                if math.max(math.abs(dx), math.abs(dy)) == r and L.Storage.inBase(x + dx, y + dy) then
                    local sq = celda:getGridSquare(x + dx, y + dy, z)
                    if clara(sq, npc) and sq:isFree(false) then
                        if not sq:isOutside() then return sq end
                        fuera = fuera or sq
                    end
                end
            end
        end
    end
    return fuera
end

--- Quien no tiene nada que hacer y está a oscuras en la base se acerca a la luz. activa() -> boolean.
function Puente.acercarALuz(activa)
    if not Puente.tiene("buscarLuz") then return end
    local L = los()
    local function quiere(c)
        if c.role ~= "companion" or not c.rec or not activa() then return nil end
        if c.cur then return c.cur.tag == "lnLuz" and PESO or nil end
        if c.now < (c.br.lnLuz or 0) or not Puente.esNuestro(c.id) or L.Orders.of(c.rec).kind ~= "chores" then return nil end
        local npc = c.npc
        if npc:getVehicle() or not L.Auto.isNearBase(npc:getX(), npc:getY(), 0) then return nil end
        if clara(npc:getCurrentSquare(), npc) then c.br.lnLuz = c.now + YA_VE return nil end
        c.lnSitio = sitioClaro(npc)
        if not c.lnSitio then c.br.lnLuz = c.now + SIN_SITIO return nil end
        return PESO
    end
    local function ir(c)
        if c.cur then return true end
        local ctx = L.Brain.ctx
        if not c.lnSitio then return false end
        if ctx.standUp(c.npc, c.br, "lnLuz") then return true end
        c.br.lnLuz = c.now + DESCANSO
        ctx.setState(c.br, c.role, c.now, "idle", "(to the light)")
        ctx.orderMove(c.npc, c.lnSitio, false, "lnLuz")
        return true
    end
    L.Behaviours.add({
        name = "lnLuz", layer = "life", rest = true,
        wants = function(c)
            local ok, n = LN.cada("Buscar luz", quiere, c)
            return ok and n or nil
        end,
        run = function(c)
            local ok, si = LN.cada("Ir a la luz", ir, c)
            return ok and si == true
        end,
    })
end

return Puente
