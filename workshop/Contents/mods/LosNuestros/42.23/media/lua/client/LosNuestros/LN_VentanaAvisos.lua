-- Ventana flotante con los últimos avisos, siempre a la vista. El ratón la atraviesa: no estorba para apuntar, construir
-- ni usar lo que haya debajo. Al pasar por encima salen una barra y, en los avisos que se pueden atender, un botón: solo ellos reciben clics.

require "ISUI/ISUIElement"
require "ISUI/ISLayoutManager"
require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Atender"

local Tema, Atender = LN.Tema, LN.UI.Atender
local C = Tema.COLOR
local Ventana = ISUIElement:derive("LN_VentanaAvisos")
local Barra = ISUIElement:derive("LN_BarraAvisos")
local Boton = ISUIElement:derive("LN_BotonAviso")
LN.VentanaAvisos = Ventana

local ANCHO = { 16, 22, 30 }     -- En letras de alto, según el ajuste.
local LINEAS = 3                 -- Las que puede ocupar un aviso.
local RECIENTE, VIEJO = 60, 0.65 -- Minutos del juego en los que resalta y alfa del texto después.
local LEJOS = 20                 -- Distancia al borde la primera vez.

local TIPO = {
    peligro = { "alerta", C.mal }, salida = { "explorar", C.radio }, base = { "base", C.acento },
    gente = { "integrantes", C.bien }, vecinos = { "trato", C.regular }, fallo = { "informe", C.mal }, otro = { "aviso", C.tenue },
}

local BOTONES = {
    { icono = "quitar", texto = "Avisos_BotonCerrar", id = "VentanaAvisos", valor = false, dice = "Avisos_Oculta" },
    { icono = "ajustes", texto = "Avisos_BotonAjustes" },
    { icono = "fijar", texto = "Avisos_BotonFijar", id = "AvisosFijar", valor = true, dice = "Avisos_Fijada" },
}

local function dentro(v)
    local x, y = getMouseX() - v:getX(), getMouseY() - v:getY()
    return x >= 0 and y >= 0 and x < v.width and y < v.height
end

-- Contenido y sitio ----------------------------------------------------------------------------------------------

local function hace(minutos)
    if minutos < 1 then return LN.T("Avisos_Ya") end
    if minutos < 60 then return LN.T("Avisos_Min", tostring(minutos)) end
    if minutos < 48 * 60 then return LN.T("Avisos_Horas", tostring(math.floor(minutos / 60))) end
    return LN.T("Avisos_Dias", tostring(math.floor(minutos / 1440)))
end

-- Parte el texto en renglones; lo que no quepa en el último se recorta al dibujarlo.
local function partir(s, ancho)
    local tm, t, linea = getTextManager(), {}, ""
    for palabra in string.gmatch(s, "%S+") do
        local larga = linea == "" and palabra or linea .. " " .. palabra
        if linea ~= "" and #t < LINEAS - 1 and tm:MeasureStringX(UIFont.Small, larga) > ancho then
            t[#t + 1], linea = linea, palabra
        else linea = larga end
    end
    t[#t + 1] = NeatTool.truncateText(linea, math.floor(ancho), UIFont.Small)
    return t
end

--- Prepara los renglones; solo vuelve a medir si algo cambió.
function Ventana:componer(avisos, ajustes)
    local m, FH = Tema.margen, Tema.FH
    local ancho = ANCHO[ajustes.AvisosAncho] * FH
    local firma = { tostring(ancho) }
    for _, a in ipairs(avisos) do firma[#firma + 1] = a.texto .. a.n end
    firma = table.concat(firma, "|")
    if firma ~= self.firma then
        self.firma, self.filas = firma, {}
        self.conHora = getTextManager():MeasureStringX(UIFont.Small, LN.T("Avisos_Min", "59")) + m + Tema.iconoMini
        local alto = m
        for i, a in ipairs(avisos) do
            local texto = a.n > 1 and LN.T("Avisos_Repetido", a.texto, tostring(a.n)) or a.texto
            local f = { y = alto, lineas = partir(texto, ancho - m * 3 - Tema.iconoMini - self.conHora) }
            alto = alto + #f.lineas * FH + math.floor(m / 2)
            self.filas[i] = f
        end
        self:setWidth(ancho)
        self:setHeight(#avisos == 0 and FH + m * 2 or alto + math.floor(m / 2))
    end
    self.avisos = avisos
    if not (self.barra and self.barra.pulsada) then self:colocar() end
end

--- Crece hacia el centro de la pantalla: abajo se apoya en su borde inferior y arriba, en el superior.
function Ventana:colocar()
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    if not self.borde then self.x0, self.borde, self.abajo = LEJOS, sh - LEJOS, true end
    self:setX(math.max(0, math.min(self.x0, sw - self.width)))
    self:setY(math.max(0, math.min(self.abajo and self.borde - self.height or self.borde, sh - self.height)))
end

function Ventana:soltar()
    self.abajo = self:getY() + self.height / 2 > getCore():getScreenHeight() / 2
    self.x0, self.borde = self:getX(), self.abajo and self:getY() + self.height or self:getY()
end

-- Dibujo -----------------------------------------------------------------------------------------------------------

-- Con sombra: el fondo puede ser del todo transparente.
local function escribir(v, s, x, y, c, alfa)
    v:drawText(s, math.floor(x) + 1, math.floor(y) + 1, 0, 0, 0, alfa * 0.8, UIFont.Small)
    v:drawText(s, math.floor(x), math.floor(y), c.r, c.g, c.b, alfa, UIFont.Small)
end

function Ventana:prerender()
    LN.cada("Barra de los avisos", self.vigilarBarra, self)
    if self.fondo > 0 then Tema.panel(self, Tema.TEX.tarjeta, 0, 0, self.width, self.height, C.fondo, self.fondo) end
end

function Ventana:render() LN.cada("Dibujar los avisos", self.dibujar, self) end

function Ventana:dibujar()
    local m = Tema.margen
    if #self.avisos == 0 then return escribir(self, LN.T("Avisos_Vacio"), m, m, C.tenue, VIEJO) end
    for i, a in ipairs(self.avisos) do
        local f, tipo = self.filas[i], TIPO[a.tipo or "otro"] or TIPO.otro
        local alfa = a.minutos < RECIENTE and 1 or VIEJO
        Tema.dibujarIcono(self, tipo[1], m, f.y + (Tema.FH - Tema.iconoMini) / 2, Tema.iconoMini, tipo[2], alfa)
        for n, linea in ipairs(f.lineas) do escribir(self, linea, m * 2 + Tema.iconoMini, f.y + (n - 1) * Tema.FH, a.urgente and C.regular or C.texto, alfa) end
        if a ~= self.boton.aviso then -- Ahí va el botón.
            local cuando, fin = hace(a.minutos), self.width - m - Tema.iconoMini
            -- La punta de flecha dice que ese aviso tiene botón.
            if a.accion and self.conBotones then Tema.dibujarIcono(self, "cerrada", fin, f.y + (Tema.FH - Tema.iconoMini) / 2, Tema.iconoMini, C.acento, alfa) end
            escribir(self, cuando, fin - getTextManager():MeasureStringX(UIFont.Small, cuando), f.y, C.tenue, alfa)
        end
    end
end

-- La barra -----------------------------------------------------------------------------------------------------------

--- Sale al pasar por encima, salvo si está fijada o si se está apuntando o construyendo.
function Ventana:vigilarBarra()
    local b, j = self.barra, getSpecificPlayer(0)
    local puede = j ~= nil and not j:isAiming() and getCell():getDrag(0) == nil
    self.boton:vigilar(puede and self.conBotones and not b.pulsada)
    local si = b.pulsada or not self.fijada and puede and (dentro(self) or b:getIsVisible() and dentro(b))
    if si then
        b:setWidth(self.width)
        b:setHeight(Tema.icono + Tema.margen)
        b:setX(self:getX())
        b:setY(self:getY() >= b.height and self:getY() - b.height or self:getY() + self.height)
    end
    if b:getIsVisible() ~= (si == true) then b:setVisible(si == true) end
end

--- El botón que hay bajo el cursor, de derecha a izquierda, o nil.
function Barra:boton()
    if not dentro(self) then return nil end
    return BOTONES[math.floor((self.width - (getMouseX() - self:getX())) / (Tema.icono + Tema.margen)) + 1]
end

function Barra:render()
    local m, lado, encima = Tema.margen, Tema.icono, self:boton()
    Tema.panel(self, Tema.TEX.tarjeta, 0, 0, self.width, self.height, C.fondo, 0.92)
    Tema.dibujarIcono(self, "aviso", m, m / 2, lado, C.tenue)
    Tema.texto(self, LN.T(encima and not self.pulsada and encima.texto or "Avisos_Barra"), m * 2 + lado, (self.height - Tema.FH) / 2, self.width - (lado + m) * (#BOTONES + 1) - m, C.texto)
    for i, q in ipairs(BOTONES) do Tema.dibujarIcono(self, q.icono, self.width - i * (lado + m) + m / 2, m / 2, lado, q == encima and C.acento or C.tenue) end
end

function Barra:onMouseDown(x, y)
    self.elegido = self:boton()
    self.pulsada = self.elegido == nil
    self.ox, self.oy = getMouseX() - self.ventana:getX(), getMouseY() - self.ventana:getY()
    return true
end

function Barra:arrastrar()
    if not self.pulsada then return end
    local v = self.ventana
    v:setX(math.max(0, math.min(getCore():getScreenWidth() - v.width, getMouseX() - self.ox)))
    v:setY(math.max(0, math.min(getCore():getScreenHeight() - v.height, getMouseY() - self.oy)))
end
function Barra:onMouseMove() self:arrastrar() end
function Barra:onMouseMoveOutside() self:arrastrar() end

function Barra:onMouseUpOutside()
    if self.pulsada then self.ventana:soltar() end
    self.pulsada, self.elegido = false, nil
end

local function usar(q)
    if not q.id then
        LN.Panel.abrir()
        if LN.Panel.instancia then LN.Panel.instancia:irA("ajustes/avisos") end
        return
    end
    LN.Canal.pedir("ajuste", { id = q.id, valor = q.valor })
    HaloTextHelper.addGoodText(getSpecificPlayer(0), LN.T(q.dice))
    Ventana.vigilar(LN.Canal.pedir("ajustes"))
end

function Barra:onMouseUp()
    local q = self.elegido
    if q and q == self:boton() then LN.intentar("Boton de los avisos", usar, q) end
    self:onMouseUpOutside()
    return true
end

-- El botón de un aviso ------------------------------------------------------------------------------------------------

--- Se pone al final del aviso que hay bajo el cursor, si se puede atender.
function Boton:vigilar(puede)
    local v, m, cual = self.ventana, Tema.margen, nil
    -- El botón sobresale un poco de su fila: con el cursor en él no cambia de aviso.
    local sigue = self.cual and v.avisos[self.cual]
    if puede and sigue and self:getIsVisible() and dentro(self) and self.aviso and sigue.accion and sigue.texto == self.aviso.texto then cual = self.cual
    elseif puede and dentro(v) then
        local y = getMouseY() - v:getY()
        for i, a in ipairs(v.avisos) do
            local f = v.filas[i]
            if a.accion and y >= f.y and y < f.y + #f.lineas * Tema.FH + m / 2 then cual = i end
        end
    end
    self.cual, self.aviso = cual, cual and v.avisos[cual] or nil
    if self.aviso then
        local f = v.filas[cual]
        self:setHeight(Tema.FH + m)
        self:setWidth(getTextManager():MeasureStringX(UIFont.Small, Atender.etiqueta(self.aviso.accion)) + Tema.iconoMini + m * 3)
        self:setX(v:getX() + v.width - self.width - math.floor(m / 2))
        self:setY(v:getY() + f.y + math.floor((#f.lineas * Tema.FH - self.height) / 2))
    end
    if self:getIsVisible() ~= (cual ~= nil) then
        self:setVisible(cual ~= nil)
        if cual then self:bringToTop() end
    end
end

function Boton:render()
    if not self.aviso then return end
    local m, a = Tema.margen, self.aviso.accion
    Tema.panel(self, Tema.TEX.tarjeta, 0, 0, self.width, self.height, dentro(self) and C.elegida or C.fondo, 1)
    Tema.dibujarIcono(self, Atender.ICONO[a.va], m, (self.height - Tema.iconoMini) / 2, Tema.iconoMini, C.acento)
    Tema.texto(self, Atender.etiqueta(a), m * 2 + Tema.iconoMini, (self.height - Tema.FH) / 2, self.width, C.texto)
end

function Boton:onMouseDown()
    self.pulsado = self.aviso
    return true
end
function Boton:onMouseUpOutside() self.pulsado = nil end

function Boton:onMouseUp()
    local a = self.pulsado
    self.pulsado = nil
    -- Mientras se pulsa puede haber entrado otro aviso y correr las filas.
    if a and self.aviso and self.aviso.texto == a.texto then
        Atender.hacer(a)
        Ventana.vigilar(LN.Canal.pedir("ajustes"))
    end
    return true
end

-- Vida ----------------------------------------------------------------------------------------------------------------

local function crear()
    local v, b = ISUIElement.new(Ventana, 0, 0, 10, 10), ISUIElement.new(Barra, 0, 0, 10, 10)
    local q = ISUIElement.new(Boton, 0, 0, 10, 10)
    v.avisos, v.filas, v.fondo, v.barra, v.boton, b.ventana, q.ventana = {}, {}, 0, b, q, v, v
    v:initialise()
    v:setWantMouseEvents(false)
    v:addToUIManager()
    b:initialise()
    b:addToUIManager()
    b:setVisible(false)
    q:initialise()
    q:addToUIManager()
    q:setVisible(false)
    Ventana.instancia = v
    ISLayoutManager.RegisterWindow("LosNuestros_Avisos", Ventana, v)
    return v
end

--- La llama LN_Entrada cada medio segundo. ajustes nil: no se muestra.
function Ventana.vigilar(ajustes)
    local v = Ventana.instancia
    local avisos = ajustes and ajustes.VentanaAvisos and LN.Canal.pedir("avisos")
    if not avisos then
        if v and v:getIsVisible() then
            v:setVisible(false)
            v.barra:setVisible(false)
            v.boton:setVisible(false)
            v.barra.pulsada = false
        end
        return
    end
    v = v or crear()
    v.fondo, v.fijada, v.conBotones = ajustes.AvisosOpacidad / 100, ajustes.AvisosFijar, ajustes.AvisosBotones
    v:componer(avisos, ajustes)
    if not v:getIsVisible() then v:setVisible(true) end
end

function Ventana:RestoreLayout(_, d)
    local x, borde = tonumber(d.x), tonumber(d.borde)
    if x and borde then self.x0, self.borde, self.abajo = x, borde, d.abajo == "si" end
end
function Ventana:SaveLayout(_, d)
    if self.borde then d.x, d.borde, d.abajo = self.x0, self.borde, self.abajo and "si" or "no" end
end

return Ventana
