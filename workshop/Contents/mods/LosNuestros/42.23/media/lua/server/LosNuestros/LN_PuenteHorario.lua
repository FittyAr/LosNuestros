-- Adaptador, parte del horario. Enhanced guarda por persona una letra por hora: a libre, w trabajo, r ocio,
-- e ejercicio, s dormir y g guardia. Es la única tabla: aquí se lee y se escribe la suya.

require "LosNuestros/LN_PuenteBase"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local LIBRE = string.rep("a", 24)
local OCUPA = { s = "dormir", r = "ocio", e = "ejercicio" } -- Horas en las que no se le encarga nada.

--- El horario que sigue, y si lo tiene puesto o sale de su turno.
function Puente.horario(id)
    if not Puente.tiene("horario") then return LIBRE, false end
    local S, rec = los().Auto.Schedule, los().Records.get(id)
    return S.effectiveSchedule(rec), S.hasCustomSchedule(rec) == true
end

--- La letra de esta hora, o nil si no tiene horario propio.
function Puente.bloque(id)
    if not Puente.tiene("horario") then return nil end
    return los().Auto.Schedule.getHourBlock(los().Records.get(id), getGameTime():getHour())
end

--- Qué le toca ahora que impide encargarle algo: "dormir", "ocio", "ejercicio" o nil.
function Puente.ocupadoPorHorario(id) return OCUPA[Puente.bloque(id) or "a"] end

function Puente.fijarHorario(id, cadena) return Puente.tiene("horario") and los().Auto.Schedule.setSchedule(id, cadena, nil) == true end
function Puente.preajustarHorario(id, cual) return Puente.tiene("horario") and los().Auto.Schedule.applyPreset(id, cual) == true end

-- Con horario propio, el turno es cuándo duerme.
local function segunHorario(id)
    local cadena, propio = Puente.horario(id)
    if not propio then return nil end
    local noche, dia = 0, 0
    for h = 0, 23 do
        if string.sub(cadena, h + 1, h + 1) == "s" then
            if h >= 20 or h < 7 then noche = noche + 1 else dia = dia + 1 end
        end
    end
    return noche > dia and "day" or dia > noche and "night" or "any"
end

--- "any", "day" o "night".
function Puente.turno(id)
    return segunHorario(id) or Puente.tiene("turnos") and los().Auto.Squad.getShift(los().Records.get(id)) or "any"
end

return Puente
