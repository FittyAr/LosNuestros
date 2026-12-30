-- Los avisos: los iguales no se repiten en unas horas y todos quedan en un historial, que enseña la ventana flotante.
-- tipo: "peligro", "salida", "base", "gente", "vecinos" o "fallo".
-- accion: lo que ofrece el botón del aviso, o nil. Son datos simples, porque se guardan con la partida:
--   { va = "lugar", x, y, z, nombre }      una flecha hasta allí
--   { va = "pagina", pagina, ids }         esa página del panel, con esas personas elegidas
--   { va = "orden", orden, ids }           da la orden y el botón desaparece
--   { va = "marcar", cual, id }            marcar un sitio, o la obra id, sobre el escenario

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Estado"

local Avisos = {}
LN.Avisos = Avisos

local GUARDA, ENSENA = 30, 6

local function lista() return LN.Estado.datos().avisos end

--- Una flecha hasta l: { x, y, z, nombre }, o nil si no se sabe dónde es.
function Avisos.lugar(l, nombre) return l and l.x and { va = "lugar", x = l.x, y = l.y, z = l.z or 0, nombre = nombre or l.nombre } or nil end

--- Apunta un aviso. Devuelve si hay que enseñarlo sobre el personaje. siempre: urgente, aunque sea igual a uno reciente.
function Avisos.anotar(texto, siempre, tipo, accion)
    local t, ahora = lista(), getGameTime():getWorldAgeHours()
    for i, a in ipairs(t) do
        if a.texto == texto and ahora - a.visto < LN.Config.valor("AvisosRepetir") then
            table.remove(t, i)
            a.n, a.hora, a.accion = a.n + 1, ahora, accion
            if siempre then a.visto = ahora end
            table.insert(t, 1, a)
            return siempre == true
        end
    end
    table.insert(t, 1, { texto = texto, tipo = tipo, urgente = siempre or nil, accion = accion, hora = ahora, visto = ahora, n = 1 })
    while #t > GUARDA do table.remove(t) end
    return true
end

--- Da la orden que ofrece el último aviso con ese texto. Devuelve lo mismo que Ordenes.dar.
function Avisos.ordenar(texto, jugador)
    for _, a in ipairs(lista()) do
        if a.texto == texto then
            if not a.accion or a.accion.va ~= "orden" then break end
            local r = LN.Ordenes.dar(a.accion.orden, a.accion.ids, jugador)
            if r.ok then a.accion = nil end
            return r
        end
    end
    return { ok = false, motivo = "cambio" }
end

--- Los últimos: { { texto, tipo, urgente, accion, n, hace, minutos } }, con hace en horas. horas: los más viejos no salen; 0, todos.
function Avisos.ver(cuantos, horas)
    local t, ahora = {}, getGameTime():getWorldAgeHours()
    for i, a in ipairs(lista()) do
        local hace = math.max(0, ahora - a.hora)
        if i > (cuantos or ENSENA) or horas and horas > 0 and hace > horas then break end
        t[i] = { texto = a.texto, tipo = a.tipo, urgente = a.urgente, accion = LN.copiar(a.accion), n = a.n, hace = math.floor(hace), minutos = math.floor(hace * 60) }
    end
    return t
end

return Avisos
