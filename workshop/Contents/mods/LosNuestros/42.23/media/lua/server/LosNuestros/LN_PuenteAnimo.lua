-- Adaptador, parte de ánimo: cómo está cada uno, por qué, y lo que lo mejora. El ánimo lo lleva LOS (Morale).

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end
local function hora() return getGameTime():getWorldAgeHours() end

local PLAZO = 24 -- Horas que LOS da desde que pide hablar, o desde la promesa, hasta que se marcha.

--- { valor, causa, porQuien, pide, promesa, quedan, amigo, vinculo, puedePrometer, familia } o nil.
function Puente.animo(id)
    local L = los()
    local rec = L.Records.get(id)
    if not rec then return nil end
    local desde = rec.moralePromiseAt or rec.moraleAsked
    local a = {
        valor = math.floor(L.Morale.of(rec) + 0.5), causa = rec.moraleWhy, porQuien = rec.moraleWhyName, pide = rec.moraleAsked ~= nil, promesa = rec.moralePromiseAt ~= nil,
        quedan = desde and math.max(0, math.ceil(PLAZO - (hora() - desde))) or nil, familia = (rec.spouse or rec.kinOfPlayer) and true or false,
        puedePrometer = L.Morale.canPromise(id) == true,
    }
    local amigo = L.Bonds.closest(rec)
    local otro = amigo and L.Records.get(amigo)
    if otro and otro.role == "companion" and not otro.dead then a.amigo, a.vinculo = amigo, L.Bonds.kindOf(rec, amigo) end
    return a
end

--- Si está en la parte del mapa que se ve moverse.
function Puente.presente(id) return los().Bodies.byId[id] ~= nil end

--- Le preguntas qué le pasa. Que lo escuchen ya anima un poco, una vez al día.
function Puente.preguntar(id)
    if not los().Bodies.byId[id] then return false end
    los().Morale.ask(id)
    return true
end

--- Le prometes que mejorará. LOS decide si te cree.
function Puente.prometer(id)
    if not los().Bodies.byId[id] or not los().Morale.canPromise(id) then return false end
    los().Morale.promise(id)
    return true
end

function Puente.animar(id, cuanto, porque) los().Morale.bump(los().Records.get(id), cuanto, porque) end

--- Dos personas se llevan mejor.
function Puente.unir(a, b, cuanto, porque)
    los().Bonds.add(los().Records.get(a), b, cuanto, porque)
    los().Bonds.add(los().Records.get(b), a, cuanto, porque)
end

--- Mantiene a alguien descansando: duerme si tiene sueño y, si no, hace lo que le gusta.
function Puente.dejarLibre(id, jugador)
    local br = los().Brain.state[id]
    if not br or br.asleep or br.breakUntilH then return end
    Puente.descansar(id, jugador, nil, true)
end

function Puente.acabarLibre(id)
    local br = los().Brain.state[id]
    if br then los().Leisure.endBreak(id, br, "day off is over", true) end
end

return Puente
