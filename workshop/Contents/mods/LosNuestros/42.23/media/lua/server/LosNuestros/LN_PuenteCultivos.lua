-- Adaptador, parte de no pisar lo sembrado: al conducir solo, la ruta rodea las parcelas que marcaste y cualquier surco, y un
-- vehículo que vuelve no aparca encima. Un cuadro con cultivo cuesta tanto que solo se cruza si no hay otra forma de llegar.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local CELDA, CLAVE = 3, 100000 -- Los cuadros de LOS: 3 casillas, y se llaman cx * CLAVE + cy.
local COSTE = 500              -- La carretera cuesta entre 1 y 3, y el campo, 40.
local MARGEN = 1               -- Casillas libres alrededor: lo que sobresale un vehículo del centro de su cuadro al girar.
local VALE_MS = 10000

local casillas, celdas, hasta = {}, {}, 0

local function apuntar(x1, y1, x2, y2)
    for x = x1, x2 do for y = y1, y2 do casillas[x * CLAVE + y] = true end end
    for cx = math.floor((x1 - MARGEN) / CELDA), math.floor((x2 + MARGEN) / CELDA) do
        for cy = math.floor((y1 - MARGEN) / CELDA), math.floor((y2 + MARGEN) / CELDA) do celdas[cx * CLAVE + cy] = true end
    end
end

local function mirar()
    local ahora = getTimestampMs()
    if ahora < hasta and ahora >= hasta - VALE_MS then return end
    casillas, celdas, hasta = {}, {}, ahora + VALE_MS
    for _, p in ipairs(Puente.tiene("huerta") and los().Farm.plots() or {}) do
        if (p.z or 0) == 0 then apuntar(p.x1, p.y1, p.x2, p.y2) end
    end
    local siembra = SFarmingSystem and SFarmingSystem.instance
    for i = 1, siembra and siembra:getLuaObjectCount() or 0 do
        local s = siembra:getLuaObjectByIndex(i)
        if s and (s.z or 0) == 0 then apuntar(s.x, s.y, s.x, s.y) end
    end
end

--- ¿Hay una parcela o un surco en esa casilla?
function Puente.sembrado(x, y)
    mirar()
    return casillas[x * CLAVE + y] == true
end

--- Encarece en una ruta de LOS los cuadros con cultivos. Marcarlos como "junto a un poste" evita que recorte la curva por encima.
function Puente.rodearCultivos(ruta)
    mirar()
    for k in pairs(celdas) do
        ruta.costs[k] = COSTE
        ruta.cars[k] = ruta.cars[k] or 0
    end
end

return Puente
