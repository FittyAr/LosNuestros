-- Mantener la tecla de interactuar junto a un carro lo toma; mantenerla otra vez lo deja. Un toque corto sigue
-- siendo del juego (puertas, ventanas). Se usa la tecla que el jugador tenga puesta en «Interactuar».

require "LosNuestrosCarros/LNC_Nucleo"

local Tecla = {}
LNC.Tecla = Tecla

local ALCANCE = 1.8
local desde = nil -- Cuándo se pulsó; false si ya se hizo algo con esta pulsación.

local function ocupado(jugador)
    if not jugador or jugador:isDead() or jugador:getVehicle() or jugador:isAsleep() then return true end
    if isGamePaused() or not UnifiedCarts.canHandle(jugador) then return true end
    if jugador:isClimbing() or jugador:isAiming() then return true end
    local chat = ISChat and ISChat.instance and ISChat.instance.textEntry
    return chat ~= nil and chat:isFocused() == true
end

--- Toma o deja. Devuelve true si había algo que hacer.
function Tecla.usar(jugador)
    local carro = LNC.enManos(jugador)
    if carro then
        UnifiedCarts.Client.dropHeldCart(jugador, carro)
        return true
    end
    -- A mitad de otra cosa (curarse, comer) no se le quita de las manos.
    if jugador:hasTimedActions() then return false end
    local aqui = function(_, o) return LNC.alcanza(jugador, o) end
    local o = LNC.buscar(jugador:getX(), jugador:getY(), jugador:getZ(), ALCANCE, aqui)
    if not o then return false end
    UnifiedCarts.Client.worldTake(jugador, o, UnifiedCarts.supportsMode(o:getItem(), "push") and "push" or nil)
    return true
end

local function esInteractuar(tecla) return getCore():isKey("Interact", tecla) end

local function alPulsar(tecla)
    if esInteractuar(tecla) then desde = getTimestampMs() end
end

local function alMantener(tecla)
    if not desde or not esInteractuar(tecla) or getTimestampMs() - desde < LNC.valor("EsperaTecla") then return end
    desde = false
    local jugador = getPlayer()
    if LNC.valor("TeclaInteractuar") and LNC.listo() and not ocupado(jugador) then Tecla.usar(jugador) end
end

Events.OnKeyStartPressed.Add(function(t) LNC.intentar("Pulsar la tecla", alPulsar, t) end)
Events.OnKeyKeepPressed.Add(function(t) LNC.intentar("Mantener la tecla", alMantener, t) end)

return Tecla
