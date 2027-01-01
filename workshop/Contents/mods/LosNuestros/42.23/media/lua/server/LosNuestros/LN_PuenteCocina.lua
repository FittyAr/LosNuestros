-- Adaptador, parte de la cocina. LOS cocina en cocinas con luz, hogueras, barbacoas, estufas de leña y
-- chimeneas, pero no en microondas. Cuando no hay otra cosa, aquí se prepara el mismo trabajo que haría
-- LOS (br.cookJob) apuntando al microondas y LOS lo termina: recoge, mete, espera y sirve.
-- También se ocupa de lo que LOS deja a medias: si quien cocina se duerme o se va, la comida se quedaba
-- dentro hasta estropearse. Y de que se sepa dónde acaba lo cocinado.

require "LosNuestros/LN_PuenteTrabajo"
require "LosNuestros/LN_PuenteDespensa"
require "LosNuestros/LN_PuenteRonda"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local MIRAR_MS = 30000
local CADA_MS = 5000
local PIEZAS = 4
local ATENDER, OLVIDO_MS = 10, 30000 -- Más lejos o más tiempo sin nadie, se da por abandonada.
local SERVIR_MS = 1000
local POTENCIA, MINUTOS = 100, 100 -- Potencia media y tiempo máximo encendido; se apaga al terminar.

--- "microondas", "electrica", "lena" (cualquier fuego de leña o carbón), "gas", "singas", "bajoTecho" o nil si no cocina.
-- bajoTecho: una barbacoa dentro de una habitación; Enhanced la apaga para que no arda la casa.
local function tipoDe(o, sq)
    local c = o:getContainer()
    if not c then return nil end
    if o.isFireInteractionObject and o:isFireInteractionObject() then
        local gas = o.isPropaneBBQ and o:isPropaneBBQ()
        if (gas or o.isCharcoalBBQ and o:isCharcoalBBQ()) and not instanceof(o, "IsoFireplace") and sq.getRoom and sq:getRoom() then return "bajoTecho" end
        if not gas then return "lena" end
        return o:hasFuel() and "gas" or "singas"
    end
    if not instanceof(o, "IsoStove") or not c:isPowered() then return nil end
    return o:isMicrowave() and "microondas" or "electrica"
end

-- De mejor a peor.
local ORDEN = { electrica = 5, gas = 4, lena = 3, microondas = 2, singas = 1, bajoTecho = 0 }

function Puente.cruda(it)
    return instanceof(it, "Food") and it:isCookable() and not it:isCooked() and not it:isBurnt() and not it:isRotten() and not it:isFrozen()
end

local cruda = Puente.cruda

local function metal(it) return it:getMetalValue() > 0 or it:hasTag(ItemTag.HAS_METAL) end

-- Una olla o una lata en el microondas acaban en incendio.
local function paraMicroondas(it) return cruda(it) and not metal(it) end

-- { tipo, obj, casilla, hornos } de la mejor cocina de la base. tipo nil: no hay ninguna. hornos: todas las cocinas y
-- microondas, funcionen o no.
Puente.ronda("cocina", {
    cada = MIRAR_MS,
    empezar = function() return { hornos = {} } end,
    mirar = function(v, sq, cosas)
        for _, o in ipairs(cosas) do
            local tipo = tipoDe(o, sq)
            if instanceof(o, "IsoStove") and o:getContainer() then v.hornos[#v.hornos + 1] = { obj = o, casilla = sq } end
            if tipo and (not v.tipo or ORDEN[tipo] > ORDEN[v.tipo]) then v.tipo, v.obj, v.casilla = tipo, o, sq end
        end
    end,
    acabar = function(v, casillas) return casillas > 0 and v or nil end,
})

--- La mejor cocina, o nil si la base no está cargada o aún no se miró.
local function mejor() return Puente.deRonda("cocina") end
Puente.mejorCocina = mejor

--- La casilla de una cocina que puede calentar agua ahora, o nil.
function Puente.fuego()
    if not Puente.tiene("trabajo") or not los().Auto.hasBase() then return nil end
    local v = mejor()
    if not v or not v.tipo or v.tipo == "singas" or v.tipo == "bajoTecho" or v.tipo == "microondas" then return nil end
    if v.tipo == "lena" and not (v.obj:isLit() or v.obj:hasFuel()) then return nil end
    return v.casilla
end

--- Estado ("lista", "sinFuego", "sinGas", "bajoTecho", "sinCruda" o "microApagado") y tipo de cocina; nil si no se sabe.
function Puente.cocina()
    local L = los()
    if not Puente.tiene("trabajo") or not L.Auto.hasBase() then return nil end
    local v = mejor()
    if not v then return nil end
    if not v.tipo then return "sinFuego" end
    if v.tipo == "singas" then return "sinGas", v.tipo end
    if v.tipo == "bajoTecho" then return "bajoTecho", v.tipo end
    if v.tipo == "microondas" and not (LN.Config.valor("Microondas") and Puente.tiene("microondas")) then return "microApagado", v.tipo end
    -- Si en la última cuenta no quedaba nada crudo, no hace falta abrirlo todo.
    local f = Puente.despensa(getSpecificPlayer(0))
    if f and not f.comida.cruda then return "sinCruda", v.tipo end
    local prueba = v.tipo == "microondas" and paraMicroondas or cruda
    for _, e in ipairs(L.Storage.containers()) do
        if e.c ~= v.obj:getContainer() and e.c:getFirstEvalRecurse(prueba) then return "lista", v.tipo end
    end
    return "sinCruda", v.tipo
end

-- Hasta PIEZAS alimentos crudos de un mismo contenedor.
local function comida(horno)
    local L = los()
    for _, e in ipairs(L.Storage.containers()) do
        if e.c ~= horno then
            local t, cosas = {}, e.c:getItems()
            for i = 0, cosas:size() - 1 do
                local it = cosas:get(i)
                if #t < PIEZAS and paraMicroondas(it) and not L.Cook.fetchSkip(it) then t[#t + 1] = it end
            end
            if #t > 0 then return { obj = e.obj, c = e.c, sq = e.sq, items = t } end
        end
    end
    return nil
end

local function sinMetal(horno)
    local cosas = horno:getItems()
    for i = 0, cosas:size() - 1 do if metal(cosas:get(i)) then return false end end
    return true
end

--- Si un microondas se puede usar: nada de metal dentro.
function Puente.microondasVacio(o) return sinMetal(o:getContainer()) end

--- Quién cocina: quien lo tiene como lo primero y, entre esos, quien mejor lo hace. vale(id): a quién se admite.
function Puente.cocinero(vale)
    local L, elegido, nota = los(), nil, nil
    for _, id in ipairs(Puente.miembros()) do
        local npc, br, rec = L.Bodies.byId[id], L.Brain.state[id], L.Records.get(id)
        if br and br.cookJob then return nil end -- De uno en uno: el microondas es pequeño.
        local orden = rec and L.Orders.of(rec).kind
        local prioridad = Puente.nivel(id, "food")
        -- Quien está a punto de acostarse dejaría la comida a medias.
        if npc and br and not npc:isDead() and not br.asleep and (not vale or vale(id)) and not L.Sleep.wants(npc, rec, rec.role) and prioridad > 0 and (orden == "chores" or orden == "cook")
            and L.Auto.isNearBase(npc:getX(), npc:getY(), 0) and L.Brain.calm(br, getTimestampMs()) then
            local n = npc:getPerkLevel(Perks.Cooking) - prioridad * 20 + (orden == "cook" and 100 or 0)
            if not nota or n > nota then elegido, nota = id, n end
        end
    end
    return elegido
end

local turno = 0
--- Pone a alguien a cocinar en el microondas si es lo único que hay. Devuelve su id.
function Puente.usarMicroondas()
    local L, ahora = los(), getTimestampMs()
    if ahora < turno then return nil end
    turno = ahora + CADA_MS
    if not LN.Config.valor("Microondas") or not Puente.tiene("microondas") or not L.Auto.hasBase() then return nil end
    local v = mejor()
    if not v or v.tipo ~= "microondas" then return nil end
    local horno = v.obj:getContainer()
    if v.obj:Activated() or v.obj:isBroken() or not horno:isPowered() or not sinMetal(horno) then return nil end
    local id = Puente.cocinero()
    local de = id and comida(horno)
    if not de then return nil end
    local br = L.Brain.state[id]
    v.obj:setMaxTemperature(POTENCIA)
    v.obj:setTimer(MINUTOS * 60)
    br.cookIdleUntil = nil
    br.cookJob = {
        stage = "gather", stove = v.obj, stoveContainer = horno, stoveSquare = v.casilla, kind = "stove",
        gets = { de }, items = de.items, at = ahora, tries = 0,
    }
    LN.info("Microondas: %s cocina %d cosas", tostring(id), #de.items)
    return id
end

-- Lo que se queda dentro -------------------------------------------------------------------
-- LOS apunta en cookLeft las cocinas con comida a medias, pero no las de un microondas y solo la recoge
-- quien vuelva a cocinar. Aquí se apunta también el microondas y, si nadie lo atiende, se vacía.

local function lugarDe(sq) return sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ() end

local function congelador(c) return c:getType() == "freezer" end

--- Dónde guardar algo de ese tipo, sin congelarlo si hay otro sitio. Devuelve objeto, contenedor y casilla.
function Puente.sitioPara(tipo, x, y)
    local St = los().Storage
    local o, c, sq = St.placeFor(tipo, x, y, nil, congelador)
    if o then return o, c, sq end
    return St.placeFor(tipo, x, y)
end
local sitioPara = Puente.sitioPara

-- Si alguien despierto y cerca cocina ahí. De paso lo apunta, por si lo deja.
local function atendido(h)
    local L = los()
    for _, id in ipairs(Puente.miembros()) do
        local br, npc = L.Brain.state[id], L.Bodies.byId[id]
        local job = br and br.cookJob
        if job and job.stove == h.obj and (job.stage == "watch" or job.stage == "takeback") then
            if job.stage == "watch" then L.Cook.noteLeft(h.casilla, id) end
            -- DistTo del juego solo admite personajes, no muebles.
            local lejos = npc and IsoUtils.DistanceTo(npc:getX(), npc:getY(), h.casilla:getX() + 0.5, h.casilla:getY() + 0.5)
            if npc and not npc:isDead() and not br.asleep and lejos <= ATENDER then return true end
        end
    end
    return false
end

local function vaciar(h, jugador)
    local L, c, cosas = los(), h.obj:getContainer(), {}
    for i = 0, c:getItems():size() - 1 do
        local it = c:getItems():get(i)
        if instanceof(it, "Food") then cosas[#cosas + 1] = it end
    end
    L.Cook.switchOff(h.obj)
    for _, id in ipairs(Puente.miembros()) do
        local br = L.Brain.state[id]
        if br and br.cookJob and br.cookJob.stove == h.obj then br.cookJob = nil end
    end
    local n = 0
    for _, it in ipairs(cosas) do
        local _, destino = sitioPara(it:isCooked() and "usefirst" or "freshfood", h.casilla:getX(), h.casilla:getY())
        if destino and destino ~= c and destino:hasRoomFor(jugador, it) then
            c:Remove(it)
            destino:AddItem(it)
            n = n + 1
        end
    end
    LN.info("Cocina: %d de %d alimentos olvidados en %s, guardados", n, #cosas, lugarDe(h.casilla))
    return n == #cosas
end

local solos, revision = {}, 0
--- Guarda lo que quedó en una cocina o microondas que nadie atiende.
function Puente.recogerOlvidado(jugador)
    local L, ahora = los(), getTimestampMs()
    if ahora < revision or not L.Auto.hasBase() then return end
    revision = ahora + CADA_MS
    local v, apuntes = mejor(), L.Records.data().cookLeft
    if not v or not jugador then return end
    for _, h in ipairs(v.hornos) do
        local clave = lugarDe(h.casilla)
        if atendido(h) then solos[clave] = nil
        elseif apuntes and apuntes[clave] then
            if h.obj:getContainer():getFirstEvalRecurse(function(it) return instanceof(it, "Food") end) == nil then
                apuntes[clave], solos[clave] = nil, nil
            else
                solos[clave] = solos[clave] or ahora
                if ahora - solos[clave] >= OLVIDO_MS then
                    solos[clave] = nil
                    if vaciar(h, jugador) then apuntes[clave] = nil end
                end
            end
        end
    end
end

-- Lo ya cocinado ----------------------------------------------------------------------------

local sirviendo, mirarServir = {}, 0
local function casillaDe(c)
    if c.casilla then return c.casilla end -- La mesa, que no es un contenedor del juego.
    local o = c:getParent()
    return o and o:getSquare()
end

--- Llama a alServir(id, cuantas, nombre del contenedor, { x, y, z } o nil) cuando alguien guarda lo que cocinó.
function Puente.vigilarServir(alServir)
    local L, ahora = los(), getTimestampMs()
    if ahora < mirarServir then return end
    mirarServir = ahora + SERVIR_MS
    for _, id in ipairs(Puente.miembros()) do
        local br = L.Brain.state[id]
        local job, antes = br and br.cookJob, sirviendo[id]
        if job and job.stage == "serve" then sirviendo[id] = job
        elseif antes then
            sirviendo[id] = nil
            local n = 0
            for _, lista in ipairs({ antes.items or {}, antes.serveNext or {} }) do
                for _, it in ipairs(lista) do if antes.dest and antes.dest:contains(it) then n = n + 1 end end
            end
            if n > 0 then
                Puente.recontar()
                local ok, sq = LN.intentar("Lugar de lo servido", casillaDe, antes.dest)
                alServir(id, n, Puente.nombreContenedor(antes.dest), ok and sq and { x = sq:getX(), y = sq:getY(), z = sq:getZ() } or nil)
            end
        end
    end
end

--- LOS deja lo cocinado en el contenedor de comida más cercano, aunque sea el congelador.
function Puente.arreglarServir()
    if not Puente.tiene("microondas") then return end
    local St = los().Storage
    if St.lnServir then return end
    St.lnServir = true
    local original = St.targetFor
    St.targetFor = function(tipo, x, y)
        if tipo ~= "usefirst" then return original(tipo, x, y) end
        local ok, o, c, sq = LN.cada("Sitio de la comida", sitioPara, tipo, x, y)
        if ok and o then return o, c, sq end
        return original(tipo, x, y)
    end
end

return Puente
