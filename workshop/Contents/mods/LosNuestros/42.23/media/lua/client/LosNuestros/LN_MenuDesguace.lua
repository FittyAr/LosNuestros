-- Cortar con soplete para sacar materiales: un vehículo entero, desde su rueda, o el elevador de un taller, con clic derecho.
-- Los quemados y los chocados ya los corta el juego.

require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Menu"
require "LosNuestros/LN_Rueda"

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

-- Es de los tuyos y se pierde para siempre: se pregunta antes.
local function preguntar(d)
    local w, h = getCore():getScreenWidth(), getCore():getScreenHeight()
    local v = ISModalDialog:new(w / 2 - 210, h / 2 - 80, 420, 160, LN.T("Desguace_Seguro", d.nombre), true, nil, function(_, boton)
        if boton.internal == "YES" then LN.intentar("Desguazar", empezar, { id = d.id, seguro = true }) end
    end)
    v:initialise()
    v:addToUIManager()
    LN.conEsc(v, v.destroy)
end

--- Uno marcado como vuestro pide confirmación; los demás se cortan sin preguntar.
function Menu.coche(lista, v)
    if getSpecificPlayer(0):getVehicle() then return end
    local que = LN.Canal.pedir("desguace", { id = v:getId() })
    if not que then return end
    local motivo = que.motivo or (not que.mascara or que.usos < USOS) and "sinSoplete" or nil
    LN.UI.Rueda.opcion(lista, "desguace", LN.T("Desguace_Coche"), { id = v:getId(), nombre = que.nombre }, que.marcado and preguntar or empezar, motivo)
end

-- AdminOptions pone su opción en todos los vehículos, pero con los enteros no hace nada.
local function quitarAjena(jugador, menu, _, prueba)
    local ajena = not prueba and jugador == 0 and getTextOrNull("ContextMenu_RemoveVehicle")
    local v = ajena and IsoObjectPicker.Instance:PickVehicle(getMouseXScaled(), getMouseYScaled())
    if v and LN.Canal.pedir("desguace", { id = v:getId() }) then menu:removeOptionByName(ajena) end
end
Events.OnFillWorldObjectContextMenu.Add(function(...) LN.intentar("Menu del desguace", quitarAjena, ...) end)

function Menu.elevador(menu, sq)
    local d = { x = sq:getX(), y = sq:getY(), z = sq:getZ() }
    local que = LN.Canal.pedir("desguace", d)
    if que then opcion(menu, "Desguace_Elevador", que, d, empezar) end
end

return Menu
