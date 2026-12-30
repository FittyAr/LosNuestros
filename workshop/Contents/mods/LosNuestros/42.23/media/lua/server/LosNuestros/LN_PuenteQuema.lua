-- Adaptador, parte de quemar la basura: con un cubo lleno, alguien de la base la lleva a un punto de quema del jugador
-- y le prende fuego. LOS solo quema cuerpos; de él son las comprobaciones de que el fuego no se extienda.

require "TimedActions/ISBaseTimedAction"
require "LosNuestros/LN_PuenteAlmacen"
require "LosNuestros/LN_PuenteLugares"
require "LosNuestros/LN_PuentePedidos"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local PESO = 0.54                           -- Como las tareas de la base.
local ESPERA, ESPERA_FALLO = 30000, 300000  -- Milisegundos entre intentos.
local PACIENCIA = 120000                    -- Lo que espera a que se aparte la gente o se apague el fuego anterior.
local CARGA = 20                            -- Peso por viaje, como mucho.
local QUEDA = 0.5                           -- Parte ocupada hasta la que se vacía un cubo.
local ATRAS = 7
local ENERGIA, VIDA = 100, 500              -- Los del fuego que prende el juego.

local function gasolina(it)
    local f = it:getFluidContainer()
    return f ~= nil and f:contains(Fluid.Petrol) and f:getAmount() >= ZomboidGlobals.BurnCorpsePetrolAmount
end
local function mechero(it) return los().wantTests.lighter(it) end

--- Solo lo que se tiene por basura. Nada favorito ni bolsas con algo dentro.
local function seQuema(it)
    if not los().Auto.isTrashItem(it) or it:isFavorite() then return false end
    return not instanceof(it, "InventoryContainer") or it:getInventory():getItems():size() == 0
end

-- La acción de prender ---------------------------------------------------------------------------------

local Prender = nil

local function accion(npc, job)
    if not Prender then
        Prender = ISBaseTimedAction:derive("LNPrenderBasura")
        function Prender:isValid()
            local inv = self.character:getInventory()
            return inv:contains(self.job.gas) and inv:contains(self.job.luz) and gasolina(self.job.gas)
        end
        function Prender:start() self:setActionAnim(CharacterActionAnims.Pour) end
        function Prender:perform()
            LN.intentar("Quemar basura", self.quemar, self.character, self.job)
            ISBaseTimedAction.perform(self)
        end
    end
    local a = ISBaseTimedAction.new(Prender, npc)
    a.maxTime, a.stopOnWalk, a.stopOnRun, a.tag, a.job = 110, true, true, "lnQuemar", job
    a.quemar = function(quien, j)
        local inv, n = quien:getInventory(), 0
        -- Primero el fuego: si fallara, no se pierde nada.
        IsoFireManager.StartFire(getCell(), j.punto, true, ENERGIA, VIDA)
        j.prendido = true
        for _, it in ipairs(j.items) do
            if inv:contains(it) and seQuema(it) then
                inv:Remove(it)
                n = n + 1
            end
        end
        local f = j.gas:getFluidContainer()
        f:adjustAmount(f:getAmount() - ZomboidGlobals.BurnCorpsePetrolAmount)
        j.luz:UseAndSync()
        LN.info("Quema: %d cosas en %d,%d", n, j.punto:getX(), j.punto:getY())
    end
    return a
end

-- Qué hay que quemar --------------------------------------------------------------------------------------

local cubos, puntos = {}, function() return {} end

local function ocupado(c) return c:getContentsWeight() / math.max(1, c:getCapacity()) end

local function algoQueQuemar(c)
    local cosas = c:getItems()
    for i = 0, cosas:size() - 1 do if seQuema(cosas:get(i)) then return true end end
    return false
end

--- El punto donde se puede encender más cerca de x, y. Sin ellos, el primero que valga.
local function puntoLibre(x, y)
    local mejor, d = nil, nil
    for _, p in ipairs(puntos()) do
        local sq = getCell():getGridSquare(p.x, p.y, p.z)
        if sq and not Puente.falloQuema(p) then
            local e = x and IsoUtils.DistanceTo(p.x, p.y, x, y) or 0
            if not d or e < d then mejor, d = sq, e end
        end
    end
    return mejor
end

--- Dónde hay algo que cumpla fn: en quien lo busca, o en el almacén. { it, c, sq } o nil.
local function buscar(npc, fn)
    local it = npc and npc:getInventory():getFirstEvalRecurse(fn)
    if it then return { it = it } end
    for _, e in ipairs(los().Storage.containers()) do
        it = e.c:getFirstEvalRecurse(fn)
        if it and (not npc or los().Scavenge.standingSquare(npc, e.sq)) then return { it = it, c = it:getContainer() or e.c, sq = e.sq } end
    end
    return nil
end

local function alguienTiene(fn)
    if buscar(nil, fn) then return true end
    for _, id in ipairs(Puente.miembros()) do
        local npc = los().Bodies.byId[id]
        if npc and npc:getInventory():getFirstEvalRecurse(fn) then return true end
    end
    return false
end

--- Apunta los cubos llenos para que los vacíen. Devuelve nil si no hay ninguno, "pronto" si los van a quemar o por
-- qué no: "punto" (no hay), "sitio" (no se puede encender en ellos), "material" o "ajeno" (no es basura).
function Puente.encargarQuema(todas)
    cubos = {}
    if not Puente.tiene("quemabasura") then return nil end
    local llenos = Puente.cubosLlenos(todas)
    if #llenos == 0 then return nil end
    if #puntos() == 0 then return "punto" end
    if not puntoLibre() then return "sitio" end
    for _, b in ipairs(llenos) do if algoQueQuemar(b.c) then cubos[#cubos + 1] = b end end
    if #cubos == 0 then return "ajeno" end
    if not (alguienTiene(gasolina) and alguienTiene(mechero)) then
        cubos = {}
        return "material"
    end
    return "pronto"
end

local function cuboPendiente()
    for i = #cubos, 1, -1 do
        if ocupado(cubos[i].c) <= QUEDA or not algoQueQuemar(cubos[i].c) then table.remove(cubos, i) end
    end
    return cubos[1]
end

local function alguienQuema()
    for _, id in ipairs(Puente.miembros()) do
        local br = los().Brain.state[id]
        if br and br.lnQuemar then return true end
    end
    return false
end

-- La tarea ------------------------------------------------------------------------------------------------------

-- Cambia de destino. false si no hay desde dónde alcanzarlo.
local function hacia(npc, job, fase, sq, alLado)
    local de = los().Scavenge.standingSquare(npc, sq, alLado)
    if not de then return false end
    job.fase, job.sq, job.stand, job.at, job.tries, job.camino = fase, sq, de, getTimestampMs(), 0, nil
    return true
end

--- Lo siguiente: traer gasolina y mechero, y luego la basura.
local function preparar(npc, job)
    for _, q in ipairs({ { "gas", gasolina }, { "luz", mechero } }) do
        local tiene = job[q[1]]
        if not (tiene and npc:getInventory():containsRecursive(tiene) and q[2](tiene)) then
            local b = buscar(npc, q[2])
            if not b then return false end
            job[q[1]] = b.it
            if b.c then
                job.trae = { cual = q[1], c = b.c }
                return hacia(npc, job, "traer", b.sq)
            end
        end
    end
    return hacia(npc, job, "cubo", job.cubo.sq)
end

local function quiere(c)
    local br, L = c.br, los()
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnQuemar then return PESO end
    if #cubos == 0 or c.cur or c.now < (br.lnQuemarEn or 0) or not Puente.esNuestro(c.id) or L.Orders.of(c.rec).kind ~= "chores" or c.npc:getVehicle() then return nil end
    br.lnQuemarEn = c.now + ESPERA
    if L.isNight() or not LN.Config.valor("QuemarBasura") or not L.Auto.isNearBase(c.npc:getX(), c.npc:getY(), 0) or alguienQuema() then return nil end
    local cubo = cuboPendiente()
    local punto = cubo and puntoLibre(cubo.sq:getX(), cubo.sq:getY())
    if not punto or punto:haveFire() or L.Scavenge.weightRoom(c.npc) < 1 then return nil end
    local job = { cubo = cubo, punto = punto, prestado = {}, items = {} }
    if not preparar(c.npc, job) then
        br.lnQuemarEn = c.now + ESPERA_FALLO
        return nil
    end
    br.lnQuemar = job
    return PESO
end

--- Lo prestado y lo que no se llegó a quemar se marca como carga: LOS lo devuelve a su sitio.
local function acabar(c, espera)
    local job, inv = c.br.lnQuemar, c.npc:getInventory()
    for _, lista in ipairs({ job.items, job.prestado }) do
        for _, it in ipairs(lista) do if inv:contains(it) then it:getModData().LOS_Haul = true end end
    end
    c.br.lnQuemar, c.br.lnQuemarEn = nil, c.now + espera
    return false
end

local function cargar(npc, job)
    local inv, cosas, t = npc:getInventory(), job.cubo.c:getItems(), {}
    local queda = math.min(CARGA, los().Scavenge.weightRoom(npc))
    for i = 0, cosas:size() - 1 do
        local it = cosas:get(i)
        local pesa = it:getUnequippedWeight()
        if seQuema(it) and pesa <= queda then
            t[#t + 1], queda = it, queda - pesa
        end
    end
    for _, it in ipairs(t) do
        if inv:hasRoomFor(npc, it) then
            job.cubo.c:Remove(it)
            inv:AddItem(it)
            job.items[#job.items + 1] = it
        end
    end
    return #job.items > 0
end

-- La gasolina y el mechero pueden estar en una bolsa: para usarlos tienen que ir sueltos.
local function aMano(npc, it)
    local inv, de = npc:getInventory(), it:getContainer()
    if de and de ~= inv then
        de:Remove(it)
        inv:AddItem(it)
    end
end

local function esperar(c, job)
    job.espera = job.espera or c.now
    if c.now - job.espera > PACIENCIA then return acabar(c, ESPERA_FALLO) end
    los().Behaviours.waiting(c.br, c.now, "the fire") -- Sin esto LOS lo da por atascado.
    return true
end

local LLEGA = {}

function LLEGA.traer(c, job)
    local it = job[job.trae.cual]
    if not job.trae.c:contains(it) or not c.npc:getInventory():hasRoomFor(c.npc, it) then return acabar(c, ESPERA) end
    aMano(c.npc, it)
    job.prestado[#job.prestado + 1] = it
    return preparar(c.npc, job) or acabar(c, ESPERA_FALLO)
end

function LLEGA.cubo(c, job)
    if not cargar(c.npc, job) or not hacia(c.npc, job, "punto", job.punto, true) then return acabar(c, ESPERA_FALLO) end
    return true
end

function LLEGA.punto(c, job)
    if job.prendido then
        -- Se aparta del fuego.
        local npc, p = c.npc, job.punto
        local dx, dy = npc:getX() - p:getX() - 0.5, npc:getY() - p:getY() - 0.5
        local largo = math.max(0.1, math.sqrt(dx * dx + dy * dy))
        local lejos = los().walkableSquare(math.floor(p:getX() + dx / largo * ATRAS), math.floor(p:getY() + dy / largo * ATRAS), p:getZ(), 3, 2)
        if not lejos then return acabar(c, ESPERA) end
        job.fase, job.sq, job.stand, job.at, job.tries, job.camino = "atras", lejos, lejos, getTimestampMs(), 0, nil
        return true
    end
    if job.intento then return acabar(c, ESPERA_FALLO) end
    if job.punto:haveFire() or not los().Burn.safe(job.punto, c.npc) then return esperar(c, job) end
    job.espera = nil
    aMano(c.npc, job.gas)
    aMano(c.npc, job.luz)
    job.intento = true
    Puente.decirDe(c.id, LN.T("Quema_Frase"))
    ISTimedActionQueue.add(accion(c.npc, job))
    return true
end

--- Si el cubo sigue bastante lleno, vigila el fuego hasta que se apague y hace otro viaje sin devolver la gasolina.
function LLEGA.atras(c, job)
    if cuboPendiente() ~= job.cubo or los().isNight() then return acabar(c, ESPERA) end
    if job.punto:haveFire() then return esperar(c, job) end
    job.items, job.prendido, job.intento, job.espera = {}, nil, nil, nil
    return preparar(c.npc, job) or acabar(c, ESPERA_FALLO)
end

local function quemar(c)
    local job, L = c.br.lnQuemar, los()
    if c.cur then return c.cur.tag == "lnQuemar" end
    if not job then return false end
    local r = L.Objectives.walkTo(c.npc, c.br, c.role, c.now, L.Brain.ctx, job, "lnQuemar", "to burn the rubbish")
    if r == "busy" then return true end
    if r == "failed" then return acabar(c, ESPERA_FALLO) end
    return LLEGA[job.fase](c, job)
end

--- lugares(): los puntos de quema del jugador.
function Puente.vigilarBasura(lugares)
    cubos, puntos = {}, lugares
    local L = los()
    if not Puente.tiene("quemabasura") or L.Behaviours.lnQuemar then return end
    L.Behaviours.lnQuemar = true
    L.Behaviours.add({
        name = "lnQuemar", layer = "life",
        wants = function(c)
            local ok, n = LN.cada("Basura que quemar", quiere, c)
            return ok and n or nil
        end,
        run = function(c)
            local ok, si = LN.cada("Llevar a quemar", quemar, c)
            return ok and si == true
        end,
        unstick = function(c) if c.br.lnQuemar then acabar(c, ESPERA_FALLO) end end,
    })
end

return Puente
