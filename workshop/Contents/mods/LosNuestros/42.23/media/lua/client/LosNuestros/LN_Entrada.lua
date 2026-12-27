-- Formas de abrir el panel y la ventana de encuentros: teclas y botones en pantalla.

require "PZAPI/ModOptions"
require "ISUI/ISLayoutManager"
require "LosNuestros/LN_Panel"
require "LosNuestros/LN_VentanaTrato"
require "LosNuestros/LN_Aviso"

local opciones = PZAPI.ModOptions:create(LN.ID, LN.T("Panel_Titulo"))
opciones:addDescription(LN.T("Tecla_Descripcion"))
local tecla = opciones:addKeyBind("panel", LN.T("Tecla_Panel"), Keyboard.KEY_F7, LN.T("Tecla_Panel_ayuda"))

-- Bloq Mayus: junto a WASD y sin uso en el juego.
local teclaTrato = opciones:addKeyBind("encuentro", LN.T("Tecla_Encuentro"), Keyboard.KEY_CAPITAL or 58, LN.T("Tecla_Encuentro_ayuda"))

local function alPulsarTecla(k)
    if k == 0 then return end
    local j = getSpecificPlayer(0)
    if not j or j:isDead() then return end
    if k == tecla:getValue() then LN.intentar("Abrir el panel", LN.Panel.alternar)
    elseif k == teclaTrato:getValue() then LN.intentar("Abrir encuentros", LN.VentanaTrato.alternar) end
end

-- Botón de NeatUI que se puede arrastrar.
local Flotante = nil
local MOVER = 5

local function crearFlotante()
    Flotante = NI_SquareButton:derive("LN_Flotante")
    function Flotante:onMouseDown(x, y)
        self.pulsado, self.movido = true, false
        self.px, self.py = getMouseX(), getMouseY()
        self.ox, self.oy = x, y
        return true
    end
    function Flotante:arrastrar()
        if not self.pulsado then return end
        local mx, my = getMouseX(), getMouseY()
        if not self.movido and math.abs(mx - self.px) + math.abs(my - self.py) < MOVER then return end
        self.movido = true
        self:setX(math.max(0, math.min(getCore():getScreenWidth() - self.width, mx - self.ox)))
        self:setY(math.max(0, math.min(getCore():getScreenHeight() - self.height, my - self.oy)))
    end
    function Flotante:onMouseMove() self:arrastrar() end
    function Flotante:onMouseMoveOutside() self:arrastrar() end
    function Flotante:onMouseUp()
        if self.pulsado and not self.movido then LN.intentar("Boton en pantalla", self.alPulsar) end
        self.pulsado = false
        return true
    end
    function Flotante:onMouseUpOutside() self.pulsado = false end
    function Flotante:RestoreLayout(_, d)
        local x, y = tonumber(d.x), tonumber(d.y)
        if x and y then
            self:setX(math.min(x, getCore():getScreenWidth() - self.width))
            self:setY(math.min(y, getCore():getScreenHeight() - self.height))
        end
    end
    function Flotante:SaveLayout(_, d) d.x, d.y = self:getX(), self:getY() end
end

local function nuevoBoton(nombre, x, icono, alPulsar)
    if not Flotante then crearFlotante() end
    local lado = math.floor(LN.Tema.FH * 2.6)
    local b = Flotante:new(x, 12, lado, LN.Tema.texturaIcono(icono), nil, nil)
    b.alPulsar = alPulsar
    b:initialise()
    b:addToUIManager()
    ISLayoutManager.RegisterWindow("LosNuestros_" .. nombre, Flotante, b)
    return b
end

local function mostrar(b, si)
    if b and b:getIsVisible() ~= si then b:setVisible(si) end
end

local boton, botonTrato, proxima = nil, nil, 0

-- El ajuste puede cambiar durante la partida y la gente va y viene: se mira cada medio segundo.
local function vigilarBotones()
    local ahora = getTimestampMs()
    if ahora < proxima then return end
    proxima = ahora + 500
    local j = getSpecificPlayer(0)
    local ajustes = j and not j:isDead() and LN.Canal.pedir("listo") == true and LN.Canal.pedir("ajustes") or {}
    LN.Tema.medir()
    if ajustes.BotonPantalla and not boton then
        boton = nuevoBoton("Boton", math.floor(LN.Tema.FH * 6), "integrantes", LN.Panel.alternar)
    end
    mostrar(boton, ajustes.BotonPantalla == true)
    local r = ajustes.AvisoEncuentro and LN.Canal.pedir("resumen") or nil
    local hay = r ~= nil and r.hay > 0
    if hay and not botonTrato then
        botonTrato = nuevoBoton("BotonTrato", math.floor(LN.Tema.FH * 9), "encuentro", LN.VentanaTrato.alternar)
        botonTrato:setActiveColor(0.78, 0.24, 0.18)
    end
    mostrar(botonTrato, hay)
    if hay then botonTrato:setActive(r.enemigos) end
end

Events.OnKeyPressed.Add(alPulsarTecla)

local vigilando = false
Events.OnGameStart.Add(function()
    -- Se espera un instante a que la lógica de la partida haya revisado los mods.
    local function primerTick()
        Events.OnTick.Remove(primerTick)
        LN.intentar("Aviso de dependencias", LN.Aviso.mostrar)
        if not vigilando and LN.Canal.pedir("listo") == true then
            vigilando = true
            Events.OnTick.Add(function() LN.intentar("Botones en pantalla", vigilarBotones) end)
        end
    end
    Events.OnTick.Add(primerTick)
end)
