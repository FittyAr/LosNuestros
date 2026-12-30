-- Adaptador, parte del plano: lee del escenario suelos, paredes, puertas y ventanas de una planta de la base.
-- Se hace por trozos, uno en cada llamada, para que abrir el plano no dé un tirón.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente

local POR_PASO = 450 -- Casillas en cada llamada.
local lectura = nil

local function suelo(sq, z)
    if sq:getRoom() ~= nil then return "dentro" end
    return z ~= 0 and sq:TreatAsSolidFloor() and "fuera" or nil
end

local function borde(sq, hueco, puerta, ventana, marco, pared)
    if sq:has(puerta) or sq:has(hueco) then return "puerta" end
    if sq:has(ventana) or sq:has(marco) then return "ventana" end
    return sq:has(pared) and "pared" or nil
end

-- Una fila de casillas. Lo que sigue igual que lo anterior se alarga: así quedan pocos rectángulos que dibujar.
local function fila(o, y)
    local F, celda, abiertos, corre, norte = IsoFlagType, getCell(), {}, nil, nil
    local function cerrar()
        if not corre then return end
        local clave = corre.x1 .. " " .. corre.x2 .. corre.tipo
        local arriba = o.antes[clave]
        if arriba then arriba.y2 = y else o.suelos[#o.suelos + 1] = corre end
        abiertos[clave], corre = arriba or corre, nil
    end
    for x = o.x1, o.x2 do
        local sq, s, n, w = celda:getGridSquare(x, y, o.z), nil, nil, nil
        if sq then
            o.visto = true
            s = suelo(sq, o.z)
            n = borde(sq, F.DoorWallN, F.doorN, F.WindowN, F.windowN, F.collideN)
            w = borde(sq, F.DoorWallW, F.doorW, F.WindowW, F.windowW, F.collideW)
        end
        if corre and corre.tipo == s then corre.x2 = x
        else
            cerrar()
            corre = s and { x1 = x, y1 = y, x2 = x, y2 = y, tipo = s } or nil
        end
        if norte and norte.tipo == n then norte.x2 = x + 1
        else
            norte = n and { x1 = x, y1 = y, x2 = x + 1, y2 = y, tipo = n } or nil
            if norte then o.paredes[#o.paredes + 1] = norte end
        end
        local v = o.oeste[x]
        if v and v.tipo == w then v.y2 = y + 1
        else
            v = w and { x1 = x, y1 = y, x2 = x, y2 = y + 1, tipo = w } or nil
            o.oeste[x] = v
            if v then o.paredes[#o.paredes + 1] = v end
        end
    end
    cerrar()
    o.antes = abiertos
end

--- Lee la planta z dentro de c: { x1, y1, x2, y2 }. Hay que llamarla hasta que devuelva algo:
-- { suelos = { { x1, y1, x2, y2, tipo = "dentro" o "fuera" } }, paredes = { { x1, y1, x2, y2, tipo = "pared", "puerta" o "ventana" } }, visto }.
-- Los suelos van por casillas y las paredes, de esquina a esquina. visto: falso si está demasiado lejos para verla.
function Puente.planta(z, c, nueva)
    local o = lectura
    if nueva or not o or o.z ~= z or o.x1 ~= c.x1 or o.y1 ~= c.y1 or o.x2 ~= c.x2 or o.y2 ~= c.y2 then
        o = { z = z, x1 = c.x1, y1 = c.y1, x2 = c.x2, y2 = c.y2, y = c.y1, suelos = {}, paredes = {}, antes = {}, oeste = {}, visto = false }
        lectura = o
    end
    local hechas = 0
    while o.y <= o.y2 and hechas < POR_PASO do
        fila(o, o.y)
        o.y, hechas = o.y + 1, hechas + o.x2 - o.x1 + 1
    end
    if o.y <= o.y2 then return nil end
    lectura = nil
    return { suelos = o.suelos, paredes = o.paredes, visto = o.visto }
end

--- Si hay abierta una herramienta de LOS o de Enhanced para señalar algo en el escenario.
-- Marcan en la planta del personaje. Con la vista libre en otro piso, tienen que creer que está en ese.
local MARCAN = { "pick", "prerender", "render", "onMouseDownOutside", "onMouseMove", "onMouseMoveOutside", "onMouseUp", "onMouseUpOutside" }
local function enSuPiso(m)
    if m.lnPiso or not (LN.Camara and LN.Camara.enPiso) then return end
    m.lnPiso = true
    for _, n in ipairs(MARCAN) do
        local f = m[n]
        if type(f) == "function" then m[n] = function(...) return LN.Camara.enPiso(f, ...) end end
    end
end

function Puente.marcando()
    local L = LastOnesStanding
    local A = L and L.Auto or {}
    for _, t in ipairs({ L and L.BaseTool or {}, A.GuardPostsTab or {}, A.ZonesTab or {} }) do
        if t.marker then
            enSuPiso(t.marker)
            return true
        end
    end
    return false
end

--- El nombre de un mueble, como lo dice el juego.
function Puente.nombreMueble(o)
    local f = ISWorldObjectContextMenu and ISWorldObjectContextMenu.getMoveableDisplayName
    return f and f(o) or LN.T("Toma_Algo")
end

-- Lavabos, duchas, lavadoras y demás que un recolector puede alimentar desde el piso de arriba.
local TOMAS_MS = 20000
local tomas, tomasEn = {}, 0

--- { { x, y, z, nombre, conectada } }: lo que se puede conectar dentro de la base.
function Puente.tomas()
    if getTimestampMs() < tomasEn then return tomas end
    tomas, tomasEn = {}, getTimestampMs() + TOMAS_MS
    local L = LastOnesStanding
    local b = L.Storage.base()
    L.eachSquare(b and b.parts or {}, function(sq)
        local objs = sq:getObjects()
        for i = 0, objs:size() - 1 do
            local o = objs:get(i)
            local p = o:getProperties()
            if p and (p:has(IsoFlagType.waterPiped) or o:hasModData() and o:getModData().canBeWaterPiped == true) then
                tomas[#tomas + 1] = { x = sq:getX(), y = sq:getY(), z = sq:getZ(), nombre = Puente.nombreMueble(o), conectada = o:getUsesExternalWaterSource() == true }
            end
        end
        return false
    end)
    return tomas
end

--- Cuántas tomas alcanza un recolector puesto ahí: la de debajo y las ocho de alrededor. También sus nombres.
function Puente.alcanza(x, y, z)
    local n = {}
    for _, t in ipairs(Puente.tomas()) do if t.z == z - 1 and math.abs(t.x - x) <= 1 and math.abs(t.y - y) <= 1 then n[#n + 1] = t.nombre end end
    return #n, table.concat(n, ", ")
end

return Puente
