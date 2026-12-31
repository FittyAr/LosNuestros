-- Adaptador, parte de los vehículos: cuáles sirven, subir, conducir, guardarlos cuando se alejan y
-- volver a ponerlos. Un coche lejos de ti es una tabla (la de LOS.Cars); LOS la conserva en
-- la ficha del conductor (convoyAway) y mueve más deprisa a quien lleva convoyCar.

require "LosNuestros/LN_PuenteSalidas"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local CERCA_COCHE = 40
local LITROS_CASILLA = 0.0018 -- El consumo de LOS.Cars si no lo publica.
local embarcados = {}
local enUso = {} -- [clave] = vehículo de un viaje en marcha: sigue sirviendo cuando su zona se descarga.
local puede = function() return true end -- (clave, id, solo): lo decide LN_Vehiculos.

local function cuerpo(id)
    local L = los()
    local npc = L.Bodies and L.Bodies.byId[id]
    return npc and not npc:isDead() and npc or nil
end

local function distancia(a, b) return IsoUtils.DistanceTo(a:getX(), a:getY(), b:getX(), b:getY()) end

local function gasolina(v)
    local t = v:getPartById("GasTank")
    return t and t:getContainerContentAmount() or 0, t and t:getContainerCapacity() or 0
end

local function arranca(v)
    local motor, bateria = v:getPartById("Engine"), v:getPartById("Battery")
    local carga = bateria and bateria:getInventoryItem()
    return motor ~= nil and motor:getCondition() > 0 and v:getEngineQuality() > 0 and carga ~= nil and carga:getCurrentUsesFloat() > 0.1 and gasolina(v) > 0
end

-- El juego también da por ocupado un asiento con mucha carga encima. Solo importa en el del conductor.
local function nadieEn(v)
    for a = 0, v:getMaxPassengers() - 1 do if v:getCharacter(a) then return false end end
    return true
end
local function vacio(v) return nadieEn(v) and not v:isSeatOccupied(0) end

local function plazas(v)
    local n = 0
    for a = 0, v:getMaxPassengers() - 1 do if v:isSeatInstalled(a) and not v:isSeatOccupied(a) then n = n + 1 end end
    return n
end

local function nombre(v)
    local clave = "IGUI_VehicleName" .. tostring(v:getScript():getName())
    return getTextOrNull(clave) or tostring(v:getScript():getName())
end

local function buscar(prueba)
    local lista = los().vehicles()
    for i = 0, lista:size() - 1 do
        local v = lista:get(i)
        if prueba(v) then return v end
    end
    return nil
end

Puente.buscarCoche, Puente.nombreCoche = buscar, nombre

-- El número de la llave y el modelo se conservan al guardar un vehículo y volver a ponerlo; sus otros números, no.
local function claveDe(llave, modelo) return string.format("%d:%s", llave, modelo) end
local function clave(v) return claveDe(v:getKeyId(), v:getScriptName()) end
Puente.claveCoche = clave

function Puente.claveViaje(viaje) return claveDe(viaje.clave, viaje.modelo) end

local function ficha(v) return v and { clave = clave(v), nombre = nombre(v), x = math.floor(v:getX()), y = math.floor(v:getY()) } or nil end

function Puente.cocheDe(c) return ficha(buscar(function(v) return clave(v) == c end)) end
function Puente.cochePorId(id) return ficha(buscar(function(v) return v:getId() == id end)) end

--- Todos los que están cargados: { [clave] = { clave, nombre, x, y } }.
function Puente.cochesCargados()
    local t = {}
    buscar(function(v)
        t[clave(v)] = ficha(v)
        return false
    end)
    return t
end

--- El coche de un viaje, si está cargado en el mundo.
local function real(viaje) return buscar(function(v) return v:getKeyId() == viaje.clave and v:getScriptName() == viaje.modelo end) end

-- LOS conduce y guarda un solo vehículo. El de atrás viaja guardado (ver Puente.recogerRemolque).
local function impedimento(v)
    local detras = v:getVehicleTowing()
    if detras and not LN.Config.valor("LlevarRemolque") then return "remolca" end
    if detras and detras:getAnimals():size() > 0 then return "animales" end -- Al guardarlo se perderían.
    if v:getVehicleTowedBy() then return "remolcado" end
    if not vacio(v) or los().Drive.driverOf(v) or (detras and not nadieEn(detras)) then return "ocupado" end
    if not v:isSeatInstalled(0) or not arranca(v) then return "noArranca" end
    return nil
end

--- Coches vacíos y que funcionan cerca del jugador, del más cercano al más lejano.
function Puente.coches(jugador, radio)
    local t, lista = {}, los().vehicles()
    for i = 0, lista:size() - 1 do
        local v = lista:get(i)
        local d = distancia(jugador, v)
        if d <= radio and not impedimento(v) then
            local hay, cabe = gasolina(v)
            t[#t + 1] = { id = v:getId(), clave = clave(v), x = math.floor(v:getX()), y = math.floor(v:getY()), nombre = nombre(v), plazas = plazas(v), gasolina = cabe > 0 and hay / cabe or 0, distancia = d }
        end
    end
    table.sort(t, function(a, b) return a.distancia < b.distancia end)
    return t
end

local function llaveDe(quien, v) return quien:getInventory():haveThisKeyId(v:getKeyId()) end

-- LOS la busca al sentarse en guantera, maletero y asientos.
local function llaveDentro(v)
    for i = 0, v:getPartCount() - 1 do
        local caja = v:getPartByIndex(i):getItemContainer()
        if caja and caja:haveThisKeyId(v:getKeyId()) then return true end
    end
    return false
end

Puente.llaveDentro = llaveDentro

--- Cómo podría arrancarlo: "propio", "tuya" (con la llave que llevas tú) o nil.
local function comoArranca(npc, v, jugador)
    if SandboxVars.VehicleEasyUse == true or v:isKeysInIgnition() or v:isHotwired() or llaveDe(npc, v) or llaveDentro(v) then return "propio" end
    if not v:isHotwiredBroken() and npc:getPerkLevel(Perks.Electricity) >= 1 and npc:getPerkLevel(Perks.Mechanics) >= 2 then return "propio" end
    return jugador and distancia(jugador, v) <= CERCA_COCHE and llaveDe(jugador, v) and "tuya" or nil
end

--- Reparte los asientos. Devuelve { conductor, ids, conTuLlave } o nil y el motivo.
-- solo: el vehículo lo elige el mod (ver LN.Vehiculos.puede).
local function repartir(v, ids, jugador, solo)
    local cerca, conductor, como, permiso = {}, nil, nil, false
    for _, id in ipairs(ids) do
        local npc = cuerpo(id)
        if npc and distancia(npc, v) <= CERCA_COCHE then
            cerca[#cerca + 1] = id
            local suyo = puede(clave(v), id, solo)
            permiso = permiso or suyo
            local c = suyo and los().Ages.mayDrive(los().Records.get(id)) and comoArranca(npc, v, jugador)
            if c and (not conductor or (como == "tuya" and c == "propio")) then conductor, como = id, c end
        end
    end
    if #cerca == 0 then return nil, "cocheLejos" end
    if not permiso then return nil, "sinPermiso" end
    if not conductor then return nil, "sinLlave" end
    local van, caben = { conductor }, plazas(v)
    for _, id in ipairs(cerca) do if id ~= conductor and #van < caben then van[#van + 1] = id end end
    return { conductor = conductor, ids = van, conTuLlave = como == "tuya" }
end

local function llega(v, x, y, veces)
    return gasolina(v) >= Puente.consumo(IsoUtils.DistanceTo(v:getX(), v:getY(), x, y)) * veces + 1
end

-- Lo que LN_PuenteConductor mira del vehículo.
Puente.deCoche = { arranca = arranca, gasolina = gasolina, plazas = plazas, llega = llega }

function Puente.repartir(cocheId, ids, jugador)
    local v = buscar(function(x) return x:getId() == cocheId end)
    if not v then return nil, "sinCoche" end
    return repartir(v, ids, jugador)
end

local function viajeEn(v, r, x, y, jugador)
    if r.conTuLlave then
        local llave = llaveDe(jugador, v)
        local de = llave:getContainer()
        if de then de:Remove(llave) end
        cuerpo(r.conductor):getInventory():AddItem(llave)
    end
    return {
        clave = v:getKeyId(), modelo = v:getScriptName(), nombre = nombre(v), conductor = r.conductor, ids = r.ids,
        casa = { x = math.floor(v:getX()), y = math.floor(v:getY()) }, zona = { x = x, y = y },
    }
end

--- Prepara el viaje de una misión. Devuelve el viaje, que se guarda con la salida, o nil y el motivo.
function Puente.nuevoViaje(cocheId, ids, x, y, jugador)
    local v = buscar(function(o) return o:getId() == cocheId end)
    if not v then return nil, "sinCoche" end
    local r, motivo = repartir(v, ids, jugador)
    if not r then return nil, motivo end
    if not llega(v, x, y, 2) then return nil, "sinGasolina" end
    return viajeEn(v, r, x, y, jugador)
end

--- Prepara un viaje solo de ida a la base en el vehículo que lleve a más gente y, a igualdad, el más
-- cercano. cocheId: solo en ese. Devuelve el vehículo y el reparto, o nil y el motivo. No cambia nada.
local function elegir(ids, x, y, jugador, cocheId)
    local mejor, r, cerca, motivo
    buscar(function(v)
        if cocheId and v:getId() ~= cocheId then return false end
        local suyo, no = repartir(v, ids, jugador, cocheId == nil)
        local estorbo, detras = impedimento(v), v:getVehicleTowing()
        -- El de atrás también puede ser «solo tuyo»: entonces se lo llevan si se lo pides tú.
        if not estorbo and suyo and detras and not cocheId and not puede(clave(detras), suyo.conductor) then estorbo = "remolca" end
        if estorbo then
            if no == "sinPermiso" and not cocheId then return false end -- Un coche cualquiera que tampoco sirve.
            if no ~= "cocheLejos" then suyo, no = nil, estorbo end
        end
        if suyo and not llega(v, x, y, 1) then suyo, no = nil, "sinGasolinaIda" end
        if suyo then
            local d = distancia(cuerpo(suyo.conductor), v)
            if not r or #suyo.ids > #r.ids or (#suyo.ids == #r.ids and d < cerca) then mejor, r, cerca = v, suyo, d end
        elseif (cocheId or no ~= "cocheLejos") and (not motivo or motivo == "sinPermiso") then motivo = no end
        return false
    end)
    if not mejor then return nil, motivo or (cocheId and "sinCoche" or "sinCocheCerca") end
    return mejor, r
end

--- Por qué no pueden ir a ese punto en ese vehículo. nil si pueden.
function Puente.impideVuelta(ids, x, y, jugador, cocheId)
    local v, motivo = elegir(ids, x, y, jugador, cocheId)
    return not v and motivo or nil
end

--- Prepara el viaje de ida a la base. Devuelve el viaje o nil y el motivo.
function Puente.viajeDeVuelta(ids, x, y, jugador, cocheId)
    local mejor, r = elegir(ids, x, y, jugador, cocheId)
    if not mejor then return nil, r end
    local viaje = viajeEn(mejor, r, x, y, jugador)
    viaje.casa, viaje.zona = viaje.zona, viaje.casa -- Va hacia casa desde el principio.
    return viaje
end

function Puente.juntoAlCoche(cocheId, id)
    local npc, v = cuerpo(id), buscar(function(o) return o:getId() == cocheId end)
    return npc ~= nil and v ~= nil and distancia(npc, v) <= CERCA_COCHE
end

function Puente.puntoBase()
    local a = los().Auto.hasBase() and los().Auto.baseAnchor()
    return a and { x = a.x, y = a.y } or nil
end

function Puente.juntoABase(x, y) return los().Auto.isNearBase(x, y) == true end

function Puente.dondeEsta(id)
    local npc, rec = cuerpo(id), los().Records.get(id)
    return rec and { x = npc and npc:getX() or rec.x, y = npc and npc:getY() or rec.y, z = npc and npc:getZ() or rec.z or 0 } or nil
end

--- LOS deja que quien te sigue tome cualquier coche que arranque para ir detrás del tuyo, y mira antes si
-- se llega al asiento del conductor. Ahí se le dice que no. Quien ya lo conduce no se ve afectado.
function Puente.vigilarPermisos(fn)
    puede = fn
    local L = los()
    local D = L.Drive
    if not Puente.tiene("permisos") or D.lnPermisos then return end
    D.lnPermisos = true
    local esConductor, puerta, ultimo = D.isDriver, L.seatDoorSpot, nil
    -- El convoy pregunta por cada persona justo antes de buscarle un coche.
    function D.isDriver(id)
        ultimo = id
        return esConductor(id)
    end
    function L.seatDoorSpot(v, asiento)
        -- Quien ya tiene sitio en otro tampoco se va detrás de ti a mitad de camino.
        if asiento == 0 and not v:getDriver() and not D.driverOf(v) and (embarcados[ultimo or 0] or not puede(clave(v), ultimo)) then return nil end
        return puerta(v, asiento)
    end
end

function Puente.consumo(casillas) return casillas * (los().Cars.FUEL_TILE or LITROS_CASILLA) end

--- Elige a quien puede llevar ahora el coche del viaje, entre estos. nil si nadie.
function Puente.quienVa(viaje, ids)
    local v = real(viaje)
    return v and repartir(v, ids, nil) or nil
end

-- Subir y conducir --------------------------------------------------------------------

--- LOS deja subir y seguir sentado a quien va en un convoy: los nuestros cuentan como tal.
function Puente.vigilarViajes()
    embarcados, enUso = {}, {}
    local C = los().Convoy
    if C.lnViajes then return end
    C.lnViajes = true
    local antes = C.rideFor
    function C.rideFor(id) return antes(id) or embarcados[id] end
end

--- El conductor va al volante y el resto a sus asientos. alTerminar(ok, motivo).
function Puente.subir(viaje, ids, alTerminar)
    local v = real(viaje)
    if not v then return false end
    enUso[clave(v)] = v
    for _, id in ipairs(ids) do
        los().Records.get(id).order = { kind = "follow", lnViaje = true }
        if id ~= viaje.conductor then embarcados[id] = v end
    end
    return los().Drive.takeWheel(viaje.conductor, v, { solo = true, park = true, getOut = true, onDone = function(_, ok, motivo)
        LN.intentar("Fin del trayecto", alTerminar, ok, motivo)
    end }) == true
end

--- ¿Funciona todavía el coche del viaje?
function Puente.cocheArranca(viaje)
    local v = real(viaje)
    return v ~= nil and arranca(v)
end

--- ¿Está sentado en el coche del viaje?
function Puente.sentado(viaje, id)
    local npc = cuerpo(id)
    local v = npc and npc:getVehicle()
    return v ~= nil and v:getKeyId() == viaje.clave
end

function Puente.alVolante(viaje) return los().Drive.isDriver(viaje.conductor) == true end

function Puente.bajar(viaje, ids)
    for _, id in ipairs(ids) do embarcados[id] = nil end
    if los().Drive.isDriver(viaje.conductor) then los().Drive.endNow(viaje.conductor, "mission over") end
end

--- viaje: si era quien conducía, suelta el volante.
function Puente.bajarA(id, viaje)
    embarcados[id] = nil
    if viaje and viaje.conductor == id and los().Drive.isDriver(id) then los().Drive.endNow(id, "another order") end
end

--- ¿Conserva la orden de ir sentado, o le han dado otra?
function Puente.sigueDeViaje(id)
    local rec = los().Records.get(id)
    return rec ~= nil and rec.order ~= nil and rec.order.lnViaje == true
end

--- La orden de alguien, para reponerla al bajar.
function Puente.ordenDe(id)
    local rec = los().Records.get(id)
    return rec and LN.copiar(rec.order) or nil
end

function Puente.reponerOrden(id, orden)
    local rec = los().Records.get(id)
    if rec and orden then rec.order, rec.objective = LN.copiar(orden), { kind = "none" } end
end

-- Lejos de ti --------------------------------------------------------------------------

--- El coche cargado: { x, y } o nil.
function Puente.cocheEn(viaje)
    local v = real(viaje)
    return v and { x = v:getX(), y = v:getY() } or nil
end

function Puente.tieneCuerpo(id) return cuerpo(id) ~= nil end

local function esMaletero(p)
    local id = string.lower(tostring(p:getId()))
    return string.find(id, "truckbed", 1, true) ~= nil or string.find(id, "trunk", 1, true) ~= nil
end

local function pesa(tipo)
    local o = getScriptManager():FindItem(tipo)
    return o and o:getActualWeight() or 0.1
end

--- Quita el coche del mundo y lo guarda en el viaje con sus piezas y su carga.
function Puente.guardarCoche(viaje)
    -- Si su zona ya se descargó, el juego lo quita de la lista, pero el objeto vale y borrarlo lo borra también de la partida.
    local v = real(viaje) or enUso[Puente.claveViaje(viaje)]
    if not v then return false end
    for a = 0, v:getMaxPassengers() - 1 do
        local quien = v:getCharacter(a)
        if quien and quien == getSpecificPlayer(0) then return false end
    end
    local datos = {}
    los().Cars.capture(datos, v)
    for i = 0, v:getPartCount() - 1 do
        local p = v:getPartByIndex(i)
        local caja = p:getItemContainer()
        if caja and esMaletero(p) and not viaje.maletero then viaje.maletero = { parte = p:getId(), cabe = caja:getCapacity(), cosas = 0 } end
    end
    if not v:isRemovedFromWorld() and v:isEngineRunning() then v:shutOff() end
    v:permanentlyRemove()
    enUso[Puente.claveViaje(viaje)] = nil
    viaje.datos = datos
    LN.info("%s guardado en %d,%d", viaje.modelo, math.floor(datos.x), math.floor(datos.y))
    return true
end

--- Quita del mundo lo que el coche del viaje lleva enganchado y lo guarda con él, con su carga. Al llegar se
-- pone a su lado: remolcarlo de verdad no funciona, porque LOS empuja con el peso de un solo vehículo.
function Puente.recogerRemolque(viaje)
    local v = real(viaje)
    local detras = v and v:getVehicleTowing()
    if not detras or viaje.remolque or not nadieEn(detras) or detras:getAnimals():size() > 0 then return end
    local r = { clave = detras:getKeyId(), modelo = detras:getScriptName(), nombre = nombre(detras), datos = {} }
    los().Cars.capture(r.datos, detras)
    if detras:isEngineRunning() then detras:shutOff() end
    viaje.remolque = r
    detras:permanentlyRemove() -- También lo desengancha.
    LN.info("Remolque %s guardado con %s", r.modelo, viaje.modelo)
end

--- Quién viaja en el coche guardado: van más deprisa y LOS lo repone cuando aparecen.
function Puente.viajan(viaje, ids, van)
    local jefe = los().Records.get(viaje.conductor)
    if jefe then jefe.convoyAway = viaje.datos end
    for _, id in ipairs(ids) do
        local rec = los().Records.get(id)
        if rec then rec.convoyCar = van and van[id] and viaje.conductor or nil end
    end
end

--- LOS ya lo ha vuelto a poner.
function Puente.repuesto(viaje)
    local jefe = los().Records.get(viaje.conductor)
    return viaje.datos ~= nil and jefe ~= nil and jefe.convoyAway == nil and real(viaje) ~= nil
end

function Puente.olvidarCoche(viaje, ids)
    local jefe = los().Records.get(viaje.conductor)
    if jefe then jefe.convoyAway = nil end
    for _, id in ipairs(ids) do
        local rec = los().Records.get(id)
        if rec then rec.convoyCar = nil end
    end
end

--- Pone un coche guardado cerca de un punto, si está cargado y no lo ves aparecer.
function Puente.ponerCoche(datos, x, y)
    x, y = math.floor(x), math.floor(y)
    local sq = getCell():getGridSquare(x, y, 0)
    if not sq then return false end
    if Puente.tiene("aparcar") then return los().Cars.makeCar(datos, sq, x, y, true) ~= nil end -- Elige el sitio LN_PuenteAparcar.
    local sitio = los().Cars.spotNear(x, y, true)
    if not sitio or los().inView(sitio) then return false end
    return los().Cars.makeCar(datos, sitio, x, y, true) ~= nil
end

--- Pasa al maletero guardado lo que alguien lleva para el grupo, hasta llenarlo. Devuelve cuántas cosas.
function Puente.cargarMaletero(viaje, id)
    local m, rec = viaje.maletero, los().Records.get(id)
    if not (m and viaje.datos and rec) or cuerpo(id) then return 0 end
    local parte
    for _, p in ipairs(viaje.datos.parts or {}) do if p.id == m.parte and not p.none then parte = p end end
    if not parte then return 0 end
    parte.items = parte.items or {}
    local peso, quedan, n = 0, {}, 0
    for _, e in ipairs(parte.items) do peso = peso + pesa(e.type) end
    for _, e in ipairs(rec.carried or {}) do
        local w = e.type and e.md and e.md.LOS_Haul and pesa(e.type)
        if w and peso + w <= m.cabe then
            peso, n = peso + w, n + 1
            table.insert(parte.items, e)
        else
            quedan[#quedan + 1] = e
        end
    end
    if n == 0 then return 0 end
    rec.carried = quedan
    -- LOS cuenta lo encontrado para saber cuándo no pueden con más.
    if rec.order and rec.order.found then rec.order.found = math.max(0, rec.order.found - n) end
    m.cosas = m.cosas + n
    return n
end

return Puente
