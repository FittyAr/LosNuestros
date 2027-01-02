-- Clic derecho en un vehículo: de quién es, quién puede llevarlo y mandar a alguien a la base en él.

require "LosNuestros/LN_Canal"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_Menu"
require "LosNuestros/LN_MenuDesguace"

local Comun = LN.UI.Menu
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

local function conducir(d)
    local r = LN.Canal.pedir("conducir", d)
    if d.que ~= "parar" and not (r and r.ok) then decir(LN.UI.FilasComunidad.motivo(r and r.motivo or "rechazada"), true) end
end

local function opcion(menu, icono, texto, d, fn, ayuda, motivo) Comun.conAyuda(menu, icono, LN.T(texto), d, fn, LN.T(ayuda), motivo) end

--- Tu personaje lo lleva hasta la base o a donde digas. A la vista, sin submenú.
local function conductor(menu, v)
    local que, id = LN.Canal.pedir("conducir", { id = v:getId() }), v:getId()
    if not que then return end
    if que.conduciendo then
        Comun.opcion(menu, "alto", LN.T("Conductor_Parar"), { que = "parar" }, conducir)
        if que.mapa then opcion(menu, "senal", "Conductor_Cambiar", { que = "elegir", id = id }, conducir, "Conductor_Elegir_ayuda") end
        return
    end
    if que.base then opcion(menu, "volante", "Conductor_Ir", { que = "ir", id = id }, conducir, "Conductor_Ayuda", que.motivo) end
    if que.mapa then opcion(menu, "mision", "Conductor_Elegir", { que = "elegir", id = id }, conducir, "Conductor_Elegir_ayuda", que.motivoMapa) end
end

local function mandar(d) if LN.Canal.pedir("convoy", d) then decir(LN.T("Convoy_" .. d.que .. "_hecho")) end end

--- Que los que te siguen tomen otro vehículo.
local function convoy(menu, v)
    local id = v:getId()
    local que = LN.Canal.pedir("convoy", { id = id })
    if not que then return end
    if que.pueden > 0 then opcion(menu, "convoy", "Convoy_venir", { que = "venir", id = id }, mandar, "Convoy_venir_ayuda") end
    if que.van then opcion(menu, "alto", "Convoy_parar", { que = "parar", id = id }, mandar, "Convoy_parar_ayuda") end
end

local function obrar(d)
    local r = LN.Canal.pedir("taller", d)
    if d.que ~= "parar" and not (r and r.ok) then decir(LN.UI.FilasComunidad.motivo(r and r.motivo or "rechazada"), true) end
end

--- Entrenar con uno del taller, o pasar a otro las piezas buenas de los del taller.
local function taller(menu, v)
    local id = v:getId()
    local que = LN.Canal.pedir("taller", { id = id })
    if not que then return end
    if que.ocupado then return Comun.opcion(menu, "alto", LN.T("Taller_Parar"), { que = "parar" }, obrar) end
    if que.entrenar then opcion(menu, "formacion", "Taller_Entrenar", { que = "entrenar", id = id }, obrar, "Taller_Entrenar_ayuda", que.motivo) end
    if que.repuestos > 0 then Comun.conAyuda(menu, "vehiculos", LN.T("Taller_Repuestos", tostring(que.repuestos)), { que = "repuestos", id = id }, obrar, LN.T("Taller_Repuestos_ayuda")) end
end

function Menu.llenar(jugador, menu, _, prueba)
    if prueba or jugador ~= 0 then return end
    local v = vehiculo(jugador)
    if not v then return end
    Menu.delGrupo(menu, v)
    conductor(menu, v)
    convoy(menu, v)
    taller(menu, v)
    LN.UI.MenuDesguace.coche(menu, v)
end

function Menu.delGrupo(menu, v)
    local que = LN.Canal.pedir("vehiculo", { id = v:getId() })
    if not que then return end
    local sub = Comun.sub(menu, "llave", LN.T("Vehiculo_Menu", LN.T("Vehiculo_Es_" .. (que.uso or "nadie"))))
    if que.volcado then Comun.opcion(sub, "refresco", LN.T("Vehiculo_Enderezar"), { id = v:getId() }, enderezar) end
    Comun.casilla(sub, LN.T("Vehiculo_Poner_grupo"), { clave = que.clave, uso = que.uso ~= "grupo" and "grupo" or nil }, marcar, que.uso == "grupo")
    Comun.casilla(sub, LN.T("Vehiculo_Poner_mio"), { clave = que.clave, uso = que.uso ~= "mio" and "mio" or nil }, marcar, que.uso == "mio")
    Comun.casilla(sub, LN.T("Vehiculo_Poner_taller"), { clave = que.clave, uso = que.uso ~= "taller" and "taller" or nil }, marcar, que.uso == "taller")
    local vuelven = {}
    for _, p in ipairs(que.gente) do
        Comun.casilla(sub, LN.T("Vehiculo_Poner_persona", p.nombre), { clave = que.clave, persona = p.id }, marcar, p.puede)
        if p.volveria and not p.impide then vuelven[#vuelven + 1] = p end
    end
    for _, p in ipairs(que.gente) do
        if p.impide then Comun.opcion(sub, "aviso", LN.T("Vehiculo_NoVuelve", p.nombre, LN.UI.FilasComunidad.motivo(p.impide))).notAvailable = true end
    end
    if #vuelven > 1 then
        local ids = {}
        for _, p in ipairs(vuelven) do ids[#ids + 1] = p.id end
        Comun.opcion(sub, "grupo", LN.T("Vehiculo_VolverTodos", tostring(#ids)), { coche = v:getId(), ids = ids }, volver)
    end
    for _, p in ipairs(vuelven) do Comun.opcion(sub, "volver", LN.T("Vehiculo_Volver", p.nombre), { coche = v:getId(), ids = { p.id } }, volver) end
end

Events.OnFillWorldObjectContextMenu.Add(function(...) LN.intentar("Menu del vehiculo", Menu.llenar, ...) end)

return Menu
