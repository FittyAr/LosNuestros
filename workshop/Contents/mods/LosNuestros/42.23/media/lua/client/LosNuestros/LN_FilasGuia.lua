-- Página de ayuda: qué falta para empezar y cómo se usa cada cosa, en frases cortas.
-- Añadir un tema es añadir una fila aquí y sus textos Guia_<id> y Guia_<id>_<n>.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Canal"

local C = LN.Tema.COLOR
local Comun = LN.UI.Filas
local Filas = {}
LN.UI.FilasGuia = Filas

-- Primeros pasos, en orden. pagina: a dónde lleva el clic.
local PASOS = {
    { id = "gente" }, { id = "radio" }, { id = "base" }, { id = "almacen" }, { id = "asignados", pagina = "base" },
}

-- frases: cuántas tiene. tecla: la que se nombra en la primera frase.
local TEMAS = {
    { id = "panel", icono = "integrantes", frases = 6, tecla = "panel" },
    { id = "radio", icono = "radio", frases = 5 },
    { id = "roles", icono = "rol", frases = 4 },
    { id = "conducta", icono = "conducta", frases = 4, tecla = "conducta" },
    { id = "trato", icono = "encuentro", frases = 4, tecla = "encuentro" },
    { id = "busqueda", icono = "buscar", frases = 5 },
    { id = "base", icono = "base", frases = 7 },
    { id = "comunidad", icono = "comunidad", frases = 6 },
    { id = "mudanza", icono = "mudanza", frases = 5 },
    { id = "relevo", icono = "relevo", frases = 3 },
    { id = "noche", icono = "linterna", frases = 4 },
    { id = "peligro", icono = "horda", frases = 4 },
    { id = "misiones", icono = "mision", frases = 4 },
    { id = "coche", icono = "coche", frases = 12 },
    { id = "carros", icono = "carro", frases = 6 },
    { id = "knox", icono = "region", frases = 2 },
    { id = "problemas", icono = "aviso", frases = 4 },
}
Filas.TEMAS, Filas.PASOS = TEMAS, PASOS

local function tecla(nombre)
    local fn = nombre and LN.UI.teclas and LN.UI.teclas[nombre]
    return fn and fn() or "?"
end

--- abiertos: { [tema] = true }.
function Filas.crear(abiertos, alAbrir, irA)
    local t, datos = {}, LN.Canal.pedir("guia")
    if datos then
        t[#t + 1] = { dibujar = Comun.titulo, icono = "marcada", nombre = LN.T("Guia_Pasos") }
        for _, p in ipairs(PASOS) do
            local hecho = datos[p.id] == true
            local texto = LN.T("GuiaPaso_" .. p.id, tecla("encuentro"))
            t[#t + 1] = {
                dibujar = Comun.detalle, icono = hecho and "marcada" or "sinmarcar", color = hecho and C.bien or C.regular,
                nombre = texto, parte = 1, ayuda = texto, pulsar = p.pagina and function() irA(p.pagina) end or nil,
            }
        end
    end
    t[#t + 1] = { dibujar = Comun.titulo, icono = "ayuda", nombre = LN.T("Guia_Temas") }
    for _, m in ipairs(TEMAS) do
        t[#t + 1] = {
            dibujar = Comun.seccion, icono = m.icono, nombre = LN.T("Guia_" .. m.id), abierta = abiertos[m.id] == true,
            pulsar = function() alAbrir(m.id) end,
        }
        if abiertos[m.id] then
            for n = 1, m.frases do
                local texto = LN.T("Guia_" .. m.id .. "_" .. n, tecla(m.tecla))
                t[#t + 1] = { dibujar = Comun.nota, nombre = texto, ayuda = texto }
            end
        end
    end
    return t
end

return Filas
