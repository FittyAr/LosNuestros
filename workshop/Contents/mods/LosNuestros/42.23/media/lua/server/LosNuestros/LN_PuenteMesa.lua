-- Adaptador, parte de la mesa: la comida hecha se deja a la vista sobre una mesa, el grupo come de ahí y lo que
-- sobra vuelve a la nevera. También lleva a su sitio lo podrido que quede en ella y las lombrices del compostador.
-- LOS solo sabe guardar en contenedores: aquí se le da uno que, al recibir algo, lo pone sobre el mueble.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Estado"
require "LosNuestros/LN_PuenteCocina"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local CERCA = 12               -- Casillas alrededor de la cocina en las que se busca mesa.
local PLATOS = 6               -- Cosas que caben sobre una casilla.
local PRUEBAS = 4              -- Mesas a las que se intenta llegar antes de usar la nevera.
local PIXELES = 96             -- Alto de una planta en la textura del juego: así mide las superficies.
local MIRAR_MS = 1000
local LEJOS_COMER = 40
local ESPERA_COMER, ESPERA_FALLO, ESPERA_CARGA = 10000, 120000, 20000
local JUNTOS = 30000           -- Tiempo en el que otros se apuntan a comer.
local LOTE, LOMBRICES = 6, 5   -- Cosas por viaje, y lombrices con las que vale la pena uno.
local PESO = 0.56              -- Justo por encima de las tareas de la base: es un momento.

local function claveDe(sq) return sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ() end
local function mesas() return LN.Estado.datos().despensa.mesas end
local function hora() return getGameTime():getWorldAgeHours() end

-- Sobre qué se puede dejar ------------------------------------------------------------------------

--- Alto de la superficie de una casilla y si es "mesa" o "mesada"; nil si no hay o tiene algo encima.
local function superficie(sq)
    local cosas, alto, tipo = sq:getObjects(), nil, nil
    for i = 0, cosas:size() - 1 do
        local o = cosas:get(i)
        local p = o:getProperties()
        if p and p:has("IsTableTop") or instanceof(o, "IsoStove") or o:hasWater() then return nil end
        local h = o:getSurfaceOffsetNoTable()
        local c = o:getContainer()
        local que = p and p:has("IsTable") and not c and "mesa" or c and c:getType() == "counter" and "mesada" or p and p:has("IsTable") and "mesada" or nil
        if que and h > 0 then alto, tipo = h / PIXELES, que end
    end
    return alto, tipo
end

--- Si en esa casilla se puede servir. nil si no está cargada.
function Puente.hayMesa(p)
    local sq = getCell():getGridSquare(p.x, p.y, p.z)
    if not sq then return nil end
    return superficie(sq) ~= nil
end

local function sitioEn(sq, nota)
    local alto, tipo = superficie(sq)
    if not alto or sq:getWorldObjects():size() >= PLATOS then return nil end
    return { sq = sq, alto = alto, tipo = tipo, nota = nota }
end

-- Orden: lo que marcó el jugador, una mesa del mismo ambiente, la mesada y una mesa de otro cuarto de la base.
local function candidatas(desde, marcadas)
    local t, celda, x, y, z = {}, getCell(), desde:getX(), desde:getY(), desde:getZ()
    for _, p in ipairs(marcadas) do
        local sq = celda:getGridSquare(p.x, p.y, p.z)
        t[#t + 1] = sq and sitioEn(sq, IsoUtils.DistanceTo(x, y, p.x, p.y)) or nil
    end
    if #t == 0 then
        local cuarto = desde:getRoom()
        for dx = -CERCA, CERCA do
            for dy = -CERCA, CERCA do
                local sq = celda:getGridSquare(x + dx, y + dy, z)
                if sq and not sq:isOutside() and los().Storage.inBase(x + dx, y + dy) then
                    local s = sitioEn(sq, IsoUtils.DistanceTo(0, 0, dx, dy))
                    local aqui = sq:getRoom() == cuarto
                    if s and (aqui or s.tipo == "mesa") then
                        s.nota = s.nota + (not aqui and 200 or s.tipo == "mesada" and 100 or 0)
                        t[#t + 1] = s
                    end
                end
            end
        end
    end
    table.sort(t, function(a, b) return a.nota < b.nota end)
    return t
end

-- Lo servido --------------------------------------------------------------------------------------

local servido, mirado = {}, 0

--- Lo que hay servido en lo cargado: { { it, wo, sq, hora } }. Olvida las mesas que ya no tienen nada.
local function lista()
    local ahora = getTimestampMs()
    if ahora < mirado then return servido end
    mirado, servido = ahora + MIRAR_MS, {}
    for clave, p in pairs(mesas()) do
        local sq = getCell():getGridSquare(p.x, p.y, p.z)
        if sq then
            local cosas, n = sq:getWorldObjects(), 0
            for i = 0, cosas:size() - 1 do
                local it = cosas:get(i):getItem()
                local h = it and it:getModData().lnServido
                if h then
                    servido[#servido + 1], n = { it = it, wo = cosas:get(i), sq = sq, hora = h }, n + 1
                end
            end
            if n == 0 then mesas()[clave] = nil end
        end
    end
    return servido
end

--- { total, lugar } de lo servido, con la mesa que más tiene, o nil.
function Puente.servidos(jugador)
    local en, mejor, total = {}, nil, 0
    for _, s in ipairs(lista()) do
        if not s.it:isRotten() then
            local k = claveDe(s.sq)
            en[k] = en[k] or { n = 0, sq = s.sq }
            en[k].n, total = en[k].n + 1, total + 1
            if not mejor or en[k].n > mejor.n then mejor = en[k] end
        end
    end
    if not mejor then return nil end
    local x, y = mejor.sq:getX(), mejor.sq:getY()
    return { total = total, lugar = {
        nombre = LN.T("Mesa_Nombre"), n = mejor.n, x = x, y = y, z = mejor.sq:getZ(),
        distancia = math.floor(IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), x + 0.5, y + 0.5) + 0.5),
    } }
end

--- Lo servido más cercano que valga, para tu personaje: { it, wo, sq } o nil.
function Puente.platoServido(jugador, vale)
    local mejor, menor
    for _, s in ipairs(lista()) do
        local d = IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), s.sq:getX() + 0.5, s.sq:getY() + 0.5)
        if s.it:getWorldItem() and vale(s.it) and (not menor or d < menor) then mejor, menor = s, d end
    end
    return mejor
end

--- Deja de contar como servido: ya no está en la mesa.
function Puente.quitarServido(it)
    local md = it:getModData()
    if md.lnServido then md.LOS_Placed, md.lnServido, mirado = nil, nil, 0 end
end

--- Cuántas cosas hay servidas en una casilla.
function Puente.platosEn(p)
    local n = 0
    for _, s in ipairs(lista()) do if s.sq:getX() == p.x and s.sq:getY() == p.y and s.sq:getZ() == p.z then n = n + 1 end end
    return n
end

local function poner(m, it)
    local i = m.sq:getWorldObjects():size()
    -- En dos filas, para que no queden unas cosas dentro de otras.
    m.sq:AddWorldInventoryItem(it, 0.25 + (i % 3) * 0.25, 0.35 + math.floor(i / 3) * 0.3, m.alto, false)
    local wo, clave, md = it:getWorldItem(), claveDe(m.sq), it:getModData()
    if wo then
        wo:setIgnoreRemoveSandbox(true)
        wo:setExtendedPlacement(false)
    end
    -- LOS_Placed es la marca de «esto lo dejó aquí el jugador»: nadie lo recoge al ordenar.
    md.LOS_Placed, md.lnServido = clave, hora()
    mesas()[clave] = { x = m.sq:getX(), y = m.sq:getY(), z = m.sq:getZ() }
    mirado = 0
end

local function plato(m)
    return {
        hasRoomFor = function() return m.sq:getWorldObjects():size() < PLATOS end,
        AddItem = function(_, it) poner(m, it) end,
        contains = function(_, it) return it:getWorldItem() ~= nil and it:getModData().LOS_Placed == claveDe(m.sq) end,
        getParent = function() return m.sq end, -- Sin él no se le pregunta el nombre.
        getCustomName = function() return LN.T("Mesa_Nombre") end,
        getType = function() return "table" end,
        casilla = m.sq,
    }
end

-- Toma algo servido y le quita las marcas.
local function recoger(npc, s)
    if not los().Take.fromFloor(npc, s.wo) then return false end
    local md = s.it:getModData()
    md.LOS_Placed, md.lnServido = nil, nil
    mirado = 0
    return true
end

--- Cambia el final del trabajo de cocina: en vez de la nevera, la mesa. marcadas() -> lugares del jugador.
local function aLaMesa(npc, br, marcadas)
    local job = br.cookJob
    if not job or job.stage ~= "serve" or job.lnMesa ~= nil or job.own then return end
    job.lnMesa = false
    if not LN.Config.valor("ServirEnMesa") then return end
    for i, m in ipairs(candidatas(job.stoveSquare or npc:getCurrentSquare(), marcadas())) do
        if i > PRUEBAS then return end
        local de = los().Scavenge.standingSquare(npc, m.sq)
        if de then
            job.lnMesa, job.dest, job.stand = true, plato(m), de
            return
        end
    end
end

-- Comer de la mesa ----------------------------------------------------------------------------------

local function comible(it) return los().Needs.foodProblem(it) == nil and not los().Needs.trivial(it) end

local function masCerca(npc)
    local mejor, d = nil, LEJOS_COMER
    for _, s in ipairs(lista()) do
        local e = comible(s.it) and IsoUtils.DistanceTo(npc:getX(), npc:getY(), s.sq:getX() + 0.5, s.sq:getY() + 0.5)
        if e and e < d then mejor, d = s, e end
    end
    return mejor
end

local ANIMA = 0.1 -- Hambre con la que se apunta quien ve comer a otro. LOS come desde 0,25.
local comio = 0

local function hambre(npc) return npc:getStats():get(CharacterStat.HUNGER) end

-- Comida de grupo: mientras dura, quien trabaja en la base va a la mesa una vez aunque no tenga hambre.
local cena = nil -- { hasta, gente = { ["id"] = true } }

function Puente.convocar(horas) cena = { hasta = getGameTime():getWorldAgeHours() + horas, gente = {} } end

--- Quiénes han comido y si aún dura; nil si no hay ninguna.
function Puente.comensales()
    if not cena then return nil end
    local t = {}
    for id in pairs(cena.gente) do t[#t + 1] = tonumber(id) or id end
    return t, getGameTime():getWorldAgeHours() < cena.hasta
end

function Puente.levantarMesa() cena = nil end

local function convidado(rec)
    return cena ~= nil and not cena.gente[tostring(rec.id)] and getGameTime():getWorldAgeHours() < cena.hasta and los().Orders.of(rec).kind == "chores"
end

-- Si alguien está comiendo de la mesa ahora, quien trabaja en la base y tiene algo de hambre va también.
local function seApunta(npc, rec, ahora)
    if convidado(rec) then return true end
    return LN.Config.valor("ComerJuntos") and ahora - comio < JUNTOS and hambre(npc) >= ANIMA and los().Orders.of(rec).kind == "chores"
end

-- Come lo que acaba de tomar, allí mismo. LOS reconoce la acción y no la interrumpe.
local function probar(npc, it)
    local parte = math.min(1, (hambre(npc) + 0.05) / math.max(0.01, -it:getHungChange()))
    ISTimedActionQueue.add(ISEatFoodAction:new(npc, it, parte))
end

local function trabajo(npc, sq)
    local de = los().Scavenge.standingSquare(npc, sq)
    return de and { sq = sq, stand = de, at = getTimestampMs(), tries = 0 } or nil
end

--- Devuelve true mientras va a la mesa. Con false, LOS sigue como siempre y busca en los almacenes.
local function comer(_, npc, br, rec, role, cur, ahora, ctx)
    local N, job = los().Needs, br.lnComer
    if cur then return job ~= nil and cur.tag == "lnComer" end
    -- El puesto de guardia no se deja por esto; si el hambre aprieta, Enhanced lo deja ir a por comida.
    if type(rec.order) == "table" and rec.order.losAutoPostId and not job then return false end
    if not job then
        if ahora < (br.lnComerEn or 0) or br.resupplyJob then return false end
        br.lnComerEn = ahora + ESPERA_COMER
        if not N.isHungry(npc) and not seApunta(npc, rec, ahora) or N.readyFood(npc) then return false end
        local s = masCerca(npc)
        job = s and trabajo(npc, s.sq)
        if not job then return false end
        br.lnComer, comio = job, N.isHungry(npc) and ahora or comio
    end
    local r = los().Objectives.walkTo(npc, br, role, ahora, ctx, job, "lnComer", "to the table")
    if r == "busy" then return true end
    br.lnComer = nil
    if r == "failed" then
        br.lnComerEn = ahora + ESPERA_FALLO
        return false
    end
    -- Pudo comérsela otro por el camino.
    for _, s in ipairs(lista()) do
        if claveDe(s.sq) == claveDe(job.sq) and comible(s.it) and recoger(npc, s) then
            probar(npc, s.it)
            if cena then cena.gente[tostring(rec.id)] = true end
            return true
        end
    end
    return false
end

-- Recoger la mesa y las lombrices ----------------------------------------------------------------------

local function nada() return false end

--- Dónde va algo que se retira: lo podrido, al compostador o a la basura; el resto, a su sitio. { c, sq } o nil.
local function destino(it, x, y)
    local L = los()
    local St = L.Storage
    if instanceof(it, "Food") and it:isRotten() then
        local monton = L.Compost.placeFor(it, x, y, getTimestampMs(), nada)
        if monton then return { c = monton.c, sq = monton.sq } end
        local o, c, sq = St.placeFor("trash", x, y, it, nada)
        return o and { c = c, sq = sq } or nil
    end
    local o, c, sq = Puente.sitioPara(instanceof(it, "Food") and it:isCooked() and "usefirst" or St.typeOf(it) or "misc", x, y)
    return o and { c = c, sq = sq } or nil
end

local function ocupada(clave)
    for _, id in ipairs(Puente.miembros()) do
        local br = los().Brain.state[id]
        if br and br.lnCarga and br.lnCarga.clave == clave then return true end
    end
    return false
end

--- Lo siguiente que hay que llevar: { clave, sq, tomar(npc) -> { objetos } } o nil.
local function pendiente()
    local limite = hora() - LN.Config.valor("ServidaHoras")
    for _, s in ipairs(lista()) do
        local clave = claveDe(s.sq)
        if (s.hora <= limite or s.it:isRotten()) and destino(s.it, s.sq:getX(), s.sq:getY()) and not ocupada(clave) then
            return { clave = clave, sq = s.sq, tomar = function(npc)
                local t = {}
                for _, q in ipairs(lista()) do
                    if #t < LOTE and claveDe(q.sq) == clave and (q.hora <= limite or q.it:isRotten()) and recoger(npc, q) then t[#t + 1] = q.it end
                end
                return t
            end }
        end
    end
    if not LN.Config.valor("UsarPodrida") then return nil end
    for _, m in ipairs(los().Compost.list(getTimestampMs())) do
        local clave, hay, cosas = "compost" .. claveDe(m.sq), {}, m.c:getItems()
        for i = 0, cosas:size() - 1 do if cosas:get(i):getType() == "Worm" then hay[#hay + 1] = cosas:get(i) end end
        if #hay >= LOMBRICES and not ocupada(clave) and destino(hay[1], m.sq:getX(), m.sq:getY()) then
            return { clave = clave, sq = m.sq, tomar = function(npc)
                local t = {}
                for _, it in ipairs(hay) do
                    if #t < LOMBRICES * 2 and m.c:contains(it) and npc:getInventory():hasRoomFor(npc, it) then
                        m.c:Remove(it)
                        npc:getInventory():AddItem(it)
                        t[#t + 1] = it
                    end
                end
                return t
            end }
        end
    end
    return nil
end

local function quiere(c)
    local br, L = c.br, los()
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnCarga then return PESO end
    if c.cur or c.now < (br.lnCargaEn or 0) or not Puente.esNuestro(c.id) or L.Orders.of(c.rec).kind ~= "chores" or c.npc:getVehicle() then return nil end
    br.lnCargaEn = c.now + ESPERA_CARGA
    if not L.Auto.isNearBase(c.npc:getX(), c.npc:getY(), 0) then return nil end
    local p = pendiente()
    local job = p and trabajo(c.npc, p.sq)
    if not job then return nil end
    job.clave, job.tomar, br.lnCarga = p.clave, p.tomar, job
    return PESO
end

-- Lo que no se pudo entregar se marca como carga: LOS lo guarda cuando pueda.
local function soltar(br, job)
    for _, it in ipairs(job.items or {}) do it:getModData().LOS_Haul = true end
    br.lnCarga = nil
end

local function llevar(c)
    local br, npc, job = c.br, c.npc, c.br.lnCarga
    if c.cur then return c.cur.tag == "lnCarga" end
    if not job then return false end
    local r = los().Objectives.walkTo(npc, br, c.role, c.now, los().Brain.ctx, job, "lnCarga", job.items and "to put it away" or "to clear up")
    if r == "busy" then return true end
    if r == "failed" then
        soltar(br, job)
        br.lnCargaEn = c.now + ESPERA_FALLO
        return false
    end
    if not job.items then
        local items = job.tomar(npc)
        local a = items[1] and destino(items[1], npc:getX(), npc:getY())
        local otro = a and trabajo(npc, a.sq)
        if not otro then
            job.items = items
            soltar(br, job)
            return false
        end
        otro.clave, otro.items, otro.c, br.lnCarga = job.clave, items, a.c, otro
        return true
    end
    local quedan, inv = {}, npc:getInventory()
    for _, it in ipairs(job.items) do
        local a = inv:contains(it) and (job.c:hasRoomFor(npc, it) and destino(it, npc:getX(), npc:getY()) or false)
        if a and a.c == job.c then
            inv:Remove(it)
            job.c:AddItem(it)
        elseif a ~= nil and inv:contains(it) then quedan[#quedan + 1] = it end
    end
    LN.info("Mesa: %s deja %d cosas en %s", tostring(c.id), #job.items - #quedan, job.c:getType())
    job.items = quedan
    soltar(br, job)
    Puente.recontar()
    return true
end

--- marcadas(): lugares del jugador para servir.
function Puente.vigilarMesa(marcadas)
    local L = los()
    if not Puente.tiene("mesa") or L.Cook.lnMesa then return end
    L.Cook.lnMesa = true
    local cocinar, abastecer = L.Cook.step, L.Objectives.resupply
    L.Cook.step = function(id, npc, br, ...)
        local r = cocinar(id, npc, br, ...)
        if br.cookJob and br.cookJob.stage == "serve" and Puente.esNuestro(id) then LN.cada("Servir en la mesa", aLaMesa, npc, br, marcadas) end
        return r
    end
    L.Objectives.resupply = function(id, ...)
        local ok, si = LN.cada("Comer de la mesa", comer, id, ...)
        if ok and si then return true end
        return abastecer(id, ...)
    end
    L.Behaviours.add({
        name = "lnCarga", layer = "life",
        wants = function(c)
            local ok, n = LN.cada("Recoger la mesa", quiere, c)
            return ok and n or nil
        end,
        run = function(c)
            local ok, si = LN.cada("Llevar a su sitio", llevar, c)
            return ok and si == true
        end,
        unstick = function(c) if c.br.lnCarga then soltar(c.br, c.br.lnCarga) end end,
    })
end

-- Lo podrido ---------------------------------------------------------------------------------------------

--- Si hay compostador en la base. nil si no se sabe.
function Puente.hayCompost()
    if not Puente.tiene("mesa") then return nil end
    return #los().Compost.list(getTimestampMs()) > 0
end

--- Si algo podrido va al compostador: entonces no es basura y lo lleva quien atiende el huerto.
function Puente.paraCompost(it)
    if not LN.Config.valor("UsarPodrida") or not Puente.tiene("mesa") or not los().Compost.compostable(it) then return false end
    return los().Compost.placeFor(it, 0, 0, getTimestampMs(), nada) ~= nil
end

return Puente
