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

-- Ejercicio ---------------------------------------------------------------------------------------

local MESES = { 0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4 }
--- El día de la semana del calendario del juego: 1, lunes, a 7, domingo.
function Puente.diaSemana()
    local t = getGameTime()
    local a, m, d = t:getYear(), t:getMonth() + 1, t:getDay() + 1
    if m < 3 then a = a - 1 end
    local n = (a + math.floor(a / 4) - math.floor(a / 100) + math.floor(a / 400) + MESES[m] + d) % 7 -- 0, domingo.
    return n == 0 and 7 or n
end

-- LOS y Enhanced proponen ejercicio en cualquier rato libre. libre(): si se permite; si no, solo lo hace quien lo tiene en su
-- horario o a quien se lo pides. toca(id): si hoy vale su hora de deporte.
function Puente.vigilarEjercicio(libre, toca)
    if not Puente.tiene("ejercicio") then return end
    local W, S = los().Workout, los().Auto.Schedule
    if W.lnEjercicio then return end
    W.lnEjercicio = true
    local peso, puede, ahora, bloque = W.weight, W.able, S.canExerciseNow, S.getHourBlock
    local porHorario = false
    W.weight = function(...) return libre() and peso(...) or 0 end
    -- Las pesas de Enhanced preguntan por aquí. También el horario y el propio ejercicio ya empezado: a esos se les contesta.
    W.able = function(npc, rec, ...)
        if not porHorario and not libre() then
            local br = rec and los().Brain.state[rec.id]
            if not (br and (br.leisureAsk or br.leisure and br.leisure.kind == "workout")) then return false, "not in the plan" end
        end
        return puede(npc, rec, ...)
    end
    S.canExerciseNow = function(...)
        porHorario = true
        local ok, si, por = pcall(ahora, ...)
        porHorario = false
        if not ok then return false, "unavailable" end
        return si, por
    end
    S.getHourBlock = function(rec, hora)
        local b = bloque(rec, hora)
        if b == "e" and rec.id ~= nil and not toca(rec.id) then return "a" end
        return b
    end
end

return Puente
