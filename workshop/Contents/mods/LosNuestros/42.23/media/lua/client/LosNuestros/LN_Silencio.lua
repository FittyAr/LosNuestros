-- Classic Bows escribe tres líneas de depuración en el registro cada vez que el juego pregunta si algo cabe en un carcaj, y lo
-- pregunta por todo lo que hay a la vista: cientos de escrituras en un fotograma. Responde lo mismo, sin escribir.
-- Va en client y al cargar: el juego se guarda la función la primera vez que la usa.

require "LosNuestros/LN_Nucleo"

local Silencio = {}
LN.Silencio = Silencio

local function nada() end

--- La misma función, sin nada de lo que escriba. Si falla, lo escrito vuelve a verse antes de que se sepa.
function Silencio.envolver(fn)
    return function(...)
        local escribir = print
        _G.print = nada
        local ok, r = pcall(fn, ...)
        _G.print = escribir
        if not ok then error(r) end
        return r
    end
end

if AcceptQuiverItem then
    require "SimpleBows_QuiverFilter" -- La de client sustituye a la de shared: tiene que estar ya.
    _G.AcceptQuiverItem = Silencio.envolver(AcceptQuiverItem)
end

return Silencio
