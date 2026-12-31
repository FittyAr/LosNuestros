-- Adaptador, parte de leer revistas: en un rato libre, quien necesita una receta toma del almacén la revista que la enseña,
-- la lee con la acción del juego y la devuelve. Qué necesita cada persona lo dicen las fuentes: las obras y la cocina.

require "TimedActions/ISReadABook"
require "LosNuestros/LN_PuenteLibres"
require "LosNuestros/LN_PuenteTareas"

local Puente = LN.Puente
local Tareas = Puente.Tareas
local function los() return LastOnesStanding end

local PESO = 0.415                          -- Por debajo de cualquier trabajo, como la práctica.
local ESPERA, ESPERA_FALLO = 45000, 600000  -- Milisegundos entre intentos.

local fuentes, ORDEN = {}, { "obras", "cocina" }

-- La primera receta buscada que enseña ese objeto y esa persona no conoce.
local function ensena(it, npc, buscadas)
    if not instanceof(it, "Literature") then return nil end
    local t, sabe = it:getLearnedRecipes(), npc:getKnownRecipes()
    for i = 0, t and t:size() - 1 or -1 do if buscadas[t:get(i)] and not sabe:contains(t:get(i)) then return t:get(i) end end
    return nil
end

local function quiere(c)
    local br, L = c.br, los()
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnReceta then return PESO end
    if c.cur or c.now < (br.lnRecetaEn or 0) or not Puente.esNuestro(c.id) or L.Orders.of(c.rec).kind ~= "chores" or c.npc:getVehicle() then return nil end
    br.lnRecetaEn = c.now + ESPERA
    if br.asleep or not L.Auto.isNearBase(c.npc:getX(), c.npc:getY(), 0) or c.npc:hasTrait(CharacterTrait.ILLITERATE) or c.npc:tooDarkToRead() then return nil end
    -- Cada fuente descansa por su lado: que no haya revistas de cocina no retrasa el plano de una obra.
    br.lnRecetaSin = br.lnRecetaSin or {}
    for _, nombre in ipairs(ORDEN) do
        local f = fuentes[nombre]
        local buscadas = f and c.now >= (br.lnRecetaSin[nombre] or 0) and f.cual(c.id) or nil
        local de = buscadas and Tareas.buscar(c.npc, function(it) return ensena(it, c.npc, buscadas) ~= nil end)
        local job = {}
        if de and Tareas.hacia(c.npc, job, "traer", de.sq) then
            job.c, job.it, job.que, job.fin, br.lnReceta = de.c, de.it, ensena(de.it, c.npc, buscadas), f.fin, job
            return PESO
        end
        if buscadas then br.lnRecetaSin[nombre] = c.now + ESPERA_FALLO end
    end
    return nil
end

local function acabar(c, espera)
    local job = c.br.lnReceta
    if job and job.tomado and c.npc:getInventory():contains(job.it) then job.it:getModData().LOS_Haul = true end
    c.br.lnReceta, c.br.lnRecetaEn = nil, c.now + espera
    return false
end

local function trabajar(c)
    local job = c.br.lnReceta
    if c.cur then return c.cur.tag == "lnReceta" end
    if not job then return false end
    if job.tomado then
        if not c.npc:getKnownRecipes():contains(job.que) then return acabar(c, ESPERA_FALLO) end
        los().Skills.noteRecipes(c.npc, c.rec)
        job.fin(c.id, job.que, job.it:getDisplayName())
        return acabar(c, ESPERA)
    end
    local r = Tareas.andar(c, job, "lnReceta", "to read a magazine")
    if r == "busy" then return true end
    if r == "failed" or not Tareas.tomar(c.npc, job.c, job.it) then return acabar(c, ESPERA_FALLO) end
    job.tomado = true
    local a = ISReadABook:new(c.npc, job.it)
    a.tag = "lnReceta"
    ISTimedActionQueue.add(a)
    return true
end

--- nombre: "obras" o "cocina". cual(id) da { [receta] = true } o nil; fin(id, receta, revista), cuando la aprende.
function Puente.vigilarRecetas(nombre, cual, fin)
    fuentes[nombre] = { cual = cual, fin = fin }
    if not Puente.tiene("recetas") then return end
    Tareas.registrar({ nombre = "lnReceta", quiere = quiere, trabajar = trabajar, soltar = function(c) acabar(c, ESPERA_FALLO) end })
end

return Puente
