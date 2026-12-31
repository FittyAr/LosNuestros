-- Adaptador, parte de las notas del mapa: lo que ven tus ojos y los de los tuyos. Solo cuenta lo que se ve de verdad:
-- para ti, lo que el juego te dibuja; para ellos, lo que LOS dice que ven. LN_Notas decide qué se apunta.

require "LosNuestros/LN_PuenteTrato"
require "LosNuestros/LN_PuenteTrayecto"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local CUADRO, CLAVE = 10, 100000
local VES, VEN = 45, 22   -- Hasta dónde se cuentan zombis: tú y ellos.
local MUESTRAS = 5        -- A cuántos de un grupo se mira para saber si se ve.
local GRUPOS = 6          -- Grupos que se miran cada vez.
local EN_CASA = 15        -- Alguien a menos de esto de la casa de su grupo está en ella.

local function distancia(a, x, y) return IsoUtils.DistanceTo(a.x, a.y, x, y) end
local function ojo(npc, id) return { id = id, npc = npc, x = npc:getX(), y = npc:getY(), z = npc:getZ() } end

--- Quién mira esta vez: tú y uno de los tuyos. vuelta: un número que avanza, para que vayan por turnos. { { id (nil: tú), npc, x, y, z } }.
function Puente.ojos(jugador, conGente, vuelta)
    local t, cerca = { ojo(jugador) }, {}
    for _, id in ipairs(conGente and Puente.miembros() or {}) do
        local npc = los().Bodies.byId[id]
        if npc and not npc:isDead() then cerca[#cerca + 1] = id end
    end
    if #cerca > 0 then
        local id = cerca[vuelta % #cerca + 1]
        t[2] = ojo(los().Bodies.byId[id], id)
    end
    return t
end

local function ve(o, z)
    local d = distancia(o, z:getX(), z:getY())
    if o.id then return d <= VEN and los().canSee(o.npc, z) == true end
    if d > VES then return false end
    local sq = z:getSquare()
    return sq ~= nil and sq:isCanSee(0) == true
end

--- Grupos de zombis a la vista: { { x, y, n, quien (nil: tú) } }, y una función que cuenta los que hay alrededor de un punto.
function Puente.multitudes(ojos, minimo)
    local cuadros, orden, lista = {}, {}, getCell():getZombieList()
    for i = 0, lista:size() - 1 do
        local z = lista:get(i)
        if not z:isDead() then
            local cx, cy = math.floor(z:getX() / CUADRO), math.floor(z:getY() / CUADRO)
            local k = cx * CLAVE + cy
            local c = cuadros[k]
            if not c then
                c = { cx = cx, cy = cy, n = 0 }
                cuadros[k], orden[#orden + 1] = c, c
            end
            c.n = c.n + 1
            c[c.n] = z
        end
    end
    -- Un cuadro y los que lo rodean.
    local function cada(cx, cy, fn)
        for dx = -1, 1 do for dy = -1, 1 do
            local c = cuadros[(cx + dx) * CLAVE + cy + dy]
            if c then fn(c) end
        end end
    end
    local function contar(x, y)
        local n = 0
        cada(math.floor(x / CUADRO), math.floor(y / CUADRO), function(c) n = n + c.n end)
        return n
    end
    local muchos = {}
    for _, c in ipairs(orden) do
        c.junto = 0
        cada(c.cx, c.cy, function(o) c.junto = c.junto + o.n end)
        if c.junto >= minimo then muchos[#muchos + 1] = c end
    end
    table.sort(muchos, function(a, b)
        if a.junto ~= b.junto then return a.junto > b.junto end
        if a.n ~= b.n then return a.n > b.n end
        return a.cx * CLAVE + a.cy < b.cx * CLAVE + b.cy
    end)
    local t, mirados = {}, {}
    for _, c in ipairs(muchos) do
        local otro = #mirados >= GRUPOS
        for _, m in ipairs(mirados) do otro = otro or (math.abs(m.cx - c.cx) <= 2 and math.abs(m.cy - c.cy) <= 2) end
        if not otro then
            mirados[#mirados + 1] = c
            local g, gente = { n = 0, x = 0, y = 0 }, {}
            cada(c.cx, c.cy, function(o)
                for i = 1, o.n do
                    -- La gente de LOS está en la misma lista que los zombis.
                    if not los().notOneOfTheDead(o[i]) then
                        g.n, g.x, g.y = g.n + 1, g.x + o[i]:getX(), g.y + o[i]:getY()
                        gente[g.n] = o[i]
                    end
                end
            end)
            if g.n >= minimo then
                g.x, g.y = math.floor(g.x / g.n), math.floor(g.y / g.n)
                local salto = math.max(1, math.floor(g.n / MUESTRAS))
                for _, o in ipairs(ojos) do
                    for i = 1, g.n, salto do
                        if ve(o, gente[i]) then
                            g.quien = o.id
                            t[#t + 1] = g
                            break
                        end
                    end
                    if t[#t] == g then break end
                end
            end
        end
    end
    return t, contar
end

-- Personas y casas ----------------------------------------------------------------------------

local function apuntar(gente, casas, id, quien)
    local rec, npc, S = los().Records.get(id), los().Bodies.byId[id], los().Standing
    if not rec or not npc then return end
    local dueno = S.ownerOf(rec)
    local clave = S.keyOf(dueno) or ("s" .. tostring(id))
    local x, y = math.floor(npc:getX()), math.floor(npc:getY())
    if los().Relations.hostileToPlayer(rec) == true or (dueno and dueno.hostile == true) then
        local g = gente[clave]
        if not g then
            g = { clave = clave, x = x, y = y, n = 0, quien = quien, nombre = dueno and S.nameOf(dueno) or Puente.nombre(id) }
            gente[clave], gente[#gente + 1] = g, g
        end
        g.n = g.n + 1
    end
    local casa, nivel = dueno and dueno.home, S.level(dueno)
    if casa and casa.x and not casas[clave] and nivel ~= "friendly" and nivel ~= "allied" and distancia(casa, x, y) <= EN_CASA then
        local c = { clave = clave, x = math.floor(casa.x), y = math.floor(casa.y), nombre = S.nameOf(dueno), nivel = nivel, quien = quien }
        casas[clave], casas[#casas + 1] = c, c
    end
end

--- Gente ajena a la vista. Devuelve los hostiles { { clave, nombre, n, x, y, quien } } y las casas de grupos donde se vio a
-- alguien suyo { { clave, nombre, nivel, x, y, quien } }. De los amigos no: Enhanced ya los pone en el mapa.
function Puente.ajenosVistos(jugador, ojos)
    local gente, casas, vistos = {}, {}, {}
    for _, g in ipairs(Puente.contactos(jugador)) do
        for _, p in ipairs(g.presentes) do
            vistos[p.id] = true
            apuntar(gente, casas, p.id, nil)
        end
    end
    local o = ojos[2]
    if o then
        for id, npc in pairs(los().Bodies.byId) do
            local rec = not vistos[id] and los().Records.get(id)
            if rec and rec.role ~= "companion" and not npc:isDead() and distancia(o, npc:getX(), npc:getY()) <= VEN and los().canSee(o.npc, npc) then apuntar(gente, casas, id, o.id) end
        end
    end
    return gente, casas
end

--- Casas de grupos que ya te dijeron dónde viven, menos las de los amigos.
function Puente.casasConocidas(jugador)
    local t = {}
    for _, v in ipairs(Puente.tiene("diplomacia") and Puente.vecinos(jugador) or {}) do
        if v.x and v.nivel ~= "friendly" and v.nivel ~= "allied" then t[#t + 1] = { clave = v.clave, nombre = v.nombre, nivel = v.nivel, x = v.x, y = v.y } end
    end
    return t
end

--- El trato con ese grupo; nil si ya no existe.
function Puente.tratoCon(clave)
    local dueno = los().Standing.byKey(clave)
    return dueno and los().Standing.level(dueno) or nil
end

-- Cortes de carretera -------------------------------------------------------------------------

local ALCANCE, SALTO = 20, 2 -- Cuánto camino se mira a cada lado y cada cuántas casillas.
local HUECO = 3              -- Con menos casillas libres seguidas no pasa un vehículo.
local ARCEN = 4
local ESTRECHA, ANCHA = 4, 24

local function via(x, y)
    local zonas = getWorld():getMetaGrid():getZonesIntersecting(math.floor(x), math.floor(y), 0, 1, 1)
    for i = 0, zonas:size() - 1 do
        local z = zonas:get(i)
        if z:getType() == "Nav" and z:isRectangle() then
            local w, h = z:getWidth(), z:getHeight()
            if math.min(w, h) >= ESTRECHA and math.min(w, h) <= ANCHA and math.max(w, h) >= ALCANCE then return { x = z:getX(), y = z:getY(), w = w, h = h, tumbada = w >= h } end
        end
    end
    return nil
end

-- ¿Está tapada la carretera v a la altura a? nil si no se ve o no se sabe. También cuenta el asfalto que la prolonga a los lados.
local function tapada(v, a)
    local ancho, desde = v.tumbada and v.h or v.w, v.tumbada and v.y or v.x
    local libre, visto, celda = 0, false, getCell()
    for i = -ARCEN, ancho + ARCEN - 1 do
        local x, y = v.tumbada and a or desde + i, v.tumbada and desde + i or a
        local sq = celda:getGridSquare(x, y, 0)
        local dentro = i >= 0 and i < ancho
        if not sq then
            if dentro then return nil end
            libre = 0
        elseif (dentro or los().Roads.isStreet(sq)) and sq:isFree(false) and not sq:isVehicleIntersecting() then
            libre = libre + 1
            if libre >= HUECO then return false end
        else libre = 0 end
        visto = visto or (sq ~= nil and sq:isSeen(0))
    end
    return visto or nil
end

--- Sitios cercanos donde el camino está tapado de lado a lado: { { x, y } }.
function Puente.cortes(o)
    local v, t = via(o.x, o.y), {}
    if not v then return t end
    local mio, desde, largo = math.floor(v.tumbada and o.x or o.y), v.tumbada and v.x or v.y, v.tumbada and v.w or v.h
    for a = math.max(desde, mio - ALCANCE), math.min(desde + largo - 1, mio + ALCANCE), SALTO do
        if tapada(v, a) then
            local medio = math.floor((v.tumbada and v.y + v.h / 2) or v.x + v.w / 2)
            t[#t + 1] = v.tumbada and { x = a, y = medio } or { x = medio, y = a }
        end
    end
    return t
end

--- ¿Sigue cortado ahí? nil si no se ve.
function Puente.sigueCortado(x, y)
    local v = via(x, y)
    if not v then return nil end
    local a = math.floor(v.tumbada and x or y)
    return tapada(v, a)
end

return Puente
