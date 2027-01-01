-- Adaptador, parte del trayecto: salir sin esperar, ir a la velocidad elegida cuando no se ve y calcular
-- cuánto falta. LOS busca la ruta entera antes de mover el vehículo, y para 5000 casillas tarda más de un minuto:
-- aquí se le pide un tramo corto por carretera y, antes de acabarlo, el siguiente.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteCoches"
require "LosNuestros/LN_PuenteRuta"
require "LosNuestros/LN_Red"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local TRAMO, HOLGURA = 110, 50 -- Largo de un tramo y cuánto puede apartarse su final para caer en una carretera.
local CAMBIO = 50              -- A esta distancia del final se pide el siguiente. LOS frena mucho después.
local CAMBIA_META = 3          -- Moverse más que esto es otra meta.
local FUERA_DE_VISTA = 80      -- Dónde siguen los que salen sin conducir: LOS los haría aparecer a 45 del jugador.
local OTRO_PASO_S = 5          -- Lo más que se cuenta entre dos pasos, por si el juego estuvo en pausa.

local function distancia(a, x, y) return IsoUtils.DistanceTo(a.x, a.y, x, y) end
local function entre(v, a, b) return math.max(a, math.min(b, v)) end

-- El primer punto que cumple vale(px, py), de dentro afuera. Mira uno de cada PASO.
local PASO = 3
local function enAnillos(x, y, hasta, vale)
    for r = 0, hasta, PASO do
        for dx = -r, r, PASO do
            for dy = -r, r, (dx == -r or dx == r or r == 0) and PASO or 2 * r do
                if vale(x + dx, y + dy) then return { x = x + dx, y = y + dy } end
            end
        end
    end
    return nil
end

--- La calle o el camino más cercano que se ve desde ahí. nil si está sin cargar.
function Puente.calleCerca(x, y)
    if not Puente.tiene("ruta") then return nil end
    x, y = math.floor(x), math.floor(y)
    if not getCell():getGridSquare(x, y, 0) then return nil end
    return enAnillos(x, y, HOLGURA, function(px, py)
        local sq = getCell():getGridSquare(px, py, 0)
        return sq ~= nil and los().Roads.isStreet(sq) == true
    end)
end

-- El punto de carretera más cercano a (x, y), mirando el mapa y no el terreno cargado.
local function enCarretera(x, y)
    local zonas = getWorld():getMetaGrid():getZonesIntersecting(math.floor(x - HOLGURA), math.floor(y - HOLGURA), 0, HOLGURA * 2, HOLGURA * 2)
    local mejor, d, torcidas
    for i = 0, zonas:size() - 1 do
        local z = zonas:get(i)
        if z:getType() == "Nav" and z:isRectangle() then
            local p = {
                x = math.floor(entre(x, z:getX() + 1, z:getX() + math.max(1, z:getWidth() - 2))),
                y = math.floor(entre(y, z:getY() + 1, z:getY() + math.max(1, z:getHeight() - 2))),
            }
            local e = distancia(p, x, y)
            if e <= HOLGURA and (not d or e < d) then mejor, d = p, e end
        elseif z:getType() == "Nav" then
            torcidas = torcidas or {}
            torcidas[#torcidas + 1] = z
        end
    end
    -- Las que van en diagonal no son rectángulos: hay que preguntarles punto a punto.
    local otro = torcidas and enAnillos(math.floor(x), math.floor(y), d and math.min(d, HOLGURA) or HOLGURA, function(px, py)
        for _, z in ipairs(torcidas) do if z:contains(px, py, 0) then return true end end
        return false
    end)
    if otro and (not d or distancia(otro, x, y) < d) then return otro end
    return mejor
end

Puente.enCarretera = enCarretera

--- ¿Hay ya otro vehículo en ese sitio? Si no está cargado, no se sabe y vale.
function Puente.sitioOcupado(x, y, viaje)
    local en = Puente.cocheEn(viaje)
    return Puente.buscarCoche(function(v)
        local vx, vy = v:getX(), v:getY()
        return IsoUtils.DistanceTo(vx, vy, x, y) < 3 and not (en and vx == en.x and vy == en.y)
    end) ~= nil
end

-- Guías ---------------------------------------------------------------------------------------
-- El camino entero, calculado aparte y poco a poco. Sin ella, el final de cada tramo se buscaría en línea recta hacia la
-- meta y podría caer en otra carretera, con campo por medio. No se guardan con la partida.
-- De lejos se busca por la red de carreteras (LN_Red), que tarda milisegundos. De cerca, o si la red no llega, cuadro a
-- cuadro con LOS, que también conoce los caminos que no figuran en el mapa pero tarda minutos en los viajes largos.
--   guia = { meta, red, ruta, puntos, porRed, usada }   red y ruta: lo que aún se está buscando.

local LEJOS = 300       -- Desde esta distancia, por la red.
local GUIA_MAX = 150000 -- Cuadros que se miran antes de darla por imposible.
local RED_MS = 4
local AJUSTE = 30       -- Lo que puede moverse el final de un tramo para caer en la carretera.
local PERDIDO = 40      -- Más lejos que esto de la guía, se busca otra.
local OLVIDO_MS = 30000
local guias = {}

--- La pide si hace falta. Devuelve si ya se puede salir: está lista o no la necesita.
function Puente.guiar(viaje, x, y)
    local g = guias[viaje]
    if not g or distancia(g.meta, x, y) > 10 then
        local en = Puente.cocheEn(viaje)
        if not en or distancia(en, x, y) <= HOLGURA or not Puente.tiene("ruta") then return true end
        local lejos = distancia(en, x, y) > LEJOS
        if not lejos and not LN.Config.valor("PorCarretera") then return true end
        g = { meta = { x = x, y = y }, desde = { x = en.x, y = en.y } }
        if lejos then g.red = LN.Red.plan(en.x, en.y, x, y, Puente.celdasCaras and Puente.celdasCaras()) else g.ruta = los().Roads.plan(en.x, en.y, x, y, { guia = true }) end
        guias[viaje] = g
    end
    g.usada = getTimestampMs()
    return g.ruta == nil and g.red == nil
end

local function pasoRed(g)
    local b = g.red
    if not LN.Red.paso(b, RED_MS) then return end
    g.red, g.puntos, g.porRed = nil, b.puntos, b.puntos ~= nil
    LN.info("Guia hasta %d,%d por la red: %s casillas, %d carreteras miradas", g.meta.x, g.meta.y, b.largo and tostring(math.floor(b.largo)) or "sin", b.miradas)
    if not b.puntos and LN.Config.valor("PorCarretera") then g.ruta = los().Roads.plan(g.desde.x, g.desde.y, g.meta.x, g.meta.y, { guia = true }) end
end

local function pasoGuia(g)
    if g.red then return pasoRed(g) end
    local r = g.ruta
    if not los().Roads.step(r) and r.looked < GUIA_MAX then return end
    local hecha = r.result or r.narrower
    g.ruta, g.puntos = nil, hecha and hecha.points or nil
    LN.info("Guia hasta %d,%d: %s casillas, %d cuadros mirados", g.meta.x, g.meta.y, hecha and tostring(math.floor(hecha.length)) or "sin", r.looked)
end

--- En cada instante, una como mucho: LOS reparte la búsqueda en trozos de pocos milisegundos.
function Puente.pasoGuias(ahora)
    for viaje, g in pairs(guias) do
        if ahora - g.usada > OLVIDO_MS then
            guias[viaje] = nil
            return
        elseif g.ruta or g.red then
            if not LN.intentar("Guia de la ruta", pasoGuia, g) then g.ruta, g.red = nil, nil end
            return
        end
    end
end

-- El punto de la guía a TRAMO casillas de aquí. Falso si ya queda poco, y nil si no hay guía o se apartó de ella.
local function porGuia(viaje, en)
    local g = guias[viaje]
    local p = g and g.puntos
    if not p then return nil end
    local cual, cerca, donde
    for i = 1, #p - 1 do
        local a, b = p[i], p[i + 1]
        local dx, dy = b.x - a.x, b.y - a.y
        local l2 = dx * dx + dy * dy
        local t = l2 > 0 and entre(((en.x - a.x) * dx + (en.y - a.y) * dy) / l2, 0, 1) or 0
        local q = { x = a.x + dx * t, y = a.y + dy * t }
        local d = distancia(q, en.x, en.y)
        if not cerca or d < cerca then cual, cerca, donde = i, d, q end
    end
    if cerca > PERDIDO then
        guias[viaje] = nil
        return nil
    end
    local falta, desde, punto = TRAMO, donde, nil
    for i = cual + 1, #p do
        local l = distancia(desde, p[i].x, p[i].y)
        if not punto and l >= falta then punto = { x = math.floor(desde.x + (p[i].x - desde.x) * falta / l), y = math.floor(desde.y + (p[i].y - desde.y) * falta / l) } end
        falta, desde = falta - l, p[i]
        if falta < -HOLGURA then
            -- Entre dos puntos de la red la carretera puede hacer una curva.
            local q = g.porRed and enCarretera(punto.x, punto.y)
            return q and distancia(q, punto.x, punto.y) <= AJUSTE and q or punto
        end
    end
    return false
end

local function tramo(viaje, en, x, y)
    local p = porGuia(viaje, en)
    if p ~= nil then return p or nil end
    local d = distancia(en, x, y)
    if d <= TRAMO + HOLGURA then return nil end
    local t = enCarretera(en.x + (x - en.x) / d * TRAMO, en.y + (y - en.y) / d * TRAMO)
    if t then t.aOjo = true end
    return t
end

--- ¿Acabó de buscar y no hay camino? Entonces LOS iría a ciegas, si es que arranca.
function Puente.sinCamino(viaje, x, y)
    local en, g = Puente.cocheEn(viaje), guias[viaje]
    return en ~= nil and g ~= nil and not (g.red or g.ruta or g.puntos) and distancia(en, x, y) > LEJOS and LN.Config.valor("PorCarretera")
end

--- Conduce hacia un punto, por tramos si queda lejos. Falso si aún se busca el camino: pedirle a LOS un viaje largo de una
-- vez deja el vehículo parado más de un minuto mientras lo calcula. seguirTramo lo pide en cuanto se sepa.
function Puente.conducir(viaje, x, y)
    local en = Puente.cocheEn(viaje)
    local lista, t = Puente.guiar(viaje, x, y), en and tramo(viaje, en, x, y)
    local g = guias[viaje]
    -- Por la red son unos instantes: no merece la pena salir a ojo. Si busca LOS, sí, mientras haya una carretera cerca.
    if en and ((g and g.red) or (not t and not (g and lista))) and distancia(en, x, y) > LEJOS and LN.Config.valor("PorCarretera") then
        viaje.tramo, viaje.final = nil, nil
        return false
    end
    viaje.tramo, viaje.final = t, not t and { x = x, y = y } or nil
    return los().Drive.go(viaje.conductor, t and t.x or x, t and t.y or y) == true
end

--- Pide el tramo siguiente si este se acaba o si se eligió a ojo y ya hay guía. En el último, solo si cambia la meta.
function Puente.seguirTramo(viaje, x, y)
    local t, lista = viaje.tramo, Puente.guiar(viaje, x, y)
    local en, f = Puente.cocheEn(viaje), viaje.final
    if not en then return end
    if not t then
        if (f and distancia(f, x, y) > CAMBIA_META) or (not f and lista) then Puente.conducir(viaje, x, y) end
        return
    end
    if distancia(en, t.x, t.y) < CAMBIO or (t.aOjo and lista and guias[viaje] and guias[viaje].puntos) then Puente.conducir(viaje, x, y) end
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
