-- Página «Montar la base»: cinco pasos a la izquierda y, a la derecha, qué hacer en el elegido.
-- Un paso nuevo es una fila en PASOS y sus textos Asistente_<id>, Asistente_<id>_1 y Asistente_<id>_2.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_FilasAjustes"
require "LosNuestros/LN_FilasObras"
require "LosNuestros/LN_Marcador"

local C = LN.Tema.COLOR
local Comun = LN.UI.Filas
local Filas = {}
LN.UI.FilasAsistente = Filas

-- cuales: lo que se marca en el escenario. hecho(d) y estado(d): si está y la frase de la derecha.
local PASOS = {
    { id = "casa", marca = { "casa", "zona" }, hecho = function(d) return d.base end },
    { id = "almacen", marca = { "almacen" }, hecho = function(d) return d.almacen end },
    { id = "camas", hecho = function(d) return d.base and d.gente > 0 and d.sinCama == 0 end, estado = function(d) return d.base and d.sinCama > 0 and LN.T("Asistente_SinCama", tostring(d.sinCama)) end },
    { id = "defensa", marca = { "guardia", "refugio", "quema" }, hecho = function(d) return d.guardias > 0 and d.refugio end, estado = function(d) return d.guardias > 0 and not d.refugio and LN.T("Asistente_SinRefugio") end },
    { id = "gente", hecho = function(d) return d.base and d.trabajan > 0 and d.automatico end, estado = function(d) return d.gente > 0 and LN.T("Asistente_Trabajan", tostring(d.trabajan), tostring(d.gente)) end },
}
Filas.PASOS = PASOS

local function accion(t, icono, clave, fn, ayuda)
    t[#t + 1] = { dibujar = Comun.accion, icono = icono, nombre = LN.T(clave), ayuda = LN.T(ayuda or clave .. "_ayuda"), pulsar = fn }
end

-- Los botones propios de un paso.
local BOTONES = {
    camas = function(t, h)
        accion(t, "cama", "Asistente_DarCamas", function() Comun.pedirYDecir("darcamas", nil, h) end)
        accion(t, "obras", "Asistente_HacerCama", function()
            for _, o in ipairs(LN.Canal.pedir("obras") or {}) do if o.id == "cama" then return LN.UI.FilasObras.marcar(o) end end
            h.decir(LN.T("Motivo_noDisponible"), C.mal)
        end)
    end,
    defensa = function(t, h) accion(t, "plano", "Asistente_Muro", function() h.irA("base/plano") end) end,
    gente = function(t, h)
        accion(t, "asignar", "Asistente_Trabajar", function()
            local r = LN.Canal.pedir("trabajar") or { ok = false, motivo = "noDisponible" }
            h.decir(r.ok and LN.T("Asistente_Trabajando", tostring(r.enviados)) or LN.UI.FilasComunidad.motivo(r.motivo), r.ok and C.bien or C.mal)
            h.actualizar()
        end)
        accion(t, "reserva", "Asistente_Reservas", function() h.irA("base/reservas") end)
    end,
}

--- d: respuesta de "asistente". elegido: id del paso abierto o nil para el primero sin hacer. h: { irA, decir, actualizar, valores, elegir(id) }.
function Filas.crear(d, elegido, h)
    local t, otra, abierto, hechos = { { dibujar = Comun.titulo, icono = "base", nombre = LN.T("Asistente_Titulo") } }, {}, nil, 0
    for _, p in ipairs(PASOS) do
        if p.hecho(d) then hechos = hechos + 1 elseif not elegido and not abierto then abierto = p end
        if p.id == elegido then abierto = p end
    end
    for i, p in ipairs(PASOS) do
        local hecho = p.hecho(d) == true
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.6, icono = hecho and "marcada" or "sinmarcar", color = hecho and C.bien or C.tenue, elegida = p == abierto,
            nombre = LN.T("Asistente_Paso", tostring(i), LN.T("Asistente_" .. p.id)), detalle = hecho and LN.T("Asistente_Hecho") or p.estado and p.estado(d) or LN.T("Asistente_Pendiente"),
            ayuda = LN.T("Asistente_" .. p.id .. "_1"), pulsar = function() h.elegir(p.id) end,
        }
    end
    if hechos > 0 then accion(t, "falta", "Asistente_Falta", function() h.irA("base/estado") end) end
    for _, a in ipairs(LN.Config.LISTA) do if a.id == "Asistente" then t[#t + 1] = LN.UI.FilasAjustes.opcion(a, h.valores.Asistente, h.actualizar) end end
    if not abierto then
        otra[1] = { dibujar = Comun.titulo, icono = "marcada", nombre = LN.T("Asistente_Listo") }
        for n = 1, 2 do otra[#otra + 1] = { dibujar = Comun.nota, nombre = LN.T("Asistente_Listo_" .. n) } end
        accion(otra, "plano", "Asistente_Plano", function() h.irA("base/plano") end)
        return t, otra
    end
    otra[1] = { dibujar = Comun.titulo, icono = "mas", nombre = LN.T("Asistente_" .. abierto.id) }
    for n = 1, 2 do otra[#otra + 1] = { dibujar = Comun.nota, nombre = LN.T("Asistente_" .. abierto.id .. "_" .. n) } end
    if d.gente == 0 then
        otra[#otra + 1] = { dibujar = Comun.nota, icono = "integrantes", color = C.regular, nombre = LN.T("Asistente_SinGente") }
        return t, otra
    end
    if abierto.id ~= "casa" and not d.base then
        accion(otra, "base", "Asistente_Antes", function() h.elegir("casa") end)
        return t, otra
    end
    for _, cual in ipairs(abierto.marca or {}) do
        accion(otra, LN.UI.Marcador.TIPO[cual].icono, "Asistente_Marcar_" .. cual, function()
            h.elegir(nil) -- Al volver, el primero que falte.
            LN.UI.Marcador.empezar({ cual = cual })
        end)
    end
    if BOTONES[abierto.id] then BOTONES[abierto.id](otra, h) end
    for _, f in ipairs(otra) do if f.dibujar == Comun.accion then f.principal = true break end end
    return t, otra
end

return Filas
