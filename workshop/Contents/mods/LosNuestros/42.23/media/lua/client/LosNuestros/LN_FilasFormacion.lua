-- Formación: una fila por habilidad con quien más sabe; al abrirla, hasta dónde debe llegar cada uno.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Buscador"

local C = LN.Tema.COLOR
local Comun, Buscador = LN.UI.Filas, LN.UI.Buscador
local Filas = {}
LN.UI.FilasFormacion = Filas

local MAXIMO = 10
local ICONO = {
    Aiming = "objetivo", Doctor = "rolmedico", Cooking = "cocinar", Woodwork = "lena", Mechanics = "vehiculos", Farming = "cultivar", Trapping = "trampas",
}
local COLOR = { bien = C.bien, regular = C.regular, mal = C.mal }
-- El trabajo de la base con el que se practica cada cosa.
local PRACTICA = {
    Doctor = "fococurar", Cooking = "focococinar", Woodwork = "focolena", Mechanics = "focotaller", Farming = "fococultivar", Trapping = "focotrampas", Fishing = "focotrampas",
    Tailoring = "focotaller", MetalWelding = "focotaller", Electricity = "focogenerador",
}

local function ayuda(h, p)
    if not p.meta then return LN.T("Formacion_Ayuda", p.nombre, h.nombre) end
    local t = LN.T("Formacion_" .. p.estado .. "_ayuda", p.libro and Buscador.objeto(p.libro) or "")
    if p.estado == "practica" and PRACTICA[h.id] then t = t .. " " .. LN.T("Formacion_Practica", LN.T("Orden_" .. PRACTICA[h.id])) end
    if p.maestro then t = t .. " " .. LN.T("Formacion_Maestro", p.maestro) end
    return t
end

local function persona(h, p, actualizar)
    return {
        dibujar = Comun.numero, hondo = true, icono = "integrantes", nombre = p.meta and LN.T("Formacion_Persona", p.nombre, LN.T("Formacion_" .. p.estado)) or p.nombre,
        textoValor = p.meta and LN.T("Formacion_Hasta", tostring(p.nivel), tostring(p.meta)) or LN.T("Formacion_Nivel", tostring(p.nivel)),
        colorValor = p.meta and (p.estado == "sinLibro" and C.regular or C.radio) or C.tenue, ayuda = ayuda(h, p),
        pulsar = function(d, x, ancho)
            local sentido = Comun.parteNumero(d, x, ancho)
            if not sentido then return end
            LN.Canal.pedir("meta", { id = p.id, habilidad = h.id, nivel = math.min(MAXIMO, math.max(0, (p.meta or p.nivel) + sentido)) })
            actualizar()
        end,
    }
end

--- h: { abiertas, actualizar }.
function Filas.seccion(t, datos, h)
    if not datos then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } return end
    for i, x in ipairs(datos) do x.orden = i end
    table.sort(datos, function(a, b)
        if (a.aprenden > 0) ~= (b.aprenden > 0) then return a.aprenden > 0 end
        if a.nivel ~= b.nivel then return a.nivel < b.nivel end
        return a.orden < b.orden
    end)
    for _, x in ipairs(datos) do
        local sabe = x.quien and LN.T("Formacion_Mejor", x.quien, tostring(x.nivel)) or LN.T("Formacion_Nadie")
        t[#t + 1] = {
            dibujar = Comun.padre, icono = ICONO[x.id] or "formacion", nombre = x.nombre, abierta = x.gente ~= nil, colorDetalle = COLOR[x.como],
            detalle = x.aprenden > 0 and LN.T("Formacion_Aprenden", sabe, tostring(x.aprenden)) or sabe, ayuda = LN.T("Formacion_" .. x.como),
            pulsar = function()
                h.abiertas.formacion = x.gente == nil and x.id or nil
                h.actualizar()
            end,
        }
        for _, p in ipairs(x.gente or {}) do t[#t + 1] = persona(x, p, h.actualizar) end
    end
end

return Filas
