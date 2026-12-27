-- Ventana principal: integrantes a la izquierda, órdenes a la derecha y ajustes.
-- Solo muestra copias y envía pedidos por LN.Canal; no guarda ni decide nada.

require "ISUI/ISCollapsableWindow"
require "ISUI/ISLayoutManager"
require "LosNuestros/LN_Componentes"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_FilasAjustes"

local Tema, UI = LN.Tema, LN.UI
local C = Tema.COLOR
local Panel = ISCollapsableWindow:derive("LN_Panel")
LN.Panel = Panel

local MENSAJE_MS = 7000

function Panel:new()
    Tema.medir()
    local w, h = Tema.FH * 46, Tema.FH * 34
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    w, h = math.min(w, sw - 40), math.min(h, sh - 80)
    local o = ISCollapsableWindow.new(self, math.floor((sw - w) / 2), math.floor((sh - h) / 2), w, h)
    o.minimumWidth, o.minimumHeight = math.min(w, Tema.FH * 32), math.min(h, Tema.FH * 18)
    o.title = LN.T("Panel_Titulo")
    o.pagina = "comunidad"
    o.elegidos = nil
    o.abiertas = { mover = true, buscar = true }
    o.integrantes, o.ordenes = {}, {}
    o.proxima = 0
    return o
end

function Panel:createChildren()
    ISCollapsableWindow.createChildren(self)
    self.botonComunidad = self:crearBoton("integrantes", "Panel_Comunidad", function() self:irA("comunidad") end)
    self.botonAjustes = self:crearBoton("ajustes", "Panel_Ajustes", function() self:irA("ajustes") end)
    self.botonTodos = self:crearBoton("todos", "Panel_Todos", function() self:elegirTodos() end)
    self.lista = UI.Lista.crear(self, Tema.filaPersona)
    self.listaOrdenes = UI.Lista.crear(self, Tema.filaOrden)
    self.listaAjustes = UI.Lista.crear(self, Tema.filaOrden)
    for _, l in ipairs({ self.lista, self.listaOrdenes, self.listaAjustes }) do
        l.alPasar = function(dato)
            self.ayuda = dato and dato.ayuda or nil
            self.ayudaHasta = getTimestampMs() + 250
        end
    end
    self:acomodar()
    self:irA(self.pagina)
end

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
    self.botonComunidad:setX(m)
    self.botonAjustes:setX(self.botonComunidad:getRight() + m)
    self.botonTodos:setX(w - m - self.botonTodos.width)
    for _, b in ipairs({ self.botonComunidad, self.botonAjustes, self.botonTodos }) do b:setY(th + m) end
    self.cuerpoY = th + m * 2 + Tema.filaOrden
    self.pieY = self.height - self:resizeWidgetHeight() - Tema.FH * 2 - m * 2
    local alto = self.pieY - self.cuerpoY - m
    self.izquierda = math.floor((w - m * 3) * 0.48)
    self.derechaX = m * 2 + self.izquierda
    self.derecha = w - m - self.derechaX
    UI.Lista.colocar(self.lista, m + 3, self.cuerpoY, self.izquierda - 6, alto)
    local cabecera = Tema.FH + m
    UI.Lista.colocar(self.listaOrdenes, self.derechaX + 3, self.cuerpoY + cabecera, self.derecha - 6, alto - cabecera)
    UI.Lista.colocar(self.listaAjustes, m + 3, self.cuerpoY, w - m * 2 - 6, alto)
end

function Panel:irA(pagina)
    self.pagina = pagina
    local comunidad = pagina == "comunidad"
    self.botonComunidad.activo, self.botonAjustes.activo = comunidad, not comunidad
    self.lista:setVisible(comunidad)
    self.listaOrdenes:setVisible(comunidad)
    self.botonTodos:setVisible(comunidad)
    self.listaAjustes:setVisible(not comunidad)
    self.ayuda = nil
    self:actualizar()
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

--- Elige a todos o, si ya lo estaban, a nadie.
function Panel:elegirTodos()
    local todos = #self:idsElegidos() == #self.integrantes
    self.elegidos = {}
    if not todos then for _, p in ipairs(self.integrantes) do self.elegidos[p.id] = true end end
    self:actualizar()
end

-- Datos ----------------------------------------------------------------------------

function Panel:actualizar()
    self.valores = LN.Canal.pedir("ajustes") or {}
    self.proxima = getTimestampMs() + math.floor(1000 / (self.valores.Refresco or 2))
    if self.pagina == "ajustes" then
        self.listaAjustes:setDataSource(UI.FilasAjustes.crear(function() self:actualizar() end), true)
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
    local r = LN.Canal.pedir("panel", { ids = ids })
    self.sinDatos = r == nil
    self.integrantes = r and r.integrantes or {}
    self.lista:setDataSource(UI.FilasComunidad.personas(self.integrantes, self.elegidos, function(id, sumar) self:elegir(id, sumar) end), true)
    local filas = r and UI.FilasComunidad.ordenes(r.ordenes, self.abiertas, function(s)
        self.abiertas[s] = not self.abiertas[s]
        self:actualizar()
    end, function(o, estado) self:ordenar(o, estado) end) or {}
    self.listaOrdenes:setDataSource(filas, true)
end

function Panel:decir(texto, color)
    self.mensaje, self.mensajeColor, self.mensajeHasta = texto, color, getTimestampMs() + MENSAJE_MS
end

function Panel:ordenar(orden, estado)
    local motivo = UI.FilasComunidad.motivo
    if not estado.ok then return self:decir(LN.T("Resultado_No", LN.T("Orden_" .. orden), motivo(estado.motivo)), C.mal) end
    local r = LN.Canal.pedir("orden", { orden = orden, ids = self:idsElegidos() })
    if not r then return self:decir(LN.T("Resultado_Fallo"), C.mal) end
    local nombre = LN.T("Orden_" .. orden)
    local porque = r.texto or (r.motivo and motivo(r.motivo)) or nil
    if not r.ok then self:decir(LN.T("Resultado_No", nombre, porque or motivo("rechazada")), C.mal)
    elseif r.enviados < r.pedidos then self:decir(LN.T("Resultado_Parcial", nombre, tostring(r.enviados), tostring(r.pedidos)) .. (porque and " " .. porque or ""), C.regular)
    else self:decir(LN.T("Resultado_Si", nombre, tostring(r.enviados)), C.bien) end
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
    if not self.isCollapsed and getTimestampMs() >= self.proxima then LN.intentar("Actualizar el panel", self.actualizar, self) end
    local th, w, m = self:titleBarHeight(), self.width, Tema.margen
    local h = self.isCollapsed and th or self.height
    local alfa = (self.valores and self.valores.Opacidad or 90) / 100
    Tema.panel(self, Tema.TEX.ventana, 0, 0, w, h, C.fondo, alfa)
    Tema.panel(self, Tema.TEX.titulo, 0, 0, w, th, C.hundido, alfa)
    self:drawTextCentre(self.title, w / 2, math.floor((th - Tema.FH) / 2), C.texto.r, C.texto.g, C.texto.b, 1, UIFont.Small)
    self:setStencilRect(0, 0, w, h)
    if self.isCollapsed then return end
    local alto = self.pieY - self.cuerpoY - m
    if self.pagina == "comunidad" then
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
    else
        p:setVisible(not p:getIsVisible())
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
