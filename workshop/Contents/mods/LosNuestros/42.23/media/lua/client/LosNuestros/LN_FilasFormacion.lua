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

local function carencia(c, h)
    local p = c.propone
    return {
        dibujar = Comun.detalle, parte = 0.55, icono = c.que == "nadie" and "falta" or "posibilidad", color = c.que == "nadie" and (c.vital and C.mal or C.regular) or C.tenue, nombre = LN.T("Carencia_" .. c.que, c.nombre),
        detalle = c.aprende and LN.T("Carencia_Aprende", c.aprende) or p and LN.T("Carencia_Propone", p.nombre, tostring(p.nivel)) or LN.T("Carencia_SinQuien"), colorDetalle = c.aprende and C.bien or nil,
        boton = p and LN.T("Carencia_Boton") or nil, ayuda = p and LN.T("Carencia_" .. c.que .. "_ayuda", c.nombre, p.nombre, tostring(p.hasta), c.quien or "") or LN.T("Carencia_ayuda", c.nombre),
        pulsar = p and function(fila, x, ancho)
            if not Comun.enBoton(fila, x, ancho) then return end
            LN.Canal.pedir("meta", { id = p.id, habilidad = c.id, nivel = p.hasta })
            h.actualizar()
        end or nil,
    }
end

-- Plegado salvo que falte algo que nadie sabe.
local function carencias(t, lista, h)
    if not lista then return end
    local graves = 0
    for _, c in ipairs(lista) do if c.que == "nadie" and not c.aprende then graves = graves + 1 end end
    local abierta = h.abiertas.carencias
    if abierta == nil then abierta = graves > 0 end
    t[#t + 1] = {
        dibujar = Comun.padre, icono = "falta", nombre = LN.T("Carencia_Titulo"), abierta = abierta, detalle = #lista == 0 and LN.T("Carencia_Ninguna") or LN.T("Carencia_Cuantas", tostring(graves), tostring(#lista - graves)),
        colorDetalle = graves > 0 and C.regular or C.bien, ayuda = LN.T("Carencia_Titulo_ayuda"),
        pulsar = function()
            h.abiertas.carencias = not abierta
            h.actualizar()
        end,
    }
    for _, c in ipairs(abierta and lista or {}) do
        t[#t + 1] = carencia(c, h)
        t[#t].hondo = true
    end
end

--- h: { abiertas, actualizar }.
function Filas.seccion(t, datos, h)
    if not datos then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } return end
    carencias(t, LN.Canal.pedir("carencias"), h)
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
