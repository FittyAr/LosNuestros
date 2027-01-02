-- Radios, pilas y emisoras, reducidas a lo que usa el mod.
return function(J)

--- Los datos de un aparato. d: { apagado, canal, alcance, pila (nil: sin pila), enchufe, luz, unaVia }.
local function aparato(d)
    local dd = {}
    for k, f in pairs({
        getIsTwoWay = function() return not d.unaVia end, getIsTurnedOn = function() return not d.apagado end, setIsTurnedOn = function(_, si) d.apagado = not si end,
        getChannel = function() return d.canal or 100000 end, setChannel = function(_, c) d.canal = c end, getTransmitRange = function() return d.alcance or 2000 end,
        getIsBatteryPowered = function() return not d.enchufe end, setIsBatteryPowered = function(_, si) d.enchufe = not si end, getHasBattery = function() return d.pila ~= nil end, getPower = function() return d.pila or 0 end, canBePoweredHere = function() return d.luz == true end,
        getBattery = function(_, inv) inv:AddItem(J.pila(d.pila)) d.pila = nil end,
        addBattery = function(_, it) assert(d.pila == nil, "ya tenia pila") d.pila = it:getCurrentUsesFloat() it.caja:Remove(it) end,
    }) do dd[k] = f end
    return dd
end

function J.walkie(d)
    local dd = aparato(d)
    return { es = "Radio", d = d, getFullType = function() return "Base.WalkieTalkie1" end, getDeviceData = function() return dd end }
end

function J.pila(carga)
    return { es = "DrainableComboItem", canBeActivated = function() return false end, getFullType = function() return "Base.Battery" end, getCurrentUsesFloat = function() return carga end, getUnequippedWeight = function() return 0.1 end, canBeActivated = function() return false end }
end

--- Un aparato puesto en el mundo.
function J.emisora(d)
    local dd = aparato(d)
    local md = {}
    return { es = "IsoWaveSignal", d = d, getDeviceData = function() return dd end, getModData = function() return md end, hasModData = function() return true end }
end

local function sirve(it)
    local dd = it.es == "Radio" and it:getDeviceData()
    return dd and dd:getIsTwoWay() and dd:getIsTurnedOn() and (dd:getIsBatteryPowered() and dd:getPower() > 0 or dd:canBePoweredHere()) and true or false
end

--- El módulo de canales de la ventana de radio del juego, con sus mismas cuentas: el desplegable va por número de canal guardado.
RWMChannel = {
    isValidPresets = function(p) return p.presets and p.comboBox.selected > 0 and p.comboBox.selected <= #p.presets end,
    readPresets = function(p, cual)
        p.comboBox.options, p.comboBox.selected = {}, 0
        for i, x in ipairs(p.presets) do p.comboBox:addOption(x[1]) if not cual and x[2] == p.deviceData:getChannel() then p.comboBox.selected = i end end
        if cual and cual > 0 and cual <= #p.presets then p.comboBox.selected = cual end
    end,
    doTuneInButton = function(p) if p:isValidPresets() then ISTimedActionQueue.add({ que = "canal", a = p.presets[p.comboBox.selected][2] }) end end,
    update = function(p) p.editPresetButton:setEnable(true) p.deletePresetButton:setEnable(true) end,
    doWalkTo = function(p) return p.cerca ~= false end,
}
ISRadioAction = { new = function(_, modo, _, aparato, canal) return { que = modo, a = canal, aparato = aparato } end }
--- Su panel abierto con una radio de esos canales guardados, en ese canal y con ese alcance de canales.
function J.panelCanal(guardados, canal, min, max)
    local function boton() return { setEnable = function(b, si) b.si = si end } end
    local p = setmetatable({ presets = guardados, player = J.jugador, device = {}, editPresetButton = boton(), deletePresetButton = boton() }, { __index = RWMChannel })
    p.comboBox = { options = {}, selected = 0, getWidth = function() return 400 end, addOption = function(c, s) c.options[#c.options + 1] = s end }
    p.deviceData = { getChannel = function() return canal end, getMinChannelRange = function() return min or 200 end, getMaxChannelRange = function() return max or 1000000 end, canPlayerRemoteInteract = function() return false end }
    p:readPresets() return p
end

function J.radios(L)
    J.misCosas = J.bolsa()
    --- Pone al jugador esa radio, o ninguna.
    function J.conRadio(r)
        J.misCosas = J.bolsa(r)
        L.Radio.playerRadio = function() return r and sirve(r) and r:getDeviceData() or nil end
    end
    local Rd = L.Radio
    local function busca(c, f) return c:getInventory():getFirstEvalRecurse(f) end
    Rd.carriedRadio = function(c) return busca(c, function(it) return it.es == "Radio" and it:getDeviceData():getIsTwoWay() end) end
    Rd.companionRadio = function(id)
        local npc = L.Bodies.byId[id]
        local it = npc and busca(npc, sirve)
        return it and { channel = it:getDeviceData():getChannel(), range = it:getDeviceData():getTransmitRange() } or nil
    end
    Rd.groupChannel = function() return L.canal end
    Rd.inContact = function(j, id)
        local mia, suya = Rd.playerRadio(j), Rd.companionRadio(id)
        -- En el mismo orden que LOS: el alcance es lo último que mira.
        if not mia then return false, "your radio isn't on (or has no power)" end
        if L.fichas[id].lost then return false, "no answer" end
        if not suya then return false, "no working radio on them" end
        if suya.channel ~= mia:getChannel() then return false, "on another channel" end
        if math.abs(L.fichas[id].x) > math.min(mia:getTransmitRange(), suya.range) then return false, "out of range (9 of 1 tiles)" end
        return true, nil
    end
    Rd.setGroupChannel = function(j) L.canal = Rd.playerRadio(j):getChannel() end
    L.Records.kitFind = function(rec, f) for _, e in ipairs(rec.kit or {}) do if f(e) then return e end end end
end

end
