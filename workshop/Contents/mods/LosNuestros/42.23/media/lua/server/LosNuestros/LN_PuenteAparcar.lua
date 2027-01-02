-- Adaptador, parte de aparcar: dónde se pone un vehículo que vuelve al mundo. LOS mira una sola casilla
-- libre, y uno largo queda encima de otro o de una valla y vuelca. Aquí se comprueba todo lo que ocupa.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteCoches"
require "LosNuestros/LN_PuentePiezas"
require "LosNuestros/LN_PuenteCultivos"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local ESPERA_MS = 2000
local PACIENCIA = 10     -- Intentos con el sitio preferido antes de pasar al siguiente: unos veinte segundos.
local YA_LLEGA = 90       -- A esta distancia de su destino se pone allí y no junto a quien lo lleva.
local HUECO = 0.3        -- Lo que se deja libre alrededor, en casillas.
local VOLCADO = 0.5      -- Cuánto mira hacia arriba el techo: 1 es de pie y 0, de lado.
local esperas, recientes = {}, {}
local marcados = function() return {} end

local function medidas(modelo)
    local guion = getScriptManager():getVehicle(modelo)
    local e = guion and guion:getExtents()
    return e and e:x() or 2, e and e:z() or 5
end

-- Casillas que ocupa con el centro en (x, y): desde -a hasta a de ancho y desde -b hasta b de largo.
local function alcance(largo) return -math.floor(0.5 - largo / 2 - HUECO) end

local function cabe(x, y, a, b, calle)
    local C, celda, calles = los().Cars, getCell(), los().Roads.isStreet
    for dx = -a, a do
        for dy = -b, b do
            local sq = celda:getGridSquare(x + dx, y + dy, 0)
            if not sq or (calle and not calles(sq)) or not C.standsOn(sq, true) or Puente.sembrado(x + dx, y + dy) then return false end
        end
    end
    return true
end

local function visto(x, y, a, b)
    local celda, ve = getCell(), los().inView
    return ve(celda:getGridSquare(x, y, 0)) or ve(celda:getGridSquare(x - a, y - b, 0)) or ve(celda:getGridSquare(x + a, y + b, 0))
end

-- En una calle se prefiere ir a lo largo de ella y junto al borde.
local function molestia(x, y, a, b)
    local celda, calles = getCell(), los().Roads.isStreet
    local function esCalle(px, py)
        local sq = celda:getGridSquare(px, py, 0)
        return sq ~= nil and calles(sq)
    end
    local largoX = a > b
    local lado, punta = largoX and b + 1 or a + 1, largoX and a + 4 or b + 4
    local function en(l, p) if largoX then return esCalle(x + p, y + l) end return esCalle(x + l, y + p) end
    local n = 0
    if not (en(0, punta) or en(0, -punta)) then n = n + 8 end
    if en(lado, 0) and en(-lado, 0) then n = n + 6 end
    return n
end

--- El mejor hueco alrededor de un punto: la casilla y hacia dónde mira. salto: casillas entre pruebas.
local function buscar(modelo, x, y, radio, salto, calle)
    local ancho, largo = medidas(modelo)
    local a, b = alcance(ancho), alcance(largo)
    local mejor, nota
    for r = 0, radio, salto do
        if nota and r > nota then break end
        for dx = -r, r, salto do
            local borde = dx == -r or dx == r or r == 0
            for dy = -r, r, borde and salto or r * 2 do
                local px, py = x + dx, y + dy
                local sq = getCell():getGridSquare(px, py, 0)
                -- Que no se vea se mira antes que si cabe: es una casilla en vez de todas las que ocupa.
                if sq and (not calle or los().Roads.isStreet(sq)) and los().Cars.standsOn(sq, true) and not los().inView(sq) then
                    for de = 1, 2 do
                        local h, v = de == 1 and a or b, de == 1 and b or a
                        if cabe(px, py, h, v, calle) and not visto(px, py, h, v) then
                            local n = r + (calle and molestia(px, py, h, v) or 0)
                            if not nota or n < nota then mejor, nota = { sq = sq, x = px + (de == 2 and 10 or 0), y = py + (de == 1 and 10 or 0) }, n end
                        end
                    end
                end
                if r == 0 then break end
            end
        end
    end
    return mejor
end

--- Dónde poner un vehículo que vuelve cerca de (x, y). nil: todavía no; hay que volver a preguntar.
-- Por orden: el mismo sitio (en una misión), los que marcó el jugador en la base, la calle más cercana y cualquier hueco.
local function elegir(coche, x, y)
    local m, mismo = coche.lnMeta, false
    if m and IsoUtils.DistanceTo(x, y, m.x, m.y) <= YA_LLEGA and getCell():getGridSquare(m.x, m.y, 0) then x, y, mismo = m.x, m.y, m.mismo end
    local ahora = getTimestampMs()
    local e = esperas[coche] or { veces = 0, proximo = 0 }
    esperas[coche] = e
    if ahora < e.proximo then return nil end
    e.proximo, e.veces = ahora + ESPERA_MS, e.veces + 1
    local modelo, propios = coche.script, 0
    if mismo then
        local s = buscar(modelo, x, y, 4, 1)
        if s or e.veces <= PACIENCIA then return s end
    end
    if Puente.juntoABase(x, y) then
        for _, p in ipairs(marcados()) do
            propios = 1
            local s = buscar(modelo, p.x, p.y, 3, 1)
            if s then return s end
        end
    end
    if e.veces <= PACIENCIA * propios then return nil end
    local s = LN.Config.valor("AparcarEn") == 1 and buscar(modelo, x, y, 60, 2, true)
    if s or (LN.Config.valor("AparcarEn") == 1 and e.veces <= PACIENCIA * (propios + 1)) then return s or nil end
    return buscar(modelo, x, y, 24, 1)
end

--- puntos(): los aparcamientos que marcó el jugador.
function Puente.vigilarAparcar(puntos)
    marcados, esperas, recientes = puntos, {}, {}
    local C = los().Cars
    if not Puente.tiene("aparcar") or C.lnAparcar then return end
    C.lnAparcar = true
    local poner = C.makeCar
    function C.makeCar(coche, sq, nx, ny, nuestro, ...)
        if not nuestro or coche.key then return poner(coche, sq, nx, ny, nuestro, ...) end
        local ok, s = LN.intentar("Buscar aparcamiento", elegir, coche, sq:getX(), sq:getY())
        if ok and not s then return nil end
        if ok then sq, nx, ny = s.sq, s.x, s.y end
        local v = poner(coche, sq, nx, ny, nuestro, ...)
        if v then
            esperas[coche] = nil
            recientes[#recientes + 1] = { v = v, veces = 10 }
            LN.info("%s aparcado en %d,%d", tostring(coche.script), sq:getX(), sq:getY())
        end
        return v
    end
end

local function volcado(v) return v:getUpVectorDot() < VOLCADO end
local function porId(id) return Puente.buscarCoche(function(o) return o:getId() == id end) end

function Puente.estaVolcado(cocheId)
    local v = porId(cocheId)
    return v ~= nil and volcado(v)
end

--- Los recién puestos caen un poco al aparecer: si alguno vuelca, se endereza. Una vez por segundo.
local proximo = 0
function Puente.enderezarRecientes(ahora)
    if #recientes == 0 or ahora < proximo then return end
    proximo = ahora + 1000
    for i = #recientes, 1, -1 do
        local r = recientes[i]
        r.veces = r.veces - 1
        if r.v:isRemovedFromWorld() or r.veces < 0 then table.remove(recientes, i)
        elseif volcado(r.v) then
            LN.info("%s habia volcado: se endereza", r.v:getScriptName())
            r.v:flipUpright()
        end
    end
end

--- El jugador pide enderezar uno. Devuelve si se pudo.
function Puente.enderezar(cocheId)
    local v = porId(cocheId)
    if not v or not volcado(v) then return false end
    v:flipUpright()
    return true
end

return Puente
