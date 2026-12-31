-- Clic derecho en un vehículo: de quién es, quién puede llevarlo y mandar a alguien a la base en él.

require "LosNuestros/LN_Canal"
require "LosNuestros/LN_FilasComunidad"

local Menu = {}
LN.UI.MenuCoche = Menu

local function decir(texto, mal)
    local yo = getSpecificPlayer(0)
    if mal then HaloTextHelper.addBadText(yo, texto) else HaloTextHelper.addGoodText(yo, texto) end
end

local function vehiculo(jugador)
    local yo = getSpecificPlayer(jugador)
    if yo:getVehicle() then return yo:getVehicle() end
    if JoypadState.players[jugador + 1] then return ISVehicleMenu.getVehicleToInteractWith(yo) end
    return IsoObjectPicker.Instance:PickVehicle(getMouseXScaled(), getMouseYScaled())
end

local function marcar(d)
    if LN.Canal.pedir("marcarvehiculo", d) then decir(LN.T("Vehiculo_Hecho")) else decir(LN.T("Motivo_sinCoche"), true) end
end

local function enderezar(d) if LN.Canal.pedir("enderezar", d) then decir(LN.T("Vehiculo_Enderezado")) end end

local function volver(d)
    local r = LN.Canal.pedir("volveren", d)
    if not r or not r.ok then return decir(LN.UI.FilasComunidad.motivo(r and r.motivo or "rechazada"), true) end
    decir(LN.T("RolNota_" .. (r.nota or "enVehiculo")), r.nota ~= nil and r.nota ~= "enVehiculo")
end

local function casilla(sub, texto, d, si) sub:setOptionChecked(sub:addOption(texto, d, marcar), si) end

local function conducir(d)
    local r = LN.Canal.pedir("conducir", d)
    if d.que == "ir" and not (r and r.ok) then decir(LN.UI.FilasComunidad.motivo(r and r.motivo or "rechazada"), true) end
end

--- Tu personaje lo lleva hasta la base. A la vista, sin submenú.
local function conductor(menu, v)
    local que = LN.Canal.pedir("conducir", { id = v:getId() })
    if not que then return end
    if que.conduciendo then return menu:addOption(LN.T("Conductor_Parar"), { que = "parar" }, conducir) end
    local o, ayuda = menu:addOption(LN.T("Conductor_Ir"), { que = "ir", id = v:getId() }, conducir), ISWorldObjectContextMenu.addToolTip()
    ayuda.description = que.motivo and LN.UI.FilasComunidad.motivo(que.motivo) or LN.T("Conductor_Ayuda")
    o.toolTip, o.notAvailable = ayuda, que.motivo ~= nil
end

function Menu.llenar(jugador, menu, _, prueba)
    if prueba or jugador ~= 0 then return end
    local v = vehiculo(jugador)
    if not v then return end
    Menu.delGrupo(menu, v)
    conductor(menu, v)
end

function Menu.delGrupo(menu, v)
    local que = LN.Canal.pedir("vehiculo", { id = v:getId() })
    if not que then return end
    local sub = ISContextMenu:getNew(menu)
    menu:addSubMenu(menu:addOption(LN.T("Vehiculo_Menu", LN.T("Vehiculo_Es_" .. (que.uso or "nadie")))), sub)
    if que.volcado then sub:addOption(LN.T("Vehiculo_Enderezar"), { id = v:getId() }, enderezar) end
    casilla(sub, LN.T("Vehiculo_Poner_grupo"), { clave = que.clave, uso = que.uso ~= "grupo" and "grupo" or nil }, que.uso == "grupo")
    casilla(sub, LN.T("Vehiculo_Poner_mio"), { clave = que.clave, uso = que.uso ~= "mio" and "mio" or nil }, que.uso == "mio")
    local vuelven = {}
    for _, p in ipairs(que.gente) do
        casilla(sub, LN.T("Vehiculo_Poner_persona", p.nombre), { clave = que.clave, persona = p.id }, p.puede)
        if p.volveria and not p.impide then vuelven[#vuelven + 1] = p end
    end
    for _, p in ipairs(que.gente) do
        if p.impide then sub:addOption(LN.T("Vehiculo_NoVuelve", p.nombre, LN.UI.FilasComunidad.motivo(p.impide))).notAvailable = true end
    end
    if #vuelven > 1 then
        local ids = {}
        for _, p in ipairs(vuelven) do ids[#ids + 1] = p.id end
        sub:addOption(LN.T("Vehiculo_VolverTodos", tostring(#ids)), { coche = v:getId(), ids = ids }, volver)
    end
    for _, p in ipairs(vuelven) do sub:addOption(LN.T("Vehiculo_Volver", p.nombre), { coche = v:getId(), ids = { p.id } }, volver) end
end

Events.OnFillWorldObjectContextMenu.Add(function(...) LN.intentar("Menu del vehiculo", Menu.llenar, ...) end)

return Menu
