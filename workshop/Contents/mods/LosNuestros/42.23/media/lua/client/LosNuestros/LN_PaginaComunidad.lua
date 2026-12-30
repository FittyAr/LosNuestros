-- Página de la comunidad. Cada sección se pliega y vive en su propio archivo.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_FilasFormacion"
require "LosNuestros/LN_FilasAnimo"
require "LosNuestros/LN_FilasDiplomacia"
require "LosNuestros/LN_FilasConjuntos"
require "LosNuestros/LN_FilasDiario"

local Comun = LN.UI.Filas
local Pagina = {}
LN.UI.PaginaComunidad = Pagina

-- Orden de las secciones. crear(t, h) añade sus filas.
Pagina.SECCIONES = {
    { id = "animo", icono = "animobien", crear = function(t, h) LN.UI.FilasAnimo.seccion(t, LN.Canal.pedir("animo"), h) end },
    { id = "vecinos", icono = "vecinos", crear = function(t, h) LN.UI.FilasDiplomacia.seccion(t, LN.Canal.pedir("vecinos"), h) end },
    { id = "equipo", icono = "conjunto", crear = function(t, h) LN.UI.FilasConjuntos.seccion(t, LN.Canal.pedir("equipos"), h) end },
    { id = "diario", icono = "diario", crear = function(t, h) LN.UI.FilasDiario.seccion(t, LN.Canal.pedir("diario"), h) end },
    { id = "formacion", icono = "formacion", crear = function(t, h) LN.UI.FilasFormacion.seccion(t, LN.Canal.pedir("formacion", { abierta = h.abiertas.formacion }), h) end },
}

--- h: { cerradas, abiertas, actualizar, decir, elegirObjeto }.
function Pagina.crear(h)
    local t = {}
    for _, s in ipairs(Pagina.SECCIONES) do
        t[#t + 1] = {
            dibujar = Comun.seccion, icono = s.icono, nombre = LN.T("Comunidad_" .. s.id), abierta = not h.cerradas[s.id], ayuda = LN.T("Comunidad_" .. s.id .. "_ayuda"),
            pulsar = function()
                h.cerradas[s.id] = not h.cerradas[s.id] or nil
                h.actualizar()
            end,
        }
        if not h.cerradas[s.id] then s.crear(t, h) end
    end
    return t
end

return Pagina
