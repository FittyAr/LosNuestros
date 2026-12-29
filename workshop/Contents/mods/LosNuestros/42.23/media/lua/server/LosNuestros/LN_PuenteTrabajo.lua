-- Adaptador, parte del trabajo en la base: qué hace cada uno y por qué no, en qué se centra, qué queda
-- pendiente, alarma, luces y vehículos que se vacían en el almacén. La cocina va en LN_PuenteCocina.

require "LosNuestros/LN_PuenteBase"
require "LosNuestros/LN_PuenteCoches"
require "LosNuestros/LN_PuenteSuciedad"
require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Catalogo"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local JUNTO = 18         -- Casillas alrededor de la base en las que Enhanced aún descarga un vehículo.
local PENDIENTE_MS = 10000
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
    if Puente.deGuardia(id) then return "guardia" end
    if not Puente.trabajaEnBase(id) then return OCIOSO[L.Orders.of(rec).kind] and "contigo" or "otra" end
    local br = L.Brain and L.Brain.state and L.Brain.state[id]
    if br and br.asleep then return "duerme" end
    local porque = rec.order.auto and Puente.tiene("trabajo") and L.Auto.getIdleReason(id)
    for _, p in ipairs(PARADO) do
        if porque and string.find(porque, p[1], 1, true) == 1 then return p[2] end
    end
    return "trabaja"
end

--- Si está en la base siguiéndote, esperando o con una sola tarea: puede ponerse a trabajar en todo.
function Puente.ociosoEnBase(id)
    local L = los()
    local npc = L.Bodies and L.Bodies.byId[id]
    if not npc or npc:isDead() or not Puente.tiene("trabajo") or not L.Auto.hasBase() then return false end
    local orden = L.Orders.of(L.Records.get(id)).kind
    if Puente.puestoDe(id) or not (OCIOSO[orden] or LN.Catalogo.EXCLUSIVAS[orden]) or Puente.enAlarma(id) then return false end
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

-- Vehículos --------------------------------------------------------------------------------

local function cerrado(v)
    local p = v:getPartById("TrunkDoor") or v:getPartById("DoorRear")
    return p ~= nil and p:getInventoryItem() ~= nil and p:getDoor() ~= nil and p:getDoor():isLocked()
end

-- Los que no hay que tocar se guardan por su número de la base de datos del juego, que no cambia.
local function intocables() return LN.Estado.datos().intocables end

--- Los que están en la base: { { id, nombre, objetos, marcado, cerrado } }. Los marcados se vacían solos.
function Puente.cochesBase()
    local t = {}
    if not Puente.tiene("cochebase") or not los().Auto.hasBase() then return t end
    local St, todos = los().Storage, LN.Config.valor("VaciarCoches")
    Puente.buscarCoche(function(v)
        local parte = los().Auto.isNearBase(v:getX(), v:getY(), JUNTO) and St.trunkPart(v)
        local c = parte and parte:getItemContainer()
        if c then
            t[#t + 1] = {
                id = v:getId(), nombre = Puente.nombreCoche(v), objetos = c:getItems():size(), cerrado = cerrado(v),
                marcado = St.isCar(v) == true or (todos and not intocables()[tostring(v:getSqlId())]),
            }
        end
        return false
    end)
    table.sort(t, function(a, b) return a.id < b.id end)
    return t
end

--- Un vehículo que es solo del jugador no se vacía al aparcarlo en la base.
function Puente.respetarCoche(clave, si)
    local v = Puente.buscarCoche(function(x) return Puente.cochePorId(x:getId()).clave == clave end)
    if v then intocables()[tostring(v:getSqlId())] = si or nil end
end

--- Elige si un vehículo de la base se vacía o no se toca.
function Puente.marcarCoche(id, si)
    if not Puente.tiene("cochebase") then return false end
    local St = los().Storage
    local v = Puente.buscarCoche(function(x) return x:getId() == id end)
    if not v then return false end
    intocables()[tostring(v:getSqlId())] = not si or nil
    if not si then St.clearCar(v)
    elseif not LN.Config.valor("VaciarCoches") and not St.isCar(v) and not St.setCar(v) then return false end
    if si then los().Auto.cfg().autoTrunkTransfer = true end
    return true
end

-- La lista de LOS (dos como mucho) y, si toca, todo lo aparcado en la base.
local function paraVaciar(suyos)
    local t, ya = {}, {}
    for _, e in ipairs(suyos) do t[#t + 1], ya[e.id] = e, true end
    if not LN.Config.valor("VaciarCoches") or not los().Auto.hasBase() then return t end
    Puente.buscarCoche(function(v)
        local clave = v:getSqlId()
        if not ya[clave] and not intocables()[tostring(clave)] and los().Auto.isNearBase(v:getX(), v:getY(), JUNTO) and los().Storage.trunkPart(v) then
            t[#t + 1] = { id = clave }
        end
        return false
    end)
    return t
end

--- Enhanced solo vacía los vehículos marcados uno a uno. Mientras busca cuál descargar se le da la
-- lista completa; el resto del tiempo LOS ve la suya.
function Puente.vaciarCoches()
    if not Puente.tiene("cochebase") then return end
    if LN.Config.valor("VaciarCoches") then los().Auto.cfg().autoTrunkTransfer = true end
    local T, St = los().Auto.Trunk, los().Storage
    if T.lnEnvuelto then return end
    T.lnEnvuelto = true
    local function conTodos(fn)
        return function(...)
            local lista = St.cars
            St.cars = function() return paraVaciar(lista()) end
            local r = { pcall(fn, ...) }
            St.cars = lista
            if not r[1] then error(r[2], 0) end
            return r[2], r[3]
        end
    end
    T.checkAuto, T.findDesignatedCar = conTodos(T.checkAuto), conTodos(T.findDesignatedCar)
end

--- El menú de hablar con alguien falla en Enhanced cuando hay un vehículo marcado: pide un submenú a
-- la rueda de LOS, que no es un menú de verdad. Ahí se le oculta el vehículo.
function Puente.arreglarRueda()
    local L = los()
    if not Puente.tiene("rueda") or L.Talk.lnEnvuelto then return end
    L.Talk.lnEnvuelto = true
    local original = L.Talk.addOptions
    L.Talk.addOptions = function(menu, ...)
        if menu.getX then return original(menu, ...) end
        local T = L.Auto.Trunk
        local hay = T.hasVehicle
        T.hasVehicle = function() return false end
        local r = { pcall(original, menu, ...) }
        T.hasVehicle = hay
        if not r[1] then error(r[2], 0) end
        return r[2]
    end
end

--- Enhanced marca lo que alguien no entrega con `true`, y la ventana de comercio de LOS espera el motivo
--- en texto: sin esto falla al abrirla con quien lleve un arma o algo marcado como favorito.
function Puente.arreglarComercio()
    local L = los()
    if not Puente.tiene("reservado") or L.Trade.lnEnvuelto then return end
    L.Trade.lnEnvuelto = true
    local original = L.Trade.kept
    L.Trade.kept = function(...)
        local suyo = original(...)
        for objeto, motivo in pairs(suyo or {}) do
            if type(motivo) ~= "string" then suyo[objeto] = "theirs" end
        end
        return suyo
    end
end

--- Enhanced 1.13.0 usa dos funciones suyas antes de definirlas, al coser y al mirar si un sastre puede arreglar
-- algo; ahí las busca entre las globales y falla. Se ponen solo si no existen: donde Enhanced tiene la suya, usa esa.
function Puente.completarEnhanced()
    -- Quién lleva algo roto lo vuelve a mirar LOS, que no hace nada si no hay nadie.
    if hasHoleNearBase == nil then hasHoleNearBase = function() return true end end
    if baseHasItem == nil then
        baseHasItem = function(vale)
            local L = los()
            for _, e in ipairs(L.Storage.containers() or {}) do
                if e.c and e.c:getFirstEvalRecurse(vale) then return true end
            end
            for _, id in ipairs(Puente.miembros()) do
                local npc = L.Bodies.byId[id]
                if npc and not npc:isDead() and npc:getInventory():getFirstEvalRecurse(vale) then return true end
            end
            return false
        end
    end
end

-- En qué se centra cada uno ------------------------------------------------------------------

--- Categorías de Enhanced que van primero para esta persona: { food = true }.
function Puente.primeras(id)
    local t = {}
    if not Puente.tiene("roles") then return t end
    for cat, v in pairs((los().Auto.prioritiesTable() or {})[tostring(id)] or {}) do if v == 1 then t[cat] = true end end
    return t
end

--- Falso si no puede dedicarse a eso (un menor, por ejemplo).
function Puente.ponerPrioridad(id, cat, valor)
    local rec = los().Records.get(id)
    if not rec or (valor and not los().Auto.categoryAllowedFor(rec, cat)) then return false end
    los().Auto.setPriority(id, cat, valor)
    return true
end

-- Lo que queda por hacer ----------------------------------------------------------------------

local pendiente, proxima = nil, 0

local function hayEnAlmacen(prueba)
    for _, e in ipairs(los().Storage.containers()) do if e.c:getFirstEvalRecurse(prueba) then return true end end
    return false
end

--- { manchas, lejia, fregona, basura, ordenar }: qué falta por limpiar, con qué, y si hay cosas fuera de su sitio.
function Puente.porHacer()
    local L, ahora = los(), getTimestampMs()
    if not Puente.tiene("pendiente") or not L.Auto.hasBase() then return nil end
    if ahora < proxima and pendiente then return pendiente end
    proxima = ahora + PENDIENTE_MS
    local _, manchas = L.Clean.need(ahora)
    pendiente = { manchas = manchas or 0, basura = Puente.suciedad(), ordenar = L.Auto.BaseSort.hasWork(ahora) == true }
    if pendiente.manchas > 0 then pendiente.lejia, pendiente.fregona = hayEnAlmacen(L.wantTests.bleach), hayEnAlmacen(L.wantTests.scrubber) end
    return pendiente
end

return Puente
