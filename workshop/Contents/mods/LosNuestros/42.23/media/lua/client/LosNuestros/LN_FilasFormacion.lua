-- Formación: a la izquierda las habilidades, primero las que le faltan al grupo; a la derecha, quién aprende la elegida
-- y hasta qué nivel. Sin ninguna elegida, todo lo que se está aprendiendo.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Buscador"

local C = LN.Tema.COLOR
local Comun, Buscador = LN.UI.Filas, LN.UI.Buscador
local Filas = {}
LN.UI.FilasFormacion = Filas

local ICONO = {
    Aiming = "objetivo", Doctor = "rolmedico", Cooking = "cocinar", Woodwork = "lena", Mechanics = "vehiculos", Farming = "cultivar", Trapping = "trampas",
    Fishing = "pescar", Tailoring = "coser",
}
-- El trabajo de la base con el que se practica cada cosa.
local PRACTICA = {
    Doctor = "fococurar", Cooking = "focococinar", Woodwork = "focolena", Mechanics = "focotaller", Farming = "fococultivar", Trapping = "focotrampas", Fishing = "focotrampas",
    Tailoring = "focotaller", MetalWelding = "focotaller", Electricity = "focogenerador",
}

-- El texto más ancho de los dos botones: así las escalas de todas las filas quedan alineadas.
local function anchoBoton()
    local a, b, tm = LN.T("Formacion_Aprender"), LN.T("Formacion_Quitar"), getTextManager()
    return tm:MeasureStringX(UIFont.Small, a) > tm:MeasureStringX(UIFont.Small, b) and a or b
end

-- Pone o quita la meta y dice en el pie quién aprende qué. nivel: nil para quitarla.
local function fijar(e, p, nivel, h)
    local ok = LN.Canal.pedir("meta", { id = p.id, habilidad = e.id, nivel = nivel or 0 })
    local texto = not ok and LN.T("Resultado_Fallo") or nivel and LN.T("Formacion_Hecho", p.nombre, e.nombre, tostring(nivel)) or LN.T("Formacion_Quitado", p.nombre, e.nombre)
    h.decir(texto, ok and C.bien or C.mal)
    h.actualizar()
end

-- Una persona ante una habilidad. fila: lo que cambia según dónde se muestre { icono, estado, colorEstado, ayuda, pulsar }.
local function persona(e, p, h, fila)
    local function ayuda(parte)
        if parte == "boton" then return p.meta and LN.T("Formacion_Quitar_ayuda", p.nombre, e.nombre) or LN.T("Formacion_Aprender_ayuda", p.nombre, e.nombre, tostring(p.hasta)) end
        if parte and parte > p.nivel then return LN.T("Formacion_Cuadro_ayuda", p.nombre, e.nombre, tostring(parte)) end
        if parte then return LN.T("Formacion_YaSabe", p.nombre, tostring(p.nivel)) end
        return fila.ayuda
    end
    return {
        dibujar = Comun.escala, icono = fila.icono, color = p.meta and C.acento or C.tenue, nombre = p.nombre, estado = fila.estado, colorEstado = fila.colorEstado, sabe = p.nivel, meta = p.meta,
        boton = p.meta and LN.T("Formacion_Quitar") or p.hasta and LN.T("Formacion_Aprender") or nil, botonAncho = anchoBoton(), propuesta = not p.meta and p.hasta or nil, ayudaDe = ayuda,
        pulsar = function(d, x, ancho)
            local parte = Comun.parteEscala(d, x, ancho)
            if parte == "boton" then return fijar(e, p, d.propuesta, h) end
            if parte then return parte > p.nivel and parte ~= p.meta and fijar(e, p, parte, h) end
            if fila.pulsar then fila.pulsar() end
        end,
    }
end

-- En qué punto está quien aprende y qué hace falta.
local function explica(e, p)
    local s = LN.T("Formacion_" .. p.estado .. "_ayuda", p.libro and Buscador.objeto(p.libro) or "")
    if p.estado == "practica" and PRACTICA[e.id] then s = s .. " " .. LN.T("Formacion_Practica", LN.T("Orden_" .. PRACTICA[e.id])) end
    if p.maestro then s = s .. " " .. LN.T("Formacion_Maestro", p.maestro) end
    return s
end

local function candidata(t, e, p, h)
    local estado, color, ayuda
    if p.meta then estado, color, ayuda = LN.T("Formacion_" .. p.estado), p.estado == "sinLibro" and C.regular or C.radio, explica(e, p)
    elseif p.recomendada then estado, color, ayuda = LN.T("Formacion_Recomendada"), C.bien, LN.T(p.nivel > 0 and "Formacion_Recomendada_sabe" or "Formacion_Recomendada_libre", p.nombre)
    elseif p.otra then estado, ayuda = LN.T("Formacion_Otra", p.otra), LN.T("Formacion_Otra_ayuda", p.nombre, p.otra)
    elseif p.menor then estado, ayuda = LN.T("Formacion_Menor"), LN.T("Formacion_Menor_ayuda", p.nombre)
    else estado, ayuda = LN.T("Formacion_Libre"), LN.T("Formacion_Libre_ayuda", p.nombre) end
    t[#t + 1] = persona(e, p, h, { icono = p.meta and "formacion" or "integrantes", estado = estado, colorEstado = color, ayuda = ayuda })
    if p.meta then t[#t + 1] = { dibujar = Comun.nota, hondo = true, nombre = LN.TO("Formacion_" .. p.estado .. "_nota", p.libro and Buscador.objeto(p.libro) or "") or ayuda } end
end

-- Primero quien ya aprende, después a quién se recomienda y luego quien más sabe; los menores, al final.
local function antes(a, b)
    local function peso(p) return p.meta and 3 or p.recomendada and 2 or p.menor and 0 or 1 end
    if peso(a) ~= peso(b) then return peso(a) > peso(b) end
    if a.nivel ~= b.nivel then return a.nivel > b.nivel end
    return a.orden < b.orden
end

local function titulo(icono, nombre) return { dibujar = Comun.titulo, icono = icono, nombre = nombre } end

local function elegida(e, h)
    local t = { titulo(ICONO[e.id] or "formacion", LN.T("Formacion_Quien", e.nombre)) }
    local como = e.que == "uno" and LN.T("Formacion_Falta_uno", e.quien) or e.que == "nadie" and LN.T("Formacion_Falta_nadie") or LN.T("Formacion_Cubierta")
    t[2] = { dibujar = Comun.nota, nombre = como .. " " .. LN.T("Formacion_Como") }
    local gente, recomendada = {}, false
    for i, p in ipairs(e.gente) do
        p.orden, gente[i] = i, p
        recomendada = recomendada or p.recomendada
    end
    table.sort(gente, antes)
    if e.que and e.aprenden == 0 and not recomendada then t[#t + 1] = { dibujar = Comun.nota, icono = "aviso", color = C.regular, nombre = LN.T("Formacion_SinLibres") } end
    for _, p in ipairs(gente) do candidata(t, e, p, h) end
    return t
end

local function resumen(datos, abrir, h)
    local t = { titulo("integrantes", LN.T("Formacion_Ahora")) }
    for _, e in ipairs(datos) do
        for _, p in ipairs(e.alumnos) do
            t[#t + 1] = persona(e, p, h, { icono = ICONO[e.id] or "formacion", estado = e.nombre, colorEstado = C.texto, ayuda = LN.T("Formacion_Cambiar_ayuda", e.nombre), pulsar = function() abrir(e.id) end })
        end
    end
    t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T(#t == 1 and "Formacion_NadieAprende" or "Formacion_Resumen") }
    return t
end

-- Qué se lee de una habilidad sin abrirla, y de qué color. El rojo, solo para lo que peligra.
local function enBreve(e)
    if #e.alumnos == 1 then
        local p = e.alumnos[1]
        return LN.T("Formacion_Aprende", p.nombre, tostring(p.nivel), tostring(p.meta)), C.radio
    elseif e.aprenden > 1 then return LN.T("Formacion_Aprenden", tostring(e.aprenden)), C.radio end
    local color = e.que == "nadie" and (e.vital and C.mal or C.regular) or e.que == "uno" and C.regular or C.tenue
    if e.nivel == 0 then return LN.T("Formacion_Nadie"), color end
    return LN.T(e.que == "uno" and "Formacion_Solo" or "Formacion_Mejor", e.quien, tostring(e.nivel)), color
end

--- h: { abiertas, actualizar, decir }. Añade a t la primera columna y devuelve la segunda.
function Filas.seccion(t, datos, h)
    if not datos then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } return {} end
    local function abrir(id)
        h.abiertas.formacion = id
        h.actualizar()
    end
    local grupos, abierta, metas = { falta = {}, aprende = {}, otras = {} }, nil, 0
    for _, e in ipairs(datos) do
        metas = metas + e.aprenden
        if e.gente then abierta = e end
        local g = grupos[e.aprenden > 0 and "aprende" or e.que and "falta" or "otras"]
        g[#g + 1] = e
    end
    t[#t + 1] = {
        dibujar = Comun.padre, icono = "integrantes", nombre = LN.T("Formacion_Ahora"), elegida = not abierta, abierta = not abierta, detalle = metas > 0 and tostring(metas) or LN.T("Formacion_NadieAun"),
        ayuda = LN.T("Formacion_Ahora_ayuda"), pulsar = function() abrir(nil) end,
    }
    for _, g in ipairs({ { "falta", "falta" }, { "aprende", "formacion" }, { "otras", "quienes" } }) do
        local lista = grupos[g[1]]
        if #lista > 0 then t[#t + 1] = titulo(g[2], LN.T("Formacion_Grupo_" .. g[1])) end
        for _, e in ipairs(lista) do
            local detalle, color = enBreve(e)
            t[#t + 1] = {
                dibujar = Comun.padre, icono = ICONO[e.id] or "formacion", nombre = e.nombre, detalle = detalle, colorDetalle = color, elegida = e == abierta, abierta = e == abierta,
                ayuda = LN.T("Formacion_Abrir_ayuda", e.nombre), pulsar = function() abrir(e ~= abierta and e.id or nil) end,
            }
        end
    end
    return abierta and elegida(abierta, h) or resumen(datos, abrir, h)
end

return Filas
