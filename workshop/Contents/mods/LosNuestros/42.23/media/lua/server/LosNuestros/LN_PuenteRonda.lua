-- Adaptador, parte de la ronda: una sola pasada por las casillas de la base para todo lo que necesita mirarlas. Antes cada
-- parte hacía la suya de una vez (la cocina cada medio minuto, las tomas de agua, la emisora, la lluvia, los bultos…) y cada
-- una detenía la pantalla un momento. Ahora la base se recorre fila a fila, un par de milisegundos por fotograma, y cada
-- casilla se enseña a todas las partes a la vez.
--   Puente.ronda(id, { cada, empezar() -> cuenta, mirar(cuenta, sq, cosas), acabar(cuenta, casillas) -> resultado, quiere(pedida, ahora) })
--   Puente.deRonda(id) -> el último resultado, o nil si aún no se sabe.
-- cosas: los objetos de la casilla, ya en una lista de Lua. quiere: si hace falta ahora; lo que no, se olvida.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local POR_FOTOGRAMA = 2   -- Milisegundos.
local VIVA_MS = 1000      -- Sin dar un paso en este tiempo, no hay ronda: se mira en el momento de preguntar.
local SIN_NADA_MS = 500

local partes, orden = {}, {}
local vuelta, proxima, latido = nil, 0, nil

function Puente.ronda(id, d)
    d.id, d.caduca, d.pedida = id, 0, 0
    partes[id] = d
    orden[#orden + 1] = d
end

local function cosasDe(sq)
    local t, de = {}, sq:getObjects()
    for i = 0, de:size() - 1 do t[i + 1] = de:get(i) end
    return t
end

--- Recorre la base fila a fila. visita(sq, cosas) y alAcabar(casillas). Devuelve un paso como los de Puente.recorrerCajas.
function Puente.recorrerBase(visita, alAcabar)
    local b = los().Storage.base()
    local zonas, y, hasta, n = b and b.parts or {}, nil, nil, 0
    for _, p in ipairs(zonas) do y, hasta = math.min(y or p.y1, p.y1), math.max(hasta or p.y2, p.y2) end
    local function una(sq)
        n = n + 1
        visita(sq, cosasDe(sq))
        return false
    end
    return function(limite)
        if not limite or not y then
            los().eachSquare(zonas, una, nil, y, hasta) -- De una vez, lo que quede.
        else
            while y <= hasta do
                los().eachSquare(zonas, una, nil, y, y)
                y = y + 1
                if y <= hasta and getTimestampMs() >= limite then return false end
            end
        end
        alAcabar(n)
        return true
    end
end

-- Una pasada para las partes de la lista. La que falla deja de mirar en esta vuelta, sin estropear a las demás.
local function pasada(lista)
    local cuentas = {}
    for i, d in ipairs(lista) do cuentas[i] = d.empezar() end
    return Puente.recorrerBase(function(sq, cosas)
        for i, d in ipairs(lista) do
            if cuentas[i] and not LN.intentar("Ronda " .. d.id, d.mirar, cuentas[i], sq, cosas) then cuentas[i] = nil end
        end
    end, function(n)
        for i, d in ipairs(lista) do
            d.vista = nil
            if cuentas[i] then
                local _, r = LN.intentar("Ronda " .. d.id, d.acabar, cuentas[i], n)
                d.vista = r
            end
            d.caduca = getTimestampMs() + d.cada
        end
    end)
end

local function viva(ahora)
    return latido ~= nil and (math.abs(ahora - latido) < VIVA_MS or isGamePaused())
end

--- Lo último que se vio. Con la ronda en marcha no se recorre nada al preguntar.
function Puente.deRonda(id)
    local d, ahora = partes[id], getTimestampMs()
    d.pedida = ahora
    if not los().Auto.hasBase() then return nil end
    if not viva(ahora) and (d.vista == nil or ahora >= d.caduca) and ahora >= (d.probada or 0) then
        pasada({ d })()
        d.probada = d.caduca
    end
    return d.vista
end

--- Que se vuelva a mirar cuanto antes: algo cambió.
function Puente.volverAMirar(id)
    local d = partes[id]
    d.vista, d.caduca, d.probada, proxima = nil, 0, 0, 0
end

--- En cada fotograma: un trozo.
function Puente.rondar(ahora)
    latido = ahora
    if not vuelta then
        if ahora < proxima and proxima - ahora <= SIN_NADA_MS then return end
        proxima = ahora + SIN_NADA_MS
        if not los().Auto.hasBase() then return Puente.olvidarRonda() end
        local lista = {}
        for _, d in ipairs(orden) do
            if d.quiere and not d.quiere(d.pedida, ahora) then d.vista, d.caduca = nil, 0
            elseif ahora >= d.caduca then lista[#lista + 1] = d end
        end
        if #lista == 0 then return end
        vuelta = pasada(lista)
    end
    local v = vuelta
    vuelta = nil -- Si falla, se empieza otra.
    if not v(ahora + POR_FOTOGRAMA) then vuelta = v end
end

--- Al empezar una partida o al cambiar de base: nada de lo visto vale.
function Puente.olvidarRonda()
    vuelta, proxima = nil, 0
    for _, d in ipairs(orden) do d.vista, d.caduca, d.probada = nil, 0, 0 end
end

--- Para quiere: si alguien preguntó hace poco.
function Puente.pedidaHace(ms) return function(pedida, ahora) return pedida > 0 and ahora - pedida < ms end end

return Puente
