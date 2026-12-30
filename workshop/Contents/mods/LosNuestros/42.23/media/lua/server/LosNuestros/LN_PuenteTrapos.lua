-- Adaptador, parte de los trapos: la ropa de tela que sobra se rasga en vez de tirarse. Qué prendas son lo decide
-- Puente.contador (LN_PuenteAlmacen); aquí alguien de la base va por ellas y las rasga con la receta del juego.

require "LosNuestros/LN_PuenteAlmacen"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local PESO = 0.55                               -- Por encima de las tareas de la base, por debajo de recoger la mesa.
local LOTE = 4                                  -- Prendas que se llevan de una vez.
local ESPERA, ESPERA_FALLO = 30000, 300000      -- Milisegundos entre intentos.
local TRAPOS = { ["Base.RippedSheets"] = true, ["Base.RippedSheetsDirty"] = true }

local function deTela(it) return instanceof(it, "Clothing") and it:hasTag(ItemTag.RIP_CLOTHING_COTTON) end

--- La receta toma la prenda que quiera de las que lleva sueltas. Si tiene otra suya, no se arriesga.
local function llevaOtra(npc, items)
    local mias, cosas, puesto = {}, npc:getInventory():getItems(), npc:getWornItems()
    for _, it in ipairs(items) do mias[it] = true end
    for i = 0, cosas:size() - 1 do
        local it = cosas:get(i)
        if not mias[it] and deTela(it) and not puesto:contains(it) then return true end
    end
    return false
end

local function ocupada(c)
    for _, id in ipairs(Puente.miembros()) do
        local br = los().Brain.state[id]
        if br and br.lnTrapos and br.lnTrapos.c == c then return true end
    end
    return false
end

local function siguiente(npc)
    local mejor, d = nil, nil
    for _, p in ipairs(Puente.paraTrapos()) do
        local e = p.c:contains(p.it) and not ocupada(p.c) and IsoUtils.DistanceTo(npc:getX(), npc:getY(), p.sq:getX() + 0.5, p.sq:getY() + 0.5)
        if e and (not d or e < d) then mejor, d = p, e end
    end
    return mejor
end

local function quiere(c)
    local br, L = c.br, los()
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnTrapos then return PESO end
    if c.cur or c.now < (br.lnTraposEn or 0) or not Puente.esNuestro(c.id) or L.Orders.of(c.rec).kind ~= "chores" or c.npc:getVehicle() then return nil end
    br.lnTraposEn = c.now + ESPERA
    if #Puente.paraTrapos() == 0 or not L.Auto.isNearBase(c.npc:getX(), c.npc:getY(), 0) or llevaOtra(c.npc, {}) then return nil end
    local p = siguiente(c.npc)
    local de = p and L.Scavenge.standingSquare(c.npc, p.sq)
    if not de then return nil end
    br.lnTrapos = { c = p.c, sq = p.sq, stand = de, at = getTimestampMs(), tries = 0 }
    return PESO
end

--- Lo que sale y lo que no se llegó a rasgar se marca como carga: LOS lo guarda en su sitio.
local function acabar(npc, br, job)
    local cosas, n = npc:getInventory():getItems(), 0
    if job.items then
        for i = 0, cosas:size() - 1 do
            local it = cosas:get(i)
            if TRAPOS[it:getFullType()] and not job.antes[it] then
                it:getModData().LOS_Haul = true
                n = n + 1
            end
        end
        for _, it in ipairs(job.items) do if npc:getInventory():contains(it) then it:getModData().LOS_Haul = true end end
        LN.info("Trapos: %d prendas, %d trapos", #job.items, n)
    end
    br.lnTrapos = nil
end

local function tomar(npc, job)
    local inv, cosas = npc:getInventory(), npc:getInventory():getItems()
    job.items, job.antes, job.van = {}, {}, 0
    for i = 0, cosas:size() - 1 do job.antes[cosas:get(i)] = true end
    for _, p in ipairs(Puente.paraTrapos()) do
        if #job.items < LOTE and p.c == job.c and p.c:contains(p.it) and inv:hasRoomFor(npc, p.it) then
            p.c:Remove(p.it)
            inv:AddItem(p.it)
            job.items[#job.items + 1] = p.it
        end
    end
end

local function rasgar(c)
    local br, npc, job, L = c.br, c.npc, c.br.lnTrapos, los()
    if c.cur then return c.cur.tag == "lnTrapos" end
    if not job then return false end
    if not job.items then
        local r = L.Objectives.walkTo(npc, br, c.role, c.now, L.Brain.ctx, job, "lnTrapos", "to the spare clothes")
        if r == "busy" then return true end
        if r == "failed" then
            br.lnTrapos, br.lnTraposEn = nil, c.now + ESPERA_FALLO
            return false
        end
        tomar(npc, job)
    end
    -- Una por una. Si la interrumpen vuelve a empezar, pero no sin fin.
    job.van = job.van + 1
    local queda = false
    for _, it in ipairs(job.items) do queda = queda or npc:getInventory():contains(it) end
    local receta = getScriptManager():getCraftRecipe("RipClothing")
    if not queda or not receta or job.van > #job.items + 2 or llevaOtra(npc, job.items) then
        acabar(npc, br, job)
        return false
    end
    local de = ArrayList.new()
    de:add(npc:getInventory())
    local accion = L.handcraft(npc, receta, de)
    accion.tag = "lnTrapos"
    ISTimedActionQueue.add(accion)
    return true
end

function Puente.vigilarTrapos()
    local L = los()
    if not Puente.tiene("trapos") or L.Behaviours.lnTrapos then return end
    L.Behaviours.lnTrapos = true
    L.Behaviours.add({
        name = "lnTrapos", layer = "life",
        wants = function(c)
            local ok, n = LN.cada("Hacer trapos", quiere, c)
            return ok and n or nil
        end,
        run = function(c)
            local ok, si = LN.cada("Rasgar ropa", rasgar, c)
            return ok and si == true
        end,
        unstick = function(c) if c.br.lnTrapos then acabar(c.npc, c.br, c.br.lnTrapos) end end,
    })
end

return Puente
