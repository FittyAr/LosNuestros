-- Esc cierra nuestras ventanas antes de que el juego abra su menú. Lo fijo (pestaña, avisos, marcas) no lo usa. Sirve también
-- para las ventanas del juego y de LOS que abrimos nosotros: por eso no depende de la interfaz.

require "LosNuestros/LN_Nucleo"

--- cerrar(ventana) la cierra. Con algo en la mano, Esc es para soltarlo.
function LN.conEsc(ventana, cerrar)
    function ventana:isKeyConsumed(tecla)
        return tecla == Keyboard.KEY_ESCAPE and self:getIsVisible() and not getCell():getDrag(0)
    end
    function ventana:onKeyRelease(tecla)
        if self:isKeyConsumed(tecla) then LN.intentar("Cerrar con Esc", cerrar, self) end
    end
    ventana:setWantKeyEvents(true)
end
