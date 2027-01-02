-- Adaptador, parte de preparar lo que se gasta por usos en una obra: si no queda cemento mezclado, quien construye junta un
-- saco, un balde y agua y lo mezcla; si el soplete se ha vaciado, lo llena en un tanque de propano. Lo que se gasta es lo
-- mismo que en las recetas del juego (MakeBucketOfConcrete y RefillBlowTorch).

require "TimedActions/ISBaseTimedAction"
require "LosNuestros/LN_PuenteTareas"

local Puente = LN.Puente
local Tareas = Puente.Tareas
local hacia, buscar = Tareas.hacia, Tareas.buscar
local function los() return LastOnesStanding end

local BALDES = { ["Base.Bucket"] = "Base.BucketConcreteFull", ["Base.BucketEmpty"] = "Base.BucketConcreteFull", ["Base.BucketCarved"] = "Base.BucketCarvedConcreteFull" }
local LITROS = 10          -- Los que pide un saco.
local LEJOS_AGUA = 40      -- Casillas a las que se va por agua.
local VIAJES = 4           -- Veces que se llena el balde antes de dejarlo: un grifo puede dar menos de diez litros.
local PROPANO = 70         -- Lo que gasta el tanque en llenar un soplete vacío (ZomboidGlobals.refillBlowtorchPropaneAmount).
local TIEMPO = { mezclar = "MakeBucketOfConcrete", recargar = "RefillBlowTorch" }

Puente.SACO, Puente.TANQUE, Puente.BALDES = "Base.ConcretePowder", "Base.PropaneTank", {}
for tipo in pairs(BALDES) do Puente.BALDES[#Puente.BALDES + 1] = tipo end
table.sort(Puente.BALDES)

-- La acción ------------------------------------------------------------------------------------------------

local Preparar = nil

local function callar(a) if a.ruido and a.ruido ~= 0 then a.character:stopOrTriggerSound(a.ruido) end end

local function accion(npc, cual, alTerminar)
    if not Preparar then
        Preparar = ISBaseTimedAction:derive("LNPreparar")
        function Preparar:isValid() return true end
        function Preparar:start()
            local g = self.guion
            self:setActionAnim(g and g:getActionAnim() or "BuildLow")
            if g and g:getAnimVarKey() then self:setAnimVariable(g:getAnimVarKey(), g:getAnimVarVal()) end
            if g and g:getSound() then self.ruido = self.character:playSound(g:getSound()) end
        end
        function Preparar:stop()
            callar(self)
            ISBaseTimedAction.stop(self)
        end
        function Preparar:perform()
            callar(self)
            LN.intentar("Preparar para la obra", self.alTerminar)
            ISBaseTimedAction.perform(self)
        end
    end
    local a, r = ISBaseTimedAction.new(Preparar, npc), getScriptManager():getCraftRecipe(TIEMPO[cual])
    a.maxTime, a.stopOnWalk, a.stopOnRun, a.tag, a.alTerminar = r and r:getTime() or 150, true, true, "lnObra", alTerminar
    a.guion = r and r:getTimedActionScript() or nil
    ISTimedActionQueue.add(a)
    return true
end

-- Lo que se lleva tiene que ir suelto, no dentro de una bolsa.
local function soltar(npc, it)
    local de, inv = it:getContainer(), npc:getInventory()
    if de and de ~= inv then
        de:Remove(it)
        inv:AddItem(it)
    end
end

-- El cemento -----------------------------------------------------------------------------------------------

local function esSaco(it) return it:getFullType() == Puente.SACO end
local function esBalde(it)
    local fc = BALDES[it:getFullType()] and not it:isFavorite() and it:getFluidContainer()
    return fc and (fc:isEmpty() or fc:isAllCategory(FluidCategory.Water)) or false
end
local function lleno(it) return it:getFluidContainer():getAmount() >= LITROS - 0.05 end
local function baldeLleno(it) return esBalde(it) and lleno(it) end

local function traer(npc, job, b)
    job.trae = { c = b.c, martillo = b.it }
    return hacia(npc, job, "traer", b.sq)
end

-- El paso que toca: balde, agua, saco y a mezclar junto a la obra. Antes de mover nada se mira que esté todo; si no, dice
-- qué falta además del saco.
local function cemento(npc, job, sitio)
    local inv = npc:getInventory()
    local saco, balde = inv:getFirstEvalRecurse(esSaco), inv:getFirstEvalRecurse(baldeLleno) or inv:getFirstEvalRecurse(esBalde)
    local otroSaco = not saco and buscar(npc, esSaco)
    local otroBalde = not balde and (buscar(npc, baldeLleno) or buscar(npc, esBalde))
    if not (saco or otroSaco) then return false end
    if not (balde or otroBalde) then return false, "Base.Bucket" end
    local fuente, donde = nil, nil
    if not lleno(balde or otroBalde.it) then
        fuente, donde = los().Water.findSource(npc:getX(), npc:getY(), math.floor(npc:getZ()), LEJOS_AGUA, npc, 0, true)
        if not fuente or (job.viajes or 0) >= VIAJES then return false, "agua" end
    end
    if otroBalde then return traer(npc, job, otroBalde) end
    if fuente then
        job.agua, job.viajes = { balde = balde, de = fuente }, (job.viajes or 0) + 1
        return hacia(npc, job, "agua", donde)
    end
    if otroSaco then return traer(npc, job, otroSaco) end
    job.mezcla = { balde = balde, saco = saco }
    return hacia(npc, job, "mezclar", sitio, true)
end

-- El soplete -----------------------------------------------------------------------------------------------

local function gastado(it) return it:getFullType() == "Base.BlowTorch" and not it:isBroken() and it:getCurrentUses() < it:getMaxUses() end
local function conGas(it) return it:getFullType() == Puente.TANQUE and it:getCurrentUses() > 0 end

local function recarga(npc, job)
    local soplete, tanque = npc:getInventory():getFirstEvalRecurse(gastado), buscar(npc, conGas)
    local otro = not soplete and buscar(npc, gastado)
    if not soplete and not otro then return false end
    if not tanque then return false, Puente.TANQUE end
    if otro then return traer(npc, job, otro) end
    job.gas = { soplete = soplete, tanque = tanque.it }
    return hacia(npc, job, "recargar", tanque.sq)
end

--- Pone a quien construye a preparar el útil u que se ha acabado. false si no es de los que se preparan
-- o no se puede, y entonces qué falta: un tipo de objeto o "agua".
function Puente.reponer(npc, job, u, sitio)
    if not Puente.tiene("mezcla") then return false end
    if u.saco then return cemento(npc, job, sitio) end
    if u.gas then return recarga(npc, job) end
    return false
end

--- Lo que hace al llegar: { [fase] = función(c, job) }. Empieza su acción; false si no hay nada que hacer.
Puente.PREPARA = {
    agua = function(c, job)
        soltar(c.npc, job.agua.balde)
        return los().Water.useSource(c.npc, job.agua.de, false, { job.agua.balde }, function(a)
            a.tag = "lnObra"
            ISTimedActionQueue.add(a)
        end) > 0
    end,
    mezclar = function(c, job)
        local npc, m = c.npc, job.mezcla
        return accion(npc, "mezclar", function()
            soltar(npc, m.balde)
            soltar(npc, m.saco)
            local inv = npc:getInventory()
            if not inv:contains(m.balde) or not inv:contains(m.saco) or not lleno(m.balde) then return end
            inv:Remove(m.saco)
            inv:Remove(m.balde)
            job.prestado[#job.prestado + 1] = inv:AddItem(BALDES[m.balde:getFullType()])
            job.viajes = nil
            LN.info("Obra: %s mezcla cemento", tostring(c.id))
        end)
    end,
    recargar = function(c, job)
        local s, t = job.gas.soplete, job.gas.tanque
        return accion(c.npc, "recargar", function()
            local n = math.min(PROPANO * (1 - s:getCurrentUsesFloat()), t:getCurrentUses())
            if n <= 0 then return end
            s:setCurrentUsesFloat(s:getCurrentUsesFloat() + n / PROPANO)
            t:setCurrentUses(math.floor(t:getCurrentUses() - n + 0.5))
            LN.info("Obra: %s recarga el soplete", tostring(c.id))
        end)
    end,
}

return Puente
