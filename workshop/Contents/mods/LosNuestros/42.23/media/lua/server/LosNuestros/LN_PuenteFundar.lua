-- Adaptador, parte de montar una base: marcar la casa, añadirle zonas y elegir su almacén. Lo guarda LOS (Storage).

require "LosNuestros/LN_PuenteMuro"
require "LosNuestros/LN_PuenteMudanza"

local Puente = LN.Puente
local function almacen() return LastOnesStanding.Storage end

local MARGEN, CERCA = 1, 30 -- Casillas que se añaden alrededor del edificio y a cuánto puede estar una zona más.
local NO = { fridge = true, freezer = true, bin = true, garbage = true, dumpster = true } -- No valen de almacén general.

local function dentro(p, zonas)
    for _, q in ipairs(zonas or {}) do if p.x >= q.x1 and p.x <= q.x2 and p.y >= q.y1 and p.y <= q.y2 then return true end end
    return false
end

--- La base es el edificio de esa casilla o, con x2 e y2, el rectángulo entre las dos. Si ya hay base, se le añade.
-- Con solo no cambia nada: dice si se puede y qué zona sería.
function Puente.fundar(d, solo)
    if not Puente.tiene("fundar") then return { ok = false, motivo = "noDisponible" } end
    if #Puente.miembros() == 0 then return { ok = false, motivo = "sinGente" } end
    local hay, r = Puente.zonasBase(), nil
    if d.x2 then r = { x1 = math.min(d.x, d.x2), y1 = math.min(d.y, d.y2), x2 = math.max(d.x, d.x2), y2 = math.max(d.y, d.y2) }
    else
        if dentro(d, hay) then return { ok = false, motivo = "mismaBase" } end
        r = Puente.edificioEn(d, MARGEN)
        if not r then return { ok = false, motivo = "noEdificio" } end
    end
    local mal = Puente.malaZona({ x = r.x1, y = r.y1, x2 = r.x2, y2 = r.y2 })
    if mal then return { ok = false, motivo = mal } end
    if hay and not Puente.cercaDeBase(d, CERCA) then return { ok = false, motivo = "fueraBase" } end
    if solo then return { ok = true, zona = r } end
    if hay then
        if not almacen().addArea(r.x1, r.y1, r.x2, r.y2) then return { ok = false, motivo = "muchasZonas" } end
    elseif not Puente.fijarBase(r) then return { ok = false, motivo = "noDisponible" } end
    LN.info("Base: %d,%d - %d,%d", r.x1, r.y1, r.x2, r.y2)
    return { ok = true }
end

-- El contenedor más grande de una casilla que valga de almacén.
local function contenedorEn(p)
    local sq = getCell():getGridSquare(p.x, p.y, p.z)
    local cosas, mejor, cabe = sq and sq:getObjects(), nil, 0
    for i = 0, (cosas and cosas:size() or 0) - 1 do
        local o = cosas:get(i)
        for n = 0, o:getContainerCount() - 1 do
            local c = o:getContainerByIndex(n)
            if c and not NO[c:getType()] and not almacen().cooksIn(c) and c:getCapacity() > cabe then mejor, cabe = { obj = o, n = n }, c:getCapacity() end
        end
    end
    return mejor
end

--- El contenedor de esa casilla pasa a ser almacén principal del grupo.
function Puente.ponerAlmacen(p, solo)
    if not Puente.tiene("fundar") then return { ok = false, motivo = "noDisponible" } end
    if not almacen().inBase(p.x, p.y) then return { ok = false, motivo = "fueraBase" } end
    local e = contenedorEn(p)
    if not e then return { ok = false, motivo = "sinContenedor" } end
    if almacen().mainOf(e.obj, e.n) then return { ok = false, motivo = "yaAlmacen" } end
    if #almacen().list() >= (almacen().MAX_MAIN or 2) then return { ok = false, motivo = "muchosAlmacenes" } end
    if not solo and almacen().set(e.obj, e.n) ~= true then return { ok = false, motivo = "noDisponible" } end
    return { ok = true }
end

--- { { x, y, z } } de los almacenes principales.
function Puente.almacenes()
    local t = {}
    for i, s in ipairs(Puente.tiene("fundar") and almacen().list() or {}) do t[i] = { x = s.x, y = s.y, z = s.z or 0 } end
    return t
end

return Puente
