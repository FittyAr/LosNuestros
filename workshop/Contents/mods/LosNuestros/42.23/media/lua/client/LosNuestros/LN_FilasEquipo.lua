-- Página del equipo: una fila por persona y un botón por cosa que puede hacer. Lo habitual se cambia
-- con un clic, sin elegir antes a nadie ni abrir secciones. Casi todas las celdas son órdenes del catálogo.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_Conductas"
require "LosNuestros/LN_Pestana"

local Tema = LN.Tema
local C = Tema.COLOR
local Comun, Comunidad = LN.UI.Filas, LN.UI.FilasComunidad
local Filas = {}
LN.UI.FilasEquipo = Filas

-- Las celdas que no son órdenes: cambiar la conducta, ver el inventario y abrir todas las órdenes.
local GRUPOS = {
    { id = "hace", celdas = { "seguir", "esperar", "asignar", "buscarlista", "mision", "carro", "conducta" } },
    { id = "primero", celdas = {
        "fococurar", "focoordenar", "focolimpiar", "focococinar", "fococultivar", "focolena", "focotapiar", "focogenerador",
        "focotaller", "focotrampas", "focorecolectar", "focosaquear", "focovigilar",
    } },
    { id = "ver", celdas = { "inventario", "mas" } },
}
local PROPIAS = {
    conducta = { icono = "conducta", nombre = "Equipo_Conducta", ayuda = "Equipo_Conducta_ayuda" },
    inventario = { icono = "inventario", nombre = "Equipo_Inventario", ayuda = "Equipo_Inventario_ayuda" },
    mas = { icono = "masopciones", nombre = "Equipo_Mas", ayuda = "Equipo_Mas_ayuda" },
}

--- Las órdenes que se ven aquí, para pedirlas de una vez.
Filas.CELDAS = {}
local cuantas = 0
for _, g in ipairs(GRUPOS) do
    for _, id in ipairs(g.celdas) do
        cuantas = cuantas + 1
        if not PROPIAS[id] then Filas.CELDAS[#Filas.CELDAS + 1] = id end
    end
end

-- Medidas ------------------------------------------------------------------------------

local medidas = nil
-- Se calculan una vez por ancho: las usan el dibujo de cada fila y el clic.
local function medir(ancho)
    if medidas and medidas.ancho == ancho and medidas.FH == Tema.FH then return medidas end
    local m = Tema.margen
    local datos = math.max(Tema.FH * 9, math.floor(ancho * 0.27))
    local hueco = m * 2
    local lado = math.floor((ancho - datos - hueco * (#GRUPOS - 1) - m) / cuantas)
    medidas = { ancho = ancho, FH = Tema.FH, datos = datos, lado = lado, celdas = {}, grupos = {} }
    local x = datos
    for _, g in ipairs(GRUPOS) do
        medidas.grupos[#medidas.grupos + 1] = { id = g.id, x = x, ancho = lado * #g.celdas }
        for _, id in ipairs(g.celdas) do
            local q, o = PROPIAS[id], LN.Catalogo.porId[id]
            medidas.celdas[#medidas.celdas + 1] = {
                id = id, x = x, propia = q ~= nil, icono = q and q.icono or o.icono, nivel = g.id == "primero",
                nombre = LN.T(q and q.nombre or "Orden_" .. id), ayuda = LN.T(q and q.ayuda or "Ayuda_" .. id),
            }
            x = x + lado
        end
        x = x + hueco
    end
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

-- Color de cada nivel de prioridad: cuanto antes se hace, más se ve.
local NIVEL = { C.acento, C.texto, C.tenue, C.apagado, [0] = C.apagado }

-- Una tarea: icono y, debajo, su nivel. El punto dice que lo fijaste tú y no Enhanced.
local function dibujarNivel(f, c, q, no, lado, ancho)
    q = q or {}
    local alto = lado + Tema.FH
    local y = math.floor((f.height - alto) / 2)
    local color = no and C.apagado or q.n and NIVEL[q.n] or C.tenue
    Tema.dibujarIcono(f, c.icono, c.x + (ancho - lado) / 2, y, lado, color, (no or q.n == 0) and 0.45 or 1)
    if no or not q.n then return end
    local medio = c.x + ancho / 2
    f:drawTextCentre(q.n == 0 and "-" or tostring(q.n), medio, y + lado, color.r, color.g, color.b, 1, UIFont.Small)
    if q.mano then f:drawRect(math.floor(medio + Tema.FH * 0.4), y + lado + math.floor(Tema.FH * 0.4), 3, 3, 1, C.regular.r, C.regular.g, C.regular.b) end
end

-- Por qué lleva ese número. Se pregunta al pasar el ratón y se recuerda un momento.
local PORQUE_MS = 2000
local dicho = { hasta = 0 }
local function porque(d, c)
    if #d.ids ~= 1 then return nil end
    local ahora = getTimestampMs()
    if dicho.id ~= d.ids[1] or dicho.tarea ~= c.id or ahora >= dicho.hasta then
        local r = LN.Canal.pedir("porque", { id = d.ids[1], orden = c.id })
        dicho = { id = d.ids[1], tarea = c.id, hasta = ahora + PORQUE_MS }
        if r then
            dicho.texto = LN.T("Porque_" .. r.causa, r.lleva or LN.T("Porque_otro"), tostring(r.sabe or 0))
            if r.fuera and r.causa ~= "mano" then dicho.texto = LN.T("Porque_Fuera") end
        end
    end
    return dicho.texto
end

-- Nombre junto al cursor y explicación al pie.
local function explicar(d, c)
    local q = c.nivel and d.niveles[c.id]
    if q and not d.no[c.id] then
        local cual = q.n == nil and "Nivel_varios" or q.n == 0 and "Nivel_apagado" or "Nivel_" .. q.n
        return LN.T("Equipo_Nivel", c.nombre, LN.T(cual), LN.T(q.mano and "Nivel_mano" or "Nivel_solo")), (porque(d, c) or c.ayuda) .. " " .. LN.T("Equipo_Nivel_ayuda")
    end
    if c.id == "conducta" and d.conducta then
        return LN.T("Equipo_ConductaEs", d.conducta == "mixta" and LN.T("Pestana_Mixta") or LN.T("Orden_" .. LN.Conductas.porId[d.conducta].orden)), c.ayuda
    end
    return c.nombre, d.no[c.id] or c.ayuda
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
        Tema.texto(f, d.detalle, m, m * 2 + Tema.FH, g.datos - m * 2, (d.aislado or d.persona.refugio) and C.regular or C.tenue)
    else
        Tema.dibujarIcono(f, "todos", m, (f.height - Tema.icono) / 2, Tema.icono, C.acento)
        Tema.texto(f, d.nombre, m * 2 + Tema.icono, (f.height - Tema.FH) / 2, g.datos - m * 4 - Tema.icono, C.acento)
    end
    local lado = math.min(Tema.icono, g.lado - 4)
    for _, c in ipairs(g.celdas) do
        local activa, no = d.activas[c.id] or c.nivel and d.niveles[c.id] and d.niveles[c.id].n == 1, d.no[c.id]
        if activa then Tema.panel(f, Tema.TEX.tarjeta, c.x + 1, 3, g.lado - 2, f.height - 6, C.elegida, 1) end
        if c == bajo then Tema.panel(f, Tema.TEX.tarjeta, c.x + 1, 3, g.lado - 2, f.height - 6, C.encima, activa and 0.5 or 1) end
        if c.nivel then dibujarNivel(f, c, d.niveles[c.id], no, lado, g.lado)
        else
            local icono, color = c.icono, activa and C.acento or no and C.apagado or c == bajo and C.texto or C.tenue
            if c.id == "conducta" and d.conducta then icono, color = LN.Pestana.aspecto(d.conducta) end
            Tema.dibujarIcono(f, icono, c.x + (g.lado - lado) / 2, (f.height - lado) / 2, lado, color)
        end
    end
    if bajo then d.globo, d.ayuda = explicar(d, bajo) else d.globo, d.ayuda = nil, d.explica end
end

-- Filas --------------------------------------------------------------------------------

local function motivos(no)
    local t = {}
    for id, m in pairs(no) do t[id] = Comunidad.motivo(m) end
    return t
end

local function fila(d, h)
    d.dibujar = dibujar
    if #d.ids > 1 then d.no.inventario = Comunidad.motivo("soloUno") end
    d.pulsar = function(_, x, ancho)
        local c = celdaEn(ancho, x)
        if not c then
            if x < medir(ancho).datos then h.abrir(d.ids) end
        elseif c.id == "mas" then h.abrir(d.ids)
        elseif c.id == "inventario" then if not d.no.inventario then h.inventario(d.ids[1]) end
        elseif c.id == "conducta" then h.ordenar(LN.Conductas.porId[LN.Conductas.siguiente(d.conducta)].orden, d.ids)
        else h.ordenar(c.id, d.ids) end
    end
    d.pulsarDerecho = function(_, x, ancho)
        local c = celdaEn(ancho, x)
        if c and c.nivel then h.nivelar(c.id, d.ids) end
    end
    return d
end

-- De los números que llegan a { n, mano }. Ver Puente.niveles.
local function leerNiveles(niveles)
    local t = {}
    for id, v in pairs(niveles) do t[id] = { n = v % 10, mano = v >= 10 } end
    return t
end

-- La fila de todos: una celda está encendida si lo está en cada persona, y muestra el nivel si coincide.
local function deTodos(gente)
    local d = { ids = {}, activas = {}, no = {}, niveles = {}, conducta = gente[1].conducta }
    for _, p in ipairs(gente) do
        d.ids[#d.ids + 1] = p.id
        if p.conducta ~= d.conducta then d.conducta = "mixta" end
    end
    for _, id in ipairs(Filas.CELDAS) do
        local si, falta, q = true, true, nil
        for _, p in ipairs(gente) do
            si, falta = si and p.activas[id] == true, falta and p.no[id]
            local v = p.niveles[id]
            if v then
                q = q or { n = v % 10, mano = true }
                if v % 10 ~= q.n then q.n = nil end
                q.mano = q.mano and v >= 10
            end
        end
        d.activas[id], d.no[id], d.niveles[id] = si, falta or nil, q
    end
    return d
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

--- Cuántos te oyen por radio y, si hay, los mensajes de Knox Dominion. El detalle está en «Base».
local function lineaRadio(t, r, h)
    local n = r.mando and r.mando.mensajes or 0
    local mal = r.mia.falta and "Radio_Sin" or n > 0 and "Radio_OyenMensajes" or "Radio_Oyen"
    t[#t + 1] = {
        dibujar = Comun.detalle, parte = 0.35, icono = "radio", color = r.mia.falta and C.mal or (n > 0 or r.oyen < r.total) and C.regular or C.bien, nombre = LN.T("Radio_Titulo"),
        detalle = LN.T(mal, tostring(r.oyen), tostring(r.total), tostring(n)), ayuda = LN.T("Radio_Ver_ayuda"), boton = LN.T("Radio_Ver"), pulsar = h.radio,
    }
end

--- Estado de la cocina en una frase, con lo que se usa si está lista.
function Filas.cocina(v)
    local s = LN.T("Cocina_" .. v.cocina)
    return v.cocina == "lista" and v.fuego and s .. ": " .. LN.T("Fuego_" .. v.fuego) or s
end

--- r: respuesta de "equipo". v: respuesta de "vistazo".
-- h: { ordenar(orden, ids), nivelar(orden, ids), inventario(id), abrir(ids), repartir(), actualizar(), irA(pagina), radio() }.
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
        local d = deTodos(gente)
        d.nombre, d.explica, d.no = LN.T("Panel_Todos"), LN.T("Equipo_Todos_ayuda"), motivos(d.no)
        t[#t + 1] = fila(d, h)
    end
    for _, p in ipairs(gente) do
        -- Quien no puede recibir órdenes dice por qué y cómo se arregla, en lugar de solo apagar los botones.
        local motivo = p.perdido and "perdido" or not p.via and p.no.seguir and p.motivo or nil
        local contacto = motivo and (LN.TO("Solucion_" .. motivo) or Comunidad.motivo(motivo)) or p.via and LN.T("Contacto_" .. p.via) or Comunidad.motivo(p.motivo)
        t[#t + 1] = fila({
            persona = p, nombre = p.nombre, detalle = motivo and Comunidad.motivo(motivo) or p.actividad, aislado = motivo ~= nil, explica = motivo and contacto or contacto .. " " .. LN.T("Equipo_Mas_ayuda"),
            ids = { p.id }, activas = p.activas, no = motivos(p.no), niveles = leerNiveles(p.niveles), conducta = p.conducta,
        }, h)
    end
    t[#t + 1] = { dibujar = Comun.accion, icono = "repartir", nombre = LN.T("Equipo_Repartir"), ayuda = LN.T("Equipo_Repartir_ayuda"), pulsar = h.repartir }
    if not v.base then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Base_SinBase") } end
    if v.base then estadoBase(t, v) end
    if v.radio then lineaRadio(t, v.radio, h) end
    if v.base then
        if not peligro.motivo then Comun.boton(t, "refugio", "Refugio_Pedir", "refugio", h.actualizar) end
    end
    return t
end

return Filas
