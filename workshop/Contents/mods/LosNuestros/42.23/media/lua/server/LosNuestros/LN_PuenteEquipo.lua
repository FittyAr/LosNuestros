-- Adaptador, parte del equipo de cada salida. La ropa y las armas son los conjuntos de Enhanced (GearBarricade), que ya
-- las trae del almacén; lo demás que deban llevar lo toma la conducta lnEquipo y se marca para que no lo guarden.

require "LosNuestros/LN_PuenteFabricar"
require "LosNuestros/LN_PuenteTareas"

local Puente = LN.Puente
local Tareas = Puente.Tareas
local function los() return LastOnesStanding end
local function ropa() return los().Auto.GearBarricade end

local PESO = 0.85 -- Antes de salir va por delante de casi todo; comer o curarse con urgencia, no.
local HUECOS = 8  -- Conjuntos por persona en Enhanced.

--- Presente, en la base y a pie.
function Puente.puedeEquiparse(id)
    local npc = los().Bodies.byId[id]
    return npc ~= nil and not npc:isDead() and not npc:getVehicle() and los().Auto.isNearBase(npc:getX(), npc:getY(), 0)
end

-- Ropa y armas ----------------------------------------------------------------------------------------------

--- { prendas, armas = { tipo } } del conjunto guardado en ese hueco, o nil.
function Puente.conjunto(id, hueco)
    local q = hueco and ropa().getOutfits(id)[hueco]
    if not q then return nil end
    local t = { prendas = 0, armas = {} }
    for _, si in pairs(q.items or {}) do if si then t.prendas = t.prendas + 1 end end
    t.armas[#t.armas + 1] = q.primary
    t.armas[#t.armas + 1] = q.secondary
    return t
end

--- Guarda lo que lleva puesto. Sin hueco, en el primero libre. Devuelve el hueco, o nil.
-- La mochila y el cinturón no entran: al cambiarlos se quedaría en la base lo que llevan dentro.
function Puente.guardarConjunto(id, hueco, nombre)
    local G = ropa()
    if not hueco then
        local hay = G.getOutfits(id)
        for i = 1, HUECOS do if not hay[i] and not hueco then hueco = i end end
    end
    return hueco and G.saveCurrentOutfit(id, hueco, nombre, false, false, true) == true and hueco or nil
end

function Puente.quitarConjunto(id, hueco) return ropa().deleteOutfit(id, hueco) == true end

--- Se cambia, yendo por cada prenda. fin() al terminar: Enhanced se lo dice al jugador que ponemos en su lugar.
function Puente.vestir(id, hueco, fin)
    return ropa().applyOutfit(id, hueco, { setHaloNote = function() fin() end }) == true
end

-- Lo que llevan encima ------------------------------------------------------------------------------------

local function cuenta(npc, tipo)
    local n = 0
    npc:getInventory():getFirstEvalRecurse(function(it)
        if it:getFullType() == tipo then n = n + 1 end
        return false
    end)
    return n
end

--- Lo que le falta de una lista { { tipo, n } }.
function Puente.leFalta(id, lista)
    local npc, t = los().Bodies.byId[id], {}
    for _, x in ipairs(npc and lista or {}) do
        local n = x.n - cuenta(npc, x.tipo)
        if n > 0 then t[#t + 1] = { tipo = x.tipo, n = n } end
    end
    return t
end

local function marcar(it, si)
    local md = it:getModData()
    md.lnEquipo, md.LOS_Given = si, si
    if not si then md.LOS_Haul = true end
end

local function deTipo(tipo) return function(it) return it:getFullType() == tipo and not it:isBroken() end end

-- El siguiente objeto que está en el almacén; lo que no haya se deja pasar.
local function seguir(npc, job)
    while job.lista[1] do
        local b = los().Scavenge.weightRoom(npc) > 0.2 and Tareas.buscar(npc, deTipo(job.lista[1].tipo))
        if b and Tareas.hacia(npc, job, "tomar", b.sq) then
            job.c = b.c
            return true
        end
        table.remove(job.lista, 1)
    end
    return false
end

local function soltar(c) c.br.lnEquipo = nil return false end

local function quiere(c)
    local job = c.br.lnEquipo
    if not job then return nil end
    if c.role ~= "companion" or c.npc:getVehicle() or (not job.fase and not seguir(c.npc, job)) then
        soltar(c)
        return nil
    end
    return PESO
end

local function trabajar(c)
    local job = c.br.lnEquipo
    if c.cur then return c.cur.tag == "lnEquipo" end
    if not job then return false end
    local r = Tareas.andar(c, job, "lnEquipo", "to get ready")
    if r == "busy" then return true end
    local x = job.lista[1]
    if r ~= "failed" and x then
        local es, n = deTipo(x.tipo), 0
        while n < x.n do
            local it = job.c:getFirstEvalRecurse(es)
            if not it or it:getUnequippedWeight() > los().Scavenge.weightRoom(c.npc) or not Tareas.tomar(c.npc, job.c, it) then break end
            marcar(it, true)
            n = n + 1
        end
        x.n = x.n - n
        if n == 0 or x.n <= 0 then table.remove(job.lista, 1) end
    else table.remove(job.lista, 1) end
    return seguir(c.npc, job) or soltar(c)
end

--- Que tome eso del almacén: { { tipo, n } }.
function Puente.dotar(id, lista)
    local br = los().Brain.state[id]
    if not br or #lista == 0 then return false end
    br.lnEquipo = { lista = lista }
    return true
end

function Puente.dotando(id)
    local br = los().Brain.state[id]
    return br ~= nil and br.lnEquipo ~= nil
end

function Puente.noDotar(id)
    local br = los().Brain.state[id]
    if br then br.lnEquipo = nil end
end

--- Al volver: lo que no se gastó vuelve a ser carga y LOS lo guarda.
function Puente.devolverEquipo(id)
    local npc = los().Bodies.byId[id]
    if not npc then return end
    npc:getInventory():getFirstEvalRecurse(function(it)
        if it:hasModData() and it:getModData().lnEquipo then marcar(it, nil) end
        return false
    end)
end

function Puente.vigilarEquipo()
    if Puente.tiene("equipo") then Tareas.registrar({ nombre = "lnEquipo", quiere = quiere, trabajar = trabajar, soltar = soltar }) end
end

return Puente
