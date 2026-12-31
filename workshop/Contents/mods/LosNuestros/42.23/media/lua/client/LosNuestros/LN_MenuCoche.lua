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
    if d.que ~= "parar" and not (r and r.ok) then decir(LN.UI.FilasComunidad.motivo(r and r.motivo or "rechazada"), true) end
end

local function opcion(menu, texto, d, fn, ayuda, motivo)
    local o, globo = menu:addOption(LN.T(texto), d, fn), ISWorldObjectContextMenu.addToolTip()
    globo.description = motivo and LN.UI.FilasComunidad.motivo(motivo) or LN.T(ayuda)
    o.toolTip, o.notAvailable = globo, motivo ~= nil
end

--- Tu personaje lo lleva hasta la base o a donde digas. A la vista, sin submenú.
local function conductor(menu, v)
    local que, id = LN.Canal.pedir("conducir", { id = v:getId() }), v:getId()
    if not que then return end
    if que.conduciendo then
        menu:addOption(LN.T("Conductor_Parar"), { que = "parar" }, conducir)
        if que.mapa then opcion(menu, "Conductor_Cambiar", { que = "elegir", id = id }, conducir, "Conductor_Elegir_ayuda") end
        return
    end
    if que.base then opcion(menu, "Conductor_Ir", { que = "ir", id = id }, conducir, "Conductor_Ayuda", que.motivo) end
    if que.mapa then opcion(menu, "Conductor_Elegir", { que = "elegir", id = id }, conducir, "Conductor_Elegir_ayuda", que.motivoMapa) end
end

local function mandar(d) if LN.Canal.pedir("convoy", d) then decir(LN.T("Convoy_" .. d.que .. "_hecho")) end end

--- Que los que te siguen tomen otro vehículo.
local function convoy(menu, v)
    local id = v:getId()
    local que = LN.Canal.pedir("convoy", { id = id })
    if not que then return end
    if que.pueden > 0 then opcion(menu, "Convoy_venir", { que = "venir", id = id }, mandar, "Convoy_venir_ayuda") end
    if que.van then opcion(menu, "Convoy_parar", { que = "parar", id = id }, mandar, "Convoy_parar_ayuda") end
end

function Menu.llenar(jugador, menu, _, prueba)
    if prueba or jugador ~= 0 then return end
    local v = vehiculo(jugador)
    if not v then return end
    Menu.delGrupo(menu, v)
    conductor(menu, v)
    convoy(menu, v)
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
