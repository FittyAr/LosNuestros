-- Clic derecho en el suelo o en un contenedor: guardias, aparcamientos, puntos de quema, refugio y dónde se deja la comida
-- hecha, sin pasar por el panel.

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

local function despensa(d) if LN.Canal.pedir("despensa", d) then decir(LN.T(d.si and "Despensa_Puesta" or "Lugar_Quitado")) end end

-- La casilla en la que se hizo clic; si se pulsó un contenedor, la suya.
local function casilla(objetos)
    for _, o in ipairs(objetos) do
        if o.getContainerCount and o:getContainerCount() > 0 and o:getSquare() then return o:getSquare() end
    end
    return objetos[1]:getSquare()
end

function Menu.llenar(jugador, menu, objetos, prueba)
    if prueba or jugador ~= 0 or not objetos[1] then return end
    local sq = casilla(objetos)
    if not sq then return end
    local x, y, z = sq:getX(), sq:getY(), sq:getZ()
    local que = LN.Canal.pedir("menulugar", { x = x, y = y, z = z })
    if not que then return end
    local sub = ISContextMenu:getNew(menu)
    menu:addSubMenu(menu:addOption(LN.T("Panel_Titulo")), sub)
    for _, c in ipairs(que.despensas) do
        sub:addOption(LN.T(c.si and "Despensa_Quitar" or "Despensa_Poner", c.nombre), { x = x, y = y, z = z, n = c.n, c = c.c, si = not c.si }, despensa)
    end
    if que.quema then sub:addOption(LN.T("Lugar_Quitar_quema"), { cual = "quema", n = que.quema }, quitar)
    else sub:addOption(LN.T("Lugar_Poner_quema"), { cual = "quema", x = x, y = y, z = z }, elegir) end
    if que.refugio then sub:addOption(LN.T("Lugar_Quitar_refugio"), { cual = "refugio" }, quitar)
    else sub:addOption(LN.T("Lugar_Poner_refugio"), { cual = "refugio", x = x, y = y, z = z }, elegir) end
    if que.guardia then sub:addOption(LN.T("Lugar_Quitar_guardia"), { cual = "guardia", n = que.guardia }, quitar)
    else sub:addOption(LN.T("Lugar_Poner_guardia"), { cual = "guardia", x = x, y = y, z = z }, elegir) end
    if que.aparcar then sub:addOption(LN.T("Lugar_Quitar_aparcar"), { cual = "aparcar", n = que.aparcar }, quitar)
    else sub:addOption(LN.T("Lugar_Poner_aparcar"), { cual = "aparcar", x = x, y = y, z = z }, elegir) end
end

Events.OnFillWorldObjectContextMenu.Add(function(...) LN.intentar("Menu del suelo", Menu.llenar, ...) end)

return Menu
