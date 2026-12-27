-- Formas de abrir el panel: tecla y botón en pantalla.

require "PZAPI/ModOptions"
require "ISUI/ISLayoutManager"
require "LosNuestros/LN_Panel"
require "LosNuestros/LN_Aviso"

local opciones = PZAPI.ModOptions:create(LN.ID, LN.T("Panel_Titulo"))
opciones:addDescription(LN.T("Tecla_Descripcion"))
local tecla = opciones:addKeyBind("panel", LN.T("Tecla_Panel"), Keyboard.KEY_F7, LN.T("Tecla_Panel_ayuda"))

local function alPulsarTecla(k)
    if k == 0 or k ~= tecla:getValue() then return end
    local j = getSpecificPlayer(0)
    if not j or j:isDead() then return end
    LN.intentar("Abrir el panel", LN.Panel.alternar)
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
        if self.pulsado and not self.movido then LN.intentar("Abrir el panel", LN.Panel.alternar) end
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

local boton, proxima = nil, 0

-- El ajuste puede cambiar durante la partida: se mira una vez por segundo.
local function vigilarBoton()
    local ahora = getTimestampMs()
    if ahora < proxima then return end
    proxima = ahora + 1000
    local j = getSpecificPlayer(0)
    local ajustes = j and not j:isDead() and LN.Canal.pedir("ajustes")
    local toca = ajustes and ajustes.BotonPantalla and LN.Canal.pedir("listo") == true
    if toca and not boton then
        LN.Tema.medir()
        crearFlotante()
        local lado = math.floor(LN.Tema.FH * 2.6)
        boton = Flotante:new(math.floor(LN.Tema.FH * 6), 12, lado, LN.Tema.texturaIcono("integrantes"), nil, nil)
        boton:initialise()
        boton:addToUIManager()
        ISLayoutManager.RegisterWindow("LosNuestros_Boton", Flotante, boton)
    end
    if boton and boton:getIsVisible() ~= (toca and true or false) then boton:setVisible(toca and true or false) end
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
            Events.OnTick.Add(function() LN.intentar("Boton en pantalla", vigilarBoton) end)
        end
    end
    Events.OnTick.Add(primerTick)
end)
