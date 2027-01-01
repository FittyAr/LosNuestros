-- Adaptador, parte de tu personaje al volante. LOS.Drive conduce a quien encuentre en Bodies.byId con el número que se le
-- da: aquí se le presta tu personaje con un número que nadie más usa, y no aparece al recorrer esa lista. Mientras LOS
-- lleva el vehículo el juego no lee el teclado para él; al soltarlo vuelve a leerlo.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteCoches"
require "LosNuestros/LN_PuenteTrayecto"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local YO = -46001
Puente.YO = YO
local ALCANCE = 40    -- Hasta dónde va andando a por el vehículo.
local PASAJEROS = 15  -- Quienes te siguen a menos de esto suben contigo.
local prestado = {}

local function porId(id) return Puente.buscarCoche(function(v) return v:getId() == id end) end
local function delViaje(viaje) return Puente.buscarCoche(function(v) return v:getKeyId() == viaje.clave and v:getScriptName() == viaje.modelo end) end

local function prestar(jugador)
    local gente = los().Bodies.byId
    local m = getmetatable(gente)
    if m and m.__index ~= prestado then return false end -- Otro mod hace algo parecido: mejor no tocar.
    if not m then setmetatable(gente, { __index = prestado }) end
    prestado[YO] = jugador
    return true
end

local function tieneLlave(j, v)
    if SandboxVars.VehicleEasyUse == true or v:isKeysInIgnition() or v:isHotwired() or j:getInventory():haveThisKeyId(v:getKeyId()) or Puente.llaveDentro(v) then return true end
    if v:isHotwiredBroken() then return false end
    return (j:getPerkLevel(Perks.Electricity) >= 1 and j:getPerkLevel(Perks.Mechanics) >= 2) or j:hasTrait(CharacterTrait.BURGLAR)
end

--- Por qué tu personaje no puede llevar ese vehículo hasta (x, y). nil si puede.
function Puente.impideConducir(cocheId, jugador, x, y)
    local v = porId(cocheId)
    if not v then return "sinCoche" end
    local mio, de = jugador:getVehicle(), Puente.deCoche
    if mio and mio ~= v then return "enOtroCoche" end
    if IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), v:getX(), v:getY()) > ALCANCE then return "cocheLejosTuyo" end
    if v:getVehicleTowing() then return "remolca" end
    local lleva = los().Drive.driverOf(v)
    if (lleva and lleva ~= YO) or (v:isSeatOccupied(0) and v:getCharacter(0) ~= jugador) then return "ocupado" end
    if v:getVehicleTowedBy() then return "remolcado" end
    if Puente.estaVolcado(cocheId) then return "volcado" end
    if not v:isSeatInstalled(0) or not de.arranca(v) then return "noArranca" end
    if not tieneLlave(jugador, v) then return "sinLlaveTuya" end
    if not de.llega(v, x, y, 1) then return "sinGasolinaIda" end
    return nil
end

--- El personaje va al asiento del conductor. Devuelve el viaje.
function Puente.irAlVolante(cocheId, jugador)
    local v = porId(cocheId)
    if v:getCharacter(0) ~= jugador then
        ISTimedActionQueue.clear(jugador)
        if jugador:getVehicle() then ISVehicleMenu.onSwitchSeat(jugador, 0) else ISVehicleMenu.onEnter(jugador, v, 0) end
    end
    return { conductor = YO, clave = v:getKeyId(), modelo = v:getScriptName(), nombre = Puente.nombreCoche(v), cocheId = cocheId }
end

function Puente.yaAlVolante(viaje, jugador)
    local v = delViaje(viaje)
    return v ~= nil and v:getCharacter(0) == jugador
end

function Puente.haciendoAlgo(jugador) return ISTimedActionQueue.getTimedActionQueue(jugador).queue[1] ~= nil end

--- Quién falta por subir de los que te siguen, si hay sitio: su nombre, o nil.
function Puente.faltaSubir(viaje)
    local v, L = delViaje(viaje), los()
    if not v or Puente.deCoche.plazas(v) == 0 then return nil end
    for _, id in ipairs(Puente.miembros()) do
        local npc, rec = L.Bodies.byId[id], L.Records.get(id)
        if npc and rec and rec.order and rec.order.kind == "follow" and not npc:isDead() and not npc:getVehicle()
            and IsoUtils.DistanceTo(npc:getX(), npc:getY(), v:getX(), v:getY()) <= PASAJEROS then return Puente.nombre(id) end
    end
    return nil
end

local TECLAS = { "FORWARD", "BACKWARD", "LEFT", "RIGHT", "BRAKE" }
--- ¿Estás usando los mandos del vehículo?
function Puente.mandosPulsados(jugador)
    -- Con el mapa abierto las teclas mueven el mapa.
    if ISWorldMap_instance and ISWorldMap_instance:isVisible() then return false end
    for _, t in ipairs(TECLAS) do if isKeyDown(KeybindId[t]) then return true end end
    local mando = jugador:getJoypadBind()
    return mando ~= -1 and (isJoypadRTPressed(mando) or isJoypadLTPressed(mando) or math.abs(getJoypadMovementAxisX(mando)) > 0.4)
end

-- Bajarse, cambiar de asiento o apagar el motor es querer dejarlo.
local function quiereDejarlo(jugador)
    local a = ISTimedActionQueue.getTimedActionQueue(jugador).queue[1]
    local que = a and a.Type
    return que == "ISStopVehicle" or que == "ISExitVehicle" or que == "ISSwitchVehicleSeat" or que == "ISShutOffVehicleEngine"
end

--- LOS toma el volante en tu nombre. alTerminar(ok, motivo).
function Puente.tomarVolante(viaje, jugador, x, y, alTerminar)
    local v = delViaje(viaje)
    if not v or not prestar(jugador) then return false end
    local ok = los().Drive.takeWheel(YO, v, { solo = true, park = true, quiet = true, town = false, kmh = LN.Config.valor("ConducirKmh"), onDone = function(_, bien, motivo)
        prestado[YO] = nil
        LN.intentar("Fin de tu trayecto", alTerminar, bien, motivo)
    end })
    if ok and Puente.conducir(viaje, x, y) then return true end
    Puente.soltarVolante()
    return false
end

--- Te devuelve los mandos. Se puede llamar siempre.
function Puente.soltarVolante()
    if Puente.tiene("conductor") and los().Drive.isDriver(YO) then los().Drive.endNow(YO, "the player takes the wheel") end
    prestado[YO] = nil
end

--- ¿Está LOS buscando por dónde ir, con el vehículo parado?
function Puente.buscaPaso()
    local d = los().Drive.get(YO)
    return d ~= nil and d.phase == "plan"
end

-- Con qué palabras acaba LOS un trayecto.
local PARO = { ["gave up"] = "atascado", ["the car has rolled"] = "volcado", ["it is no longer at the wheel"] = "bajaste", ["the car is gone"] = "sinCoche" }
--- Por qué paró, para decirlo: la clave de un texto Conductor_Fin_*.
function Puente.porqueParo(motivo)
    motivo = tostring(motivo)
    if string.find(motivo, "it won't start", 1, true) then return "noArranca" end
    return PARO[motivo] or "otro"
end

--- Por qué hay que parar ahora: "tuyo" (lo quieres tú), "sinGasolinaCamino" o nil.
function Puente.debeSoltar(viaje, jugador)
    if jugador:isDead() or Puente.mandosPulsados(jugador) or quiereDejarlo(jugador) then return "tuyo" end
    local v = delViaje(viaje)
    -- Sin gasolina LOS mandaría a su conductor a buscar un bidón, y tu personaje no sabe obedecer a eso.
    if v and Puente.deCoche.gasolina(v) <= 0 then return "sinGasolinaCamino" end
    return nil
end

return Puente
