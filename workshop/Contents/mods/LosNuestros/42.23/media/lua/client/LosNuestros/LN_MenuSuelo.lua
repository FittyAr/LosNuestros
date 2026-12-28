-- Clic derecho en el suelo: puntos de quema y dónde refugiarse, sin pasar por el panel.

require "LosNuestros/LN_Canal"
require "LosNuestros/LN_FilasComunidad"

local Menu = {}
LN.UI.MenuSuelo = Menu

local function decir(texto) HaloTextHelper.addGoodText(getSpecificPlayer(0), texto) end

--- Pone un sitio y dice cómo ha ido. d: { cual, x, y, z }; sin casilla, donde está el jugador.
function Menu.poner(d)
    local r = LN.Canal.pedir("lugar", d) or { ok = false, motivo = "noDisponible" }
    local motivo = r.motivo and LN.UI.FilasComunidad.motivo(r.motivo)
    return r.ok, motivo or LN.T("Lugar_Puesto_" .. d.cual)
end

local function elegir(d)
    local _, texto = Menu.poner(d)
    decir(texto)
end

local function quitar(d) if LN.Canal.pedir("quitarlugar", d) then decir(LN.T("Lugar_Quitado")) end end

function Menu.llenar(jugador, menu, objetos, prueba)
    if prueba or jugador ~= 0 or not objetos[1] then return end
    local sq = objetos[1]:getSquare()
    if not sq then return end
    local x, y, z = sq:getX(), sq:getY(), sq:getZ()
    local que = LN.Canal.pedir("menulugar", { x = x, y = y, z = z })
    if not que then return end
    local sub = ISContextMenu:getNew(menu)
    menu:addSubMenu(menu:addOption(LN.T("Panel_Titulo")), sub)
    if que.quema then sub:addOption(LN.T("Lugar_Quitar_quema"), { cual = "quema", n = que.quema }, quitar)
    else sub:addOption(LN.T("Lugar_Poner_quema"), { cual = "quema", x = x, y = y, z = z }, elegir) end
    if que.refugio then sub:addOption(LN.T("Lugar_Quitar_refugio"), { cual = "refugio" }, quitar)
    else sub:addOption(LN.T("Lugar_Poner_refugio"), { cual = "refugio", x = x, y = y, z = z }, elegir) end
end

Events.OnFillWorldObjectContextMenu.Add(function(...) LN.intentar("Menu del suelo", Menu.llenar, ...) end)

return Menu
