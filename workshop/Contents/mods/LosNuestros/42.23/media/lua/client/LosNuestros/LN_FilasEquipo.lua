-- Página del equipo: una fila por persona y un botón por cosa que puede hacer. Lo habitual se cambia
-- con un clic, sin elegir antes a nadie ni abrir secciones. Cada celda es una orden del catálogo.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_FilasComunidad"

local Tema = LN.Tema
local C = Tema.COLOR
local Comun, Comunidad = LN.UI.Filas, LN.UI.FilasComunidad
local Filas = {}
LN.UI.FilasEquipo = Filas

local GRUPOS = {
    { id = "hace", celdas = { "seguir", "esperar", "asignar", "buscarlista", "mision", "carro" } },
    { id = "primero", celdas = { "focoordenar", "focolimpiar", "focococinar", "fococultivar", "focolena", "focotapiar", "focogenerador", "focotaller", "focotrampas", "fococurar", "focovigilar" } },
    { id = "zombis", celdas = { "conductapasiva", "conductadefender", "conductalibre" } },
}
local MAS = "mas" -- La última celda no es una orden: abre todas las de esa persona.

--- Las órdenes que se ven aquí, para pedirlas de una vez.
Filas.CELDAS = {}
for _, g in ipairs(GRUPOS) do for _, id in ipairs(g.celdas) do Filas.CELDAS[#Filas.CELDAS + 1] = id end end

-- Medidas ------------------------------------------------------------------------------

local medidas = nil
-- Se calculan una vez por ancho: las usan el dibujo de cada fila y el clic.
local function medir(ancho)
    if medidas and medidas.ancho == ancho and medidas.FH == Tema.FH then return medidas end
    local m = Tema.margen
    local datos = math.max(Tema.FH * 9, math.floor(ancho * 0.29))
    local hueco = m * 2
    local lado = math.floor((ancho - datos - hueco * #GRUPOS - m) / (#Filas.CELDAS + 1))
    medidas = { ancho = ancho, FH = Tema.FH, datos = datos, lado = lado, celdas = {}, grupos = {} }
    local x = datos
    for _, g in ipairs(GRUPOS) do
        medidas.grupos[#medidas.grupos + 1] = { id = g.id, x = x, ancho = lado * #g.celdas }
        for _, id in ipairs(g.celdas) do
            medidas.celdas[#medidas.celdas + 1] = { id = id, x = x, icono = LN.Catalogo.porId[id].icono, nombre = LN.T("Orden_" .. id), ayuda = LN.T("Ayuda_" .. id) }
            x = x + lado
        end
        x = x + hueco
    end
    medidas.celdas[#medidas.celdas + 1] = { id = MAS, x = x, icono = "masopciones", nombre = LN.T("Equipo_Mas"), ayuda = LN.T("Equipo_Mas_ayuda") }
    return medidas
end

local function celdaEn(ancho, x)
    local g = medir(ancho)
    for _, c in ipairs(g.celdas) do if x >= c.x and x < c.x + g.lado then return c end end
    return nil
end

--- Títulos de los grupos de columnas, encima de la tabla.
function Filas.cabecera(ui, x, y, ancho)
    for _, g in ipairs(medir(ancho).grupos) do Tema.texto(ui, LN.T("Equipo_" .. g.id), x + g.x, y, g.ancho + Tema.margen, C.acento) end
end

-- Dibujo -------------------------------------------------------------------------------

-- Solo se avisa de lo que va mal: una fila sin iconos es alguien que está bien.
local function avisos(f, p, x)
    local lado, y = Tema.iconoMini, Tema.margen
    local function poner(icono, color)
        x = x - lado - 3
        Tema.dibujarIcono(f, icono, x, y, lado, color)
    end
    if p.perdido then poner("perdido", C.mal)
    elseif p.via == "radio" then poner("radio", C.radio)
    elseif p.via ~= "voz" then poner("sincontacto", C.apagado) end
    if p.duerme then poner("duerme", C.radio) end
    if p.sinCama then poner("sincama", C.regular) end
    if (p.heridas or 0) > 0 then poner(p.sangra and "sangra" or "herida", p.sangra and C.mal or C.regular)
    elseif (p.salud or 1) < 0.65 then poner("salud", Tema.colorNivel(p.salud)) end
    if (p.hambre or 0) > 0.35 then poner("hambre", Tema.colorNivel(1 - p.hambre)) end
    if (p.sed or 0) > 0.35 then poner("sed", Tema.colorNivel(1 - p.sed)) end
    if (p.cansancio or 0) > 0.6 then poner("cansancio", Tema.colorNivel(1 - p.cansancio)) end
    return x
end

local function dibujar(f, d, encima)
    local g, m = medir(f.width), Tema.margen
    local mx = encima and getMouseX() - f:getAbsoluteX() or -1
    local bajo = encima and celdaEn(f.width, mx) or nil
    Tema.panel(f, Tema.TEX.tarjeta, 0, 0, f.width, f.height, C.tarjeta, 0.95)
    if mx >= 0 and mx < g.datos - m then Tema.panel(f, Tema.TEX.tarjeta, 0, 0, g.datos - m, f.height, C.encima, 1) end
    if d.persona then
        local hasta = avisos(f, d.persona, g.datos - m)
        Tema.texto(f, d.nombre, m, m, hasta - m * 2, C.texto)
        Tema.texto(f, d.detalle, m, m * 2 + Tema.FH, g.datos - m * 2, d.persona.refugio and C.regular or C.tenue)
    else
        Tema.dibujarIcono(f, "todos", m, (f.height - Tema.icono) / 2, Tema.icono, C.acento)
        Tema.texto(f, d.nombre, m * 2 + Tema.icono, (f.height - Tema.FH) / 2, g.datos - m * 4 - Tema.icono, C.acento)
    end
    local lado = math.min(Tema.icono, g.lado - 4)
    for _, c in ipairs(g.celdas) do
        local activa, no = d.activas[c.id], d.no[c.id]
        if activa then Tema.panel(f, Tema.TEX.tarjeta, c.x + 1, 3, g.lado - 2, f.height - 6, C.elegida, 1) end
        if c == bajo then Tema.panel(f, Tema.TEX.tarjeta, c.x + 1, 3, g.lado - 2, f.height - 6, C.encima, activa and 0.5 or 1) end
        Tema.dibujarIcono(f, c.icono, c.x + (g.lado - lado) / 2, (f.height - lado) / 2, lado, activa and C.acento or no and C.apagado or c == bajo and C.texto or C.tenue)
    end
    -- El nombre sale junto al cursor y la explicación, al pie.
    if bajo then d.globo, d.ayuda = bajo.nombre, d.no[bajo.id] or bajo.ayuda
    else d.globo, d.ayuda = nil, d.explica end
end

-- Filas --------------------------------------------------------------------------------

local function motivos(no)
    local t = {}
    for id, m in pairs(no) do t[id] = Comunidad.motivo(m) end
    return t
end

local function fila(d, alOrdenar, alAbrir)
    d.dibujar = dibujar
    d.pulsar = function(_, x, ancho)
        local c = celdaEn(ancho, x)
        if c and c.id ~= MAS then alOrdenar(c.id, d.ids) elseif c or x < medir(ancho).datos then alAbrir(d.ids) end
    end
    return d
end

-- La fila de todos: una celda está encendida si lo está en cada persona.
local function deTodos(gente)
    local ids, activas, no = {}, {}, {}
    for _, p in ipairs(gente) do ids[#ids + 1] = p.id end
    for _, id in ipairs(Filas.CELDAS) do
        local si, falta = true, true
        for _, p in ipairs(gente) do
            si, falta = si and p.activas[id] == true, falta and p.no[id]
        end
        activas[id], no[id] = si, falta or nil
    end
    return ids, activas, no
end

local function linea(t, icono, clave, bien, detalle, ayuda)
    t[#t + 1] = { dibujar = Comun.detalle, parte = 0.35, icono = icono, color = bien and C.bien or C.regular, nombre = LN.T(clave), detalle = detalle, ayuda = ayuda or LN.T(clave .. "_ayuda") }
end

local function estadoBase(t, v)
    local p = v.pendiente
    t[#t + 1] = { dibujar = Comun.titulo, icono = "base", nombre = LN.T("Equipo_Base") }
    if p then
        linea(t, "ordenar", "Pendiente_ordenar", not p.ordenar, LN.T(p.ordenar and "Pendiente_ordenar_si" or "Pendiente_ordenar_no"))
        local falta = p.manchas > 0 and (not p.lejia and "Pendiente_sinLejia" or not p.fregona and "Pendiente_sinFregona") or nil
        linea(t, "limpiar", "Pendiente_limpiar", p.manchas == 0, falta and LN.T(falta) or p.manchas > 0 and LN.T("Pendiente_manchas", tostring(p.manchas)) or LN.T("Pendiente_limpia"))
        if p.basura then linea(t, "limpiar", "Pendiente_basura", p.basura == 0, p.basura == 0 and LN.T("Pendiente_sinBasura") or LN.T("Pendiente_montones", tostring(p.basura))) end
    end
    if v.cocina then linea(t, "cocinar", "Cocina", v.cocina == "lista", Filas.cocina(v), LN.T("Cocina_" .. v.cocina .. "_ayuda")) end
    t[#t + 1] = Filas.comida(v)
    Filas.caducidad(t, v)
    t[#t + 1] = Filas.linternas(v)
end

--- Fila con la comida hecha y dónde está. Con clic, una flecha lleva hasta ella. nil si no se sabe.
function Filas.comida(v)
    local c = v.comida
    if not c then return nil end
    local l = c.lugar
    local detalle = not l and LN.T("Comida_SinSitio") or c.total == 0 and LN.T("Comida_Ira", l.nombre)
        or LN.T(l.n == c.total and "Comida_En" or "Comida_EnVarios", tostring(c.total), l.nombre, tostring(l.distancia))
    return {
        dibujar = Comun.detalle, parte = 0.35, icono = "catcomida", color = not l and C.mal or c.total > 0 and C.bien or C.tenue, nombre = LN.T("Comida"),
        detalle = detalle, ayuda = LN.T(l and "Comida_ayuda" or "Comida_SinSitio_ayuda"),
        pulsar = l and function() Comun.senalar(l) end or nil,
    }
end

--- Filas de aviso: lo que se estropea pronto y lo ya podrido. Sin nada, ninguna.
function Filas.caducidad(t, v)
    for _, q in ipairs({ { v.comida and v.comida.pronto, "Caduca", "caduca", C.regular }, { v.comida and v.comida.podrida, "Podrida", "podrida", C.mal } }) do
        local a = q[1]
        if a then
            local l = a.lugar
            t[#t + 1] = {
                dibujar = Comun.detalle, parte = 0.45, icono = q[3], color = q[4], nombre = LN.T(q[2]), ayuda = LN.T(q[2] .. "_ayuda"),
                detalle = LN.T(l.n == a.total and "Comida_En" or "Comida_EnVarios", tostring(a.total), l.nombre, tostring(l.distancia)),
                pulsar = function() Comun.senalar(l) end,
            }
        end
    end
end

--- Fila con las linternas del grupo. nil si no se sabe.
function Filas.linternas(v)
    local l = v.linternas
    if not l or l.gente == 0 then return nil end
    local todos = l.listas == l.gente
    return {
        dibujar = Comun.detalle, parte = 0.35, icono = todos and "linterna" or "linternasin", color = todos and C.bien or C.regular, nombre = LN.T("Linternas"),
        detalle = todos and LN.T("Linternas_todos") or LN.T(l.sinPila > 0 and "Linternas_pilas" or "Linternas_faltan", tostring(l.listas), tostring(l.gente), tostring(l.sinPila > 0 and l.sinPila or l.guardadas)),
        ayuda = LN.T("Linternas_ayuda"),
    }
end

--- Estado de la cocina en una frase, con lo que se usa si está lista.
function Filas.cocina(v)
    local s = LN.T("Cocina_" .. v.cocina)
    return v.cocina == "lista" and v.fuego and s .. ": " .. LN.T("Fuego_" .. v.fuego) or s
end

--- r: respuesta de "equipo". v: respuesta de "vistazo".
-- h: { ordenar(orden, ids), abrir(ids), actualizar(), irA(pagina) }.
function Filas.crear(r, v, h)
    local t, gente = {}, r.integrantes
    if #gente == 0 then
        t[1] = { dibujar = Comun.nota, nombre = LN.T("Panel_Vacio") }
        t[2] = { dibujar = Comun.accion, icono = "ayuda", nombre = LN.T("Guia_Pasos"), pulsar = function() h.irA("ayuda") end }
        return t
    end
    v = v or {}
    local peligro = v.refugio or {}
    if v.alarma then Comun.boton(t, "alerta", "Trabajo_FinAlarma", "finalarma", h.actualizar) end
    if peligro.motivo then Comun.boton(t, "refugio", "Refugio_Terminar", "finrefugio", h.actualizar, LN.T("Refugio_Motivo_" .. peligro.motivo)) end
    if #gente > 1 then
        local ids, activas, no = deTodos(gente)
        t[#t + 1] = fila({ nombre = LN.T("Panel_Todos"), explica = LN.T("Equipo_Todos_ayuda"), ids = ids, activas = activas, no = motivos(no) }, h.ordenar, h.abrir)
    end
    for _, p in ipairs(gente) do
        local contacto = p.via and LN.T("Contacto_" .. p.via) or Comunidad.motivo(p.perdido and "perdido" or p.motivo)
        t[#t + 1] = fila({ persona = p, nombre = p.nombre, detalle = p.actividad, explica = contacto .. " " .. LN.T("Equipo_Mas_ayuda"), ids = { p.id }, activas = p.activas, no = motivos(p.no) }, h.ordenar, h.abrir)
    end
    if not v.base then
        t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Base_SinBase") }
        return t
    end
    estadoBase(t, v)
    if not peligro.motivo then Comun.boton(t, "refugio", "Refugio_Pedir", "refugio", h.actualizar) end
    return t
end

return Filas
