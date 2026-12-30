-- Los avisos: los iguales no se repiten en unas horas y todos quedan en un historial, que enseña la ventana flotante.
-- tipo: "peligro", "salida", "base", "gente", "vecinos" o "fallo".

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Estado"

local Avisos = {}
LN.Avisos = Avisos

local GUARDA, ENSENA = 30, 6

local function lista() return LN.Estado.datos().avisos end

--- Apunta un aviso. Devuelve si hay que enseñarlo sobre el personaje. siempre: urgente, aunque sea igual a uno reciente.
function Avisos.anotar(texto, siempre, tipo)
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
    table.insert(t, 1, { texto = texto, tipo = tipo, urgente = siempre or nil, hora = ahora, visto = ahora, n = 1 })
    while #t > GUARDA do table.remove(t) end
    return true
end

--- Los últimos: { { texto, tipo, urgente, n, hace, minutos } }, con hace en horas. horas: los más viejos no salen; 0, todos.
function Avisos.ver(cuantos, horas)
    local t, ahora = {}, getGameTime():getWorldAgeHours()
    for i, a in ipairs(lista()) do
        local hace = math.max(0, ahora - a.hora)
        if i > (cuantos or ENSENA) or horas and horas > 0 and hace > horas then break end
        t[i] = { texto = a.texto, tipo = a.tipo, urgente = a.urgente, n = a.n, hace = math.floor(hace), minutos = math.floor(hace * 60) }
    end
    return t
end

return Avisos
