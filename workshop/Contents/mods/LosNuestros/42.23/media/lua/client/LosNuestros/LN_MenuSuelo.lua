-- Clic derecho en el suelo o en un contenedor: guardias, aparcamientos, puntos de quema, refugio y dónde se sirve y se
-- guarda la comida hecha, sin pasar por el panel.

require "LosNuestros/LN_Canal"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_FilasObras"
require "LosNuestros/LN_Menu"
require "LosNuestros/LN_MenuDesguace"

local Menu = {}
LN.UI.MenuSuelo = Menu

local Comun = LN.UI.Menu
local LUGARES = { "servir", "quema", "refugio", "guardia", "aparcar" }
local ICONO = { guardia = "puesto" } -- Los demás se llaman como el lugar.

local function decir(texto) HaloTextHelper.addGoodText(getSpecificPlayer(0), texto) end

--- Pone un sitio y dice cómo ha ido. d: { cual, x, y, z }.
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

local function construir(o) LN.UI.FilasObras.marcar(o) end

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
    LN.UI.MenuDesguace.elevador(menu, sq)
    local x, y, z = sq:getX(), sq:getY(), sq:getZ()
    local que = LN.Canal.pedir("menulugar", { x = x, y = y, z = z })
    if not que then return end
    local sub = Comun.sub(menu, "integrantes", LN.T("Panel_Titulo"))
    for _, c in ipairs(que.despensas) do
        Comun.opcion(sub, c.si and "quitar" or "catcomida", LN.T(c.si and "Despensa_Quitar" or "Despensa_Poner", c.nombre), { x = x, y = y, z = z, n = c.n, c = c.c, si = not c.si }, despensa)
    end
    for _, cual in ipairs(LUGARES) do
        local n = que[cual]
        if n then Comun.opcion(sub, "quitar", LN.T("Lugar_Quitar_" .. cual), { cual = cual, n = n ~= true and n or nil }, quitar)
        elseif cual == "quema" and que.quemaCerca then Comun.opcion(sub, "quema", LN.T("Lugar_Mover_quema"), { cual = cual, mueve = que.quemaCerca, x = x, y = y, z = z }, elegir)
        elseif cual ~= "servir" or que.mesa then Comun.opcion(sub, ICONO[cual] or cual, LN.T("Lugar_Poner_" .. cual), { cual = cual, x = x, y = y, z = z }, elegir) end
    end
    local obras = LN.Canal.pedir("obras") or {}
    if #obras == 0 then return end
    local otro = Comun.sub(sub, "obras", LN.T("Obra_Construir"))
    for _, g in ipairs(LN.UI.FilasObras.grupos(obras)) do
        local de = Comun.sub(otro, g.icono, g.nombre)
        for _, o in ipairs(g.lista) do Comun.opcion(de, g.icono, LN.T("Obra_" .. o.id), o, construir) end
    end
end

Events.OnFillWorldObjectContextMenu.Add(function(...) LN.intentar("Menu del suelo", Menu.llenar, ...) end)

return Menu
