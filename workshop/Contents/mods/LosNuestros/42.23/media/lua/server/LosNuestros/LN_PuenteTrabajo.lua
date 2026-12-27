-- Adaptador, parte del trabajo en la base: qué hace cada uno y por qué no, alarma, luces, cocina y
-- vehículos que se vacían en el almacén.

require "LosNuestros/LN_PuenteBase"
require "LosNuestros/LN_PuenteCoches"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local JUNTO = 18         -- Casillas alrededor de la base en las que Enhanced aún descarga un vehículo.
local COCINA_MS = 30000  -- Mirar toda la base cuesta: se hace pocas veces.
local OCIOSO = { follow = true, wait = true }

-- Alarma -----------------------------------------------------------------------------------
-- La de Enhanced ("Rally Base") los pone de guardia y no termina sola. Guarda la orden anterior en
-- losAutoPreRally y la repone al terminar.

function Puente.hayAlarma() return Puente.tiene("alarma") and los().Auto.Alert.isRallied() == true end

function Puente.enAlarma(id)
    local rec = los().Records.get(id)
    return rec ~= nil and type(rec.order) == "table" and rec.order.losAutoRally == true
end

function Puente.terminarAlarma(jugador)
    if not Puente.hayAlarma() then return false end
    los().Auto.Alert.allClear(jugador)
    return true
end

--- Saca a alguien de la alarma antes de darle otra orden; si no, al terminar la perdería.
function Puente.dejarAlarma(id)
    local L = los()
    local rec = L.Records.get(id)
    local antes = rec and rec.losAutoPreRally
    if not antes then return end
    if Puente.enAlarma(id) then rec.order = type(antes.order) == "table" and LN.copiar(antes.order) or { kind = "follow" } end
    rec.losAutoPreRally, rec.losAutoAvoid = nil, antes.avoid
    local br = L.Brain and L.Brain.state and L.Brain.state[id]
    if br then br.losAutoRallyRole = nil end
    for _, otro in ipairs(Puente.miembros()) do
        local r = L.Records.get(otro)
        if r and r.losAutoPreRally then return end
    end
    L.Records.data().losAutoRally = nil
end

-- Personas ---------------------------------------------------------------------------------

-- Motivos de Enhanced para estar sin tarea (en inglés) -> clave nuestra. Se compara el principio.
local PARADO = {
    { "Needs food", "necesidades" },
    { "No storage", "sinAlmacen" },
    { "Waiting on", "sinMaterial" },
    { "All chores", "alDia" },
    { "All task", "sinTareas" },
    { "Sleeping", "duerme" },
    { "Defending", "defiende" },
}

--- "trabaja", el motivo por el que no lo hace u "otra" si cumple otra orden.
function Puente.trabajo(id)
    local L = los()
    local rec = L.Records.get(id)
    if not rec or rec.lost then return "otra" end
    if Puente.enAlarma(id) then return "alarma" end
    if not Puente.trabajaEnBase(id) then return OCIOSO[L.Orders.of(rec).kind] and "contigo" or "otra" end
    local br = L.Brain and L.Brain.state and L.Brain.state[id]
    if br and br.asleep then return "duerme" end
    local porque = rec.order.auto and Puente.tiene("trabajo") and L.Auto.getIdleReason(id)
    for _, p in ipairs(PARADO) do
        if porque and string.find(porque, p[1], 1, true) == 1 then return p[2] end
    end
    return "trabaja"
end

--- Si está en la base sin más orden que seguirte o esperar: puede ponerse a trabajar.
function Puente.ociosoEnBase(id)
    local L = los()
    local npc = L.Bodies and L.Bodies.byId[id]
    if not npc or npc:isDead() or not Puente.tiene("trabajo") or not L.Auto.hasBase() then return false end
    if Puente.puestoDe(id) or not OCIOSO[L.Orders.of(L.Records.get(id)).kind] or Puente.enAlarma(id) then return false end
    return L.Auto.isNearBase(npc:getX(), npc:getY(), 0) == true
end

-- Luces ------------------------------------------------------------------------------------

--- Enhanced las enciende al entrar de noche y las apaga al vaciarse la habitación. Solo cambia esta partida.
function Puente.fijarLuces(encender, apagar)
    if not Puente.tiene("luces") then return false end
    local c = los().Auto.cfg()
    c.autoRoomLights, c.autoLightsOff = encender, apagar
    return true
end

-- Cocina -----------------------------------------------------------------------------------

local function sirveParaCocinar(o)
    local c = o:getContainer()
    if not c then return false end
    if instanceof(o, "IsoStove") and o:isMicrowave() then return false end
    return (o.isFireInteractionObject and o:isFireInteractionObject()) or (instanceof(o, "IsoStove") and c:isPowered()) or false
end

local function cruda(it)
    return instanceof(it, "Food") and it:isCookable() and not it:isCooked() and not it:isBurnt() and not it:isRotten() and not it:isFrozen()
end

local cocina, proxima = nil, 0

--- "lista", "sinFuego" o "sinCruda"; nil si no se sabe. Lo mismo que pide Enhanced para poner a alguien a cocinar.
function Puente.cocina()
    local L, ahora = los(), getTimestampMs()
    if not Puente.tiene("trabajo") or not L.Auto.hasBase() then return nil end
    if ahora < proxima then return cocina end
    proxima = ahora + COCINA_MS
    local hay, cargada = false, false
    L.eachSquare(L.Storage.base().parts, function(sq)
        cargada = true
        local cosas = sq:getObjects()
        for i = 0, cosas:size() - 1 do if sirveParaCocinar(cosas:get(i)) then hay = true end end
        return hay
    end)
    cocina = nil
    if not cargada then return nil end
    cocina = hay and "sinCruda" or "sinFuego"
    if not hay then return cocina end
    for _, e in ipairs(L.Storage.containers()) do
        if e.c:getFirstEvalRecurse(cruda) then cocina = "lista" break end
    end
    return cocina
end

-- Vehículos --------------------------------------------------------------------------------

local function cerrado(v)
    local p = v:getPartById("TrunkDoor") or v:getPartById("DoorRear")
    return p ~= nil and p:getInventoryItem() ~= nil and p:getDoor() ~= nil and p:getDoor():isLocked()
end

--- Los que están en la base: { { id, nombre, objetos, marcado, cerrado } }. Los marcados se vacían solos.
function Puente.cochesBase()
    local t = {}
    if not Puente.tiene("cochebase") or not los().Auto.hasBase() then return t end
    local St = los().Storage
    Puente.buscarCoche(function(v)
        local parte = los().Auto.isNearBase(v:getX(), v:getY(), JUNTO) and St.trunkPart(v)
        local c = parte and parte:getItemContainer()
        if c then t[#t + 1] = { id = v:getId(), nombre = Puente.nombreCoche(v), objetos = c:getItems():size(), marcado = St.isCar(v) == true, cerrado = cerrado(v) } end
        return false
    end)
    table.sort(t, function(a, b) return a.id < b.id end)
    return t
end

function Puente.marcarCoche(id, si)
    if not Puente.tiene("cochebase") then return false end
    local v = Puente.buscarCoche(function(x) return x:getId() == id end)
    if not v then return false end
    if not si then
        los().Storage.clearCar(v)
        return true
    end
    if not los().Storage.setCar(v) then return false end
    los().Auto.cfg().autoTrunkTransfer = true
    return true
end

return Puente
