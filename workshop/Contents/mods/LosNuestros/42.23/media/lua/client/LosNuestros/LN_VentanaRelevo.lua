-- Al morir: elegir con quién de los tuyos se sigue. Empieza como un solo botón, encima de los del juego.

require "ISUI/ISUIElement"
require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Componentes"
require "LosNuestros/LN_FilasComunidad"

local Tema = LN.Tema
local C = Tema.COLOR
local Ventana = ISUIElement:derive("LN_VentanaRelevo")
LN.VentanaRelevo = Ventana

local FILAS, ESPERA = 5, 3 -- Segundos: los mismos que tardan en salir los botones del juego.

function Ventana:new()
    Tema.medir()
    local o = ISUIElement.new(self, 0, 0, 10, 10)
    o.nace, o.gente, o.abierta = getTimestamp(), {}, false
    return o
end

function Ventana:createChildren()
    self.lista = LN.UI.Lista.crear(self, Tema.filaPersona)
    self.abrir = LN.UI.Boton:new("relevo", LN.T("Relevo_Abrir"), function() self:desplegar(true) end)
    self.seguir = LN.UI.Boton:new("relevo", LN.T("Relevo_Seguir"), function() self:confirmar() end)
    self.volver = LN.UI.Boton:new("anterior", LN.T("Trato_menosmios"), function() self:desplegar(false) end)
    self.abrir.activo, self.seguir.activo = true, true
    for _, b in ipairs({ self.abrir, self.seguir, self.volver }) do self:addChild(b) end
end

function Ventana:desplegar(si)
    self.abierta, self.mensaje = si, nil
    if si then self:actualizar() end
    self:colocar()
end

function Ventana:actualizar()
    local r = LN.Canal.pedir("relevo")
    self.gente = r and r.gente or {}
    if self.elegida == nil and self.gente[1] then self.elegida = self.gente[1].id end
    self.lista:setDataSource(LN.UI.FilasComunidad.personas(self.gente, { [self.elegida or 0] = true }, function(id)
        self.elegida = id
        self:actualizar()
    end), true)
end

--- Centrada, encima de los botones del juego.
function Ventana:colocar()
    local m, muerte = Tema.margen, ISPostDeathUI.instance[0]
    local suelo = (muerte and muerte:getY() or getCore():getScreenHeight() * 0.8) - m * 2
    local w, h = self.abrir.width + m * 2, Tema.filaOrden + m * 2
    if self.abierta then
        w = Tema.FH * 28
        local filas = math.max(1, math.min(FILAS, #self.gente))
        self.listaY = Tema.filaOrden + Tema.FH * 2 + m * 3
        h = self.listaY + filas * (Tema.filaPersona + Tema.hueco) + Tema.filaOrden + m * 3
        LN.UI.Lista.colocar(self.lista, m, self.listaY, w - m * 2, filas * (Tema.filaPersona + Tema.hueco))
        self.volver:setX(m)
        self.volver:setY(h - m - Tema.filaOrden)
        self.seguir:setX(w - m - self.seguir.width)
        self.seguir:setY(h - m - Tema.filaOrden)
    else
        self.abrir:setX(m)
        self.abrir:setY(m)
    end
    self.lista:setVisible(self.abierta)
    self.seguir:setVisible(self.abierta)
    self.volver:setVisible(self.abierta)
    self.abrir:setVisible(not self.abierta)
    self:setWidth(w)
    self:setHeight(h)
    self:setX(math.floor((getCore():getScreenWidth() - w) / 2))
    self:setY(math.max(0, math.floor(suelo - h)))
end

--- El mismo camino que sigue el juego al terminar de crear un personaje.
function Ventana:confirmar()
    if not self.elegida then return end
    local r = LN.Canal.pedir("relevar", { id = self.elegida })
    if not (r and r.ok) then
        self.mensaje, self.elegida = LN.T("Relevo_No"), nil
        return self:actualizar()
    end
    Ventana.quitar()
    setGameSpeed(1)
    local muerte = ISPostDeathUI.instance[0]
    if muerte then
        muerte:removeFromUIManager()
        ISPostDeathUI.instance[0] = nil
    end
    setPlayerMouse(nil)
end

function Ventana:prerender()
    Tema.panel(self, Tema.TEX.ventana, 0, 0, self.width, self.height, C.fondo, 0.95)
end

function Ventana:render()
    if not self.abierta then return end
    local m = Tema.margen
    Tema.dibujarIcono(self, "relevo", m * 2, m + (Tema.filaOrden - Tema.icono) / 2, Tema.icono, C.acento)
    Tema.texto(self, LN.T("Relevo_Titulo"), m * 3 + Tema.icono, m + (Tema.filaOrden - Tema.FH) / 2, self.width - m * 5, C.texto)
    Tema.parrafo(self, self.mensaje or LN.T("Relevo_Ayuda"), m * 2, Tema.filaOrden + m, self.width - m * 4, self.mensaje and C.mal or C.tenue, 2)
end

function Ventana:onMouseDown() return true end
function Ventana:onMouseUp() return true end

function Ventana.quitar()
    if not Ventana.instancia then return end
    Ventana.instancia:removeFromUIManager()
    Ventana.instancia = nil
end

--- Aparece a la vez que los botones del juego, si hay con quién seguir.
function Ventana.vigilar()
    local v = Ventana.instancia
    if not v then return end
    local muerte = ISPostDeathUI.instance[0]
    if not muerte or CoopCharacterCreation.instance then v:setVisible(false) return end
    local toca = getTimestamp() > v.nace + ESPERA
    if toca and not v:getIsVisible() then
        v:colocar()
        v:setVisible(true)
        v:bringToTop()
    end
end

local function alMorir(jugador)
    -- Con mando, el juego crea el personaje por otro camino.
    if jugador:getPlayerNum() ~= 0 or (JoypadState and JoypadState.players[1]) or not LN.Canal.pedir("relevo") then return end
    Ventana.quitar()
    local v = Ventana:new()
    v:initialise()
    v:addToUIManager()
    v:setAlwaysOnTop(true)
    v:setVisible(false)
    Ventana.instancia = v
end

Events.OnPlayerDeath.Add(function(jugador) LN.intentar("Ofrecer el relevo", alMorir, jugador) end)
Events.OnCreatePlayer.Add(function(n) if n == 0 then LN.intentar("Fin del relevo", Ventana.quitar) end end)
Events.OnTick.Add(function() LN.cada("Ventana del relevo", Ventana.vigilar) end)

return Ventana
