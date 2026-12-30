-- Adaptador, parte de obras: alguien de la base lleva los materiales del almacén al sitio, en los viajes que hagan
-- falta, y construye. Lo que se levanta y lo que cuesta es del juego (Camps.buildThing); el muro lo lleva LOS (Walls).

require "TimedActions/ISBaseTimedAction"
require "LosNuestros/LN_PuenteFabricar"
require "LosNuestros/LN_PuenteDespensa"
require "LosNuestros/LN_PuentePedidos"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local PESO = 0.53                          -- Como las tareas de la base.
local ESPERA, ESPERA_FALLO = 30000, 300000 -- Milisegundos entre intentos.
local MARGEN = 12                          -- Casillas fuera de la base en las que aún se construye.
local RUIDO = 15

local function martillo(it) return it:hasTag(ItemTag.HAMMER) and not it:isBroken() end

-- Lo que se puede construir ------------------------------------------------------------------------------

local recetas = {}

local function recetaDe(nombre)
    if recetas[nombre] == nil then
        local info = SpriteConfigManager.GetObjectInfo(nombre)
        local r = info and info:getRecipe()
        recetas[nombre] = r and r:getCraftRecipe() or false
    end
    return recetas[nombre] or nil
end

--- { habilidad, nivel } que pide el juego, o nil si no existe en esta versión.
function Puente.requisito(nombre)
    local r = recetaDe(nombre)
    if not r then return nil end
    if r:getRequiredSkillCount() == 0 then return { nivel = 0 } end
    local q = r:getRequiredSkill(0)
    return { habilidad = q:getPerk():getName(), nivel = q:getLevel() }
end

function Puente.sabeConstruir(id, nombre)
    local npc, r = los().Bodies.byId[id], recetaDe(nombre)
    return npc ~= nil and r ~= nil and los().Craft.able(npc, r) == true
end

--- Por qué no se puede poner ahí una obra, o nil.
function Puente.falloObra(x, y, z, fuera)
    local sq = getCell():getGridSquare(x, y, z)
    if not sq then return "lejos" end
    if not los().Auto.isNearBase(x, y, MARGEN) then return "fueraDeBase" end
    if fuera and not sq:isOutside() then return "bajoTecho" end
    if not sq:isFree(false) then return "estorba" end
    return nil
end

--- Deja en el suelo lo que ya se había llevado.
function Puente.devolver(o)
    local sq = getCell():getGridSquare(o.x, o.y, o.z)
    if not sq then return false end
    for tipo, n in pairs(o.puesto) do for _ = 1, n do sq:AddWorldInventoryItem(tipo, 0.3 + ZombRandFloat(0, 0.4), 0.3 + ZombRandFloat(0, 0.4), 0) end end
    return true
end

-- LOS siempre construye mirando al oeste; con lado 2, al norte.
local function levantar(npc, o, materiales)
    local sq, C, nuevo = getCell():getGridSquare(o.x, o.y, o.z), los().Camps, ISBuildIsoEntity.new
    if not sq then return false, "lejos" end
    if o.lado == 2 then ISBuildIsoEntity.new = function(clase, quien, info, _, ...) return nuevo(clase, quien, info, 2, ...) end end
    local si, por, nunca = false, nil, nil
    LN.intentar("Construir", function() si, por, nunca = C.buildThing(npc, sq, o.que, materiales) end)
    ISBuildIsoEntity.new = nuevo
    if si then return true end
    LN.info("Obra %s en %d,%d: %s", o.que, o.x, o.y, tostring(por))
    return false, nunca and "receta" or "estorba"
end

local BUSCADO = { martillo = martillo }
--- Si alguien de los cercanos lleva encima esa herramienta.
function Puente.alguienLleva(cual)
    for _, id in ipairs(Puente.miembros()) do
        local npc = los().Bodies.byId[id]
        if npc and npc:getInventory():getFirstEvalRecurse(BUSCADO[cual]) then return true end
    end
    return false
end

-- La acción ------------------------------------------------------------------------------------------------

local Construir = nil

local function callar(a) if a.ruido and a.ruido ~= 0 then a.character:stopOrTriggerSound(a.ruido) end end

local function accion(npc, job)
    if not Construir then
        Construir = ISBaseTimedAction:derive("LNConstruir")
        function Construir:isValid() return self.character:getInventory():contains(self.job.martillo) end
        function Construir:start()
            self:setActionAnim("BuildLow")
            self:setOverrideHandModels(self.job.martillo, nil)
            self.ruido = self.character:playSound("Hammering")
        end
        function Construir:update()
            self.character:faceLocation(self.job.obra.x, self.job.obra.y)
            if self.proximo and getTimestampMs() < self.proximo then return end
            self.proximo = getTimestampMs() + 2000
            addSound(self.character, self.character:getX(), self.character:getY(), self.character:getZ(), RUIDO, 10)
        end
        function Construir:stop()
            callar(self)
            ISBaseTimedAction.stop(self)
        end
        function Construir:perform()
            callar(self)
            LN.intentar("Terminar la obra", self.terminar, self.character, self.job)
            ISBaseTimedAction.perform(self)
        end
    end
    local a, r = ISBaseTimedAction.new(Construir, npc), recetaDe(job.obra.que)
    a.maxTime, a.stopOnWalk, a.stopOnRun, a.tag, a.job = math.max(150, r and r:getTime() or 200), true, true, "lnObra", job
    a.terminar = function(quien, j) j.hecha, j.fallo = levantar(quien, j.obra, j.obra.materiales) end
    return a
end

-- La tarea ----------------------------------------------------------------------------------------------------

local siguiente, alAcabar = function() return nil end, function() end

--- Quién está con una obra: su número, o nil.
function Puente.obraDe(id)
    local br = los().Brain.state[id]
    return br and br.lnObra and br.lnObra.obra.n or nil
end

local function hacia(npc, job, fase, sq, alLado)
    local de = los().Scavenge.standingSquare(npc, sq, alLado)
    if not de then return false end
    job.fase, job.sq, job.stand, job.at, job.tries, job.camino = fase, sq, de, getTimestampMs(), 0, nil
    return true
end

local function buscar(npc, fn)
    for _, e in ipairs(los().Storage.containers()) do
        local it = e.c:getFirstEvalRecurse(fn)
        if it and los().Scavenge.standingSquare(npc, e.sq) then return { it = it, c = it:getContainer() or e.c, sq = e.sq } end
    end
    return nil
end

local function llevados(job, tipo)
    local n = 0
    for _, it in ipairs(job.items) do if it:getFullType() == tipo then n = n + 1 end end
    return n
end

--- Lo siguiente: más material, dejarlo en el sitio o, si ya está todo, el martillo y a construir. false si no puede.
local function preparar(npc, job)
    local o, queda, sitio = job.obra, los().Scavenge.weightRoom(npc), getCell():getGridSquare(job.obra.x, job.obra.y, job.obra.z)
    if not sitio then return false end
    local completa = true
    for _, m in ipairs(o.materiales) do
        local tipo, falta = m[1], m[2] - (o.puesto[m[1]] or 0)
        if tipo ~= "Base.Hammer" and falta > 0 then
            completa = false
            falta = falta - llevados(job, tipo)
            local b = falta > 0 and queda > 0.5 and buscar(npc, function(it) return it:getFullType() == tipo end)
            if b and (b.it:getUnequippedWeight() <= queda or #job.items == 0) and hacia(npc, job, "traer", b.sq) then
                job.trae = { c = b.c, tipo = tipo, n = falta }
                return true
            end
        end
    end
    if #job.items > 0 then return hacia(npc, job, "sitio", sitio, true) end
    if not completa then return false end
    local mio = npc:getInventory():getFirstEvalRecurse(martillo)
    if mio then
        job.martillo = mio
        return hacia(npc, job, "construir", sitio, true)
    end
    local b = buscar(npc, martillo)
    if not b then return false end
    job.trae = { c = b.c, martillo = b.it }
    return hacia(npc, job, "traer", b.sq)
end

local function quiere(c)
    local br, L = c.br, los()
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnObra then return PESO end
    if c.cur or c.now < (br.lnObraEn or 0) or not Puente.esNuestro(c.id) or L.Orders.of(c.rec).kind ~= "chores" or c.npc:getVehicle() then return nil end
    br.lnObraEn = c.now + ESPERA
    if L.isNight() or not L.Auto.isNearBase(c.npc:getX(), c.npc:getY(), 0) or L.Scavenge.weightRoom(c.npc) < 1 then return nil end
    local o = siguiente(c.id)
    if not o then return nil end
    local job = { obra = o, items = {}, prestado = {} }
    if not preparar(c.npc, job) then
        br.lnObraEn = c.now + ESPERA_FALLO
        return nil
    end
    br.lnObra = job
    return PESO
end

--- Lo que no llegó a dejar se marca como carga: LOS lo devuelve al almacén.
local function acabar(c, espera)
    local job, inv = c.br.lnObra, c.npc:getInventory()
    for _, lista in ipairs({ job.items, job.prestado }) do
        for _, it in ipairs(lista) do if inv:contains(it) then it:getModData().LOS_Haul = true end end
    end
    c.br.lnObra, c.br.lnObraEn = nil, c.now + espera
    return false
end

local function tomar(npc, c, it)
    local inv = npc:getInventory()
    if not c:contains(it) or not inv:hasRoomFor(npc, it) then return false end
    c:Remove(it)
    inv:AddItem(it)
    return true
end

local LLEGA = {}

function LLEGA.traer(c, job)
    local q, n = job.trae, 0
    if q.martillo then
        if not tomar(c.npc, q.c, q.martillo) then return acabar(c, ESPERA) end
        job.prestado[#job.prestado + 1] = q.martillo
        return preparar(c.npc, job) or acabar(c, ESPERA_FALLO)
    end
    local cosas, t = q.c:getItems(), {}
    for i = 0, cosas:size() - 1 do if #t < q.n and cosas:get(i):getFullType() == q.tipo then t[#t + 1] = cosas:get(i) end end
    for _, it in ipairs(t) do
        -- Una pieza se lleva siempre, aunque pese; las demás, si caben.
        if (n == 0 or los().Scavenge.weightRoom(c.npc) >= it:getUnequippedWeight()) and tomar(c.npc, q.c, it) then
            job.items[#job.items + 1], n = it, n + 1
        end
    end
    if n == 0 and #job.items == 0 then return acabar(c, ESPERA) end
    return (n > 0 and preparar(c.npc, job)) or acabar(c, ESPERA_FALLO)
end

function LLEGA.sitio(c, job)
    local inv, o = c.npc:getInventory(), job.obra
    if o.quitada then return acabar(c, ESPERA) end
    for _, it in ipairs(job.items) do
        if inv:contains(it) then
            inv:Remove(it)
            o.puesto[it:getFullType()] = (o.puesto[it:getFullType()] or 0) + 1
        end
    end
    job.items = {}
    return preparar(c.npc, job) or acabar(c, ESPERA)
end

function LLEGA.construir(c, job)
    if job.intento then
        if job.hecha ~= nil then alAcabar(job.obra, c.id, job.hecha, job.fallo) end
        return acabar(c, job.hecha and ESPERA or ESPERA_FALLO)
    end
    if job.obra.quitada then return acabar(c, ESPERA) end
    -- Para usarlo tiene que ir suelto, no dentro de una bolsa.
    local inv, de = c.npc:getInventory(), job.martillo:getContainer()
    if de and de ~= inv then
        de:Remove(job.martillo)
        inv:AddItem(job.martillo)
    end
    job.intento = true
    ISTimedActionQueue.add(accion(c.npc, job))
    return true
end

local function trabajar(c)
    local job, L = c.br.lnObra, los()
    if c.cur then return c.cur.tag == "lnObra" end
    if not job then return false end
    local r = L.Objectives.walkTo(c.npc, c.br, c.role, c.now, L.Brain.ctx, job, "lnObra", "to build")
    if r == "busy" then return true end
    if r == "failed" then return acabar(c, ESPERA_FALLO) end
    return LLEGA[job.fase](c, job)
end

--- cual(id) da la obra en la que puede trabajar alguien; fin(obra, id, hecha, fallo) la cierra.
function Puente.vigilarObras(cual, fin)
    siguiente, alAcabar = cual, fin
    local L = los()
    if not Puente.tiene("obras") or L.Behaviours.lnObra then return end
    L.Behaviours.lnObra = true
    L.Behaviours.add({
        name = "lnObra", layer = "life",
        wants = function(c)
            local ok, n = LN.cada("Obras pendientes", quiere, c)
            return ok and n or nil
        end,
        run = function(c)
            local ok, si = LN.cada("Trabajar en una obra", trabajar, c)
            return ok and si == true
        end,
        unstick = function(c) if c.br.lnObra then acabar(c, ESPERA_FALLO) end end,
    })
end

-- El muro de LOS ---------------------------------------------------------------------------------------------------

--- { activo, parado, hecho, total, gente } o nil si no se ha empezado.
function Puente.muro()
    if not Puente.tiene("muro") then return nil end
    local W = los().Walls
    local w = W.get()
    if not w or not w.on then return { activo = false } end
    local r = W.report()
    return { activo = true, parado = r.paused, hecho = r.done, total = r.total, gente = #r.people }
end

function Puente.pararMuro(si)
    local w = Puente.tiene("muro") and los().Walls.get()
    if not w or not w.on then return false end
    los().Walls.setPaused(si == true)
    return true
end

return Puente
