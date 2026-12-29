-- Los avisos sobre el jugador: los iguales no se repiten en unas horas y todos quedan en un historial.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Estado"

local Avisos = {}
LN.Avisos = Avisos

local GUARDA, ENSENA = 20, 6

local function lista() return LN.Estado.datos().avisos end

--- Apunta un aviso. Devuelve si hay que enseñarlo. siempre: aunque sea igual a uno reciente.
function Avisos.anotar(texto, siempre)
    local t, ahora = lista(), getGameTime():getWorldAgeHours()
    for i, a in ipairs(t) do
        if a.texto == texto and ahora - a.visto < LN.Config.valor("AvisosRepetir") then
            table.remove(t, i)
            a.n, a.hora = a.n + 1, ahora
            if siempre then a.visto = ahora end
            table.insert(t, 1, a)
            return siempre == true
        end
    end
    table.insert(t, 1, { texto = texto, hora = ahora, visto = ahora, n = 1 })
    while #t > GUARDA do table.remove(t) end
    return true
end

--- Los últimos: { { texto, n, hace } }, con hace en horas.
function Avisos.ver()
    local t, ahora = {}, getGameTime():getWorldAgeHours()
    for i, a in ipairs(lista()) do
        if i > ENSENA then break end
        t[i] = { texto = a.texto, n = a.n, hace = math.max(0, math.floor(ahora - a.hora)) }
    end
    return t
end

return Avisos
