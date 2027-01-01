-- Clic derecho en un vehículo entero o en el elevador de un taller: cortarlo con soplete para sacar materiales. Los quemados y
-- los chocados ya los corta el juego.

require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Menu"

local Menu = {}
LN.UI.MenuDesguace = Menu

local USOS = 10 -- Los que gasta el juego al cortar un vehículo quemado.

local function empezar(d)
    local r = LN.Canal.pedir("desguazar", d)
    if not (r and r.ok) then HaloTextHelper.addBadText(getSpecificPlayer(0), LN.UI.FilasComunidad.motivo(r and r.motivo or "rechazada")) end
end

-- Lo que hace falta y lo que llevas, como lo enseña el juego.
local function pide(tipo, hay, hacen)
    return " <LINE> <RGB:" .. (hay >= hacen and "1,1,1" or "1,0,0") .. "> " .. getItemNameFromFullType(tipo) .. " " .. hay .. "/" .. hacen
end

local function opcion(menu, clave, que, d, fn)
    local o = LN.UI.Menu.opcion(menu, "desguace", LN.T(clave), d, fn)
    local texto = LN.T(clave .. "_ayuda") .. " <LINE> " .. pide("Base.WeldingMask", que.mascara and 1 or 0, 1) .. pide("Base.BlowTorch", que.usos, USOS)
    if que.motivo then texto = texto .. " <LINE> <RGB:1,0,0> " .. LN.UI.FilasComunidad.motivo(que.motivo) end
    return LN.UI.Menu.explicar(o, texto, que.motivo ~= nil or not que.mascara or que.usos < USOS)
end

-- Se pierde para siempre: se pregunta antes.
local function preguntar(d)
    local w, h = getCore():getScreenWidth(), getCore():getScreenHeight()
    local v = ISModalDialog:new(w / 2 - 210, h / 2 - 80, 420, 160, LN.T("Desguace_Seguro", d.nombre), true, nil, function(_, boton)
        if boton.internal == "YES" then LN.intentar("Desguazar", empezar, { id = d.id }) end
    end)
    v:initialise()
    v:addToUIManager()
    LN.conEsc(v, v.destroy)
end

function Menu.coche(menu, v)
    if getSpecificPlayer(0):getVehicle() then return end
    local que = LN.Canal.pedir("desguace", { id = v:getId() })
    if not que then return end
    -- AdminOptions pone su opción en todos los vehículos, pero con los enteros no hace nada.
    local ajena = getTextOrNull("ContextMenu_RemoveVehicle")
    if ajena then menu:removeOptionByName(ajena) end
    opcion(menu, "Desguace_Coche", que, { id = v:getId(), nombre = que.nombre }, preguntar)
end

function Menu.elevador(menu, sq)
    local d = { x = sq:getX(), y = sq:getY(), z = sq:getZ() }
    local que = LN.Canal.pedir("desguace", d)
    if que then opcion(menu, "Desguace_Elevador", que, d, empezar) end
end

return Menu
