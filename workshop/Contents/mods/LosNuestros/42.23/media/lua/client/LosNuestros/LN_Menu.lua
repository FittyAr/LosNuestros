-- Lo que añadimos a los menús de clic derecho. Todo lleva su icono: nadie más llama a addOption (lo comprueba run.py).

require "LosNuestros/LN_Tema"
require "LosNuestros/LN_FilasComunidad"

local Tema = LN.Tema
local Menu = {}
LN.UI.Menu = Menu

--- Una opción con su icono. fn(d) al pulsarla. Devuelve la opción del juego.
function Menu.opcion(menu, icono, texto, d, fn)
    local o = menu:addOption(texto, d, fn)
    o.iconTexture, o.color = Tema.texturaIcono(icono), Tema.COLOR.acento
    return o
end

--- Explica la opción al pasar el ratón. apagada: se ve, pero no se puede pulsar.
function Menu.explicar(o, texto, apagada)
    local globo = ISWorldObjectContextMenu.addToolTip()
    globo.description = texto
    o.toolTip, o.notAvailable = globo, apagada == true
    if apagada then o.color = Tema.COLOR.apagado end
    return o
end

--- Una opción con ayuda o, si no se puede, con el motivo.
function Menu.conAyuda(menu, icono, texto, d, fn, ayuda, motivo)
    return Menu.explicar(Menu.opcion(menu, icono, texto, d, fn), motivo and LN.UI.FilasComunidad.motivo(motivo) or ayuda, motivo ~= nil)
end

--- Un submenú. Devuelve el menú en el que poner lo suyo.
function Menu.sub(menu, icono, texto)
    local sub = ISContextMenu:getNew(menu)
    menu:addSubMenu(Menu.opcion(menu, icono, texto), sub)
    return sub
end

--- Algo que está puesto o no.
function Menu.casilla(menu, texto, d, fn, si) return Menu.opcion(menu, si and "marcada" or "sinmarcar", texto, d, fn) end

return Menu
