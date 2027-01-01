-- El ejercicio: nadie lo hace si no está en su plan. El plan es el tramo «Deporte» del horario de Enhanced, que es diario, más
-- los días de la semana en los que vale; el resto de los días esa hora queda libre.
--   datos = { [id] = { dias = "1010100" } }: de lunes a domingo. Sin entrada, el tramo vale todos los días.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Estado"
require "LosNuestros/LN_PuenteHorario"

local Ejercicio = {}
LN.Ejercicio = Ejercicio

local TODOS, NADA = "1111111", "0000000"
local DE_MANANA = 7 -- La hora para quien no tiene puesta la de dormir.

local function datos() return LN.Estado.datos().ejercicio end
local function entrena(id) return string.find((LN.Puente.horario(id)), "e", 1, true) ~= nil end

--- Los días en que entrena: siete cifras, 1 o 0, de lunes a domingo.
function Ejercicio.dias(id)
    if not entrena(id) then return NADA end
    local d = datos()[tostring(id)]
    return d and d.dias or TODOS
end

--- Si hoy le toca. Lo pregunta el horario en cada hora de deporte.
local function toca(id) return string.sub(Ejercicio.dias(id), LN.Puente.diaSemana(), LN.Puente.diaSemana()) == "1" end

-- La primera hora despierto de la mañana.
local function horaLibre(cadena)
    for h = 1, 23 do
        if string.sub(cadena, h, h) == "s" and string.sub(cadena, h + 1, h + 1) ~= "s" then return h end
    end
    return DE_MANANA
end

--- Fija los días. Añade una hora de deporte a quien no la tiene y la quita, dejándola libre, si no queda ningún día.
function Ejercicio.poner(id, dias)
    if type(dias) ~= "string" or not string.find(dias, "^[01][01][01][01][01][01][01]$") or not LN.Puente.tiene("ejercicio") then return false end
    local cadena = LN.Puente.horario(id)
    if dias == NADA then
        datos()[tostring(id)] = nil
        return not entrena(id) or LN.Puente.fijarHorario(id, (string.gsub(cadena, "e", "a")))
    end
    datos()[tostring(id)] = { dias = dias }
    if entrena(id) then return true end
    local h = horaLibre(cadena)
    return LN.Puente.fijarHorario(id, string.sub(cadena, 1, h) .. "e" .. string.sub(cadena, h + 2))
end

function Ejercicio.empezar()
    local estan = {}
    for _, id in ipairs(LN.Puente.miembros()) do estan[tostring(id)] = true end
    local fuera = {}
    for id in pairs(datos()) do if not estan[id] then fuera[#fuera + 1] = id end end
    for _, id in ipairs(fuera) do datos()[id] = nil end
    LN.Puente.vigilarEjercicio(function() return LN.Config.valor("EjercicioLibre") end, toca)
end

return Ejercicio
