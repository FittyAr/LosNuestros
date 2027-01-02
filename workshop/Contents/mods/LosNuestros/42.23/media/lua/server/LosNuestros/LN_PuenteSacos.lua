-- Adaptador, parte de los sacos de dormir y los catres. LOS los extiende cuando la base tiene menos plazas que gente, pero cuenta
-- como plazas la cama de la enfermería y la tuya, y no mira dentro de las mochilas. Aquí se le dice cuándo falta sitio de verdad y
-- se dejan a su vista los que no ve. Elegir el sitio y extenderlos sigue siendo cosa suya.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteAlmacen"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local HONDO = 2     -- Bolsas dentro de bolsas.
local DE_MAS = 200  -- Gente que se le añade a la cuenta de LOS: más que plazas puede tener una base.

local falta = false -- Si alguien no tiene cama ni plaza libre.

local function esCama(it)
    local t = it:getFullType()
    return t == "Base.Mov_Cot" or string.find(t, "Base.SleepingBag_", 1, true) == 1
end

local function reservado(it)
    if it:isFavorite() then return true end
    local md = it:hasModData() and it:getModData()
    return md and (md.LOS_Given or md.LOS_StockOf) and true or false
end

-- El primero que haya en c: devuelve la cosa, su contenedor y si estaba dentro de una bolsa.
local function buscar(c, hondo)
    local cosas, bolsas = c:getItems(), {}
    for i = 0, cosas:size() - 1 do
        local it = cosas:get(i)
        if not reservado(it) then
            if esCama(it) then return it, c, hondo > 0 end
            if hondo < HONDO and instanceof(it, "InventoryContainer") then bolsas[#bolsas + 1] = it:getItemContainer() end
        end
    end
    for _, b in ipairs(bolsas) do
        local it, de = buscar(b, hondo + 1)
        if it then return it, de, true end
    end
    return nil
end

-- Lo lleva encima alguien sin cama que está en la base: lo deja a sus pies. Lo colgado del cuerpo no se toca.
local function deEncima(ids)
    for _, id in ipairs(ids) do
        local npc = los().Bodies.byId[id]
        local sq = npc and not npc:isDead() and not npc:getVehicle() and los().Storage.inBase(npc:getX(), npc:getY()) and npc:getCurrentSquare()
        if sq then
            local it, de = buscar(npc:getInventory(), 0)
            if it and not npc:isEquipped(it) and it:getAttachedSlot() < 0 then
                de:Remove(it)
                sq:AddWorldInventoryItem(it, 0.5, 0.5, 0)
                return true
            end
        end
    end
    return false
end

--- ids: quienes no tienen cama ni plaza libre. Con alguno, LOS extenderá un saco o un catre en cuanto vea uno. todas: las cajas de la
-- base, si quien llama ya las tiene.
function Puente.pedirSacos(ids, todas)
    falta = #ids > 0
    if not falta or not Puente.tiene("sacos") then return end
    local guardado, donde, fuera = nil, nil, nil
    for _, e in ipairs(todas or Puente.cajasBase()) do
        local it, de, metido = buscar(e.c, 0)
        if it and not metido then return end -- Este ya lo ve LOS.
        if it and not guardado then guardado, donde, fuera = it, de, e.c end
    end
    if guardado then
        donde:Remove(guardado)
        fuera:AddItem(guardado)
    else deEncima(ids) end
end

--- alPoner(): se acaba de extender uno dentro de la base.
function Puente.vigilarSacos(alPoner)
    local L = los()
    if not Puente.tiene("sacos") or L.Furnish.lnEnvuelto then return end
    local Fu, B = L.Furnish, L.Beds
    Fu.lnEnvuelto = true
    local update = Fu.update
    function Fu.update(ahora)
        local gente, poner, puesto, dentro = B.people, L.placeMoveable, false, false
        L.placeMoveable = function(quien, props, sq, ...)
            local si = poner(quien, props, sq, ...)
            if si then puesto, dentro = true, dentro or L.Storage.inBase(sq:getX(), sq:getY()) == true end
            return si
        end
        if falta then
            B.people = function()
                local t = gente()
                local n = #t
                for i = 1, n > 0 and DE_MAS or 0 do t[n + i] = t[(i - 1) % n + 1] end
                return t
            end
        end
        local ok, r = pcall(update, ahora)
        B.people, L.placeMoveable = gente, poner
        if puesto then falta = false end -- Uno cada vez: el siguiente, tras volver a contar las plazas.
        if not ok then error(r, 0) end
        if dentro then alPoner() end
        return r
    end
end

return Puente
