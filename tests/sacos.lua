-- Sacos de dormir y catres: LOS los extiende cuando cuenta menos plazas que gente.
return function(J)
local M = {}

function M.mods(L)
    L.Beds.people = function() local t = {} for i, id in ipairs(L.grupo) do t[i] = id end return t end
    L.placeMoveable = function(_, _, sq) if J.sinSuelo then return false end L.camas[#L.camas + 1] = { key = "saco" .. #L.camas, sleeps = 1, ids = {} } J.extendidos[#J.extendidos + 1] = sq:getX() return true end
    -- Como LOS: cuenta todas las plazas, también las que nadie puede usar, y extiende uno si lo ve suelto.
    L.Furnish = { update = function()
        if J.furnishFalla then error("fallo de prueba", 0) end
        local plazas = 0 for _, b in ipairs(L.camas or {}) do plazas = plazas + b.sleeps end
        J.cuenta = #L.Beds.people()
        if not J.saco or plazas >= J.cuenta + 1 then return end
        L.placeMoveable(nil, nil, J.casilla(J.donde or 4, 4))
    end }
end

function M.pruebas(P)
    local prueba, igual = P.prueba, P.igual
    local L
    local function saco(extra) return J.cosa("Base.SleepingBag_Green_Packed", "camping", 3, extra) end
    local function mochila(...) local c = J.bolsa("Bag", ...) return J.cosa("Base.Bag_Schoolbag", "bag", 1, { es = "InventoryContainer", getItemContainer = function() return c end, dentro = c }) end
    local function empieza(muebles)
        P.base() L = P.L() L.Storage.inBase = function(x) return x >= 0 and x <= 20 end
        J.extendidos, J.saco, J.donde, J.sinSuelo, J.furnishFalla = {}, true, nil, nil, nil
        L.camas = { { key = "a", sleeps = #L.grupo - 1, ids = {} }, { key = "b", sleeps = 2, ids = {}, sick = true }, { key = "c", sleeps = 2, ids = {}, mine = true } }
        J.deposito(L, muebles or {}) LN.Almacen.empezar()
    end
    local function repasa() LN.Almacen.repasar(J.jugador) local n = 0 while LN.Almacen.avanzar() and n < 500 do n = n + 1 end end
    local function acaba() J.saco, J.furnishFalla = nil, nil L.camas = nil LN.Almacen.empezar() LN.Puente.pedirSacos({}) P.fueraBase() end

    prueba("sacos: quien no tiene plaza recibe uno, aunque sobren camas de enfermeria", function()
        empieza() L.Furnish.update(0) igual(#J.extendidos, 0, "LOS solo no lo ve") repasa() igual(#LN.Puente.sinCama(), 1)
        L.Furnish.update(0) igual(#J.extendidos, 1) igual(#LN.Puente.sinCama(), 0, "y se le asigna en el momento")
        L.Furnish.update(0) igual(#J.extendidos, 1, "uno y no mas") igual(J.cuenta, #L.grupo, "la cuenta vuelve a ser la suya") acaba()
    end)

    prueba("sacos: no se insiste si no cabe o cae fuera, y un fallo no deja nada cambiado", function()
        empieza() repasa() J.sinSuelo = true L.Furnish.update(0) igual(#J.extendidos, 0) igual(#L.Beds.people(), #L.grupo)
        J.sinSuelo, J.donde = nil, 50 L.Furnish.update(0) L.Furnish.update(0) igual(#J.extendidos, 1, "fuera de la base no se repite")
        empieza() repasa() local gente, poner = L.Beds.people, L.placeMoveable J.furnishFalla = true igual(pcall(L.Furnish.update, 0), false) igual(L.Beds.people == gente and L.placeMoveable == poner, true)
        J.furnishFalla = nil LN.Config.fijar("CamasSolas", false) LN.Puente.pedirSacos({}) L.Furnish.update(0) igual(#J.extendidos, 0, "apagado") LN.Config.fijar("CamasSolas", true) acaba()
    end)

    prueba("sacos: salen de las mochilas guardadas y de lo que lleva encima", function()
        local m, suya = mochila(saco()), mochila(saco({ favorito = true })) local armario = J.mueble("wardrobe", 3, 0, 99) armario.c:AddItem(suya) armario.c:AddItem(m)
        empieza({ armario }) repasa() igual(#m.dentro.t, 0) igual(#suya.dentro.t, 1, "la favorita se queda") igual(#armario.c.t, 3)
        LN.Puente.pedirSacos({ 1 }) igual(#armario.c.t, 3) local npc, suelo = L.Bodies.byId[1], {} armario.c.t[3] = nil
        local puesto, libre = saco({ getAttachedSlot = function() return 2 end }), saco({ getAttachedSlot = function() return -1 end })
        npc.getCurrentSquare = function() return { AddWorldInventoryItem = function(_, it) suelo[#suelo + 1] = it end } end
        npc:getInventory():AddItem(puesto) LN.Puente.pedirSacos({ 1 }) igual(#suelo, 0, "lo colgado no se toca") npc:getInventory():Remove(puesto)
        npc:getInventory():AddItem(mochila(libre)) LN.Puente.pedirSacos({ 1 }) igual(suelo[1], libre) acaba()
    end)
end

return M
end
