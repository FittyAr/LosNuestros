-- Adaptador, parte del trayecto: salir sin esperar, ir a la velocidad elegida cuando no se ve y calcular
-- cuánto falta. LOS busca la ruta entera antes de mover el vehículo, y para 5000 casillas tarda más de un minuto:
-- aquí se le pide un tramo corto por carretera y, antes de acabarlo, el siguiente.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteCoches"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local TRAMO, HOLGURA = 110, 50 -- Largo de un tramo y cuánto puede apartarse su final para caer en una carretera.
local CAMBIO = 50              -- A esta distancia del final se pide el siguiente. LOS frena mucho después.
local FUERA_DE_VISTA = 80      -- Dónde siguen los que salen sin conducir: LOS los haría aparecer a 45 del jugador.
local OTRO_PASO_S = 5          -- Lo más que se cuenta entre dos pasos, por si el juego estuvo en pausa.

local function distancia(a, x, y) return IsoUtils.DistanceTo(a.x, a.y, x, y) end
local function entre(v, a, b) return math.max(a, math.min(b, v)) end

-- El punto de carretera más cercano a (x, y), mirando el mapa y no el terreno cargado.
local function enCarretera(x, y)
    local zonas = getWorld():getMetaGrid():getZonesIntersecting(math.floor(x - HOLGURA), math.floor(y - HOLGURA), 0, HOLGURA * 2, HOLGURA * 2)
    local mejor, d
    for i = 0, zonas:size() - 1 do
        local z = zonas:get(i)
        if z:getType() == "Nav" and z:isRectangle() then
            local p = {
                x = math.floor(entre(x, z:getX() + 1, z:getX() + math.max(1, z:getWidth() - 2))),
                y = math.floor(entre(y, z:getY() + 1, z:getY() + math.max(1, z:getHeight() - 2))),
            }
            local e = distancia(p, x, y)
            if e <= HOLGURA and (not d or e < d) then mejor, d = p, e end
        end
    end
    return mejor
end

Puente.enCarretera = enCarretera

local function tramo(en, x, y)
    local d = distancia(en, x, y)
    if d <= TRAMO + HOLGURA then return nil end
    return enCarretera(en.x + (x - en.x) / d * TRAMO, en.y + (y - en.y) / d * TRAMO)
end

--- Conduce hacia un punto, por tramos si queda lejos.
function Puente.conducir(viaje, x, y)
    local en = Puente.cocheEn(viaje)
    local t = en and tramo(en, x, y)
    viaje.tramo = t
    return los().Drive.go(viaje.conductor, t and t.x or x, t and t.y or y) == true
end

--- Pide el tramo siguiente si este se acaba.
function Puente.seguirTramo(viaje, x, y)
    local en = Puente.cocheEn(viaje)
    if viaje.tramo and en and distancia(en, viaje.tramo.x, viaje.tramo.y) < CAMBIO then Puente.conducir(viaje, x, y) end
end

--- ¿Lo vería el jugador desaparecer?
function Puente.cocheALaVista(viaje)
    local en = Puente.cocheEn(viaje)
    local sq = en and getCell():getGridSquare(math.floor(en.x), math.floor(en.y), 0)
    return sq ~= nil and los().inView(sq)
end

--- Desde qué punto del camino siguen sin que se les vea. nil si la meta está antes.
function Puente.puntoDeSalida(viaje, x, y)
    local en, yo = Puente.cocheEn(viaje), getSpecificPlayer(0)
    if not en or not yo then return nil end
    local d = distancia(en, x, y)
    for paso = 10, d - 10, 10 do
        local p = { x = math.floor(en.x + (x - en.x) / d * paso), y = math.floor(en.y + (y - en.y) / d * paso) }
        if distancia(p, yo:getX(), yo:getY()) >= FUERA_DE_VISTA then return p end
    end
    return nil
end

--- Quita a alguien del mundo y lo deja en otro punto, como cuando LOS lo pierde de vista.
function Puente.llevar(id, p)
    local L = los()
    if L.Bodies.byId[id] then L.Bodies.despawn(id, "drives off") end
    local rec = L.Records.get(id)
    if not rec or L.Bodies.byId[id] then return false end
    rec.x, rec.y, rec.z = p.x, p.y, 0
    L.Records.moved(rec)
    return true
end

local function acelerado()
    local m = getGameTime():getTrueMultiplier()
    return m and m > 0 and m or 1
end

local function casillasPorSegundo() return LN.Config.valor("VelocidadViaje") / 3.6 end

--- Segundos que faltan para recorrer eso a la velocidad elegida.
function Puente.duracion(casillas) return casillas / casillasPorSegundo() end

--- LOS los mueve a 50 km/h; esto añade lo que falte hasta la velocidad elegida. ahora: en milisegundos.
function Puente.adelantar(viaje, ids, meta, ahora)
    local s = viaje.reloj and entre((ahora - viaje.reloj) / 1000, 0, OTRO_PASO_S) or 0
    viaje.reloj = ahora
    local paso = (casillasPorSegundo() - los().Cars.TILES_S) * s * acelerado()
    local yo = getSpecificPlayer(0)
    if paso < 1 or not yo then return end
    for _, id in ipairs(ids) do
        local rec = los().Records.get(id)
        local d = rec and not los().Bodies.byId[id] and distancia(rec, meta.x, meta.y) or 0
        if d > paso + FUERA_DE_VISTA / 4 then
            local x, y = math.floor(rec.x + (meta.x - rec.x) / d * paso), math.floor(rec.y + (meta.y - rec.y) / d * paso)
            -- Junto al jugador los lleva LOS, que es quien los hace aparecer.
            if IsoUtils.DistanceTo(x, y, yo:getX(), yo:getY()) >= FUERA_DE_VISTA then
                rec.x, rec.y = x, y
                los().Records.moved(rec)
            end
        end
    end
end

return Puente
