-- Adaptador, parte de los accesos: cuándo alguien no llega a un contenedor de la base y qué se lo impide.
-- LOS solo apunta que no llegó; el causa se deduce aquí recorriendo las casillas desde el contenedor.

require "LosNuestros/LN_PuenteAlmacen"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local CASILLAS = 600 -- Hasta dónde se recorre. Si sigue abierto, el problema no es una puerta.
local LADOS = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }

local function clave(sq) return sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ() end

--- El primer contenedor de la casilla, por su nombre. nil si no hay ninguno.
local function nombreEn(sq)
    local cosas = sq:getObjects()
    for i = 0, cosas:size() - 1 do
        local c = cosas:get(i):getContainer()
        if c then return Puente.nombreContenedor(c) end
    end
    return nil
end

local function cerrada(puerta)
    if puerta:IsOpen() then return nil end
    if puerta:isBarricaded() then return "tapiada" end
    return (puerta:isLocked() or puerta:isLockedByKey()) and "llave" or nil
end

--- Qué impide llegar: "tapado" (no hay dónde ponerse), "llave" o "tapiada" (con la casilla de esa puerta),
-- "muebles" (está encerrado sin puerta) o "camino" (no se ve la causa: vehículos, zombis, escaleras).
function Puente.porQueNoLlega(npc, sq)
    if not los().Scavenge.standingSquare(npc, sq) then return "tapado" end
    local celda, dentro = getCell(), not sq:isOutside()
    local visto, cola, i = { [clave(sq)] = true }, { sq }, 1
    local puerta, causa = nil, nil
    while cola[i] do
        local a = cola[i]
        i = i + 1
        for _, l in ipairs(LADOS) do
            local b = celda:getGridSquare(a:getX() + l[1], a:getY() + l[2], a:getZ())
            if b and not visto[clave(b)] then
                local p = a:getDoorTo(b)
                local como = p and cerrada(p)
                if como then
                    if not puerta then puerta, causa = a, como end
                elseif (p or not a:isBlockedTo(b)) and b:isFree(false) then
                    visto[clave(b)] = true
                    cola[#cola + 1] = b
                    if #cola > CASILLAS or b:HasStairs() or dentro and b:isOutside() then return "camino" end
                end
            end
        end
    end
    if puerta then return causa, puerta end
    return "muebles"
end

function Puente.casillaEn(x, y, z) return getCell():getGridSquare(x, y, z) end
function Puente.cuerpoDe(id)
    local npc = los().Bodies.byId[id]
    return npc and not npc:isDead() and npc or nil
end

--- Contenedores de la base sin ninguna casilla desde la que abrirlos: { { sq, nombre } }.
function Puente.contenedoresTapados(npc)
    local t, visto = {}, {}
    if not Puente.tiene("accesos") or not los().Auto.hasBase() then return t end
    for _, b in ipairs(Puente.cajasBase()) do
        local k = clave(b.sq)
        if not visto[k] then
            visto[k] = true
            if not los().Scavenge.standingSquare(npc, b.sq) then t[#t + 1] = { sq = b.sq, nombre = Puente.nombreContenedor(b.c) } end
        end
    end
    return t
end

--- fn(id, npc, sq, nombre) cada vez que uno de los nuestros no llega a un contenedor de la base.
function Puente.vigilarAccesos(fn)
    local L = los()
    if not Puente.tiene("accesos") or L.Steps.lnAccesos then return end
    L.Steps.lnAccesos = true
    local function avisar(npc, sq)
        local id = L.idOf(npc)
        if not id or not sq or not Puente.esNuestro(id) or not L.Storage.inBase(sq:getX(), sq:getY()) then return end
        local nombre = nombreEn(sq)
        if nombre then fn(id, npc, sq, nombre) end
    end
    local noLlega, abastecer = L.Steps.noReach, L.Objectives.resupply
    L.Steps.noReach = function(npc, br, sq, ...)
        noLlega(npc, br, sq, ...)
        LN.cada("Accesos", avisar, npc, sq)
    end
    -- Al ir por comida, agua o munición LOS no pasa por ahí: deja el contenedor apartado y prueba en otro.
    L.Objectives.resupply = function(id, npc, br, ...)
        local job = br.resupplyJob
        local r = abastecer(id, npc, br, ...)
        if job and not br.resupplyJob and not job.refused and not job.trunk and br.resupplyAvoid and br.resupplyAvoid[job.container] then
            LN.cada("Accesos", avisar, npc, job.object:getSquare())
        end
        return r
    end
end

return Puente
