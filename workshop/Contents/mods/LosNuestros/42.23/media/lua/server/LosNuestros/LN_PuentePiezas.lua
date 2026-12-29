-- Lo que LOS olvida al guardar un vehículo y volver a ponerlo: crea uno nuevo del mismo modelo y le repone
-- la carga, el color y el desgaste, pero no la llave del contacto, la batería, el tipo de cada pieza ni el motor.
--   coche.ln = { piezas = { [id] = { tipo, carga } }, motor = { calidad, ruido, potencia }, puente, rotas = { [id] = true } }
-- Un coche nuevo puede salir con las puertas cerradas y con alarma. Vuelve abierto: la llave está dentro.

require "LosNuestros/LN_PuenteCoches"

local Puente = LN.Puente

local function los() return LastOnesStanding end

--- Dónde se deja la llave: la guantera o, si no tiene, el primer hueco con sitio para cosas.
local function hueco(coche, v)
    local mejor
    for _, e in ipairs(coche.parts) do
        local p = v:getPartById(e.id)
        if p and p:getItemContainer() and not e.none and (not mejor or e.id == "GloveBox") then mejor = e end
    end
    return mejor
end

-- El juego solo pone la llave en el contacto si hay alguien al volante: vuelve en la guantera, donde LOS la busca.
local function guardarLlave(coche, v)
    if not v:isKeysInIgnition() then return end
    local llave, e = v:getCurrentKey(), hueco(coche, v)
    if not e then return end
    e.items = e.items or {}
    table.insert(e.items, llave and los().Items.save(llave) or { type = "Base.CarKey", keyId = v:getKeyId() })
end

local function puertas(v, fn)
    for i = 0, v:getPartCount() - 1 do
        local p = v:getPartByIndex(i)
        local puerta = p:getDoor()
        if puerta then fn(puerta, p:getId()) end
    end
end

local function abrir(v)
    puertas(v, function(puerta) puerta:setLocked(false) end)
    v:setAlarmed(false)
end

local function anotar(coche, v)
    guardarLlave(coche, v)
    local piezas, rotas = {}, {}
    puertas(v, function(puerta, id) rotas[id] = puerta:isLockBroken() or nil end)
    for i = 0, v:getPartCount() - 1 do
        local p = v:getPartByIndex(i)
        local it = p:getInventoryItem()
        if it then piezas[p:getId()] = { tipo = it:getFullType(), carga = instanceof(it, "DrainableComboItem") and it:getCurrentUsesFloat() or nil } end
    end
    coche.ln = {
        piezas = piezas, rotas = rotas, puente = v:isHotwired() or nil,
        motor = { calidad = v:getEngineQuality(), ruido = v:getEngineLoudness(), potencia = v:getEnginePower() },
    }
end

local function reponer(coche, v)
    local de = {}
    for _, e in ipairs(coche.parts or {}) do de[e.id] = e end
    for id, a in pairs(coche.ln.piezas) do
        local p, e = v:getPartById(id), de[id]
        local it = p and p:getInventoryItem()
        if p and (not it or it:getFullType() ~= a.tipo) then
            it = instanceItem(a.tipo)
            if it then
                p:setInventoryItem(it)
                -- El depósito y las ruedas cambian de capacidad con la pieza.
                if e then p:setCondition(e.c) end
                if e and e.a then p:setContainerContentAmount(e.a) end
            end
        end
        if it and a.carga then it:setUsedDelta(a.carga) end
    end
    local m = coche.ln.motor
    -- setEngineFeature reduce el ruido a 0.37037 del que recibe; se le da el que deja el mismo de antes.
    if m.calidad > 0 then v:setEngineFeature(m.calidad, math.ceil(m.ruido * 2.7 + 0.01), m.potencia) end
    if coche.ln.puente then v:setHotwired(true) end
    local rotas = coche.ln.rotas or {} -- Los guardados antes de la 1.7.0 no lo llevan.
    puertas(v, function(puerta, id) if rotas[id] then puerta:setLockBroken(true) end end)
    abrir(v)
end

--- Abre uno de los nuestros si está cerrado con la llave dentro: así quedaban hasta la 1.6.0.
function Puente.abrirOlvidado(clave)
    local v = Puente.buscarCoche(function(o) return Puente.claveCoche(o) == clave end)
    if not v or not Puente.llaveDentro(v) then return false end
    local cerrada = false
    puertas(v, function(puerta) cerrada = cerrada or puerta:isLocked() end)
    if cerrada then
        abrir(v)
        LN.info("%s estaba cerrado con la llave dentro: queda abierto", clave)
    end
    return cerrada
end

--- Completa lo que LOS guarda de los vehículos del grupo, también los que van detrás de ti.
-- Los de otros grupos llevan `key` y se quedan como estaban.
function Puente.vigilarPiezas()
    local C = los().Cars
    if not Puente.tiene("piezas") or C.lnPiezas then return end
    C.lnPiezas = true
    local guardar, poner = C.capture, C.makeCar
    function C.capture(coche, v)
        guardar(coche, v)
        coche.ln = nil
        if not coche.key then LN.intentar("Guardar las piezas", anotar, coche, v) end
    end
    function C.makeCar(coche, ...)
        local v = poner(coche, ...)
        if v and coche.ln then LN.intentar("Reponer las piezas", reponer, coche, v) end
        return v
    end
end

return Puente
