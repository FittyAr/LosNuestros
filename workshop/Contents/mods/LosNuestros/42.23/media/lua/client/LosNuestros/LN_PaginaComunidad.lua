-- Página de la comunidad. Cada sección es una subpestaña y vive en su propio archivo.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_FilasFormacion"
require "LosNuestros/LN_FilasAnimo"
require "LosNuestros/LN_FilasOcio"
require "LosNuestros/LN_FilasDiplomacia"
require "LosNuestros/LN_FilasConjuntos"
require "LosNuestros/LN_FilasDiario"

local Comun = LN.UI.Filas
local Pagina = {}
LN.UI.PaginaComunidad = Pagina

-- Una subpestaña por sección. crear(t, h) añade sus filas y puede devolver las de la segunda columna;
-- si no, ahí va lo de la fila abierta.
Pagina.SECCIONES = {
    { id = "animo", icono = "animobien", sola = true, crear = function(t, h) LN.UI.FilasAnimo.seccion(t, LN.Canal.pedir("animo"), h) end },
    { id = "ocio", icono = "ocio", sola = true, crear = function(t, h) LN.UI.FilasOcio.seccion(t, LN.Canal.pedir("ocio"), h) end },
    { id = "vecinos", icono = "vecinos", sola = true, crear = function(t, h) LN.UI.FilasDiplomacia.seccion(t, LN.Canal.pedir("vecinos"), h) end },
    { id = "equipo", icono = "conjunto", sola = true, crear = function(t, h) LN.UI.FilasConjuntos.seccion(t, LN.Canal.pedir("equipos"), h) end },
    { id = "formacion", icono = "formacion", sola = true, crear = function(t, h) return LN.UI.FilasFormacion.seccion(t, LN.Canal.pedir("formacion", { abierta = h.abiertas.formacion }), h) end },
    { id = "diario", icono = "diario", sola = true, crear = function(t, h) LN.UI.FilasDiario.seccion(t, LN.Canal.pedir("diario"), h) end },
}

--- h: { cerradas, abiertas, actualizar, decir, elegirObjeto }.
function Pagina.crear(sub, h)
    local t, otra = {}, nil
    for _, s in ipairs(Pagina.SECCIONES) do if s.id == sub then otra = s.crear(t, h) end end
    return t, otra
end

return Pagina
