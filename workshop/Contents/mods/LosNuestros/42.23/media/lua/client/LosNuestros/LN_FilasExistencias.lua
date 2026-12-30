-- Existencias mínimas: la sección de la página de la base y la página para elegir objetos.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Buscador"
require "LosNuestros/LN_FilasBusqueda"

local C = LN.Tema.COLOR
local Comun, Buscador, Busqueda = LN.UI.Filas, LN.UI.Buscador, LN.UI.FilasBusqueda
local Filas = {}
LN.UI.FilasExistencias = Filas

local DE_ENTRADA = 5
-- Lo que más se gasta en una base, para no tener que escribir.
local SUGERENCIAS = {
    "Base.Bandage", "Base.AlcoholBandage", "Base.RippedSheets", "Base.Splint", "Base.Nails", "Base.Plank", "Base.Rope", "Base.SheetRope",
    "Base.SpearCrafted", "Base.Molotov", "Base.Charcoal", "Base.Candle", "Base.Battery", "Base.PetrolCan",
}
local COLOR = { bien = C.bien, haciendo = C.radio, buscando = C.radio, sinContar = C.tenue, apagadas = C.tenue }

local function pedir(tipo, minimo) return LN.Canal.pedir("existencia", { tipo = tipo, minimo = minimo }) == true end

function Filas.seccion(t, lista, h)
    if #lista == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Existencia_Vacia") } end
    for _, p in ipairs(lista) do
        local nombre, textura = Buscador.objeto(p.tipo)
        local texto = LN.T("Existencia_" .. p.estado, p.quien or "")
        t[#t + 1] = {
            dibujar = Comun.numero, icono = "objeto", textura = textura, quitar = true, nombre = p.estado == "bien" and nombre or LN.T("Existencia_Nombre", nombre, texto),
            textoValor = LN.T("Salida_Progreso", p.estado == "sinContar" and "?" or tostring(p.hay), tostring(p.minimo)), colorValor = COLOR[p.estado] or C.regular,
            ayuda = LN.T("Existencia_" .. p.estado .. "_ayuda"),
            pulsar = function(d, x, ancho)
                local que = Comun.parteNumero(d, x, ancho)
                if not que then return end
                pedir(p.tipo, que ~= "quitar" and math.max(1, Busqueda.paso(p.minimo, que)) or nil)
                h.actualizar()
            end,
        }
    end
    t[#t + 1] = {
        dibujar = Comun.accion, icono = "mas", nombre = LN.T("Existencia_Anadir"), ayuda = LN.T("Existencia_Anadir_ayuda"),
        pulsar = function() h.irA("existencias") end,
    }
end

--- Página para elegir. h: { volver, actualizar, decir } y, para otra lista, { poner(tipo, n), sugerencias, deEntrada, icono, vuelta }.
function Filas.elegir(lista, texto, h)
    local t, en = {}, {}
    for _, p in ipairs(lista or {}) do en[p.tipo] = true end
    t[1] = { dibujar = Comun.accion, icono = h.icono or "base", nombre = h.vuelta or LN.T("Existencia_Volver"), ayuda = LN.T("Existencia_Volver_ayuda"), pulsar = h.volver }
    local tipos = {}
    if string.find(texto, "%S") then for _, e in ipairs(Buscador.buscar(texto)) do tipos[#tipos + 1] = e.tipo end
    else
        t[2] = { dibujar = Comun.titulo, icono = "existencias", nombre = LN.T("Existencia_Sugerencias") }
        for _, tipo in ipairs(h.sugerencias or SUGERENCIAS) do if Buscador.objeto(tipo) ~= tipo then tipos[#tipos + 1] = tipo end end
    end
    for _, tipo in ipairs(tipos) do
        local nombre, textura = Buscador.objeto(tipo)
        t[#t + 1] = {
            dibujar = Comun.casilla, icono = "objeto", textura = textura, nombre = nombre, valor = en[tipo] == true, ayuda = LN.T("Existencia_Elegir", nombre),
            pulsar = function()
                if not (h.poner or pedir)(tipo, not en[tipo] and (h.deEntrada or DE_ENTRADA) or nil) then h.decir(LN.T("Existencia_Tope"), C.mal) end
                h.actualizar()
            end,
        }
    end
    if #tipos == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Busqueda_SinResultados") } end
    return t
end

return Filas
