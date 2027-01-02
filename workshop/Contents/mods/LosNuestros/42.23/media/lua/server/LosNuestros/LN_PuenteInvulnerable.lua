-- Adaptador, parte del modo dios: LOS resta cada bala de una persona a la salud y mira en el acto si has muerto. Los menús
-- de trucos curan una vez por fotograma, y desde la 42.23 el juego ya no guarda el modo dios de un jugador normal, así que
-- un tiro bueno mataba antes de la cura. Con el modo dios encendido, esas balas no te quitan nada.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente

--- Si el jugador tiene el modo dios puesto: el del juego, el de Cheat Menu (CheatMenuSP) o el de Cheat Menu Reborn.
function Puente.enModoDios(jugador)
    if jugador.isGodMod and jugador:isGodMod() then return true end
    -- Lo de CheatMenuSP va en la ficha del personaje: sin el mod cargado, lo que quedó guardado no cuenta.
    local trucos = CheatMenuSP and jugador:getModData().CheatMenu
    if type(trucos) == "table" and trucos.toggle_god == true then return true end
    return CMR ~= nil and type(CMR.state) == "table" and CMR.state.godMode == true
end

--- Una sola vez, al empezar la partida.
function Puente.respetarModoDios()
    local B = LastOnesStanding.BulletHit
    if B.lnModoDios then return end
    B.lnModoDios = true
    local antes = B.npcShot
    function B.npcShot(quien, a, ...)
        -- true: el tiro está resuelto. Con false, LOS pegaría por el camino del juego.
        if a ~= nil and a == getSpecificPlayer(0) and Puente.enModoDios(a) then return true end
        return antes(quien, a, ...)
    end
end

return Puente
