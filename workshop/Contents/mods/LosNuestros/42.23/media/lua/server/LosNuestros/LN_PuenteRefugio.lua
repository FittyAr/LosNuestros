-- Adaptador, parte del peligro en la base: cuántos zombis hay, si pasa el helicóptero y cómo poner a
-- alguien a cubierto. Enhanced manda a pelear a todos los que estén en la base, sean cuantos sean los
-- zombis; deja en paz a quien tiene losAutoAvoid. LN_Refugio decide cuándo y guarda lo de antes.

require "LosNuestros/LN_PuenteBase"
require "LosNuestros/LN_PuenteCoches"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local JUNTO = 18 -- Casillas alrededor de la base que aún cuentan como estar en ella.
local BUSCAR = 12

function Puente.helicoptero() return isHelicopterActive ~= nil and isHelicopterActive() == true end

--- Si el jugador está en la base o a menos de margen casillas.
function Puente.enBase(jugador, margen)
    return Puente.tiene("refugio") and los().Auto.hasBase() == true and los().Auto.isNearBase(jugador:getX(), jugador:getY(), margen or JUNTO) == true
end

function Puente.cercaDeBase(p, margen) return los().Auto.hasBase() == true and los().Auto.isNearBase(p.x, p.y, margen) == true end

--- Zombis vivos dentro de la base o a menos de margen casillas.
function Puente.zombisEnBase(margen)
    local L, n = los(), 0
    if not Puente.tiene("refugio") or not L.Auto.hasBase() then return 0 end
    local lista = getCell():getZombieList()
    for i = 0, lista:size() - 1 do
        local z = lista:get(i)
        if not z:isDead() and L.Auto.isNearBase(z:getX(), z:getY(), margen) and not L.notOneOfTheDead(z) then n = n + 1 end
    end
    return n
end

local function sitioLibre(x, y, z, dentro)
    local sq = getCell():getGridSquare(x, y, z)
    return sq ~= nil and sq:isFree(false) and (not dentro or not sq:isOutside())
end

--- Casillas libres bajo techo alrededor de un punto, de cerca a lejos: hasta cuantas.
-- centro nil: el almacén principal. Un punto elegido por el jugador vale aunque esté al aire libre.
function Puente.sitiosRefugio(centro, cuantas)
    local ancla = centro or los().Auto.baseAnchor()
    local t = {}
    if not ancla then return t end
    local ax, ay, az = math.floor(ancla.x), math.floor(ancla.y), math.floor(ancla.z or 0)
    if centro and sitioLibre(ax, ay, az, false) then t[1] = { x = ax, y = ay, z = az } end
    for r = 0, BUSCAR do
        for dx = -r, r do
            for dy = -r, r do
                if #t >= cuantas then return t end
                if math.max(math.abs(dx), math.abs(dy)) == r and not (centro and r == 0) and sitioLibre(ax + dx, ay + dy, az, true) then
                    t[#t + 1] = { x = ax + dx, y = ay + dy, z = az }
                end
            end
        end
    end
    return t
end

--- Si está en la base y se le puede poner a cubierto.
function Puente.puedeRefugiarse(id)
    local L = los()
    local rec, npc = L.Records.get(id), L.Bodies and L.Bodies.byId[id]
    if not rec or rec.lost or not npc or npc:isDead() or npc:getVehicle() then return false end
    if Puente.puestoDe(id) or Puente.enAlarma(id) or (Puente.salidaDe(id) or {}).fuera then return false end
    return L.Auto.isNearBase(npc:getX(), npc:getY(), JUNTO) == true
end

--- Lo pone a cubierto. sitio: a dónde va; nil: contigo. Quien ya te sigue no cambia de orden, solo
-- deja de buscar pelea. Devuelve lo que hay que recordar para Puente.salirDelRefugio.
function Puente.refugiar(id, sitio)
    local L = los()
    local rec = L.Records.get(id)
    local antes = { evita = rec.losAutoAvoid, orden = nil }
    rec.losAutoAvoid = true
    local sigue = L.Orders.of(rec).kind == "follow"
    if not sigue then
        antes.orden = LN.copiar(rec.order)
        L.Auto.Jobs.release(id)
        rec.order = sitio and { kind = "wait", x = sitio.x, y = sitio.y, z = sitio.z, lnRefugio = true } or { kind = "follow", lnRefugio = true }
    end
    local br = L.Brain and L.Brain.state and L.Brain.state[id]
    if br then
        br.losAutoRallyRole = "shelter"
        br.autoDefenseTarget, br.autoDefenseUntil = nil, nil
        if not sigue then br.chore = nil end
    end
    return antes
end

--- Vuelve a lo suyo. conOrden falso: solo quita la prudencia (ya tiene, o va a tener, otra orden).
function Puente.salirDelRefugio(id, antes, conOrden)
    local L = los()
    local rec = L.Records.get(id)
    if not rec then return end
    rec.losAutoAvoid = antes.evita
    if type(rec.order) == "table" and rec.order.lnRefugio then
        rec.order.lnRefugio = nil
        if conOrden and antes.orden then rec.order = LN.copiar(antes.orden) end
    end
    local br = L.Brain and L.Brain.state and L.Brain.state[id]
    if br and br.losAutoRallyRole == "shelter" then br.losAutoRallyRole = nil end
end

return Puente
