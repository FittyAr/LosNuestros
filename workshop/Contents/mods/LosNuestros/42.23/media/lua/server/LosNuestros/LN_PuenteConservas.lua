-- Adaptador, parte de las conservas. LOS solo saca del almacén las latas si quien tiene hambre ya lleva un abrelatas, y
-- pasa por alto la miel o las salsas. Aquí va por la comida cerrada y por con qué abrirla, aunque lo tenga otra persona
-- de la base. Abrirla y comerla ya lo hace LOS.

require "LosNuestros/LN_PuenteDespensa"
require "LosNuestros/LN_PuenteTareas"

local Puente = LN.Puente
local Tareas = Puente.Tareas
local hacia, tomar = Tareas.hacia, Tareas.tomar
local function los() return LastOnesStanding end

local PESO, URGE = 0.62, 0.86                  -- Por encima de las tareas de la base; con mucha hambre, de casi todo.
local MUCHA = 0.45
local ESPERA, ESPERA_FALLO = 10000, 60000      -- Milisegundos entre intentos.
local SACIA = 0.1                              -- Lo que tiene que llenar algo dulce o una salsa para comerlo solo.
-- Condimentos que alguien con hambre se come: el resto de lo que el juego llama especia no es comida.
local UNTAR = { Honey = true, MapleSyrup = true, Marinara = true, Dip_NachoCheese = true, Dip_Ranch = true, Dip_Salsa = true, Candycane = true, SourCream = true, Butter = true, Margarine = true, TomatoPaste = true }

local function hambre(npc) return npc:getStats():get(CharacterStat.HUNGER) end
local function cerrada(it) return instanceof(it, "Food") and los().Needs.foodProblem(it) == "sealed" and not it:isRotten() end
local function untable(it) return instanceof(it, "Food") and UNTAR[it:getType()] == true and los().Needs.foodProblem(it) == nil and -it:getHungChange() >= SACIA end
local function directa(it) return instanceof(it, "Food") and los().Needs.foodProblem(it) == nil and not los().Needs.trivial(it) and not los().Needs.vermin(it) end
local function paraAbrir(it) return (it:hasTag(ItemTag.CAN_OPENER) or it:hasTag(ItemTag.SHARP_KNIFE) and not it:isDull()) and not it:isBroken() end

-- Todo lo guardado que cumpla fn: { it, c, sq }, lo más cercano primero.
local function guardado(npc, fn)
    local t = {}
    for _, e in ipairs(Puente.contenedoresBase()) do
        local it = e.c:getFirstEvalRecurse(fn)
        if it then t[#t + 1] = { it = it, c = it:getContainer() or e.c, sq = e.sq, d = IsoUtils.DistanceTo(npc:getX(), npc:getY(), e.sq:getX(), e.sq:getY()) } end
    end
    table.sort(t, function(a, b) return a.d < b.d end)
    return t
end

-- Con qué abrir algo: lo del almacén o, si no hay, lo que lleve otra persona de la base que esté cerca de ella.
local function herramienta(npc, lata)
    local L = los()
    local function vale(it)
        if not paraAbrir(it) then return false end
        local todo = L.Needs.allOn(npc)
        todo[#todo + 1] = { item = it, from = it:getContainer() }
        return L.Needs.openerFor(todo, lata) ~= nil
    end
    local h = guardado(npc, vale)[1]
    if h then return h end
    for _, id in ipairs(Puente.miembros()) do
        local otro = L.Bodies.byId[id]
        if otro and otro ~= npc and not otro:isDead() and L.Auto.isNearBase(otro:getX(), otro:getY(), 0) then
            local it = otro:getInventory():getFirstEvalRecurse(vale)
            if it and it ~= otro:getPrimaryHandItem() and otro:getSquare() then return { it = it, c = it:getContainer() or otro:getInventory(), sq = otro:getSquare(), de = otro } end
        end
    end
    return nil
end

-- Qué comer y qué hace falta antes: { comida, util } o nil. sinUtil: hay latas y nada con que abrirlas.
local function buscar(npc)
    local L = los()
    local c = guardado(npc, directa)[1]
    if c then return { comida = c } end
    local sinUtil = false
    for _, e in ipairs(guardado(npc, cerrada)) do
        if L.Needs.openerFor(L.Needs.allOn(npc), e.it) then return { comida = e } end
        local h = herramienta(npc, e.it)
        if h then return { comida = e, util = h } end
        sinUtil = true
    end
    c = guardado(npc, untable)[1]
    return c and { comida = c } or nil, sinUtil
end

local sinAbrir = nil -- Hora del juego en la que alguien se quedó sin poder abrir una lata.
local OLVIDO = 6

--- Si hace poco alguien con hambre no tuvo con qué abrir las latas que hay.
function Puente.faltaAbrelatas() return sinAbrir ~= nil and getGameTime():getWorldAgeHours() - sinAbrir < OLVIDO end

local function devolver(br, npc)
    local it = br.lnPrestado
    if it and not npc:getInventory():contains(it) then br.lnPrestado = nil
    elseif it and not los().Needs.isHungry(npc) then
        it:getModData().LOS_Haul = true
        br.lnPrestado = nil
    end
end

local function siguiente(npc, job)
    local e = job.util or job.comida
    return e ~= nil and hacia(npc, job, job.util and "util" or "comida", e.sq, e.de ~= nil)
end

local function quiere(c)
    local br, L, npc = c.br, los(), c.npc
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnConserva then return hambre(npc) >= MUCHA and URGE or PESO end
    if br.lnPrestado then devolver(br, npc) end
    if c.cur or c.now < (br.lnConservaEn or 0) or not LN.Config.valor("Conservas") or not L.Needs.isHungry(npc) then return nil end
    br.lnConservaEn = c.now + ESPERA
    if br.asleep or npc:getVehicle() or not L.Auto.isNearBase(npc:getX(), npc:getY(), 0) or L.Needs.carries(npc, "food") then return nil end
    local job, sinUtil = buscar(npc)
    if sinUtil then sinAbrir = getGameTime():getWorldAgeHours() end
    if not job or not siguiente(npc, job) then
        br.lnConservaEn = c.now + ESPERA_FALLO
        return nil
    end
    if not sinUtil then sinAbrir = nil end
    br.lnConserva = job
    return PESO
end

local function acabar(c, espera)
    c.br.lnConserva, c.br.lnConservaEn = nil, c.now + espera
    return false
end

local function trabajar(c)
    local job = c.br.lnConserva
    if not job or c.cur then return false end
    local r = Tareas.andar(c, job, "lnConserva", "to get something to eat")
    if r == "busy" then return true end
    if r == "failed" then return acabar(c, ESPERA_FALLO) end
    local e = job[job.fase]
    if not tomar(c.npc, e.c, e.it) then return acabar(c, ESPERA) end
    if job.fase == "comida" then
        LN.info("Conservas: %s se lleva %s", tostring(c.id), e.it:getFullType())
        return acabar(c, ESPERA_FALLO)
    end
    -- El abrelatas se queda con quien lo usa; un cuchillo del almacén vuelve.
    if not e.de and not e.it:hasTag(ItemTag.CAN_OPENER) then c.br.lnPrestado = e.it end
    job.util = nil
    return siguiente(c.npc, job) or acabar(c, ESPERA_FALLO)
end

function Puente.vigilarConservas()
    sinAbrir = nil
    if not Puente.tiene("conservas") then return end
    Tareas.registrar({ nombre = "lnConserva", quiere = quiere, trabajar = trabajar, soltar = function(c) acabar(c, ESPERA_FALLO) end })
end

return Puente
