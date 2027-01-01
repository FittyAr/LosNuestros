-- Piezas de interfaz reutilizables sobre NeatUI: fila, lista y botón.

require "ISUI/ISUIElement"
require "LosNuestros/LN_Tema"

local Tema = LN.Tema
LN.UI = LN.UI or {}

-- Fila: elemento de lista. dato.dibujar(fila, dato) la pinta y
-- dato.pulsar(dato, x, ancho) responde al clic.
local Fila = ISUIElement:derive("LN_Fila")
LN.UI.Fila = Fila

function Fila:render()
    if not self.dato then return end
    -- Una fila puede asomar fuera de la lista: solo cuenta la parte visible.
    local encima = self.lista:isMouseOver() and self:isMouseOver()
    -- Primero se dibuja: hay filas cuya ayuda depende de qué parte está bajo el cursor.
    self.dato.dibujar(self, self.dato, encima)
    local a = self.lista.arrastre
    if a and self.dato.arrastra then self:marcarArrastre(a) end
    if encima and self.lista.alPasar then self.lista.alPasar(self.dato) end
end

-- Arrastrar para ordenar ---------------------------------------------------------------------
-- dato.arrastra: lo que identifica a la fila. dato.soltar(cual, sobre, detras): dónde se ha dejado. Solo entre filas que lo llevan.
local UMBRAL = 6

function Fila:marcarArrastre(a)
    local C, cual = Tema.COLOR.acento, self.dato.arrastra
    if cual == a.cual then self:drawRect(0, 0, self.width, self.height, 0.45, 0, 0, 0)
    elseif cual == a.sobre then self:drawRect(0, a.detras and self.height or -Tema.hueco, self.width, Tema.hueco, 1, C.r, C.g, C.b) end
end

function Fila:arrastrar()
    local l, d, y = self.lista, self.dato, getMouseY()
    if not self.pulsada or not (l.arrastre or d and d.arrastra) then return end
    if not l.arrastre then
        if math.abs(y - self.desdeY) < UMBRAL then return end
        l.arrastre = { cual = d.arrastra, soltar = d.soltar }
    end
    l.arrastre.sobre = nil
    for _, f in ipairs(l.itemPool) do
        local arriba = f:getAbsoluteY()
        if f.dato and f.dato.arrastra and f:getIsVisible() and y >= arriba and y < arriba + f.height + Tema.hueco then
            l.arrastre.sobre, l.arrastre.detras = f.dato.arrastra, y >= arriba + f.height / 2
        end
    end
end

-- Devuelve si se estaba arrastrando.
function Fila:dejar()
    local a = self.pulsada and self.lista.arrastre
    self.pulsada = false
    if not a then return false end
    self.lista.arrastre = nil
    if a.sobre ~= nil and a.sobre ~= a.cual then LN.intentar("Ordenar", a.soltar, a.cual, a.sobre, a.detras) end
    return true
end

function Fila:onMouseMove() self:arrastrar() end
function Fila:onMouseMoveOutside() self:arrastrar() end

function Fila:onMouseDown()
    self.pulsada, self.desdeY = true, getMouseY()
    return true
end

function Fila:onMouseUp(x)
    if self.lista.arrastre then
        self:dejar()
        return true
    end
    if self.pulsada and self.dato and self.dato.pulsar then
        LN.intentar("Pulsar una fila", self.dato.pulsar, self.dato, x, self.width)
    end
    self.pulsada = false
    return true
end

function Fila:onMouseUpOutside() self:dejar() end

-- dato.pulsarDerecho(dato, x, ancho), en las filas que lo usan.
function Fila:onRightMouseUp(x)
    if self.dato and self.dato.pulsarDerecho then LN.intentar("Pulsar una fila", self.dato.pulsarDerecho, self.dato, x, self.width) end
    return true
end

-- Lista: NIVirtualScrollView que solo crea las filas que caben.
local Lista = {}
LN.UI.Lista = Lista

function Lista.crear(padre, altoFila)
    local l = NIVirtualScrollView:new(0, 0, 10, 10)
    -- Se instancia antes de configurarla: crear filas la instanciaría a medias.
    l:initialise()
    l:instantiate()
    l:setPoolSize(3)
    l:setConfig(altoFila, Tema.hueco)
    l:setOnCreateItem(function()
        local f = Fila:new(0, 0, math.max(1, l.width - Tema.barra), altoFila)
        f.lista = l
        return f
    end)
    l:setOnUpdateItem(function(fila, dato) fila.dato = dato end)
    padre:addChild(l)
    return l
end

function Lista.colocar(l, x, y, w, h)
    l:setX(x)
    l:setY(y)
    if l.width == w and l.height == h then return end
    l:setWidth(w)
    l:setHeight(h)
    -- Una fila cortada arriba, otra abajo y las dos de reserva que pide la lista.
    local hacen = math.ceil(h / (l.itemHeight + l.padding)) + 4
    if hacen > l.poolSize then l:setPoolSize(hacen) end
    for _, f in ipairs(l.itemPool) do f:setWidth(w - Tema.barra) end
    l:setDataSource(l.dataSource, true)
end

-- Botón con icono y texto.
local Boton = ISUIElement:derive("LN_Boton")
LN.UI.Boton = Boton

function Boton:new(icono, texto, alPulsar)
    local ancho = getTextManager():MeasureStringX(UIFont.Small, texto) + Tema.icono + Tema.margen * 3
    local o = ISUIElement.new(self, 0, 0, ancho, Tema.filaOrden)
    o.icono, o.texto, o.alPulsar, o.anchoEntero = icono, texto, alPulsar, ancho
    return o
end

--- Sin sitio para todos los botones se deja solo el icono; el texto pasa a la ayuda.
function Boton:compactar(si)
    self.compacto = si
    self:setWidth(si and Tema.icono + Tema.margen * 2 or self.anchoEntero)
end

function Boton:render()
    local C = Tema.COLOR
    local encima = self:isMouseOver()
    if not self.ligero then Tema.panel(self, Tema.TEX.tarjeta, 0, 0, self.width, self.height, self.activo and C.elegida or (encima and C.encima or C.tarjeta), 1)
    else -- Subpestaña: sin fondo y con una línea debajo de la elegida.
        if encima or self.activo then Tema.panel(self, Tema.TEX.tarjeta, 0, 0, self.width, self.height, encima and C.encima or C.tarjeta, 1) end
        if self.activo then self:drawRect(Tema.margen, self.height - 2, self.width - Tema.margen * 2, 2, 1, C.acento.r, C.acento.g, C.acento.b) end
    end
    local color = (self.activo or encima) and C.texto or C.tenue
    Tema.dibujarIcono(self, self.icono, Tema.margen, (self.height - Tema.icono) / 2, Tema.icono, self.activo and C.acento or color)
    if encima and self.compacto and self.alPasar then self.alPasar({ ayuda = self.texto }) end
    if self.compacto then return end
    Tema.texto(self, self.texto, Tema.margen * 2 + Tema.icono, (self.height - Tema.FH) / 2, self.width - Tema.icono - Tema.margen * 3 + 2, color)
end

function Boton:onMouseDown()
    self.pulsado = true
    return true
end

function Boton:onMouseUp()
    if self.pulsado then LN.intentar("Boton " .. self.icono, self.alPulsar) end
    self.pulsado = false
    return true
end

function Boton:onMouseUpOutside() self.pulsado = false end

return LN.UI
