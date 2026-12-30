-- Adaptador, piezas comunes de las tareas propias: ir a un sitio, buscar en el almacén, tomar algo y registrarse como
-- conducta de LOS. Una tarea guarda su trabajo en el cerebro de quien la hace, con el nombre de la conducta.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local Tareas = {}
Puente.Tareas = Tareas
local function los() return LastOnesStanding end

--- Prepara el paso siguiente: ir junto a una casilla. false si no se puede llegar.
function Tareas.hacia(npc, job, fase, sq, alLado)
    local de = los().Scavenge.standingSquare(npc, sq, alLado)
    if not de then return false end
    job.fase, job.sq, job.stand, job.at, job.tries, job.camino = fase, sq, de, getTimestampMs(), 0, nil
    return true
end

--- Dónde hay en el almacén algo que cumpla fn: { it, c, sq } o nil.
function Tareas.buscar(npc, fn)
    for _, e in ipairs(los().Storage.containers()) do
        local it = e.c:getFirstEvalRecurse(fn)
        if it and los().Scavenge.standingSquare(npc, e.sq) then return { it = it, c = it:getContainer() or e.c, sq = e.sq } end
    end
    return nil
end

function Tareas.tomar(npc, c, it)
    local inv = npc:getInventory()
    if not c:contains(it) or not inv:hasRoomFor(npc, it) then return false end
    c:Remove(it)
    inv:AddItem(it)
    return true
end

--- Un paso hacia el sitio: "busy", "failed" o que ha llegado.
function Tareas.andar(c, job, nombre, texto)
    return los().Objectives.walkTo(c.npc, c.br, c.role, c.now, los().Brain.ctx, job, nombre, texto)
end

--- d: { nombre, quiere(c) -> peso, trabajar(c) -> sigue, soltar(c) }.
function Tareas.registrar(d)
    local B = los().Behaviours
    if B[d.nombre] then return end
    B[d.nombre] = true
    B.add({
        name = d.nombre, layer = "life",
        wants = function(c)
            local ok, n = LN.cada("Pensar " .. d.nombre, d.quiere, c)
            return ok and n or nil
        end,
        run = function(c)
            local ok, si = LN.cada("Hacer " .. d.nombre, d.trabajar, c)
            return ok and si == true
        end,
        unstick = function(c) if c.br[d.nombre] then d.soltar(c) end end,
    })
end

return Tareas
