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
    { id = "gente" }, { id = "radio" }, { id = "base", pagina = "asistente" }, { id = "almacen", pagina = "asistente" }, { id = "asignados", pagina = "base/gente" },
}

-- sub: en qué subpestaña sale. frases: cuántas tiene. tecla: la que se nombra en la primera frase.
local TEMAS = {
    { id = "panel", sub = "panel", icono = "integrantes", frases = 6, tecla = "panel" },
    { id = "radio", sub = "gente", icono = "radio", frases = 5 },
    { id = "roles", sub = "gente", icono = "rol", frases = 4 },
    { id = "conducta", sub = "gente", icono = "conducta", frases = 4, tecla = "conducta" },
    { id = "trato", sub = "gente", icono = "encuentro", frases = 4, tecla = "encuentro" },
    { id = "busqueda", sub = "fuera", icono = "buscar", frases = 5 },
    { id = "base", sub = "base", icono = "base", frases = 14, tecla = "vista" },
    { id = "cocina", sub = "base", icono = "cocinar", frases = 5 },
    { id = "comunidad", sub = "gente", icono = "comunidad", frases = 6 },
    { id = "ocio", sub = "gente", icono = "ocio", frases = 5 },
    { id = "mudanza", sub = "base", icono = "mudanza", frases = 5 },
    { id = "relevo", sub = "gente", icono = "relevo", frases = 3 },
    { id = "noche", sub = "base", icono = "linterna", frases = 4 },
    { id = "peligro", sub = "base", icono = "horda", frases = 4 },
    { id = "misiones", sub = "fuera", icono = "mision", frases = 4 },
    { id = "coche", sub = "fuera", icono = "coche", frases = 12 },
    { id = "carros", sub = "fuera", icono = "carro", frases = 6 },
    { id = "knox", sub = "fuera", icono = "region", frases = 2 },
    { id = "problemas", sub = "panel", icono = "aviso", frases = 4 },
}
Filas.TEMAS, Filas.PASOS = TEMAS, PASOS

local function tecla(nombre)
    local fn = nombre and LN.UI.teclas and LN.UI.teclas[nombre]
    return fn and fn() or "?"
end

Filas.SUBS = { { id = "panel", icono = "ayuda", sola = true }, { id = "gente", icono = "integrantes", sola = true }, { id = "base", icono = "base", sola = true }, { id = "fuera", icono = "explorar", sola = true } }

local function pasos(t, irA)
    local datos = LN.Canal.pedir("guia")
    if not datos then return end
    t[#t + 1] = { dibujar = Comun.titulo, icono = "marcada", nombre = LN.T("Guia_Pasos") }
    for _, p in ipairs(PASOS) do
        local hecho = datos[p.id] == true
        local texto = LN.T("GuiaPaso_" .. p.id, tecla("encuentro"))
        t[#t + 1] = {
            dibujar = Comun.nota, icono = hecho and "marcada" or "sinmarcar", color = hecho and C.bien or C.regular,
            nombre = texto, ayuda = texto, pulsar = p.pagina and function() irA(p.pagina) end or nil,
        }
    end
end

--- A la izquierda los temas de la subpestaña y a la derecha el elegido; sin elegir, el primero.
function Filas.crear(sub, elegido, alElegir, irA)
    local t, texto, tema = {}, {}, nil
    if sub == "panel" then pasos(t, irA) end
    for _, m in ipairs(TEMAS) do if m.sub == sub and (not tema or m.id == elegido) then tema = m end end
    t[#t + 1] = { dibujar = Comun.titulo, icono = "ayuda", nombre = LN.T("Guia_Temas") }
    for _, m in ipairs(TEMAS) do
        if m.sub == sub then
            t[#t + 1] = { dibujar = Comun.detalle, parte = 1, icono = m.icono, nombre = LN.T("Guia_" .. m.id), color = m == tema and C.acento or C.tenue, colorNombre = m == tema and C.acento or nil, pulsar = function() alElegir(m.id) end }
        end
    end
    texto[1] = { dibujar = Comun.titulo, icono = tema.icono, nombre = LN.T("Guia_" .. tema.id) }
    for n = 1, tema.frases do
        local frase = LN.T("Guia_" .. tema.id .. "_" .. n, tecla(tema.tecla))
        texto[#texto + 1] = { dibujar = Comun.nota, nombre = frase, ayuda = frase }
    end
    return t, texto
end

return Filas
