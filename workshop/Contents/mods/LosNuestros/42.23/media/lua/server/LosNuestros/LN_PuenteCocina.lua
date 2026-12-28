-- Adaptador, parte de la cocina. LOS cocina en cocinas con luz, hogueras, barbacoas, estufas de leña y
-- chimeneas, pero no en microondas. Cuando no hay otra cosa, aquí se prepara el mismo trabajo que haría
-- LOS (br.cookJob) apuntando al microondas y LOS lo termina: recoge, mete, espera y sirve.

require "LosNuestros/LN_PuenteTrabajo"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local MIRAR_MS = 30000   -- Mirar toda la base cuesta: se hace pocas veces.
local CADA_MS = 5000
local PIEZAS = 4
local POTENCIA, MINUTOS = 100, 100 -- Potencia media y tiempo máximo encendido; se apaga al terminar.

--- "microondas", "electrica", "lena" (cualquier fuego de leña o carbón), "gas", "singas" o nil si no cocina.
local function tipoDe(o)
    local c = o:getContainer()
    if not c then return nil end
    if o.isFireInteractionObject and o:isFireInteractionObject() then
        if not (o.isPropaneBBQ and o:isPropaneBBQ()) then return "lena" end
        return o:hasFuel() and "gas" or "singas"
    end
    if not instanceof(o, "IsoStove") or not c:isPowered() then return nil end
    return o:isMicrowave() and "microondas" or "electrica"
end

-- De mejor a peor.
local ORDEN = { electrica = 5, gas = 4, lena = 3, microondas = 2, singas = 1 }

local function cruda(it)
    return instanceof(it, "Food") and it:isCookable() and not it:isCooked() and not it:isBurnt() and not it:isRotten() and not it:isFrozen()
end

local function metal(it) return it:getMetalValue() > 0 or it:hasTag(ItemTag.HAS_METAL) end

-- Una olla o una lata en el microondas acaban en incendio.
local function paraMicroondas(it) return cruda(it) and not metal(it) end

local vista, proxima = nil, 0

--- { tipo, obj, casilla } de la mejor cocina de la base, o nil si no está cargada. tipo nil: no hay ninguna.
local function mejor()
    local L, ahora = los(), getTimestampMs()
    if ahora < proxima then return vista end
    proxima, vista = ahora + MIRAR_MS, nil
    L.eachSquare(L.Storage.base().parts, function(sq)
        vista = vista or {}
        local cosas = sq:getObjects()
        for i = 0, cosas:size() - 1 do
            local o = cosas:get(i)
            local tipo = tipoDe(o)
            if tipo and (not vista.tipo or ORDEN[tipo] > ORDEN[vista.tipo]) then vista.tipo, vista.obj, vista.casilla = tipo, o, sq end
        end
        return vista.tipo == "electrica"
    end)
    return vista
end

--- Estado ("lista", "sinFuego", "sinGas", "sinCruda" o "microApagado") y tipo de cocina; nil si no se sabe.
function Puente.cocina()
    local L = los()
    if not Puente.tiene("trabajo") or not L.Auto.hasBase() then return nil end
    local v = mejor()
    if not v then return nil end
    if not v.tipo then return "sinFuego" end
    if v.tipo == "singas" then return "sinGas", v.tipo end
    if v.tipo == "microondas" and not (LN.Config.valor("Microondas") and Puente.tiene("microondas")) then return "microApagado", v.tipo end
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

-- Quién cocina: quien lo tiene como lo primero y, entre esos, quien mejor lo hace.
local function cocinero()
    local L, elegido, nota = los(), nil, nil
    for _, id in ipairs(Puente.miembros()) do
        local npc, br, rec = L.Bodies.byId[id], L.Brain.state[id], L.Records.get(id)
        if br and br.cookJob then return nil end -- De uno en uno: el microondas es pequeño.
        local orden = rec and L.Orders.of(rec).kind
        local prioridad = L.Auto.getPriority(id, "food")
        if npc and br and not npc:isDead() and not br.asleep and prioridad and (orden == "chores" or orden == "cook")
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
    local id = cocinero()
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

return Puente
