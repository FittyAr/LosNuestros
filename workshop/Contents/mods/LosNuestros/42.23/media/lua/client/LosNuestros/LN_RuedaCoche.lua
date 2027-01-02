-- En la rueda del vehículo (mantener V, dentro o al lado): de quién es, quién puede llevarlo, mandar a alguien a la base en
-- él, conducir solo, el convoy, el taller y el desguace.

require "LosNuestros/LN_Canal"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_Rueda"
require "LosNuestros/LN_MenuDesguace"

local Comun = LN.UI.Rueda
local Coche = {}
LN.UI.RuedaCoche = Coche

local function decir(texto, mal)
    local yo = getSpecificPlayer(0)
    if mal then HaloTextHelper.addBadText(yo, texto) else HaloTextHelper.addGoodText(yo, texto) end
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

local function opcion(lista, icono, texto, d, fn, motivo) Comun.opcion(lista, icono, LN.T(texto), d, fn, motivo) end

--- Tu personaje lo lleva hasta la base o a donde digas. En la primera rueda, sin pasar por otra.
local function conductor(lista, v)
    local que, id = LN.Canal.pedir("conducir", { id = v:getId() }), v:getId()
    if not que then return end
    if que.conduciendo then
        Comun.opcion(lista, "alto", LN.T("Conductor_Parar"), { que = "parar" }, conducir)
        if que.mapa then opcion(lista, "senal", "Conductor_Cambiar", { que = "elegir", id = id }, conducir) end
        return
    end
    if que.base then opcion(lista, "volante", "Conductor_Ir", { que = "ir", id = id }, conducir, que.motivo) end
    if que.mapa then opcion(lista, "mision", "Conductor_Elegir", { que = "elegir", id = id }, conducir, que.motivoMapa) end
end

local function mandar(d) if LN.Canal.pedir("convoy", d) then decir(LN.T("Convoy_" .. d.que .. "_hecho")) end end

--- Que los que te siguen tomen otro vehículo.
local function convoy(lista, v)
    local id = v:getId()
    local que = LN.Canal.pedir("convoy", { id = id })
    if not que then return end
    if que.pueden > 0 then opcion(lista, "convoy", "Convoy_venir", { que = "venir", id = id }, mandar) end
    if que.van then opcion(lista, "alto", "Convoy_parar", { que = "parar", id = id }, mandar) end
end

local function obrar(d)
    local r = LN.Canal.pedir("taller", d)
    if d.que ~= "parar" and not (r and r.ok) then decir(LN.UI.FilasComunidad.motivo(r and r.motivo or "rechazada"), true) end
end

--- Entrenar con uno del taller, o pasar a otro las piezas buenas de los del taller.
local function taller(lista, v)
    local id = v:getId()
    local que = LN.Canal.pedir("taller", { id = id })
    if not que then return end
    if que.ocupado then return Comun.opcion(lista, "alto", LN.T("Taller_Parar"), { que = "parar" }, obrar) end
    if que.entrenar then opcion(lista, "formacion", "Taller_Entrenar", { que = "entrenar", id = id }, obrar, que.motivo) end
    if que.repuestos > 0 then Comun.opcion(lista, "vehiculos", LN.T("Taller_Repuestos", tostring(que.repuestos)), { que = "repuestos", id = id }, obrar) end
end

-- De quién es y quién puede llevarlo.
local function dueno(lista, v, que)
    local sub = Comun.sub(lista, "llave", LN.T("Vehiculo_Menu", LN.T("Vehiculo_Es_" .. (que.uso or "nadie"))))
    for _, uso in ipairs({ "grupo", "mio", "taller" }) do
        Comun.casilla(sub, LN.T("Vehiculo_Poner_" .. uso), { clave = que.clave, uso = que.uso ~= uso and uso or nil }, marcar, que.uso == uso)
    end
    for _, p in ipairs(que.gente) do Comun.casilla(sub, LN.T("Vehiculo_Poner_persona", p.nombre), { clave = que.clave, persona = p.id }, marcar, p.puede) end
    if que.volcado then Comun.opcion(lista, "refresco", LN.T("Vehiculo_Enderezar"), { id = v:getId() }, enderezar) end
end

-- Quién puede volver a la base en él, y por qué no los demás.
local function vuelta(lista, v, que)
    local ids, no = {}, {}
    for _, p in ipairs(que.gente) do
        if p.impide then no[#no + 1] = p elseif p.volveria then ids[#ids + 1] = p.id end
    end
    if #ids + #no == 0 then return end
    local sub = Comun.sub(lista, "volver", LN.T("Vehiculo_Vuelta"))
    if #ids > 1 then Comun.opcion(sub, "grupo", LN.T("Vehiculo_VolverTodos", tostring(#ids)), { coche = v:getId(), ids = ids }, volver) end
    for _, p in ipairs(que.gente) do
        if p.volveria and not p.impide then Comun.opcion(sub, "volver", LN.T("Vehiculo_Volver", p.nombre), { coche = v:getId(), ids = { p.id } }, volver) end
    end
    for _, p in ipairs(no) do Comun.opcion(sub, "aviso", p.nombre, nil, nil, p.impide) end
end

--- Todo lo que se puede hacer con ese vehículo.
function Coche.opciones(v)
    local lista = {}
    conductor(lista, v)
    convoy(lista, v)
    taller(lista, v)
    local que = LN.Canal.pedir("vehiculo", { id = v:getId() })
    if que then
        vuelta(lista, v, que)
        dueno(lista, v, que)
    end
    LN.UI.MenuDesguace.coche(lista, v)
    return lista
end

-- Se añade a la rueda del juego, que ya está abierta. Conduciendo solo, parar queda a mano; el resto, en la nuestra.
local function completar(v)
    local lista = Coche.opciones(v)
    if #lista == 0 then return end
    if lista[1].d and lista[1].d.que == "parar" then Comun.poner(lista[1]) end
    Comun.poner({ icono = "integrantes", texto = LN.T("Panel_Titulo"), hijas = lista })
end

local function envolver(nombre, cual)
    local antes = ISVehicleMenu[nombre]
    if not antes then return end
    ISVehicleMenu[nombre] = function(yo, ...)
        local m = yo:getPlayerNum() == 0 and getPlayerRadialMenu(0)
        local abierta = not m or m:isReallyVisible() -- Al soltar la tecla, el juego llama a lo mismo para cerrarla.
        local r = antes(yo, ...)
        if not abierta and not m:isEmpty() then
            local v = cual(yo)
            if v then LN.intentar("Rueda del vehiculo", completar, v) end
        end
        return r
    end
end

--- Otros mods también cambian esta rueda: lo nuestro se pone cuando todos han cargado.
function Coche.empezar()
    if ISVehicleMenu.lnRueda then return end
    ISVehicleMenu.lnRueda = true
    envolver("showRadialMenu", function(yo) return not isGamePaused() and yo:getVehicle() or nil end) -- En pausa, el juego no la abre.
    envolver("showRadialMenuOutside", function(yo) return not yo:getVehicle() and ISVehicleMenu.getVehicleToInteractWith(yo) or nil end)
end

Events.OnGameStart.Add(function() LN.intentar("Rueda del vehiculo", Coche.empezar) end)

return Coche
