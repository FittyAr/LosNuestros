-- Adaptador, parte de la radio: qué le pasa a la de cada uno y la emisora de la base. LOS solo da contacto por
-- la radio que lleva cada persona: aquí, quien está en la base usa también la emisora que haya en ella.

require "LosNuestros/LN_PuenteKnox"
require "LosNuestros/LN_PuenteRonda"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local VOZ = 15          -- Casillas a las que se puede tocar la radio de alguien, las mismas que alcanza la voz.
local PILA = "Base.Battery"
local POCA = 0.1
local NEXO = 5000         -- Alcance desde el que una emisora hace de repetidor para los walkies.
local BORDE = 5           -- Casillas fuera de los límites de la base que aún cuentan como dentro.

local function cuerpo(id)
    local npc = los().Bodies.byId[id]
    if npc and not npc:isDead() then return npc end
    return nil
end

local function leer(dd)
    local r = { encendida = dd:getIsTurnedOn(), canal = dd:getChannel(), alcance = dd:getTransmitRange() }
    if dd:getIsBatteryPowered() then r.pila = dd:getHasBattery() and dd:getPower() or 0 end
    return r
end

local function deDosVias(e) return e.radio ~= nil and e.radio.twoWay == true end

--- La radio que lleva: { encendida, canal, alcance, pila }. pila: de 0 a 1, nil si no usa. nil si no lleva.
local function radioDe(id)
    local npc = cuerpo(id)
    if npc then
        local it = los().Radio.carriedRadio(npc)
        return it and leer(it:getDeviceData()) or nil
    end
    local rec = los().Records.get(id)
    local e = rec and los().Records.kitFind(rec, deDosVias)
    if not e then return nil end
    local r = e.radio
    return { encendida = r.on == true, canal = r.ch, alcance = r.range or 0, pila = r.batteryPowered and (r.battery and r.power or 0) or nil }
end

local function sitioDe(id)
    local npc, rec = cuerpo(id), los().Records.get(id)
    if npc then return npc:getX(), npc:getY() end
    if rec and rec.x then return rec.x + 0.5, rec.y + 0.5 end
    return nil
end

-- La emisora ------------------------------------------------------------------------------------------

local emisora = nil -- fn() -> lo último que se supo de ella: { x, y, z, alcance, canal, lista } o nil.

local function conCorriente(dd)
    if dd:getIsBatteryPowered() then return dd:getHasBattery() and dd:getPower() > 0 end
    return dd:canBePoweredHere()
end

-- Las emisoras del juego van con pila aunque estén sobre una mesa. Donde hay corriente se conectan a ella; sin
-- corriente, o al retirarlas, vuelven a su pila.
local function enchufar(o, sq, dd)
    if not LN.Config.valor("EmisoraEnchufada") then return end
    local luz, md = sq:haveElectricity() or sq:hasGridPower() and sq:getRoom() ~= nil, o:getModData()
    if luz and dd:getIsBatteryPowered() then
        dd:setIsBatteryPowered(false)
        md.lnEnchufada = true
    elseif not luz and md.lnEnchufada then
        dd:setIsBatteryPowered(true)
        md.lnEnchufada = nil
    end
end

--- Antes de que se retire del mundo.
function Puente.desenchufar(o)
    if not instanceof(o, "IsoWaveSignal") or not o:hasModData() or not o:getModData().lnEnchufada then return end
    o:getDeviceData():setIsBatteryPowered(true)
    o:getModData().lnEnchufada = nil
end

--- "lista", "apagada" o nil si ese objeto no es una emisora de dos vías. Sirve fuera de la base.
function Puente.estadoEmisora(o)
    local dd = instanceof(o, "IsoWaveSignal") and o:getDeviceData()
    if not dd or not dd:getIsTwoWay() then return nil end
    return conCorriente(dd) and dd:getIsTurnedOn() and "lista" or "apagada"
end

-- Las emisoras de dos vías de la base cargada: la que funciona o, si no, la primera.
Puente.ronda("emisora", {
    cada = 60000, quiere = function() return Puente.enBase(getSpecificPlayer(0), 40) end,
    empezar = function() return {} end,
    mirar = function(v, sq, cosas)
        for _, o in ipairs(cosas) do
            local dd = instanceof(o, "IsoWaveSignal") and o:getDeviceData()
            if dd and dd:getIsTwoWay() and not (v.hay and v.hay.lista) then
                enchufar(o, sq, dd)
                local corriente = conCorriente(dd)
                local lista = corriente and dd:getIsTurnedOn()
                if lista or not v.hay then
                    v.hay = { x = sq:getX(), y = sq:getY(), z = sq:getZ(), alcance = dd:getTransmitRange(), canal = dd:getChannel(), lista = lista, corriente = corriente }
                end
            end
        end
    end,
    acabar = function(v) return v end,
})

--- { x, y, z, alcance, canal, lista, corriente }, false si no hay ninguna o nil si aún no se sabe.
function Puente.buscarEmisora()
    local v = Puente.deRonda("emisora")
    if not v then return nil end
    return v.hay or false
end

-- La emisora que puede usar: la de la base o una mesa de mando de Knox Dominion. Quien está en ella la pone en
-- el canal del grupo.
local function conEmisora(id)
    local rec = los().Records.get(id)
    if not rec or rec.role ~= "companion" or rec.lost then return nil end
    local x, y = sitioDe(id)
    if not x then return nil end
    local e = emisora and emisora()
    local alcance = e and e.lista and los().Storage.inBase(x, y) and e.alcance or Puente.mesaDeMando(x, y)
    if not alcance then return nil end
    local canal = los().Radio.groupChannel()
    if not canal then
        local mia = los().Radio.playerRadio(getSpecificPlayer(0))
        canal = mia and mia:getChannel() or e and e.canal
    end
    return canal and { channel = canal, range = alcance } or nil
end

-- La emisora de la base, si sirve de repetidor: { alcance, ... } o nil.
local function nexo()
    local e = LN.Config.valor("EmisoraNexo") and emisora and emisora()
    return e and e.lista and e.alcance >= NEXO and e or nil
end

-- Tu radio y si estás en la base se preguntan una vez por cada integrante, varias veces por segundo. LOS busca la radio
-- mirando el suelo de alrededor y todo lo que llevas: con la mochila llena, varios milisegundos cada vez.
local MIA_MS = 500
local mia, aqui = {}, {}

function Puente.olvidarMiRadio() mia, aqui = {}, {} end

local function vale(m, ahora) return m.hasta ~= nil and ahora < m.hasta and m.hasta <= ahora + MIA_MS end

-- La que se encontró sigue encendida y la llevas tú.
local function sigue(jugador)
    if not mia.dd then return true end
    if not mia.dd:getIsTurnedOn() then return false end
    return not instanceof(mia.de, "InventoryItem") or mia.de:getOutermostContainer() == jugador:getInventory()
end

local function recordandoMiRadio(buscar)
    return function(jugador)
        local ahora = getTimestampMs()
        if jugador == nil or jugador ~= mia.jugador or not vale(mia, ahora) or not sigue(jugador) then
            local dd, de = buscar(jugador)
            mia = { jugador = jugador, dd = dd, de = de, hasta = ahora + MIA_MS }
        end
        return mia.dd, mia.de
    end
end

local function estoyEnBase(jugador)
    local x, y, ahora = math.floor(jugador:getX()), math.floor(jugador:getY()), getTimestampMs()
    if x ~= aqui.x or y ~= aqui.y or not vale(aqui, ahora) then
        aqui = { x = x, y = y, hasta = ahora + MIA_MS, si = los().Auto.isNearBase(x, y, BORDE) == true }
    end
    return aqui.si
end

--- Si los dos están dentro de la base: ahí no hace falta radio ni acercarse.
function Puente.juntosEnBase(id, jugador)
    if not LN.Config.valor("OrdenesEnBase") or not los().Auto.hasBase() or not estoyEnBase(jugador) then return false end
    local rec = los().Records.get(id)
    if not rec or rec.role ~= "companion" or rec.lost then return false end
    local x, y = sitioDe(id)
    return x ~= nil and los().Auto.isNearBase(x, y, BORDE) == true
end

-- Los dos llevan radio en el mismo canal y la emisora repite la señal: la distancia no cuenta. Si LOS dice que está
-- fuera de alcance ya miró lo demás: las dos radios funcionan y el canal es el mismo.
local function porNexo(id, porque)
    if Puente.motivo(porque) ~= "fueraAlcance" or not nexo() then return false end
    local rec = los().Records.get(id)
    return rec ~= nil and rec.role == "companion" and not rec.lost
end

--- fn(): los datos de la emisora de la base.
function Puente.vigilarRadio(fn)
    emisora = fn
    local Rd = los().Radio
    if not Puente.tiene("radios") or Rd.lnEmisora then return end
    Rd.lnEmisora = true
    local suya = Rd.companionRadio
    Rd.companionRadio = function(id)
        local ok, r = LN.cada("Emisora", conEmisora, id)
        return ok and r or suya(id)
    end
    Rd.playerRadio = recordandoMiRadio(Rd.playerRadio)
    local alcanza, oye = Rd.inContact, los().Auto.canContact
    Rd.inContact = function(jugador, id)
        local si, porque = alcanza(jugador, id)
        if si or not jugador then return si, porque end
        local ok, vale = LN.cada("Contacto", function() return Puente.juntosEnBase(id, jugador) or porNexo(id, porque) end)
        if ok and vale then return true, nil end
        return si, porque
    end
    los().Auto.canContact = function(jugador, id)
        local si, como, porque = oye(jugador, id)
        if si and como == "voice" or type(jugador) == "nil" or not cuerpo(id) then return si, como, porque end
        local ok, juntos = LN.cada("Contacto", Puente.juntosEnBase, id, jugador)
        if ok and juntos then return true, "voice", nil end
        return si, como, porque
    end
end

-- Diagnóstico --------------------------------------------------------------------------------------------

--- La radio del jugador: { canal, alcance, pila, grupo } si funciona. Si no, { falta = "sin"|"apagada"|"sinPila" }.
function Puente.miRadio(jugador)
    local Rd = los().Radio
    local dd = Rd.playerRadio(jugador)
    if dd then
        local r = leer(dd)
        r.grupo = Rd.groupChannel()
        return r
    end
    local it = Rd.carriedRadio(jugador)
    if not it then return { falta = "sin" } end
    return { falta = conCorriente(it:getDeviceData()) and "apagada" or "sinPila" }
end

--- Cómo está la radio de alguien: estado y datos. mia: la del jugador.
-- "bien", "emisora", "poca", "sin", "sinPila", "apagada", "otroCanal" o "fuera".
function Puente.estadoRadio(id, jugador, mia)
    if conEmisora(id) then return "emisora" end
    local r = radioDe(id)
    if not r then return "sin" end
    if r.pila and r.pila <= 0 then return "sinPila", r end
    if not r.encendida then return "apagada", r end
    if mia.canal and r.canal ~= mia.canal then return "otroCanal", r end
    local x, y = sitioDe(id)
    if mia.canal and x and IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), x, y) > math.min(mia.alcance, r.alcance) and not nexo() then return "fuera", r end
    if r.pila and r.pila <= POCA then return "poca", r end
    return "bien", r
end

--- Si está a la distancia de la voz, que es a la que se le puede dar algo.
function Puente.alLado(id, jugador)
    local npc = cuerpo(id)
    return npc ~= nil and npc:DistTo(jugador) <= VOZ
end

-- Arreglos ---------------------------------------------------------------------------------------------------

local function pila(it) return it:getFullType() == PILA and it:getCurrentUsesFloat() > POCA end

--- Cambia la pila por una que lleve encima o, con jugador, por una suya. Devuelve si pudo.
function Puente.pilaDeRadio(id, jugador)
    local npc = cuerpo(id)
    local it = npc and los().Radio.carriedRadio(npc)
    local dd = it and it:getDeviceData()
    if not dd or not dd:getIsBatteryPowered() then return false end
    local nueva = npc:getInventory():getFirstEvalRecurse(pila) or jugador and jugador:getInventory():getFirstEvalRecurse(pila)
    if not nueva then return false end
    if dd:getHasBattery() then dd:getBattery(npc:getInventory()) end
    dd:addBattery(nueva)
    dd:setIsTurnedOn(true)
    return true
end

--- Enciende la radio que lleva. Devuelve si pudo.
function Puente.encenderRadio(id)
    local npc = cuerpo(id)
    local it = npc and los().Radio.carriedRadio(npc)
    local dd = it and it:getDeviceData()
    if not dd or not conCorriente(dd) then return false end
    dd:setIsTurnedOn(true)
    return true
end

--- Si le falta pila a la radio que lleva: entonces la toma del almacén, como la de la linterna.
function Puente.radioSinPila(id)
    if not Puente.tiene("radios") or not cuerpo(id) then return false end
    local r = radioDe(id)
    return r ~= nil and r.pila ~= nil and r.pila <= POCA
end

--- Enciende la emisora de la base. Devuelve si pudo.
function Puente.encenderEmisora()
    local e = emisora and emisora()
    local sq = e and getCell():getGridSquare(e.x, e.y, e.z)
    if not sq then return false end
    local cosas = sq:getObjects()
    for i = 0, cosas:size() - 1 do
        local o = cosas:get(i)
        local dd = instanceof(o, "IsoWaveSignal") and o:getDeviceData()
        if dd and dd:getIsTwoWay() and conCorriente(dd) then
            dd:setIsTurnedOn(true)
            e.corriente, e.lista = true, dd:getIsTurnedOn() == true
            Puente.volverAMirar("emisora")
            return e.lista
        end
    end
    return false
end

--- El canal en el que se oye el grupo, o nil si nadie lo ha elegido.
function Puente.canalGrupo() return los().Radio.groupChannel() end

--- El grupo pasa a tu canal: los que te oyen, ya; el resto, cuando se acerque.
function Puente.ponerCanal(jugador)
    local Rd = los().Radio
    if not Rd.playerRadio(jugador) then return false end
    Rd.setGroupChannel(jugador)
    return true
end

return Puente
