-- Ventana principal. Empieza en la tabla del equipo; en otras páginas, a la izquierda quién y a la derecha qué.
-- Solo muestra copias y envía pedidos por LN.Canal; no guarda ni decide nada.

require "ISUI/ISCollapsableWindow"
require "ISUI/ISLayoutManager"
require "ISUI/ISTextEntryBox"
require "LosNuestros/LN_Componentes"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_FilasEquipo"
require "LosNuestros/LN_FilasBusqueda"
require "LosNuestros/LN_FilasBase"
require "LosNuestros/LN_FilasMisiones"
require "LosNuestros/LN_PaginaComunidad"
require "LosNuestros/LN_FilasAjustes"
require "LosNuestros/LN_FilasGuia"
require "LosNuestros/LN_FilasInventario"
require "LosNuestros/LN_Plano"
require "LosNuestros/LN_Muestra"
require "LosNuestros/LN_FilasAsistente"

local Tema, UI = LN.Tema, LN.UI
local C = Tema.COLOR
local Panel = ISCollapsableWindow:derive("LN_Panel")
LN.Panel = Panel

local MENSAJE_MS = 7000

local MUESTRA = 0.5 -- Parte del alto que se lleva el dibujo de un plano, como mucho.

-- Páginas. filas(panel, r, sub) devuelve las filas y, si se colocan a mano, las de la segunda columna.
--   subs: subpestañas { id, icono, sola }. sola: ocupa todo el ancho, en dos columnas; sin ella, a la izquierda va la gente.
--   tabla: lleva la cabecera del equipo. busca: subpestañas con cuadro de texto (true: siempre). una: no se parte en columnas.
--   de: no tiene botón propio, se abre desde esa página; conSub: la subpestaña de ella a la que pertenece.
--   detalle: lo de la fila abierta va en la segunda columna.
--   lenta: se refresca cada pocos segundos. muestra: bajo la primera columna va el dibujo de un plano.
local function acciones(p)
    return {
        cerradas = p.cerradas, abiertas = p.abiertas, valores = p.valores, actualizar = function() p:actualizar() end, decir = function(texto, color) p:decir(texto, color) end,
        irA = function(pagina) p:irA(pagina) end, avanzado = function(pagina) p:modoAvanzado(pagina) end, ordenar = function(o, estado, ids) p:ordenar(o, estado, ids) end,
        elegirObjeto = function(ocasion)
            p.ocasion = ocasion
            p:irA("llevar")
        end,
    }
end

local PAGINAS = {
    { id = "equipo", icono = "integrantes", sola = true, tabla = true, filas = function(p, r)
        return UI.FilasEquipo.crear(r, LN.Canal.pedir("vistazo"), {
            ordenar = function(orden, ids) p:ordenar(orden, { ok = true }, ids) end, actualizar = function() p:actualizar() end, irA = function(pagina) p:irA(pagina) end,
            nivelar = function(orden, ids) p:nivelar(orden, ids) end, radio = function() p:irA("base/radio") end, repartir = function() p:repartir() end, inventario = function(id) p:inventario(id) end,
            abrir = function(ids)
                p:irA("ordenes")
                p:elegirA(ids)
            end,
        })
    end },
    { id = "ordenes", icono = "integrantes", de = "equipo", subs = LN.Catalogo.SECCIONES, filas = function(p, r, sub)
        return UI.FilasComunidad.ordenes(r.ordenes, sub, function(o, estado) p:ordenar(o, estado) end)
    end },
    { id = "inventario", icono = "integrantes", de = "equipo", sola = true, lenta = true, filas = function(p)
        local function abrir(orden) p:ordenar(orden, { ok = true }, { p.persona }) end
        return UI.FilasInventario.crear(LN.Canal.pedir("inventario", { id = p.persona, leer = true }), {
            abrir = function() abrir("intercambiar") end, ficha = function() abrir("ficha") end, volver = function() p:irA("equipo") end,
        })
    end },
    { id = "busqueda", icono = "buscar", busca = { anadir = true }, subs = { { id = "lista", icono = "buscarlista" }, { id = "anadir", icono = "mas", sola = true }, { id = "fuera", icono = "explorar", sola = true } },
        filas = function(p, r, sub)
            local datos = LN.Canal.pedir("busqueda")
            if not datos then return {} end
            return UI.FilasBusqueda.crear(datos, sub, r.ordenes and r.ordenes.buscarlista, p:textoBuscado(), UI.FilasComunidad.motivo, acciones(p))
        end },
    { id = "base", icono = "base", subs = UI.FilasBase.SUBS, filas = function(p, _, sub)
        if sub == "plano" then
            p.plano:recibir(LN.Canal.pedir("plano"))
            return p.plano:filas(acciones(p)), {}
        end
        local datos = LN.Canal.pedir("base", { parte = sub })
        if not datos then return { { dibujar = UI.Filas.nota, nombre = LN.T("Motivo_noDisponible") } } end
        return UI.FilasBase.crear(datos, sub, acciones(p))
    end },
    { id = "existencias", icono = "base", de = "base", conSub = "reservas", sola = true, busca = true, lenta = true, filas = function(p)
        local datos, h = LN.Canal.pedir("base", { parte = "reservas" }), acciones(p)
        h.volver = function() p:irA("base/reservas") end
        return UI.FilasExistencias.elegir(datos and datos.existencias, p:textoBuscado(), h)
    end },
    { id = "obras", icono = "base", de = "base", conSub = "obras", sola = true, lenta = true, muestra = true, filas = function(p)
        local h = acciones(p)
        h.volver, h.muestra = function() p:irA("base/obras") end, p.muestra
        return UI.FilasObras.elegir(LN.Canal.pedir("obras") or {}, h)
    end },
    { id = "asistente", icono = "base", de = "base", conSub = "estado", sola = true, filas = function(p)
        local datos, h = LN.Canal.pedir("asistente"), acciones(p)
        h.elegir = function(id)
            p.paso = id
            p:actualizar()
        end
        if not datos then return { { dibujar = UI.Filas.nota, nombre = LN.T("Motivo_noDisponible") } }, {} end
        return UI.FilasAsistente.crear(datos, p.paso, h)
    end },
    { id = "comunidad", icono = "comunidad", lenta = true, detalle = true, subs = UI.PaginaComunidad.SECCIONES, filas = function(p, _, sub) return UI.PaginaComunidad.crear(sub, acciones(p)) end },
    { id = "llevar", icono = "comunidad", de = "comunidad", conSub = "equipo", sola = true, busca = true, lenta = true, filas = function(p)
        local h = acciones(p)
        h.ocasion, h.volver = p.ocasion, function() p:irA("comunidad/equipo") end
        return UI.FilasConjuntos.elegir(p:textoBuscado(), h)
    end },
    { id = "misiones", icono = "mision", subs = { { id = "preparar", icono = "mision" }, { id = "curso", icono = "regresar", sola = true }, { id = "vehiculos", icono = "llave" }, { id = "notas", icono = "nota", sola = true }, { id = "viajes", icono = "viajes", sola = true } }, filas = function(p, r, sub)
        local datos, h = LN.Canal.pedir("misiones", { ids = p:idsElegidos() }), acciones(p)
        h.elegir = function(ids) p:elegirA(ids) end
        return datos and UI.FilasMisiones.crear(datos, sub, r, p:idsElegidos(), p.valores, h) or { { dibujar = UI.Filas.nota, nombre = LN.T("Motivo_noDisponible") } }
    end },
    { id = "ayuda", icono = "ayuda", lenta = true, subs = UI.FilasGuia.SUBS, filas = function(p, _, sub)
        return UI.FilasGuia.crear(sub, p.temas[sub], function(tema)
            p.temas[sub] = tema
            p:actualizar()
        end, function(pagina) p:irA(pagina) end)
    end },
    { id = "ajustes", icono = "ajustes", lenta = true, subs = UI.FilasAjustes.SUBS, filas = function(p, _, sub) return UI.FilasAjustes.crear(sub, function() p:actualizar() end) end },
}
local POR_ID = {}
for _, p in ipairs(PAGINAS) do POR_ID[p.id] = p end
Panel.PAGINAS = PAGINAS

function Panel:new()
    Tema.medir()
    local w, h = Tema.FH * 56, Tema.FH * 34
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    w, h = math.min(w, sw - 40), math.min(h, sh - 80)
    local o = ISCollapsableWindow.new(self, math.floor((sw - w) / 2), math.floor((sh - h) / 2), w, h)
    o.minimumWidth, o.minimumHeight = math.min(w, Tema.FH * 44), math.min(h, Tema.FH * 18)
    o.title = LN.T("Panel_Titulo")
    o.keepOnScreen = false -- El juego no la dejaría pasar de los bordes; el límite lo ponen setX y setY.
    o.pagina = PAGINAS[1]
    o.elegidos = nil
    o.subs = {} -- [página] = la subpestaña en la que se dejó
    o.abiertas, o.cerradas, o.temas = {}, {}, {}
    o.integrantes, o.ordenes = {}, {}
    o.proxima = 0
    return o
end

-- Se puede arrastrar más allá de los bordes, pero siempre queda a mano un trozo de la barra del título.
function Panel:setX(x)
    local queda = Tema.FH * 6
    ISCollapsableWindow.setX(self, math.max(queda - self.width, math.min(getCore():getScreenWidth() - queda, x)))
end
function Panel:setY(y)
    ISCollapsableWindow.setY(self, math.max(0, math.min(getCore():getScreenHeight() - self:titleBarHeight(), y)))
end

--- Plegada solo deja la barra del título, y se abre al pasar el ratón por encima. Se recuerda al volver a entrar.
function Panel:plegar(si)
    if si then
        ISCollapsableWindow.collapse(self)
        self.isCollapsed = true
        self:setMaxDrawHeight(self:titleBarHeight())
    else
        ISCollapsableWindow.pin(self)
        self.isCollapsed = false
        self:clearMaxDrawHeight()
    end
end

function Panel:onMouseDoubleClick(_, y)
    if y <= self:titleBarHeight() then self:plegar(self.pin) end
end

function Panel:createChildren()
    ISCollapsableWindow.createChildren(self)
    for b, icono in pairs({ [self.collapseButton] = "plegar", [self.pinButton] = "fijar" }) do
        b:setImage(Tema.texturaIcono(icono))
        b:setTooltip(LN.T("Panel_" .. icono))
    end
    self.botones, self.pestanas = {}, {}
    for _, p in ipairs(PAGINAS) do
        if not p.de then
            local b = self:crearBoton(p.icono, "Pagina_" .. p.id, function() self:irA(p.id == "base" and self:sinBase() and "asistente" or p.id) end)
            b.pagina = p
            self.botones[#self.botones + 1] = b
        end
        for _, s in ipairs(p.subs or {}) do
            local b = self:crearBoton(s.icono, "Sub_" .. p.id .. "_" .. s.id, function() self:irA(p.id .. "/" .. s.id) end)
            b.sub, b.pagina, b.ligero = s, p, true
            self.pestanas[#self.pestanas + 1] = b
        end
    end
    self.botonAvanzado = self:crearBoton("avanzado", "Panel_Avanzado", function() self:modoAvanzado() end)
    self.botonTodos = self:crearBoton("todos", "Panel_Todos", function() self:elegirTodos() end)
    self.lista = UI.Lista.crear(self, Tema.filaPersona)
    self.listaOrdenes = UI.Lista.crear(self, Tema.filaOrden)
    self.columna = UI.Lista.crear(self, Tema.filaOrden) -- La segunda, cuando no hay lista de gente.
    self.tabla = UI.Lista.crear(self, Tema.filaEquipo)
    self.plano = UI.Plano.crear(self)
    self.muestra = UI.Muestra.crear(self)
    self.buscador = ISTextEntryBox:new("", 0, 0, 10, Tema.FH + Tema.margen * 2)
    self.buscador:initialise()
    self.buscador:instantiate()
    self.buscador:setPlaceholderText(LN.T("Busqueda_Escribe"))
    self.buscador:setClearButton(true)
    -- Mientras se escribe, las teclas son del cuadro. Al pulsar Esc se suelta y, al levantar el dedo, se cierra el panel: si se
    -- cerrara ya, el juego abriría su menú.
    self.buscador.onOtherKey = function(_, tecla) if tecla == Keyboard.KEY_ESCAPE then self:soltarTeclado() end end
    self:addChild(self.buscador)
    LN.conEsc(self, Panel.cerrar)
    local function alPasar(dato)
        self.ayuda, self.globo = dato and dato.ayuda or nil, dato and dato.globo or nil
        self.ayudaHasta = getTimestampMs() + 250
    end
    for _, l in ipairs({ self.lista, self.listaOrdenes, self.columna, self.tabla, self.botonTodos, self.botonAvanzado }) do l.alPasar = alPasar end
    for _, t in ipairs({ self.botones, self.pestanas }) do for _, b in ipairs(t) do b.alPasar = alPasar end end
    self:irA(self.pagina.id)
end

function Panel:textoBuscado() return self.buscador:getInternalText() or "" end

function Panel:crearBoton(icono, clave, fn)
    local b = UI.Boton:new(icono, LN.T(clave), fn)
    b:initialise()
    self:addChild(b)
    return b
end

--- Coloca todo según el tamaño actual.
function Panel:acomodar()
    local m, th, w = Tema.margen, self:titleBarHeight(), self.width
    self.anchoVisto, self.altoVisto = w, self.height
    local ancho = m * 3 + self.botonTodos.anchoEntero + self.botonAvanzado.anchoEntero
    for _, b in ipairs(self.botones) do ancho = ancho + b.anchoEntero + m end
    self.botonTodos:compactar(ancho > w)
    local bx = m
    for _, b in ipairs(self.botones) do
        b:compactar(ancho > w)
        b:setX(bx)
        b:setY(th + m)
        bx = b:getRight() + m
    end
    self.botonAvanzado:compactar(ancho > w)
    self.botonAvanzado:setX(w - m - self.botonAvanzado.width)
    self.botonAvanzado:setY(th + m)
    self.botonTodos:setX(self.botonAvanzado.x - m - self.botonTodos.width)
    self.botonTodos:setY(th + m)
    self.cuerpoY = th + m * 2 + Tema.filaOrden
    self:acomodarPestanas()
    self.pieY = self.height - self:resizeWidgetHeight() - Tema.FH * 2 - m * 2
    local alto = self.pieY - self.cuerpoY - m
    local sola = self:aSolas()
    -- Dos columnas iguales, o la gente y sus órdenes.
    self.izquierda = self.ancha and w - m * 2 or math.floor((w - m * 3) * (self:conPlano() and 0.36 or sola and 0.5 or 0.48))
    self.derechaX = m * 2 + self.izquierda
    self.derecha = w - m - self.derechaX
    UI.Lista.colocar(self.lista, m + 3, self.cuerpoY, self.izquierda - 6, alto)
    local cabecera = Tema.FH + m
    if self.pagina.tabla then return UI.Lista.colocar(self.tabla, m + 3, self.cuerpoY + cabecera, w - m * 2 - 6, alto - cabecera) end
    local x, ancho = sola and m or self.derechaX, sola and self.izquierda or self.derecha
    if sola then cabecera = 0 end
    if self:conBuscador() then
        self.buscador:setX(x + m)
        self.buscador:setY(self.cuerpoY + cabecera + m)
        self.buscador:setWidth(ancho - m * 2)
        cabecera = cabecera + self.buscador.height + m * 2
    end
    -- El dibujo de lo que se va a construir, bajo los grupos.
    self.conDibujo = self.pagina.muestra == true and self.muestra.o ~= nil
    self.muestra:setVisible(self.conDibujo)
    local dibujo = self.conDibujo and math.floor(math.min(alto * MUESTRA, ancho)) or 0
    if dibujo > 0 then self.muestra:colocar(x + 3, self.cuerpoY + alto - dibujo, ancho - 6, dibujo - 3) end
    UI.Lista.colocar(self.listaOrdenes, x + 3, self.cuerpoY + cabecera, ancho - 6, alto - cabecera - dibujo)
    if self:conPlano() then self.plano:colocar(self.derechaX + 3, self.cuerpoY + 3, self.derecha - 6, alto - 6)
    elseif sola and not self.ancha then UI.Lista.colocar(self.columna, self.derechaX + 3, self.cuerpoY, self.derecha - 6, alto) end
end

--- Subpestañas de la página, o de la página de la que se abrió, siempre con su nombre: las que no caben siguen debajo.
function Panel:acomodarPestanas()
    local de, activa = self:duenaDePestanas()
    local m, hay = Tema.margen, false
    local x, alto = m, math.max(24, math.floor(Tema.filaOrden * 0.85))
    for _, b in ipairs(self.pestanas) do
        b:setVisible(b.pagina == de)
        if b.pagina == de then
            b.activo, hay = b.sub.id == activa, true
            if x > m and x + b.width > self.width - m then x, self.cuerpoY = m, self.cuerpoY + alto + 2 end
            b:setHeight(alto)
            b:setX(x)
            b:setY(self.cuerpoY)
            x = b:getRight() + m
        end
    end
    if hay then self.cuerpoY = self.cuerpoY + alto + m end
end

function Panel:duenaDePestanas()
    local p = self.pagina
    if p.subs then return p, self:sub() end
    return p.conSub and POR_ID[p.de] or nil, p.conSub
end

--- La subpestaña elegida de esta página, o nil si no tiene.
function Panel:sub()
    local p = self.pagina
    return p.subs and (self.subs[p.id] or p.subs[1].id) or nil
end

-- Sin la lista de gente a la izquierda.
function Panel:aSolas()
    if self.pagina.sola then return true end
    for _, s in ipairs(self.pagina.subs or {}) do if s.id == self:sub() then return s.sola == true end end
    return false
end

--- La subpestaña que lleva el plano en lugar de la segunda columna.
function Panel:conPlano()
    for _, s in ipairs(self.pagina.subs or {}) do if s.id == self:sub() then return s.plano == true end end
    return false
end

function Panel:conBuscador()
    local b = self.pagina.busca
    return b == true or b ~= nil and b[self:sub()] == true
end

--- Sin base todavía, «Base» abre el asistente.
function Panel:sinBase()
    if not (self.valores and self.valores.Asistente) then return false end
    local d = LN.Canal.pedir("asistente")
    self.paso = nil
    return d ~= nil and not d.base
end

--- destino: "pagina" o "pagina/subpestaña".
function Panel:irA(destino)
    local pagina, sub = string.match(destino, "^(%w+)/?(%w*)$")
    if (self.pagina.id ~= pagina or sub ~= "") and self:textoBuscado() ~= "" then self.buscador:setText("") end
    self.pagina, self.ancha = POR_ID[pagina] or self.pagina, false
    if sub ~= "" then self.subs[pagina] = sub end
    for _, b in ipairs(self.botones) do b.activo = b.pagina.id == (self.pagina.de or pagina) end
    local sola = self:aSolas()
    self.tabla:setVisible(self.pagina.tabla == true)
    self.listaOrdenes:setVisible(not self.pagina.tabla)
    self.columna:setVisible(sola and not self.pagina.tabla and not self:conPlano())
    self.plano:setVisible(self:conPlano())
    if not self.pagina.muestra then self.muestra:setVisible(false) end
    if self:conPlano() then self.plano:abrir() end
    self.lista:setVisible(not sola)
    self.botonTodos:setVisible(not sola)
    self.buscador:setVisible(self:conBuscador())
    self:soltarTeclado()
    self.ayuda, self.globo = nil, nil
    self:acomodar()
    self:actualizar(true)
end

--- Sin nada para la segunda columna, la primera ocupa todo.
function Panel:ensanchar(si)
    if self.ancha == si then return end
    self.ancha = si
    self.columna:setVisible(not si)
    self:acomodar()
end

--- Con el cuadro de texto activo, el juego no atiende las teclas de moverse.
function Panel:soltarTeclado()
    if self.buscador:isFocused() then self.buscador:unfocus() end
end

-- Selección -----------------------------------------------------------------------

function Panel:idsElegidos()
    local t = {}
    for _, p in ipairs(self.integrantes) do if self.elegidos and self.elegidos[p.id] then t[#t + 1] = p.id end end
    return t
end

function Panel:elegir(id, sumar)
    if sumar then
        self.elegidos[id] = not self.elegidos[id] or nil
    else
        self.elegidos = { [id] = true }
    end
    self:actualizar()
end

function Panel:elegirA(ids)
    self.elegidos = {}
    for _, id in ipairs(ids) do self.elegidos[id] = true end
    self:actualizar()
end

--- Elige a todos o, si ya lo estaban, a nadie.
function Panel:elegirTodos()
    local todos = #self:idsElegidos() == #self.integrantes
    self.elegidos = {}
    if not todos then for _, p in ipairs(self.integrantes) do self.elegidos[p.id] = true end end
    self:actualizar()
end

-- Datos ----------------------------------------------------------------------------

--- desdeArriba: vuelve al principio de la lista de la derecha.
function Panel:actualizar(desdeArriba)
    local texto = self:textoBuscado()
    if texto ~= self.textoVisto then self.textoVisto, desdeArriba = texto, true end
    if desdeArriba then
        self.listaOrdenes:setYScroll(0)
        self.columna:setYScroll(0)
    end
    self.valores = LN.Canal.pedir("ajustes") or {}
    self.proxima = getTimestampMs() + math.floor(1000 / (self.valores.Refresco or 2))
    if self.pagina.tabla then
        local r = LN.Canal.pedir("equipo", { celdas = UI.FilasEquipo.CELDAS })
        self.sinDatos = r == nil
        self.integrantes = r and r.integrantes or {}
        self.tabla:setDataSource(UI.Filas.agrupar(r and self.pagina.filas(self, r) or { { dibujar = UI.Filas.nota, nombre = LN.T("Panel_SinDatos") } }, self.tabla.width - Tema.barra), true)
        return
    elseif self:aSolas() then
        local una, otra = self.pagina.filas(self, {}, self:sub())
        if not otra then
            if self.pagina.detalle then una, otra = self:conDetalle(una) else una, otra = self:enColumnas(una) end
        end
        self:ensanchar(#otra == 0 and not self:conPlano())
        if self.pagina.muestra and self.conDibujo ~= (self.muestra.o ~= nil) then self:acomodar() end
        self.listaOrdenes:setDataSource(UI.Filas.agrupar(una, self.listaOrdenes.width - Tema.barra), true)
        self.columna:setDataSource(UI.Filas.agrupar(otra, self.columna.width - Tema.barra), true)
        if self.pagina.lenta then self.proxima = self.proxima + 5000 end
        return
    end
    -- La primera vez se elige a todos: la cabecera de la derecha dice a quién va la orden.
    if not self.elegidos then
        local r = LN.Canal.pedir("panel", { ids = {} })
        self.elegidos = {}
        for _, p in ipairs(r and r.integrantes or {}) do self.elegidos[p.id] = true end
    end
    local ids = {}
    for id in pairs(self.elegidos) do ids[#ids + 1] = id end
    -- En la página de órdenes solo hace falta evaluar la sección que se ve.
    local r = LN.Canal.pedir("panel", { ids = ids, secciones = self.pagina.id == "ordenes" and { [self:sub()] = true } or nil })
    self.sinDatos = r == nil
    self.integrantes = r and r.integrantes or {}
    self.lista:setDataSource(UI.FilasComunidad.personas(self.integrantes, self.elegidos, function(id, sumar) self:elegir(id, sumar) end), true)
    self.listaOrdenes:setDataSource(UI.Filas.agrupar(r and self.pagina.filas(self, r, self:sub()) or {}, self.listaOrdenes.width - Tema.barra), true)
end

--- Reparte una lista larga como un periódico: lo que no cabe en la primera columna sigue en la segunda. Se corta en la
-- última cabecera que quepa si así entra todo; si no, donde se llene, y la segunda repite la cabecera del grupo cortado.
function Panel:enColumnas(filas)
    local l = self.listaOrdenes
    local caben = math.max(1, math.floor(l.height / (l.itemHeight + l.padding)))
    if #filas <= caben then return self:porGrupos(filas) end
    if #filas > caben * 2 then caben = math.ceil(#filas / 2) end -- Ni en dos: que se desplacen lo mismo.
    local corte, grupo, suelta = nil, nil, nil
    for i = 1, math.min(#filas, caben + 1) do
        local d = filas[i]
        if d.dibujar == UI.Filas.titulo then
            corte = i > 1 and i or nil
            grupo = i <= caben and d or grupo
        elseif not d.hondo then suelta = i end
    end
    -- Una cabecera demasiado arriba dejaría media columna vacía y a la otra le faltaría sitio.
    local entero = corte and #filas - corte < caben and corte > caben * 0.6
    if not entero then corte = suelta and suelta > caben * 0.6 and suelta or caben + 1 end
    local una, otra = {}, {}
    if not entero and grupo and filas[corte].dibujar ~= UI.Filas.titulo then otra[1] = { dibujar = UI.Filas.titulo, icono = grupo.icono, nombre = grupo.nombre } end
    for i, d in ipairs(filas) do table.insert(i < corte and una or otra, d) end
    return una, otra
end

--- Lo que cabe en una columna se reparte en dos si tiene varios grupos, por la cabecera que más las iguale.
function Panel:porGrupos(filas)
    local corte, mejor = nil, #filas
    for i, d in ipairs(filas) do
        local dif = math.abs(#filas - 2 * (i - 1))
        if i > 1 and d.dibujar == UI.Filas.titulo and dif < mejor then corte, mejor = i, dif end
    end
    if not corte then return filas, {} end
    local una, otra = {}, {}
    for i, d in ipairs(filas) do table.insert(i < corte and una or otra, d) end
    return una, otra
end

--- La lista a la izquierda y lo de la fila abierta a la derecha.
function Panel:conDetalle(filas)
    local una, otra, padre = {}, {}, nil
    for _, d in ipairs(filas) do
        if d.hondo then
            if padre then otra[#otra + 1] = { dibujar = UI.Filas.titulo, icono = padre.icono, nombre = padre.nombre } end
            d.hondo, padre = nil, nil
            otra[#otra + 1] = d
        else
            padre = d
            una[#una + 1] = d
        end
    end
    if #otra == 0 then otra[1] = { dibujar = UI.Filas.nota, nombre = LN.T("Panel_Detalle") } end
    return una, otra
end

function Panel:decir(texto, color)
    self.mensaje, self.mensajeColor, self.mensajeHasta = texto, color, getTimestampMs() + MENSAJE_MS
end

--- ids: a quién; por defecto, a los elegidos.
function Panel:ordenar(orden, estado, ids)
    local motivo = UI.FilasComunidad.motivo
    if not estado.ok then return self:decir(LN.T("Resultado_No", LN.T("Orden_" .. orden), motivo(estado.motivo)), C.mal) end
    local r = LN.Canal.pedir("orden", { orden = orden, ids = ids or self:idsElegidos() })
    if not r then return self:decir(LN.T("Resultado_Fallo"), C.mal) end
    local nombre = LN.T("Orden_" .. orden)
    local porque = r.texto or (r.motivo and motivo(r.motivo)) or nil
    if not r.ok then self:decir(LN.T("Resultado_No", nombre, porque or motivo("rechazada")), C.mal)
    elseif r.enviados < r.pedidos then self:decir(LN.T("Resultado_Parcial", nombre, tostring(r.enviados), tostring(r.pedidos)) .. (porque and " " .. porque or ""), C.regular)
    elseif orden == "mision" then self:decir(LN.T("Mision_Marca"), C.bien)
    else self:decir(LN.T("Resultado_Si", nombre, tostring(r.enviados)) .. (r.nota and " " .. LN.T("RolNota_" .. r.nota) or ""), (r.nota == nil or r.nota == "aTrabajar" or r.nota == "enVehiculo") and C.bien or C.regular) end
    if r.motivo == "listaVacia" then self:irA("busqueda/anadir") end -- Lo que falta se elige ahí.
    self:actualizar()
end

--- Clic derecho en una tarea: recorre sus niveles.
function Panel:nivelar(orden, ids)
    local r = LN.Canal.pedir("nivelar", { orden = orden, ids = ids })
    if not r or not r.ok then return self:decir(LN.T("Resultado_No", LN.T("Orden_" .. orden), UI.FilasComunidad.motivo(r and r.motivo)), C.mal) end
    local cual = r.nivel == nil and "Nivel_automatico" or r.nivel == 0 and "Nivel_apagado" or "Nivel_" .. r.nivel
    self:decir(LN.T("Resultado_Nivel", LN.T("Orden_" .. orden), LN.T(cual)), C.bien)
    self:actualizar()
end

function Panel:repartir()
    local ok = LN.Canal.pedir("repartir")
    self:decir(LN.T(ok and "Equipo_Repartido" or "Resultado_Fallo"), ok and C.bien or C.mal)
    self:actualizar()
end

--- Cerca abre el inventario de la persona junto al tuyo; lejos, la página con lo que lleva.
function Panel:inventario(id)
    local r = LN.Canal.pedir("inventario", { id = id })
    if not r then return self:decir(LN.T("Motivo_noDisponible"), C.mal) end
    if r.abierto then return end
    self.persona = id
    self:irA("inventario")
end

--- Cambia esta ventana por la de Last Ones Standing y Enhanced, que tiene un botón para volver.
function Panel:modoAvanzado(pagina)
    if LN.Canal.pedir("avanzado", { pagina = pagina or self.pagina.id, x = self:getX(), y = self:getY() }) == true then
        self:soltarTeclado()
        self:setVisible(false)
    else
        self:decir(LN.T("Panel_SinAvanzado"), C.mal)
    end
end

LN.Canal.atender("modosimple", function(d)
    Panel.abrir()
    local p = Panel.instancia
    if p then
        p:setX(d.x)
        p:setY(d.y)
    end
    return true
end)

-- Dibujo ------------------------------------------------------------------------------

function Panel:cabeceraOrdenes()
    local ids = self:idsElegidos()
    if #ids == 0 then return LN.T("Panel_ParaNadie") end
    if #ids == #self.integrantes and #ids > 1 then return LN.T("Panel_ParaTodos", tostring(#ids)) end
    if #ids > 1 then return LN.T("Panel_ParaVarios", tostring(#ids)) end
    for _, p in ipairs(self.integrantes) do if p.id == ids[1] then return LN.T("Panel_ParaUno", p.nombre) end end
    return ""
end

function Panel:prerender()
    if self.anchoVisto ~= self.width or self.altoVisto ~= self.height then self:acomodar() end
    if not self.isCollapsed and (getTimestampMs() >= self.proxima or self:textoBuscado() ~= self.textoVisto) then LN.intentar("Actualizar el panel", self.actualizar, self) end
    local th, w, m = self:titleBarHeight(), self.width, Tema.margen
    local h = self.isCollapsed and th or self.height
    local alfa = (self.valores and self.valores.Opacidad or 90) / 100
    Tema.panel(self, Tema.TEX.ventana, 0, 0, w, h, C.fondo, alfa)
    Tema.panel(self, Tema.TEX.titulo, 0, 0, w, th, C.hundido, alfa)
    self:drawTextCentre(self.title, w / 2, math.floor((th - Tema.FH) / 2), C.texto.r, C.texto.g, C.texto.b, 1, UIFont.Small)
    self:setStencilRect(0, 0, w, h)
    if self.isCollapsed then return end
    local alto = self.pieY - self.cuerpoY - m
    if not self.pagina.tabla then
        Tema.panel(self, Tema.TEX.contenido, m, self.cuerpoY, self.izquierda, alto, C.hundido, alfa)
        if not self.ancha then Tema.panel(self, Tema.TEX.contenido, self.derechaX, self.cuerpoY, self.derecha, alto, C.hundido, alfa) end
    end
    if not self:aSolas() then
        Tema.texto(self, self:cabeceraOrdenes(), self.derechaX + m * 2, self.cuerpoY + m, self.derecha - m * 3, C.acento)
        if #self.integrantes == 0 then
            Tema.texto(self, LN.T(self.sinDatos and "Panel_SinDatos" or "Panel_Vacio"), m * 3, self.cuerpoY + m * 2, self.izquierda - m * 4, C.tenue)
        end
    elseif self.pagina.tabla then
        Tema.panel(self, Tema.TEX.contenido, m, self.cuerpoY, w - m * 2, alto, C.hundido, alfa)
        UI.FilasEquipo.cabecera(self, m + 3, self.cuerpoY + math.floor(m / 2), self.tabla.width - Tema.barra)
    end
    self:dibujarPie()
end

-- Dos líneas: el resultado de la última orden y la ayuda de lo que hay bajo el cursor. Si la ayuda no cabe en una, ocupa las dos.
function Panel:dibujarPie()
    local m, ahora = Tema.margen, getTimestampMs()
    local ancho = self.width - m * 4
    local ayuda = self.ayuda and ahora < (self.ayudaHasta or 0) and self.ayuda or nil
    if ayuda and (ayuda ~= self.ayudaDe or ancho ~= self.ayudaAncho) then
        self.ayudaDe, self.ayudaAncho, self.ayudaLineas = ayuda, ancho, Tema.partir(ayuda, ancho)
    end
    local lineas = ayuda and self.ayudaLineas
    if lineas and lineas[2] then Tema.texto(self, lineas[1], m * 2, self.pieY, ancho, C.tenue)
    elseif self.mensaje and ahora < self.mensajeHasta then Tema.texto(self, self.mensaje, m * 2, self.pieY, ancho, self.mensajeColor) end
    if lineas then Tema.texto(self, lineas[2] or lineas[1], m * 2, self.pieY + Tema.FH + 2, ancho, C.tenue) end
end

-- Nombre de lo que hay bajo el cursor, a su lado.
function Panel:dibujarGlobo()
    if not self.globo or getTimestampMs() >= (self.ayudaHasta or 0) then return end
    local m = Tema.margen
    local ancho = getTextManager():MeasureStringX(UIFont.Small, self.globo) + m * 2
    local x = math.max(m, math.min(self.width - ancho - m, getMouseX() - self:getAbsoluteX() - ancho / 2))
    local y = getMouseY() - self:getAbsoluteY() - Tema.FH * 2 - m
    Tema.panel(self, Tema.TEX.tarjeta, x, y, ancho, Tema.FH + m, C.fondo, 1)
    Tema.texto(self, self.globo, x + m, y + m / 2, ancho, C.texto)
end

function Panel:render()
    self:clearStencilRect()
    if self.isCollapsed then return end
    local lado = self:resizeWidgetHeight()
    self:dibujarGlobo()
    self:drawTextureScaled(self.resizeimage, self.width - lado, self.height - lado, lado - 2, lado - 2, 0.6, 1, 1, 1)
end

-- Abrir y cerrar -------------------------------------------------------------------------

function Panel:cerrar()
    self:soltarTeclado()
    self:setVisible(false)
end

function Panel.alternar()
    if not getSpecificPlayer(0) then return end
    if LN.Canal.pedir("listo") ~= true then
        LN.Aviso.mostrar(true)
        return
    end
    local p = Panel.instancia
    if not p then
        p = Panel:new()
        p:initialise()
        p:addToUIManager()
        Panel.instancia = p
        ISLayoutManager.RegisterWindow("LosNuestros_Panel", Panel, p)
        p:setVisible(true)
        if #p.integrantes == 0 then p:irA("ayuda") end -- Quien empieza ve antes qué tiene que hacer.
    else
        p:setVisible(not p:getIsVisible())
        p:soltarTeclado()
    end
    if p:getIsVisible() then
        p:actualizar()
        p:bringToTop()
    end
end

function Panel.abrir()
    local p = Panel.instancia
    if p and p:getIsVisible() then p:bringToTop() else Panel.alternar() end
end

return Panel
