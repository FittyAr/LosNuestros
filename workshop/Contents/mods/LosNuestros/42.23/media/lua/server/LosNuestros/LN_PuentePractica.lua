-- Adaptador, parte de la práctica: en un rato libre alguien toma del almacén algo que sobre y ensaya con ello lo que
-- quiere aprender. LOS ya lee los libros; lo que se practica, cuánto se avanza y cada cuánto lo dice LN_Formacion.

require "TimedActions/ISBaseTimedAction"
require "LosNuestros/LN_PuenteFormacion"
require "LosNuestros/LN_PuenteTareas"

local Puente = LN.Puente
local Tareas = Puente.Tareas
local function los() return LastOnesStanding end

local PESO = 0.41                              -- Por debajo de cualquier trabajo y por encima del ocio.
local ESPERA, ESPERA_FALLO = 60000, 300000     -- Milisegundos entre intentos.
local DURA = 1800                              -- Lo que dura un ensayo, en la medida del juego.

local elegir, alAcabar = function() return nil end, function() end
local Ensayar = nil

local function accion(npc, job)
    if not Ensayar then
        Ensayar = ISBaseTimedAction:derive("LNEnsayar")
        function Ensayar:isValid() return self.character:getInventory():contains(self.job.it) end
        function Ensayar:start()
            self:setActionAnim(CharacterActionAnims.Craft)
            self:setOverrideHandModels(nil, self.job.it)
        end
        function Ensayar:perform()
            self.job.hecho = true
            ISBaseTimedAction.perform(self)
        end
    end
    local a = ISBaseTimedAction.new(Ensayar, npc)
    a.maxTime, a.stopOnWalk, a.stopOnRun, a.tag, a.job = DURA, true, true, "lnPractica", job
    return a
end

--- Suma a una habilidad parte (de 0 a 1) de lo que falta para el nivel siguiente. Un libro leído lo multiplica.
function Puente.ensayo(id, habilidad, parte)
    local L = los()
    local npc, perk = L.Bodies.byId[id], Perks[habilidad]
    if not npc or not perk then return false end
    L.Skills.addXp(npc, perk, perk:getXpForLevel(L.Skills.level(npc, habilidad) + 1) * parte, true)
    return true
end

local function quiere(c)
    local br, L = c.br, los()
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnPractica then return PESO end
    if c.cur or c.now < (br.lnPracticaEn or 0) or not c.rec.studyFor or not Puente.esNuestro(c.id) or L.Orders.of(c.rec).kind ~= "chores" or c.npc:getVehicle() then return nil end
    br.lnPracticaEn = c.now + ESPERA
    local hora = Puente.bloque(c.id) or "a"
    if br.asleep or hora ~= "a" and hora ~= "r" or L.isNight() and hora ~= "r" or not L.Auto.isNearBase(c.npc:getX(), c.npc:getY(), 0) then return nil end
    local que = elegir(c.id)
    local de = que and Tareas.buscar(c.npc, function(it) return it:getFullType() == que.gasta end)
    local job = { que = que }
    if not de or not Tareas.hacia(c.npc, job, "traer", de.sq) then
        br.lnPracticaEn = c.now + ESPERA_FALLO
        return nil
    end
    job.c, job.it, br.lnPractica = de.c, de.it, job
    return PESO
end

local function acabar(c, espera)
    local job = c.br.lnPractica
    if job and job.tomado and c.npc:getInventory():contains(job.it) then job.it:getModData().LOS_Haul = true end
    c.br.lnPractica, c.br.lnPracticaEn = nil, c.now + espera
    return false
end

local function trabajar(c)
    local job = c.br.lnPractica
    if c.cur then return c.cur.tag == "lnPractica" end
    if not job then return false end
    if job.tomado then
        if not job.hecho then return acabar(c, ESPERA_FALLO) end
        c.npc:getInventory():Remove(job.it)
        alAcabar(c.id, job.que)
        return acabar(c, ESPERA_FALLO)
    end
    local r = Tareas.andar(c, job, "lnPractica", "to practise")
    if r == "busy" then return true end
    if r == "failed" or not Tareas.tomar(c.npc, job.c, job.it) then return acabar(c, ESPERA_FALLO) end
    job.tomado = true
    ISTimedActionQueue.add(accion(c.npc, job))
    return true
end

--- cual(id) da { habilidad, gasta } o nil; fin(id, que), cuando termina un ensayo.
function Puente.vigilarPractica(cual, fin)
    elegir, alAcabar = cual, fin
    if not Puente.tiene("practica") then return end
    Tareas.registrar({ nombre = "lnPractica", quiere = quiere, trabajar = trabajar, soltar = function(c) acabar(c, ESPERA_FALLO) end })
end

return Puente
