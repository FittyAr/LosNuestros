-- Lo que la autonomía de tu personaje necesita saber de la pantalla: si las teclas son de la vista libre, cuánto hace que no tocas nada y si
-- lo estás moviendo. Decide LN_Autonomia; aquí solo se le pregunta y se guarda la respuesta para la barra de la vista libre.

require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Camara"

local Piloto = { estado = nil }
LN.Piloto = Piloto

local ultimo, mx, my, mueve = nil, nil, nil, false

local function deMover(k)
    return k == getCore():getKey(KeybindId.FORWARD) or k == getCore():getKey(KeybindId.BACKWARD) or k == getCore():getKey(KeybindId.LEFT) or k == getCore():getKey(KeybindId.RIGHT)
end

--- Al pulsar una tecla o un botón del ratón.
function Piloto.tocar(k)
    ultimo = getTimestampMs()
    if k and deMover(k) then mueve = true end
end

--- La llama LN_Entrada cada medio segundo.
function Piloto.vigilar(ajustes)
    if not ajustes then
        Piloto.estado, ultimo = nil, nil
        return
    end
    local ahora, x, y = getTimestampMs(), getMouseX(), getMouseY()
    if x ~= mx or y ~= my then ultimo = ahora end
    mx, my, ultimo = x, y, ultimo or ahora
    local anda = mueve or isKeyDown(KeybindId.FORWARD) or isKeyDown(KeybindId.BACKWARD) or isKeyDown(KeybindId.LEFT) or isKeyDown(KeybindId.RIGHT)
    if anda then ultimo = ahora end
    mueve = false
    Piloto.estado = LN.Canal.pedir("autonomia", { vista = LN.Camara.libre(), quieto = ahora - ultimo, mueve = anda })
end

function Piloto.alternar() LN.Canal.pedir("autonomia", { que = "alternar" }) end
function Piloto.saltar() LN.Canal.pedir("autonomia", { que = "saltar" }) end

return Piloto
