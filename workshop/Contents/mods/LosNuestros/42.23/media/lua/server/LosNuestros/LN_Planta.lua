-- El plano de la base: qué hay y dónde. Mover, girar y quitar lo hacen LN_Lugares, LN_Obras y LN_PuenteMuro.

require "LosNuestros/LN_Lugares"
require "LosNuestros/LN_Obras"
require "LosNuestros/LN_PuentePlano"
require "LosNuestros/LN_PuenteMudanza"

local Planta = {}
LN.Planta = Planta

local MARGEN, LADO = 4, 120 -- Casillas alrededor de la base y lo más que se lee del escenario de lado a lado.
local TIPOS = { "guardia", "aparcar", "servir", "quema", "refugio" }

local function abarcar(c, x1, y1, x2, y2)
    if not c.x1 then c.x1, c.y1, c.x2, c.y2 = x1, y1, x2, y2 return end
    c.x1, c.y1, c.x2, c.y2 = math.min(c.x1, x1), math.min(c.y1, y1), math.max(c.x2, x2), math.max(c.y2, y2)
end

-- Lo que ocupa la base con su margen.
local function casa()
    local c = {}
    for _, z in ipairs(LN.Puente.zonasBase() or {}) do abarcar(c, z.x1 - MARGEN, z.y1 - MARGEN, z.x2 + MARGEN, z.y2 + MARGEN) end
    if not c.x1 then return nil end
    c.x2, c.y2 = math.min(c.x2, c.x1 + LADO), math.min(c.y2, c.y1 + LADO)
    return c
end

--- { caja, zonas, muro = { zonas, puntos, propio }, sitios = { { cual, n, id, nombre, x, y, z, dir } }, gente = { { nombre, x, y, z } }, tu }, o nil sin base.
-- caja abarca también lo que haya puesto fuera.
function Planta.ver(jugador)
    local caja = casa()
    if not caja then return nil end
    local t = { zonas = LN.Puente.zonasBase(), sitios = {}, gente = {}, muro = LN.Puente.trazoMuro() }
    local m = LN.Puente.muro()
    t.muro.propio, t.muro.hay = m ~= nil and m.propio, m ~= nil
    if not (m and (m.propio or m.activo)) then t.muro.zonas = {} end
    local function pon(s)
        t.sitios[#t.sitios + 1] = s
        abarcar(caja, s.x - 2, s.y - 2, s.x + 2, s.y + 2)
    end
    local puestos = LN.Lugares.guardia()
    for _, cual in ipairs(TIPOS) do
        for i, p in ipairs(LN.Lugares.sitios(cual)) do
            pon({ cual = cual, n = i, nombre = cual == "guardia" and puestos[i].nombre or LN.T("Lugar_Uno_" .. cual, tostring(i)), x = p.x, y = p.y, z = p.z, dir = p.dir })
        end
    end
    for _, o in ipairs(LN.Obras.sitios()) do pon({ cual = "obra", n = o.n, id = o.id, nombre = LN.T("Obra_" .. o.id), x = o.x, y = o.y, z = o.z }) end
    for _, z in ipairs(t.muro.zonas) do abarcar(caja, z.x1 - 1, z.y1 - 1, z.x2 + 1, z.y2 + 1) end
    for _, id in ipairs(LN.Puente.miembros()) do
        local en = LN.Puente.dondeEsta(id)
        if en and en.x >= caja.x1 and en.x <= caja.x2 and en.y >= caja.y1 and en.y <= caja.y2 then t.gente[#t.gente + 1] = { nombre = LN.Puente.nombre(id), x = en.x, y = en.y, z = math.floor(en.z or 0) } end
    end
    t.tu = { x = jugador:getX(), y = jugador:getY(), z = math.floor(jugador:getZ()) }
    t.caja = caja
    return t
end

--- Una planta leída del escenario, o nil mientras no esté entera. Ver Puente.planta.
function Planta.leer(z, nueva)
    local c = casa()
    return c and LN.Puente.planta(z, c, nueva) or nil
end

return Planta
