-- Adaptador, parte del convoy. Quien te sigue y no cabe en tu vehículo toma otro y repite tu mismo camino: eso lo hace LOS.
-- Pero todos se ponen a 12 casillas de ti, vayan a 20 o a 100 km/h y sean cuantos sean: se alcanzan entre ellos y no les da
-- tiempo a frenar. Aquí cada uno guarda su puesto en la fila, con más hueco cuanto más rápido.
-- LOS apunta en follow.kmh a qué velocidad seguir: se le guarda aparte y se corrige al escribirla.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteCoches"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local HUECO, PARADO = 12, 7    -- Casillas entre dos vehículos: lo menos en marcha, y lo que suma cada puesto al parar.
local PRIMERO = 8              -- Lo que deja LOS con todos parados.
local SEGUNDOS = 1.8           -- Lo que se tarda en reaccionar y frenar.
local LARGO = 55               -- La fila entera cabe aquí: más lejos el juego deja de cargar el terreno.
local TIRA = 1.5               -- km/h por casilla de más o de menos, como LOS.
local CERCA = 30               -- Hasta dónde mira LOS para que alguien venga.
local ATRAS, CADA_MS = 90, 500
local proximo = 0

--- A cuántas casillas del primero debe ir quien ocupa ese puesto. kmh: lo rápido que va el primero.
function Puente.huecoConvoy(puesto, cuantos, kmh)
    if kmh < 2 then return PRIMERO + PARADO * (puesto - 1) end
    local hueco = math.max(HUECO, kmh / 3.6 * SEGUNDOS)
    return puesto * math.max(HUECO * 0.8, math.min(hueco, LARGO / cuantos))
end

local function corregir(f, kmh)
    if f.hold or not f.along or not f.car then return kmh end
    local delante = math.abs(f.car:getCurrentSpeedKmHour())
    local hueco = Puente.huecoConvoy(f.puesto or 1, f.cuantos or 1, delante)
    if delante < 2 and f.along <= hueco + 1.5 then return 0 end
    -- Nunca más de lo que pide LOS, que ya cuenta con su habilidad y con el vehículo.
    return math.max(0, math.min(kmh, delante + (f.along - hueco) * TIRA))
end

local function vigilado(f)
    if f.deLosNuestros then return end
    local kmh = f.kmh
    f.kmh, f.deLosNuestros = nil, true
    setmetatable(f, {
        __index = function(_, k) if k == "kmh" then return kmh end end,
        __newindex = function(t, k, v)
            if k ~= "kmh" then return rawset(t, k, v) end
            local ok, r = LN.cada("Distancia del convoy", corregir, t, v)
            kmh = ok and r or v
        end,
    })
end

local function avisar(id, clave, siempre)
    local p = Puente.dondeEsta(id)
    if p then Puente.anunciar("salida", LN.T(clave, Puente.nombre(id)), siempre, { va = "lugar", x = math.floor(p.x), y = math.floor(p.y), z = 0, nombre = Puente.nombre(id) }) end
end

--- En cada instante; dos veces por segundo pone en orden la fila y mira si alguien se queda atrás.
function Puente.vigilarConvoy(ahora)
    if ahora < proximo then return end
    proximo = ahora + CADA_MS
    if not LN.Config.valor("ConvoyConDistancia") then return end
    local fila = {}
    for _, id in ipairs(Puente.miembros()) do
        local d = los().Drive.get(id)
        local f = d and d.follow
        if f then
            vigilado(f)
            if f.lost and not f.dicho then
                f.dicho = "perdido"
                avisar(id, "Convoy_Perdido", true)
            elseif not f.lost then
                fila[#fila + 1] = { id = id, f = f, along = f.along or 0 }
                if f.along and f.along > ATRAS and not f.dicho then
                    f.dicho = "atras"
                    avisar(id, "Convoy_Atras")
                elseif f.dicho and f.along and f.along < ATRAS / 2 then f.dicho = nil end
            end
        end
    end
    table.sort(fila, function(a, b)
        if a.along ~= b.along then return a.along < b.along end
        return a.id < b.id
    end)
    for i, x in ipairs(fila) do x.f.puesto, x.f.cuantos = i, #fila end
end

--- Lo que enseña el menú de tu vehículo: { pueden = cuántos te siguen a pie, van = si ya hay alguien detrás }. nil si no vas en él.
function Puente.convoy(cocheId, jugador)
    local mio = jugador:getVehicle()
    if not Puente.tiene("convoy") or not mio or mio:getId() ~= cocheId then return nil end
    local n = 0
    for _, id in ipairs(Puente.miembros()) do
        local npc, rec = los().Bodies.byId[id], los().Records.get(id)
        if npc and rec and not npc:isDead() and not npc:getVehicle() and los().Orders.of(rec).kind == "follow" and IsoUtils.DistanceTo(npc:getX(), npc:getY(), mio:getX(), mio:getY()) <= CERCA then n = n + 1 end
    end
    return { pueden = n, van = los().Convoy.any() == true }
end

--- que: "venir" (toman otro vehículo y te siguen) o "parar".
function Puente.mandarConvoy(cocheId, jugador, que)
    local c = Puente.convoy(cocheId, jugador)
    if not c then return false end
    if que == "parar" then los().Convoy.park("the player said so") return true end
    return los().Convoy.ask(jugador:getVehicle()) > 0
end

return Puente
