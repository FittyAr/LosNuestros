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

local Tema, UI = LN.Tema, LN.UI
local C = Tema.COLOR
local Panel = ISCollapsableWindow:derive("LN_Panel")
LN.Panel = Panel

local MENSAJE_MS = 7000

-- Páginas. filas(panel, r) devuelve lo que va a la derecha; r es la respuesta de "panel".
-- sola: ocupa todo el ancho. tabla: además lleva la cabecera del equipo. buscador: lleva el cuadro de texto.
-- de: no tiene botón propio, se abre desde esa página.
local PAGINAS = {
    { id = "equipo", icono = "integrantes", sola = true, tabla = true, filas = function(p, r)
        return UI.FilasEquipo.crear(r, LN.Canal.pedir("vistazo"), {
            ordenar = function(orden, ids) p:ordenar(orden, { ok = true }, ids) end, actualizar = function() p:actualizar() end, irA = function(pagina) p:irA(pagina) end,
            nivelar = function(orden, ids) p:nivelar(orden, ids) end, radio = function() p.cerradas.radio = nil p:irA("base") end, repartir = function() p:repartir() end, inventario = function(id) p:inventario(id) end,
            abrir = function(ids)
                p:irA("ordenes")
                p:elegirA(ids)
            end,
        })
    end },
    { id = "ordenes", icono = "integrantes", de = "equipo", filas = function(p, r)
        return UI.FilasComunidad.ordenes(r.ordenes, p.abiertas, function(s)
            p.abiertas[s] = not p.abiertas[s]
            p:actualizar()
        end, function(o, estado) p:ordenar(o, estado) end)
    end },
    { id = "inventario", icono = "integrantes", de = "equipo", sola = true, filas = function(p)
        local function abrir(orden) p:ordenar(orden, { ok = true }, { p.persona }) end
        return UI.FilasInventario.crear(LN.Canal.pedir("inventario", { id = p.persona, leer = true }), {
            abrir = function() abrir("intercambiar") end, ficha = function() abrir("ficha") end, volver = function() p:irA("equipo") end,
        })
    end },
    { id = "busqueda", icono = "buscar", buscador = true, filas = function(p, r)
        local datos = LN.Canal.pedir("busqueda")
        return datos and UI.FilasBusqueda.crear(datos, r.ordenes.buscarlista, p:textoBuscado(), UI.FilasComunidad.motivo,
            function() p:actualizar() end, function(o, estado) p:ordenar(o, estado) end) or {}
    end },
    { id = "base", icono = "base", filas = function(p, r)
        local datos = LN.Canal.pedir("base")
        return datos and UI.FilasBase.crear(datos, r, p.cerradas, {
            ordenar = function(o, estado, ids) p:ordenar(o, estado, ids) end, actualizar = function() p:actualizar() end,
            decir = function(texto, color) p:decir(texto, color) end, valores = p.valores, irA = function(pagina) p:irA(pagina) end, avanzado = function(pagina) p:modoAvanzado(pagina) end,
        }) or { { dibujar = UI.Filas.nota, nombre = LN.T("Motivo_noDisponible") } }
    end },
    { id = "existencias", icono = "base", de = "base", buscador = true, filas = function(p)
        local datos = LN.Canal.pedir("base")
        return UI.FilasExistencias.elegir(datos and datos.existencias, p:textoBuscado(), {
            volver = function() p:irA("base") end, actualizar = function() p:actualizar() end, decir = function(texto, color) p:decir(texto, color) end,
        })
    end },
    { id = "obras", icono = "base", de = "base", filas = function(p)
        return UI.FilasObras.elegir(LN.Canal.pedir("obras") or {}, { volver = function() p:irA("base") end, decir = function(texto, color) p:decir(texto, color) end })
    end },
    { id = "comunidad", icono = "comunidad", sola = true, filas = function(p)
        return UI.PaginaComunidad.crear({
            cerradas = p.cerradas, abiertas = p.abiertas, actualizar = function() p:actualizar() end, decir = function(texto, color) p:decir(texto, color) end,
            elegirObjeto = function(ocasion)
                p.ocasion = ocasion
                p:irA("llevar")
            end,
        })
    end },
    { id = "llevar", icono = "comunidad", de = "comunidad", sola = true, buscador = true, filas = function(p)
        return UI.FilasConjuntos.elegir(p:textoBuscado(), {
            ocasion = p.ocasion, volver = function() p:irA("comunidad") end, actualizar = function() p:actualizar() end, decir = function(texto, color) p:decir(texto, color) end,
        })
    end },
    { id = "misiones", icono = "mision", filas = function(p, r)
        local datos = LN.Canal.pedir("misiones", { ids = p:idsElegidos() })
        return datos and UI.FilasMisiones.crear(datos, r, p:idsElegidos(), p.valores, {
            ordenar = function(o, estado, ids) p:ordenar(o, estado, ids) end, irA = function(pagina) p:irA(pagina) end,
            actualizar = function() p:actualizar() end, elegir = function(ids) p:elegirA(ids) end,
        }) or { { dibujar = UI.Filas.nota, nombre = LN.T("Motivo_noDisponible") } }
    end },
    { id = "ayuda", icono = "ayuda", sola = true, filas = function(p)
        return UI.FilasGuia.crear(p.temas, function(tema)
            p.temas[tema] = not p.temas[tema]
            p:actualizar()
        end, function(pagina) p:irA(pagina) end)
    end },
    { id = "ajustes", icono = "ajustes", sola = true, filas = function(p) return UI.FilasAjustes.crear(function() p:actualizar() end) end },
}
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
    o.abiertas = { mover = true, buscar = true }
    o.temas = { panel = true }
    o.cerradas = { horario = true, turnos = true, avisos = true }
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
    self.botones = {}
    for _, p in ipairs(PAGINAS) do
        if not p.de then
            local b = self:crearBoton(p.icono, "Pagina_" .. p.id, function() self:irA(p.id) end)
            b.pagina = p
            self.botones[#self.botones + 1] = b
        end
    end
    self.botonAvanzado = self:crearBoton("avanzado", "Panel_Avanzado", function() self:modoAvanzado() end)
    self.botonTodos = self:crearBoton("todos", "Panel_Todos", function() self:elegirTodos() end)
    self.lista = UI.Lista.crear(self, Tema.filaPersona)
    self.listaOrdenes = UI.Lista.crear(self, Tema.filaOrden)
    self.tabla = UI.Lista.crear(self, Tema.filaEquipo)
    self.buscador = ISTextEntryBox:new("", 0, 0, 10, Tema.FH + Tema.margen * 2)
    self.buscador:initialise()
    self.buscador:instantiate()
    self.buscador:setPlaceholderText(LN.T("Busqueda_Escribe"))
    self.buscador:setClearButton(true)
    self:addChild(self.buscador)
    local function alPasar(dato)
        self.ayuda, self.globo = dato and dato.ayuda or nil, dato and dato.globo or nil
        self.ayudaHasta = getTimestampMs() + 250
    end
    for _, l in ipairs({ self.lista, self.listaOrdenes, self.tabla, self.botonTodos, self.botonAvanzado }) do l.alPasar = alPasar end
    for _, b in ipairs(self.botones) do b.alPasar = alPasar end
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
    self.pieY = self.height - self:resizeWidgetHeight() - Tema.FH * 2 - m * 2
    local alto = self.pieY - self.cuerpoY - m
    self.izquierda = math.floor((w - m * 3) * 0.48)
    self.derechaX = m * 2 + self.izquierda
    self.derecha = w - m - self.derechaX
    UI.Lista.colocar(self.lista, m + 3, self.cuerpoY, self.izquierda - 6, alto)
    if self.pagina.tabla then
        local cabecera = Tema.FH + m
        UI.Lista.colocar(self.tabla, m + 3, self.cuerpoY + cabecera, w - m * 2 - 6, alto - cabecera)
        return
    elseif self.pagina.sola then
        UI.Lista.colocar(self.listaOrdenes, m + 3, self.cuerpoY, w - m * 2 - 6, alto)
        return
    end
    local cabecera = Tema.FH + m
    if self.pagina.buscador then
        self.buscador:setX(self.derechaX + m)
        self.buscador:setY(self.cuerpoY + cabecera + m)
        self.buscador:setWidth(self.derecha - m * 2)
        cabecera = cabecera + self.buscador.height + m
    end
    UI.Lista.colocar(self.listaOrdenes, self.derechaX + 3, self.cuerpoY + cabecera, self.derecha - 6, alto - cabecera)
end

function Panel:irA(pagina)
    if self.pagina.id ~= pagina and self:textoBuscado() ~= "" then self.buscador:setText("") end
    for _, q in ipairs(PAGINAS) do if q.id == pagina then self.pagina = q end end
    for _, b in ipairs(self.botones) do b.activo = b.pagina.id == (self.pagina.de or pagina) end
    self.tabla:setVisible(self.pagina.tabla == true)
    self.listaOrdenes:setVisible(not self.pagina.tabla)
    self.lista:setVisible(not self.pagina.sola)
    self.botonTodos:setVisible(not self.pagina.sola)
    self.buscador:setVisible(self.pagina.buscador == true)
    self:soltarTeclado()
    self.ayuda, self.globo = nil, nil
    self:acomodar()
    self:actualizar(true)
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
    if desdeArriba then self.listaOrdenes:setYScroll(0) end
    self.valores = LN.Canal.pedir("ajustes") or {}
    self.proxima = getTimestampMs() + math.floor(1000 / (self.valores.Refresco or 2))
    if self.pagina.tabla then
        local r = LN.Canal.pedir("equipo", { celdas = UI.FilasEquipo.CELDAS })
        self.sinDatos = r == nil
        self.integrantes = r and r.integrantes or {}
        self.tabla:setDataSource(UI.Filas.agrupar(r and self.pagina.filas(self, r) or { { dibujar = UI.Filas.nota, nombre = LN.T("Panel_SinDatos") } }), true)
        return
    elseif self.pagina.sola then
        self.listaOrdenes:setDataSource(UI.Filas.agrupar(self.pagina.filas(self)), true)
        self.proxima = self.proxima + 5000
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
    -- En la página de órdenes solo hace falta evaluar las secciones abiertas.
    local r = LN.Canal.pedir("panel", { ids = ids, secciones = self.pagina.id == "ordenes" and self.abiertas or nil })
    self.sinDatos = r == nil
    self.integrantes = r and r.integrantes or {}
    self.lista:setDataSource(UI.FilasComunidad.personas(self.integrantes, self.elegidos, function(id, sumar) self:elegir(id, sumar) end), true)
    self.listaOrdenes:setDataSource(UI.Filas.agrupar(r and self.pagina.filas(self, r) or {}), true)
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
    if r.motivo == "listaVacia" then self:irA("busqueda") end -- Lo que falta se elige ahí.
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
    if not self.pagina.sola then
        Tema.panel(self, Tema.TEX.contenido, m, self.cuerpoY, self.izquierda, alto, C.hundido, alfa)
        Tema.panel(self, Tema.TEX.contenido, self.derechaX, self.cuerpoY, self.derecha, alto, C.hundido, alfa)
        Tema.texto(self, self:cabeceraOrdenes(), self.derechaX + m * 2, self.cuerpoY + m, self.derecha - m * 3, C.acento)
        if #self.integrantes == 0 then
            Tema.texto(self, LN.T(self.sinDatos and "Panel_SinDatos" or "Panel_Vacio"), m * 3, self.cuerpoY + m * 2, self.izquierda - m * 4, C.tenue)
        end
    else
        Tema.panel(self, Tema.TEX.contenido, m, self.cuerpoY, w - m * 2, alto, C.hundido, alfa)
        if self.pagina.tabla then UI.FilasEquipo.cabecera(self, m + 3, self.cuerpoY + math.floor(m / 2), self.tabla.width - Tema.barra) end
    end
    self:dibujarPie()
end

-- Dos líneas: el resultado de la última orden y la ayuda de lo que hay bajo el cursor.
function Panel:dibujarPie()
    local m, ahora = Tema.margen, getTimestampMs()
    if self.mensaje and ahora < self.mensajeHasta then
        Tema.texto(self, self.mensaje, m * 2, self.pieY, self.width - m * 4, self.mensajeColor)
    end
    local ayuda = self.ayuda and ahora < (self.ayudaHasta or 0) and self.ayuda or nil
    if ayuda then Tema.texto(self, ayuda, m * 2, self.pieY + Tema.FH + 2, self.width - m * 4, C.tenue) end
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
