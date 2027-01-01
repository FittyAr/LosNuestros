-- Adaptador, parte del agua de lluvia. Con el agua cortada, alguien de la base recoge la de los baldes y ollas que hay al
-- aire libre, la hierve y la guarda; y si no hay recolectores, saca a la lluvia los recipientes vacíos del almacén.
-- El juego da por contaminada la lluvia, y LOS no bebe de un recipiente del suelo ni deja que otros beban agua así.

require "TimedActions/ISBaseTimedAction"
require "LosNuestros/LN_PuenteCamas"
require "LosNuestros/LN_PuenteCocina"
require "LosNuestros/LN_PuenteTareas"
require "LosNuestros/LN_PuenteRonda"

local Puente = LN.Puente
local Tareas = Puente.Tareas
local hacia, tomar = Tareas.hacia, Tareas.tomar
local function los() return LastOnesStanding end

local PESO = 0.56
local ESPERA, ESPERA_FALLO, MIRAR_MS = 30000, 180000, 60000
local LLUVIA = 0.5                 -- Desde qué parte de la lluvia recoge un recipiente para sacarlo fuera.
local MINIMO, POCO = 1, 0.3        -- Litros por los que vale la pena ir, y lo que cabe como poco en un envase.
local ENVASES, LITROS = 5, 8       -- Lo que lleva una persona de una vez.
local GRANDE = 5                   -- Los cubos salen antes que las ollas, que hacen falta para cocinar.
local FUERA_MAX = 6                -- Recipientes puestos fuera a la vez.
local LLENAR, HERVIR = 120, 700    -- Duración de cada acción.

-- Solo lo que es para beber o cocinar: nunca un bidón de gasolina ni una botella de lejía vacíos.
local PARA_BEBER = { WaterContainer = true, Water = true, Food = true, Cooking = true, CookingWeapon = true }

local function claveDe(sq) return sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ() end
local function deAgua(fc) return fc:isPureFluid(Fluid.Water) or fc:isPureFluid(Fluid.TaintedWater) or (fc:contains(Fluid.TaintedWater) and not fc:isPoisonous()) end

-- Lo que hay al aire libre --------------------------------------------------------------------------

-- { fuera = { { wo, fc, sq } }, colector, libres = { sq } } de la base cargada. Solo si alguien lo necesita.
Puente.ronda("lluvia", {
    cada = MIRAR_MS, quiere = Puente.pedidaHace(MIRAR_MS * 3),
    empezar = function() return { fuera = {}, colector = false, libres = {} } end,
    mirar = function(v, sq, cosas)
        if not sq:isOutside() then return end
        local vacia = true
        for _, o in ipairs(cosas) do
            if instanceof(o, "IsoWorldInventoryObject") then
                vacia = false
                local fc = o:getFluidContainer()
                if fc and fc:getRainCatcher() > 0 and fc:getCapacity() >= MINIMO and (fc:isEmpty() or deAgua(fc)) then v.fuera[#v.fuera + 1] = { wo = o, fc = fc, sq = sq } end
            elseif instanceof(o, "IsoThumpable") and o:getFluidCapacity() > 0 then v.colector = true end
        end
        if vacia and #v.libres < 40 and sq:isFree(false) and sq:getFloor() then v.libres[#v.libres + 1] = sq end
    end,
    acabar = function(v) return v end,
})
local NADA = { fuera = {}, colector = false, libres = {} }
local function mirar() return Puente.deRonda("lluvia") or NADA end

--- { litros, recipientes, colector, hierve }: el agua de lluvia que espera fuera. nil sin base cargada.
function Puente.aguaDeLluvia()
    if not Puente.tiene("lluvia") or not los().Auto.hasBase() then return nil end
    local v, n = Puente.deRonda("lluvia"), 0
    if not v then return nil end
    local siguen = 0
    for _, f in ipairs(v.fuera) do if f.wo:getSquare() == f.sq then n, siguen = n + f.fc:getAmount(), siguen + 1 end end
    return { litros = math.floor(n * 10 + 0.5) / 10, recipientes = siguen, colector = v.colector, hierve = Puente.fuego() ~= nil }
end

local function sinGrifo() return Puente.diasDeAgua() == 0 end

-- La acción --------------------------------------------------------------------------------------------

local Agua = nil
local function callar(a) if a.ruido and a.ruido ~= 0 then a.character:stopOrTriggerSound(a.ruido) end end

local function accion(npc, tiempo, sonido, alTerminar)
    if not Agua then
        Agua = ISBaseTimedAction:derive("LNAgua")
        function Agua:isValid() return true end
        function Agua:start()
            self:setActionAnim("Loot")
            self.character:SetVariable("LootPosition", "Low")
            self.ruido = self.character:playSound(self.sonido)
        end
        function Agua:stop()
            callar(self)
            ISBaseTimedAction.stop(self)
        end
        function Agua:perform()
            callar(self)
            LN.intentar("Agua de lluvia", self.alTerminar)
            ISBaseTimedAction.perform(self)
        end
    end
    local a = ISBaseTimedAction.new(Agua, npc)
    a.maxTime, a.stopOnWalk, a.stopOnRun, a.tag, a.sonido, a.alTerminar = tiempo, true, true, "lnLluvia", sonido, alTerminar
    ISTimedActionQueue.add(a)
    return true
end

-- Recoger ------------------------------------------------------------------------------------------------

local function envase(it)
    local fc = it:getFluidContainer()
    return fc ~= nil and PARA_BEBER[it:getDisplayCategory()] == true and fc:getFreeCapacity() >= POCO and fc:getCapacity() <= LITROS and (fc:isEmpty() or fc:isPureFluid(Fluid.TaintedWater))
end

local function ocupado(campo, x)
    for _, id in ipairs(Puente.miembros()) do
        local br = los().Brain.state[id]
        if br and br.lnLluvia and br.lnLluvia[campo] == x then return true end
    end
    return false
end

local function conAgua()
    local mejor = nil
    for _, f in ipairs(mirar().fuera) do
        if f.wo:getSquare() and f.fc:getAmount() >= MINIMO and not ocupado("wo", f.wo) and (not mejor or f.fc:getAmount() > mejor.fc:getAmount()) then mejor = f end
    end
    return mejor
end

local function cabe(job)
    local n = 0
    for _, it in ipairs(job.items) do n = n + it:getFluidContainer():getFreeCapacity() end
    return n
end

local function sucia(job)
    for _, it in ipairs(job.items) do if it:getFluidContainer():isTainted() then return true end end
    return false
end

local function aFuera(npc, job)
    local f = conAgua()
    if not f then return false end
    job.f, job.wo = f, f.wo
    return hacia(npc, job, "llenar", f.sq, true)
end

-- Con el agua recogida: al fuego si está sucia y hay dónde hervirla.
local function alFuego(npc, job)
    if job.hervida or not sucia(job) then return false end
    local f = Puente.fuego()
    return f ~= nil and hacia(npc, job, "hervir", f, true)
end

-- Sacar recipientes -----------------------------------------------------------------------------------------

local function paraFuera(litros)
    return function(it)
        local fc = it:getFluidContainer()
        return fc ~= nil and PARA_BEBER[it:getDisplayCategory()] == true and fc:isEmpty() and fc:getRainCatcher() >= LLUVIA and fc:getCapacity() >= litros
    end
end

local function sitioLibre(npc)
    local mejor, d = nil, nil
    for _, sq in ipairs(mirar().libres) do
        local e = sq:isFree(false) and not ocupado("libre", sq) and IsoUtils.DistanceTo(npc:getX(), npc:getY(), sq:getX(), sq:getY())
        if e and (not d or e < d) then mejor, d = sq, e end
    end
    return mejor
end

local function sacar(npc)
    local v = mirar()
    if not LN.Config.valor("SacarRecipientes") or v.colector or #v.fuera >= FUERA_MAX then return nil end
    local b, libre = Tareas.buscar(npc, paraFuera(GRANDE)) or Tareas.buscar(npc, paraFuera(MINIMO)), sitioLibre(npc)
    if not b or not libre then return nil end
    local job = { items = {}, saca = b, libre = libre }
    return hacia(npc, job, "tomar", b.sq) and job or nil
end

local function recoger(npc)
    if not conAgua() then return nil end
    local job = { items = {} }
    local b = Tareas.buscar(npc, envase)
    if b then
        job.trae = b
        return hacia(npc, job, "envases", b.sq) and job or nil
    end
    -- Sin envases libres, se lleva el recipiente entero.
    job.entero = true
    return aFuera(npc, job) and job or nil
end

local function quiere(c)
    local br, L = c.br, los()
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnLluvia then return PESO end
    if c.cur or c.now < (br.lnLluviaEn or 0) or not LN.Config.valor("AguaLluvia") or not Puente.esNuestro(c.id) or L.Orders.of(c.rec).kind ~= "chores" or c.npc:getVehicle() then return nil end
    br.lnLluviaEn = c.now + ESPERA
    if not sinGrifo() or L.isNight() or not L.Auto.isNearBase(c.npc:getX(), c.npc:getY(), 0) or L.Scavenge.weightRoom(c.npc) < MINIMO then return nil end
    local job = recoger(c.npc) or sacar(c.npc)
    if not job then return nil end
    br.lnLluvia = job
    return PESO
end

-- Lo que lleva se marca como carga: LOS lo guarda con el agua.
local function acabar(c, espera)
    local job, inv = c.br.lnLluvia, c.npc:getInventory()
    for _, it in ipairs(job and job.items or {}) do if inv:contains(it) then it:getModData().LOS_Haul = true end end
    c.br.lnLluvia, c.br.lnLluviaEn = nil, c.now + espera
    return false
end

local LLEGA = {}

function LLEGA.envases(c, job)
    local cosas, t, litros = job.trae.c:getItems(), {}, math.min(LITROS, los().Scavenge.weightRoom(c.npc))
    for i = 0, cosas:size() - 1 do if #t < ENVASES and envase(cosas:get(i)) then t[#t + 1] = cosas:get(i) end end
    for _, it in ipairs(t) do
        local n = it:getFluidContainer():getFreeCapacity()
        if (litros >= n or #job.items == 0) and tomar(c.npc, job.trae.c, it) then
            job.items[#job.items + 1], litros = it, litros - n
        end
    end
    return #job.items > 0 and aFuera(c.npc, job) or acabar(c, ESPERA)
end

local function levantar(npc, f)
    local it, sq = f.wo:getItem(), f.wo:getSquare()
    sq:transmitRemoveItemFromSquare(f.wo)
    f.wo:removeFromWorld()
    f.wo:removeFromSquare()
    f.wo:setSquare(nil)
    it:setWorldItem(nil)
    it:getModData().LOS_Placed = nil
    npc:getInventory():AddItem(it)
    return it
end

function LLEGA.llenar(c, job)
    local f = job.f
    if job.lleno then
        job.lleno, job.f, job.wo = nil, nil, nil
        if not job.entero and cabe(job) >= POCO and aFuera(c.npc, job) then return true end
        return alFuego(c.npc, job) or acabar(c, ESPERA)
    end
    if not f.wo:getSquare() or f.fc:isEmpty() then return alFuego(c.npc, job) or acabar(c, ESPERA) end
    return accion(c.npc, LLENAR, "GetWaterFromLake", function()
        job.lleno = true
        if not f.wo:getSquare() then return end
        if job.entero then
            job.items[1] = levantar(c.npc, f)
            Puente.volverAMirar("lluvia")
            return
        end
        for _, it in ipairs(job.items) do
            local fc = it:getFluidContainer()
            local n = math.min(fc:getFreeCapacity(), f.fc:getAmount())
            if n > 0.01 then fc:transferFrom(f.fc, n) end
        end
        f.wo:sync()
    end)
end

function LLEGA.hervir(c, job)
    if job.hervida then return acabar(c, ESPERA) end
    return accion(c.npc, HERVIR, "BoilingFood", function()
        job.hervida = true
        local litros = 0
        for _, it in ipairs(job.items) do
            local fc = it:getFluidContainer()
            if fc:isTainted() then
                local n = fc:getAmount()
                fc:Empty()
                fc:addFluid(Fluid.Water, n)
                litros = litros + n
            end
        end
        LN.info("Lluvia: %s hierve %.1f litros", tostring(c.id), litros)
    end)
end

function LLEGA.tomar(c, job)
    if not tomar(c.npc, job.saca.c, job.saca.it) then return acabar(c, ESPERA) end
    job.items[1] = job.saca.it
    return hacia(c.npc, job, "poner", job.libre, true) or acabar(c, ESPERA_FALLO)
end

function LLEGA.poner(c, job)
    local it, inv = job.items[1], c.npc:getInventory()
    if inv:contains(it) and job.libre:isFree(false) then
        inv:Remove(it)
        -- La marca evita que quien ordena la base lo vuelva a guardar.
        it:getModData().LOS_Placed = claveDe(job.libre)
        job.libre:AddWorldInventoryItem(it, 0.5, 0.5, 0)
        Puente.volverAMirar("lluvia")
    end
    return acabar(c, ESPERA)
end

local function trabajar(c)
    local job = c.br.lnLluvia
    if c.cur then return c.cur.tag == "lnLluvia" end
    if not job then return false end
    local r = Tareas.andar(c, job, "lnLluvia", "to the rain water")
    if r == "busy" then return true end
    if r == "failed" then return acabar(c, ESPERA_FALLO) end
    return LLEGA[job.fase](c, job)
end

function Puente.vigilarLluvia()
    Puente.volverAMirar("lluvia")
    if not Puente.tiene("lluvia") then return end
    Tareas.registrar({ nombre = "lnLluvia", quiere = quiere, trabajar = trabajar, soltar = function(c) acabar(c, ESPERA_FALLO) end })
end

return Puente
