-- Ventana principal: a la izquierda quién y a la derecha qué, según la página. Ajustes ocupa todo.
-- Solo muestra copias y envía pedidos por LN.Canal; no guarda ni decide nada.

require "ISUI/ISCollapsableWindow"
require "ISUI/ISLayoutManager"
require "ISUI/ISTextEntryBox"
require "LosNuestros/LN_Componentes"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_FilasBusqueda"
require "LosNuestros/LN_FilasBase"
require "LosNuestros/LN_FilasMisiones"
require "LosNuestros/LN_FilasAjustes"
require "LosNuestros/LN_FilasGuia"

local Tema, UI = LN.Tema, LN.UI
local C = Tema.COLOR
local Panel = ISCollapsableWindow:derive("LN_Panel")
LN.Panel = Panel

local MENSAJE_MS = 7000

-- Páginas. filas(panel, r) devuelve lo que va a la derecha; r es la respuesta de "panel".
-- sola: ocupa todo el ancho. buscador: lleva el cuadro de texto.
local PAGINAS = {
    { id = "ordenes", icono = "integrantes", filas = function(p, r)
        return UI.FilasComunidad.ordenes(r.ordenes, p.abiertas, function(s)
            p.abiertas[s] = not p.abiertas[s]
            p:actualizar()
        end, function(o, estado) p:ordenar(o, estado) end)
    end },
    { id = "busqueda", icono = "buscar", buscador = true, filas = function(p, r)
        local datos = LN.Canal.pedir("busqueda")
        return datos and UI.FilasBusqueda.crear(datos, r.ordenes.buscarlista, p:textoBuscado(), UI.FilasComunidad.motivo,
            function() p:actualizar() end, function(o, estado) p:ordenar(o, estado) end) or {}
    end },
    { id = "base", icono = "base", filas = function(p, r)
        local datos = LN.Canal.pedir("base")
        return datos and UI.FilasBase.crear(datos, r, function() p:actualizar() end, function(o, estado, ids) p:ordenar(o, estado, ids) end)
            or { { dibujar = UI.Filas.nota, nombre = LN.T("Motivo_noDisponible") } }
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
    local w, h = Tema.FH * 46, Tema.FH * 34
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    w, h = math.min(w, sw - 40), math.min(h, sh - 80)
    local o = ISCollapsableWindow.new(self, math.floor((sw - w) / 2), math.floor((sh - h) / 2), w, h)
    o.minimumWidth, o.minimumHeight = math.min(w, Tema.FH * 32), math.min(h, Tema.FH * 18)
    o.title = LN.T("Panel_Titulo")
    o.pagina = PAGINAS[1]
    o.elegidos = nil
    o.abiertas = { mover = true, buscar = true }
    o.temas = { panel = true }
    o.integrantes, o.ordenes = {}, {}
    o.proxima = 0
    return o
end

function Panel:createChildren()
    ISCollapsableWindow.createChildren(self)
    self.botones = {}
    for i, p in ipairs(PAGINAS) do
        self.botones[i] = self:crearBoton(p.icono, "Pagina_" .. p.id, function() self:irA(p.id) end)
        self.botones[i].pagina = p
    end
    self.botonTodos = self:crearBoton("todos", "Panel_Todos", function() self:elegirTodos() end)
    self.lista = UI.Lista.crear(self, Tema.filaPersona)
    self.listaOrdenes = UI.Lista.crear(self, Tema.filaOrden)
    self.buscador = ISTextEntryBox:new("", 0, 0, 10, Tema.FH + Tema.margen * 2)
    self.buscador:initialise()
    self.buscador:instantiate()
    self.buscador:setPlaceholderText(LN.T("Busqueda_Escribe"))
    self.buscador:setClearButton(true)
    self:addChild(self.buscador)
    local function alPasar(dato)
        self.ayuda = dato and dato.ayuda or nil
        self.ayudaHasta = getTimestampMs() + 250
    end
    self.lista.alPasar, self.listaOrdenes.alPasar, self.botonTodos.alPasar = alPasar, alPasar, alPasar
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
    local ancho = m * 2 + self.botonTodos.anchoEntero
    for _, b in ipairs(self.botones) do ancho = ancho + b.anchoEntero + m end
    self.botonTodos:compactar(ancho > w)
    local bx = m
    for _, b in ipairs(self.botones) do
        b:compactar(ancho > w)
        b:setX(bx)
        b:setY(th + m)
        bx = b:getRight() + m
    end
    self.botonTodos:setX(w - m - self.botonTodos.width)
    self.botonTodos:setY(th + m)
    self.cuerpoY = th + m * 2 + Tema.filaOrden
    self.pieY = self.height - self:resizeWidgetHeight() - Tema.FH * 2 - m * 2
    local alto = self.pieY - self.cuerpoY - m
    self.izquierda = math.floor((w - m * 3) * 0.48)
    self.derechaX = m * 2 + self.izquierda
    self.derecha = w - m - self.derechaX
    UI.Lista.colocar(self.lista, m + 3, self.cuerpoY, self.izquierda - 6, alto)
    if self.pagina.sola then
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
    for _, b in ipairs(self.botones) do
        b.activo = b.pagina.id == pagina
        if b.activo then self.pagina = b.pagina end
    end
    self.lista:setVisible(not self.pagina.sola)
    self.botonTodos:setVisible(not self.pagina.sola)
    self.buscador:setVisible(self.pagina.buscador == true)
    self:soltarTeclado()
    self.ayuda = nil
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
    for _, p in ipairs(self.integrantes) do if self.elegidos[p.id] then t[#t + 1] = p.id end end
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
    if self.pagina.sola then
        self.listaOrdenes:setDataSource(self.pagina.filas(self), true)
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
    self.listaOrdenes:setDataSource(r and self.pagina.filas(self, r) or {}, true)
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
    else self:decir(LN.T("Resultado_Si", nombre, tostring(r.enviados)) .. (r.nota and " " .. LN.T("RolNota_" .. r.nota) or ""), (r.nota == nil or r.nota == "aTrabajar") and C.bien or C.regular) end
    self:actualizar()
end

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

function Panel:render()
    self:clearStencilRect()
    if self.isCollapsed then return end
    local lado = self:resizeWidgetHeight()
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
