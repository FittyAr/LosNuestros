-- Teclas, botón del panel y vigilancia de lo que está siempre en pantalla.

require "PZAPI/ModOptions"
require "ISUI/ISLayoutManager"
require "LosNuestros/LN_Silencio"
require "LosNuestros/LN_Panel"
require "LosNuestros/LN_Mapa"
require "LosNuestros/LN_VentanaTrato"
require "LosNuestros/LN_VentanaRelevo"
require "LosNuestros/LN_Pestana"
require "LosNuestros/LN_VentanaAvisos"
require "LosNuestros/LN_Marcas"
require "LosNuestros/LN_Fantasmas"
require "LosNuestros/LN_MenuObras"
require "LosNuestros/LN_Aviso"
require "LosNuestros/LN_Marcador"
require "LosNuestros/LN_Camara"
require "LosNuestros/LN_Piloto"
require "LosNuestros/LN_MenuSuelo"
require "LosNuestros/LN_RuedaCoche"
require "LosNuestros/LN_MenuOcio"
require "LosNuestros/LN_CanalBase"
require "LosNuestros/LN_Accesorios"

local opciones = PZAPI.ModOptions:create(LN.ID, LN.T("Panel_Titulo"))
opciones:addDescription(LN.T("Tecla_Descripcion"))
local tecla = opciones:addKeyBind("panel", LN.T("Tecla_Panel"), Keyboard.KEY_F7, LN.T("Tecla_Panel_ayuda"))

-- Bloq Mayus: junto a WASD y sin uso en el juego.
local teclaTrato = opciones:addKeyBind("encuentro", LN.T("Tecla_Encuentro"), Keyboard.KEY_CAPITAL or 58, LN.T("Tecla_Encuentro_ayuda"))

local teclaConducta = opciones:addKeyBind("conducta", LN.T("Tecla_Conducta"), Keyboard.KEY_F9, LN.T("Tecla_Conducta_ayuda"))

local teclaVista = opciones:addKeyBind("vista", LN.T("Tecla_Vista"), Keyboard.KEY_HOME, LN.T("Tecla_Vista_ayuda"))

-- Para que la guía nombre las teclas que de verdad están puestas.
local BLOQ_MAYUS = 58 -- El juego la llama CAPITAL.
local function nombreDe(t)
    return function()
        local k = t:getValue()
        return k == BLOQ_MAYUS and LN.T("Tecla_BloqMayus") or getKeyName(k)
    end
end
LN.UI.teclas = { panel = nombreDe(tecla), encuentro = nombreDe(teclaTrato), conducta = nombreDe(teclaConducta), vista = nombreDe(teclaVista) }

local function alPulsarTecla(k)
    if k == 0 then return end
    local j = getSpecificPlayer(0)
    if not j or j:isDead() then return end
    if k == tecla:getValue() then LN.intentar("Abrir el panel", LN.Panel.alternar)
    elseif k == teclaTrato:getValue() then LN.intentar("Abrir encuentros", LN.VentanaTrato.alternar)
    elseif k == teclaConducta:getValue() then LN.intentar("Cambiar conducta", LN.Pestana.rotarConducta)
    elseif k == teclaVista:getValue() then LN.intentar("Vista libre", LN.Camara.alternar) end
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

local boton, proxima = nil, 0

-- El ajuste puede cambiar durante la partida y la gente va y viene: se mira cada medio segundo.
local function vigilar()
    local ahora = getTimestampMs()
    if ahora < proxima then return end
    proxima = ahora + 500
    local j = getSpecificPlayer(0)
    local ajustes = j and not j:isDead() and LN.Canal.pedir("listo") == true and LN.Canal.pedir("ajustes") or nil
    LN.Tema.medir()
    local conBoton = ajustes ~= nil and ajustes.BotonPantalla == true
    if conBoton and not boton then
        boton = nuevoBoton("Boton", math.floor(LN.Tema.FH * 6), "integrantes", LN.Panel.alternar)
    end
    mostrar(boton, conBoton)
    LN.cada("Pestana", LN.Pestana.vigilar, ajustes)
    LN.cada("Ventana de avisos", LN.VentanaAvisos.vigilar, ajustes)
    LN.Marcas.vigilar(ajustes)
    LN.Fantasmas.vigilar(ajustes)
    LN.MenuObras.vigilar(ajustes)
    LN.Camara.vigilar(ajustes)
    LN.cada("Autonomia", LN.Piloto.vigilar, ajustes)
    local v = LN.VentanaTrato.instancia
    if v and ajustes then v.opacidad = ajustes.OpacidadRapidas / 100 end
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
            Events.OnTick.Add(function() LN.cada("Interfaz en pantalla", vigilar) end)
            Events.OnTick.Add(LN.Camara.enMarcha)
            Events.OnKeyStartPressed.Add(LN.Piloto.tocar)
            Events.OnMouseDown.Add(function() LN.Piloto.tocar() end)
            Events.OnRightMouseDown.Add(function() LN.Piloto.tocar() end)
            Events.OnTickEvenPaused.Add(LN.Camara.siempre)
            -- Antes que las ventanas: los iconos quedan sobre el mundo y debajo de ellas.
            Events.OnPreUIDraw.Add(function() LN.cada("Obras y sitios en el escenario", LN.Fantasmas.dibujar) end)
            Events.OnPreUIDraw.Add(function() LN.cada("Iconos de estado", LN.Marcas.dibujar) end)
        end
    end
    Events.OnTick.Add(primerTick)
end)
