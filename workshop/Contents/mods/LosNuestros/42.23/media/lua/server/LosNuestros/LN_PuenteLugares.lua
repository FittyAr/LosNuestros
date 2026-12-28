-- Adaptador, parte de los sitios de la base: dónde se queman los cuerpos. LOS solo admite un punto
-- (Corpses.setSpot). Con varios, cada cuerpo va al más cercano y se quema la pila que ya esté lista.

require "LosNuestros/LN_PuenteRefugio"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local PILA = 4    -- Cuerpos con los que LOS prende fuego.
local NO_TOCAR_MS = 60000

local function distancia(a, x, y) return IsoUtils.DistanceTo(a.x + 0.5, a.y + 0.5, x, y) end

local function masCercano(puntos, x, y)
    local mejor, d = nil, nil
    for _, p in ipairs(puntos) do
        local e = distancia(p, x, y)
        if not d or e < d then mejor, d = p, e end
    end
    return mejor, d
end

--- El punto que ya hubiera puesto el jugador con el menú de LOS, o nil.
function Puente.puntoQuema()
    if not Puente.tiene("quema") or not los().Corpses.spotSet() then return nil end
    local s = los().Records.data().bodySpot
    return { x = s.x, y = s.y, z = s.z }
end

--- El punto que usa LOS. nil: que lo elija LOS.
function Puente.fijarQuema(p)
    if not Puente.tiene("quema") then return false end
    if p then los().Corpses.setSpot(p.x, p.y, p.z) else los().Corpses.clearSpot() end
    return true
end

--- Por qué no se puede encender ahí: "spread" (hierba), "built" (edificio), "car", o nil si se puede.
function Puente.falloQuema(p)
    local sq = getCell():getGridSquare(p.x, p.y, p.z)
    return sq and los().Burn.ground(sq) or nil
end

--- Cuerpos que hay en un punto.
function Puente.cuerposEn(p)
    local _, n = los().Burn.pile(p)
    return n or 0
end

--- puntos(): la lista del jugador. Con menos de dos no cambia nada.
function Puente.vigilarQuema(puntos)
    local C = los().Corpses
    if not Puente.tiene("quema") or C.lnEnvuelto then return end
    C.lnEnvuelto = true
    local spot, spotNear, step = C.spot, C.spotNear, C.step
    local function deLos(p) return { x = p.x, y = p.y, z = p.z, set = true } end
    C.spot = function(b, cuerpo)
        local t = puntos()
        if #t < 2 then return spot(b, cuerpo) end
        return deLos((masCercano(t, cuerpo:getX(), cuerpo:getY())))
    end
    C.spotNear = function(b, x, y)
        local t = puntos()
        if #t < 2 then return spotNear(b, x, y) end
        return deLos((masCercano(t, x, y)))
    end
    -- LOS mira un solo punto para saber qué cuerpos ya están en su sitio y qué pila quemar.
    local function preparar(id, npc, br, t, ahora)
        local activo = nil
        for _, p in ipairs(t) do
            if Puente.cuerposEn(p) >= PILA and (not activo or distancia(p, npc:getX(), npc:getY()) < distancia(activo, npc:getX(), npc:getY())) then activo = p end
        end
        los().Records.data().bodySpot = deLos(activo or t[1])
        br.corpseSkip = br.corpseSkip or {}
        for _, p in ipairs(t) do
            for _, sq in ipairs(los().Burn.pile(p) or {}) do
                local cuerpos = sq.sq:getDeadBodys()
                for i = 0, cuerpos:size() - 1 do br.corpseSkip[cuerpos:get(i)] = ahora + NO_TOCAR_MS end
            end
        end
    end
    C.step = function(id, npc, br, rec, role, cur, ahora, ...)
        if role == "companion" and not br.corpse and not cur and ahora >= (br.nextCorpse or 0) and Puente.esNuestro(id) then
            local t = puntos()
            if #t > 1 then LN.cada("Puntos de quema", preparar, id, npc, br, t, ahora) end
        end
        return step(id, npc, br, rec, role, cur, ahora, ...)
    end
end

--- Si hay con qué quemar en el almacén: { gasolina, mechero }.
function Puente.paraQuemar()
    local L, t = los(), { gasolina = false, mechero = false }
    for _, e in ipairs(L.Storage.containers()) do
        t.mechero = t.mechero or e.c:getFirstEvalRecurse(L.wantTests.lighter) ~= nil
        t.gasolina = t.gasolina or e.c:getFirstEvalRecurse(function(it)
            local f = it:getFluidContainer()
            return f ~= nil and f:contains(Fluid.Petrol) and f:getAmount() > 0.5
        end) ~= nil
    end
    return t
end

return Puente
