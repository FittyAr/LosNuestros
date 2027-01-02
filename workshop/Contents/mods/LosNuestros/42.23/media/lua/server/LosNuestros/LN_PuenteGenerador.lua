-- Adaptador, parte del generador de la base: qué hay, de dónde sale la gasolina, quién lo enciende y hasta dónde llega la luz.
--
-- LOS solo busca gasolina en contenedores marcados y solo deja encender el generador a quien sabe de electricidad. Aquí se
-- toma también del suelo, de cajas sin marcar y de maleteros; lo demás lo sigue haciendo LOS, que ya encuentra el bidón encima.
--
-- La corriente: cada trozo de mapa de 8x8 guarda desde qué casillas le llega. Se apunta en él una casilla suya, y se quita al
-- apagarse. El juego borra al cargar las que no tienen generador, así que sin el mod no queda nada.

require "LosNuestros/LN_PuenteCoches"
require "LosNuestros/LN_PuenteTareas"
require "LosNuestros/LN_PuenteTrabajo"

local Puente = LN.Puente
local Tareas = Puente.Tareas
local function los() return LastOnesStanding end

local COLUMNAS = 24                             -- Casillas de la base que se miran por fotograma, con todas sus plantas.
local ABAJO, ARRIBA = -2, 6
local REPASO_MS, REPASO_PARCIAL_MS = 60000, 15000
local ESPERA, OLVIDO = 30000, 60000             -- Entre intentos de una persona, y hasta dar por dejado un recado.
local BAJO = 40                                 -- Por debajo de esta parte del depósito, LOS lo llena.
local TROZO = 8
local DE_PUNTA_A_PUNTA = 10                       -- Desde qué alcance llega una casilla cualquiera a todo su trozo.
local SUELO, MALETEROS = 2, 3                   -- Opciones de GeneradorGasolina; 1 es solo el almacén.

--- Si es gasolina: vale para un objeto y para uno que está en el suelo.
local function deGasolina(it)
    local fc = it:getFluidContainer()
    return fc ~= nil and not fc:isEmpty() and fc:isPureFluid(Fluid.Petrol)
end
Puente.deGasolina = deGasolina

-- Lo que hay ---------------------------------------------------------------------------------------------

local vista, vuelta, proxima = nil, nil, 0

local function mirarCosa(v, o, sq)
    if instanceof(o, "IsoWorldInventoryObject") then
        if deGasolina(o) then v.bidones[#v.bidones + 1] = { wo = o, sq = sq } end
    elseif instanceof(o, "IsoGenerator") then v.generadores[#v.generadores + 1] = o
    elseif o:getContainerCount() > 0 or instanceof(o, "IsoLightSwitch") or instanceof(o, "IsoWaveSignal") or o:getGeneratorPowerConsumption() > 0 then v.aparatos[#v.aparatos + 1] = o end
end

local function litrosEn(c)
    local n, todos = 0, c:getAllEvalRecurse(deGasolina)
    for i = 0, todos:size() - 1 do n = n + todos:get(i):getFluidContainer():getAmount() end
    return n
end

-- Los maleteros a los que se puede ir: { { c, sq } }.
local function maleteros()
    local t, L = {}, los()
    Puente.buscarCoche(function(v)
        local parte = L.Storage.inBase(math.floor(v:getX()), math.floor(v:getY())) and not v:getDriver() and math.abs(v:getCurrentSpeedKmHour()) < 1 and not Puente.maleteroCerrado(v) and L.Storage.trunkPart(v)
        local en = parte and parte:getArea() and v:getAreaCenter(parte:getArea())
        local sq = en and getCell():getGridSquare(math.floor(en:getX()), math.floor(en:getY()), math.floor(v:getZ()))
        if sq then t[#t + 1] = { c = parte:getItemContainer(), sq = sq } end
        return false
    end)
    return t
end

-- Abre todos los muebles: un paso como los de Puente.recorrerCajas, que deja el total en v.litros.
local function contarLitros(v)
    local St, modo, n, visto, sitios = los().Storage, LN.Config.valor("GeneradorGasolina"), 0, {}, {}
    local function pon(lista) for _, e in ipairs(lista) do if not visto[e.c] then visto[e.c] = true sitios[#sitios + 1] = e end end end
    pon(St.containers())
    if modo >= SUELO then
        for _, b in ipairs(v.bidones) do n = n + b.wo:getFluidContainer():getAmount() end
        pon(St.looseBoxes())
    end
    if modo >= MALETEROS then pon(maleteros()) end
    return Puente.recorrerCajas(sitios, function(e) n = n + litrosEn(e.c) end, function() v.litros = math.floor(n * 10 + 0.5) / 10 end)
end

--- Recorre la base unas pocas casillas cada vez. Devuelve lo último que vio: { generadores, aparatos, bidones, parcial, litros, vez }.
function Puente.mirarGenerador(ahora)
    if not vuelta then
        if ahora < proxima then return vista end
        vuelta = { partes = los().Storage.base().parts, n = 1, generadores = {}, aparatos = {}, bidones = {} }
    end
    local v, celda = vuelta, getCell()
    for _ = 1, COLUMNAS do
        local p = v.partes[v.n]
        if not p then
            v.contar = v.contar or contarLitros(v)
            if not v.contar(ahora + 2) then return vista end
            v.vez, v.contar = ahora, nil
            vista, vuelta, proxima = v, nil, ahora + (v.parcial and REPASO_PARCIAL_MS or REPASO_MS)
            return vista
        end
        v.x, v.y = v.x or p.x1, v.y or p.y1
        for z = ABAJO, ARRIBA do
            local sq = celda:getGridSquare(v.x, v.y, z)
            if sq then
                local cosas = sq:getObjects()
                for i = 0, cosas:size() - 1 do mirarCosa(v, cosas:get(i), sq) end
            elseif z == 0 then v.parcial = true end
        end
        v.x = v.x + 1
        if v.x > p.x2 then v.x, v.y = p.x1, v.y + 1 end
        if v.y > p.y2 then v.x, v.y, v.n = nil, nil, v.n + 1 end
    end
    return vista
end

local function sigue(o) return o:getSquare() ~= nil and o:getObjectIndex() ~= -1 end

-- Los generadores que siguen ahí.
local function generadores()
    local t = {}
    for _, g in ipairs(vista and vista.generadores or {}) do if sigue(g) then t[#t + 1] = g end end
    return t
end

local function bajoTecho(g) return g:getSquare():getRoom() ~= nil end

--- { { parte, encendido, conectado, roto, techo } }: el estado de cada generador de la base.
function Puente.generadores()
    local t = {}
    for _, g in ipairs(generadores()) do
        t[#t + 1] = { parte = math.floor(g:getFuelPercentage() + 0.5), encendido = g:isActivated(), conectado = g:isConnected(), roto = g:getCondition() <= 0, techo = bajoTecho(g), reserva = g:getModData().lnReserva == true }
    end
    return t
end

--- Los bidones con gasolina que hay por el suelo de la base.
function Puente.bidonesSueltos()
    local t = {}
    for _, b in ipairs(vista and vista.bidones or {}) do if b.wo:getSquare() == b.sq and deGasolina(b.wo) then t[#t + 1] = b.wo end end
    return t
end

--- Si se sabe qué generadores hay, cuántos; nil mientras no se haya mirado toda la base.
function Puente.generadoresVistos()
    local n = #generadores()
    return (n > 0 or vista and not vista.parcial) and n or nil
end

function Puente.olvidarGenerador() vista, vuelta, proxima = nil, nil, 0 end

-- Llevar gasolina ------------------------------------------------------------------------------------------

local function hayEnAlmacen()
    for _, e in ipairs(los().Storage.containers()) do if e.c:getFirstEvalRecurse(deGasolina) then return true end end
    return false
end

-- Un bidón para una persona a la vez.
local function ocupado(ahora)
    for _, id in ipairs(Puente.miembros()) do
        local br = los().Brain.state[id]
        if br and br.lnBidon and ahora - br.lnBidon.visto < OLVIDO then return true end
    end
    return false
end

local function candidatos(npc, modo)
    local t = {}
    local function pon(e, z)
        e.d = IsoUtils.DistanceTo(npc:getX(), npc:getY(), e.sq:getX(), e.sq:getY()) + math.abs(e.sq:getZ() - npc:getZ()) * 10
        t[#t + 1] = e
    end
    for _, wo in ipairs(Puente.bidonesSueltos()) do pon({ wo = wo, sq = wo:getSquare() }) end
    local cajas = {}
    for _, e in ipairs(los().Storage.looseBoxes()) do cajas[#cajas + 1] = { c = e.c, sq = e.sq } end
    if modo >= MALETEROS then for _, e in ipairs(maleteros()) do cajas[#cajas + 1] = e end end
    for _, e in ipairs(cajas) do
        local it = e.c:getFirstEvalRecurse(deGasolina)
        if it then pon({ it = it, c = it:getContainer() or e.c, sq = e.sq }) end
    end
    table.sort(t, function(a, b) return a.d < b.d end)
    return t
end

local function buscarBidon(c)
    local br, modo, bajo = c.br, LN.Config.valor("GeneradorGasolina"), false
    for _, g in ipairs(generadores()) do bajo = bajo or g:getFuelPercentage() < BAJO end
    if not bajo or modo < SUELO or c.npc:getInventory():getFirstEvalRecurse(deGasolina) or hayEnAlmacen() or ocupado(c.now) then return nil end
    for _, e in ipairs(candidatos(c.npc, modo)) do
        if not los().Steps.resting(br, e.sq, c.now) then
            if Tareas.hacia(c.npc, e, "bidon", e.sq) then return e end
            los().Steps.noReach(c.npc, br, e.sq, c.now, "nowhere to stand at the petrol")
        end
    end
    return nil
end

local function recoger(npc, job)
    local inv = npc:getInventory()
    if job.c then
        if not job.c:contains(job.it) then return false end
        job.c:Remove(job.it)
        inv:AddItem(job.it)
        return true
    end
    local wo, sq = job.wo, job.sq
    if wo:getSquare() ~= sq then return false end
    local it = wo:getItem()
    sq:transmitRemoveItemFromSquare(wo)
    wo:removeFromWorld()
    wo:removeFromSquare()
    wo:setSquare(nil)
    it:setWorldItem(nil)
    it:getModData().LOS_Placed = nil
    inv:AddItem(it)
    return true
end

-- Lo que hace antes que LOS: true, sigue con lo nuestro; nil, le toca a LOS.
local function antesDeLlenar(c)
    local br, ahora = c.br, c.now
    local job = br.lnBidon
    if job and ahora - job.visto >= OLVIDO then job, br.lnBidon = nil, nil end
    if c.cur or br.upkeep then return nil end
    if not job then
        if ahora < (br.lnBidonEn or 0) then return nil end
        br.lnBidonEn = ahora + ESPERA
        -- Recién lleno: que no espere los dos minutos de LOS para encenderlo.
        if LN.Config.valor("GeneradorEncender") then
            for _, g in ipairs(generadores()) do if los().Power.need(g, true) == "start" then br.upkeepIdleUntil = 0 end end
        end
        job = buscarBidon(c)
        if not job then return nil end
        br.lnBidon = job
    end
    job.visto = ahora
    local r = Tareas.andar(c, job, "upkeep", "to a can of petrol")
    if r == "busy" then return true end
    br.lnBidon = nil
    if r == "failed" then los().Steps.noReach(c.npc, br, job.sq, ahora, "couldn't get to the petrol")
    elseif recoger(c.npc, job) then
        br.upkeepIdleUntil = 0
        LN.info("Generador: %s toma gasolina en %d,%d", tostring(c.id), job.sq:getX(), job.sq:getY())
    end
    return nil
end

--- El que se quedó seco se vuelve a encender al llenarlo. LOS lo sabe solo si lo vio encendido antes.
function Puente.recordarSecos()
    for _, g in ipairs(generadores()) do
        if g:isConnected() and not g:isActivated() and g:getFuel() <= 0 and g:getCondition() > 0 then g:getModData().LOS_Start = true end
    end
end

function Puente.vigilarGenerador()
    if not Puente.tiene("generador") then return end
    local Ba, Pw = los().Base, los().Power
    if Ba.lnGenerador then return end
    Ba.lnGenerador = true
    local llenar, plan = Ba.upkeepStep, Pw.plan
    Ba.upkeepStep = function(id, npc, br, rec, role, cur, now, ctx)
        local ok, si = LN.cada("Gasolina", antesDeLlenar, { id = id, npc = npc, br = br, rec = rec, role = role, cur = cur, now = now })
        if ok and si then return true end
        return llenar(id, npc, br, rec, role, cur, now, ctx)
    end
    -- Ya conectado, lo enciende cualquiera: el juego tampoco le pide a un jugador que sepa.
    Pw.plan = function(id, npc, br, gens, now, ...)
        local job = plan(id, npc, br, gens, now, ...)
        if job or not LN.Config.valor("GeneradorEncender") then return job end
        for _, g in ipairs(gens) do
            if Pw.need(g, true) == "start" and not bajoTecho(g) then return { kind = "power", what = "start", gen = g, at = now, tries = 0 } end
        end
        return nil
    end
end

-- La corriente ----------------------------------------------------------------------------------------------

local function alcance() return SandboxVars.GeneratorTileRange or 20, SandboxVars.GeneratorVerticalPowerRange or 3 end

--- El generador de la base que da corriente ahora, el más lleno. nil si no hay o si todavía hay luz en la red.
function Puente.generadorEnMarcha()
    local mejor = nil
    for _, g in ipairs(generadores()) do
        if g:isActivated() and not g:getSquare():hasGridPower() and (not mejor or g:getFuel() > mejor:getFuel()) then mejor = g end
    end
    return mejor
end

--- Deja encendido solo el que da la corriente; el resto queda de reserva. Devuelve cuántos ha apagado.
function Puente.dejarUnGenerador(elegido)
    local n = 0
    elegido:getModData().lnReserva = nil
    for _, g in ipairs(generadores()) do
        if g ~= elegido and g:isActivated() and g:isConnected() then
            g:setActivated(false)
            local md = g:getModData()
            md.LOS_Ran, md.LOS_Start, md.lnReserva = nil, nil, true -- Que LOS no lo vuelva a encender.
            n = n + 1
        end
    end
    return n
end

--- Sin ninguno en marcha, pide que se encienda el más lleno de los de reserva.
function Puente.usarReserva()
    local mejor = nil
    for _, g in ipairs(generadores()) do
        local sirve = g:getModData().lnReserva and g:isConnected() and not g:isActivated() and g:getFuel() > 0 and g:getCondition() > 0 and not bajoTecho(g)
        if sirve and not g:getSquare():hasGridPower() and (not mejor or g:getFuel() > mejor:getFuel()) then mejor = g end
    end
    if not mejor then return false end
    mejor:getModData().lnReserva, mejor:getModData().LOS_Start = nil, true
    return true
end

-- Las casillas que hay en una planta de un trozo de mapa. todas: si no, basta con la primera.
local function casillasEn(x, y, z, todas)
    local t = {}
    for i = 0, TROZO * TROZO - 1 do
        local sq = getCell():getGridSquare(x + i % TROZO, y + math.floor(i / TROZO), z)
        if sq and not sq:getGenerator() then
            t[#t + 1] = sq
            if not todas then break end
        end
    end
    return t
end

-- fn(trozo, casilla) con las casillas que bastan para que llegue luz a todo un trozo de mapa.
local function enTrozo(x, y, fn)
    local radio, alto = alcance()
    local paso = math.min(TROZO, math.max(1, math.floor(radio * 1.4)))
    local trozo = nil
    for dx = math.floor(paso / 2), TROZO - 1 + math.floor(paso / 2), paso do
        for dy = math.floor(paso / 2), TROZO - 1 + math.floor(paso / 2), paso do
            local px, py = x + math.min(dx, TROZO - 1), y + math.min(dy, TROZO - 1)
            local sq = getCell():getGridSquare(px, py, 0)
            if sq and sq:getGenerator() then sq = getCell():getGridSquare(px > x and px - 1 or px + 1, py, 0) end
            if sq then
                trozo = sq:getChunk()
                fn(trozo, sq)
            end
        end
    end
    -- Las plantas a las que no llega desde el suelo. Con poco alcance, casilla por casilla.
    if not trozo then return end
    local arriba = trozo:getMaxLevel()
    if radio < DE_PUNTA_A_PUNTA then
        for z = alto + 1, arriba do for _, sq in ipairs(casillasEn(x, y, z, true)) do fn(trozo, sq) end end
        return
    end
    local cubierto = alto
    while cubierto < arriba do
        local sq = nil
        for z = math.min(cubierto + alto, arriba), math.max(1, cubierto - alto + 1), -1 do
            sq = casillasEn(x, y, z)[1]
            if sq then break end
        end
        if not sq then return end
        fn(trozo, sq)
        cubierto = sq:getZ() + alto
    end
end

--- Lleva la luz a cada trozo de mapa que toque esas zonas, o la quita.
function Puente.repartirCorriente(zonas, si)
    local hechos = {}
    for _, p in ipairs(zonas) do
        for x = math.floor(p.x1 / TROZO) * TROZO, p.x2, TROZO do
            for y = math.floor(p.y1 / TROZO) * TROZO, p.y2, TROZO do
                local k = x .. "," .. y
                if not hechos[k] then
                    hechos[k] = true
                    enTrozo(x, y, function(trozo, sq)
                        if si then trozo:addGeneratorPos(sq:getX(), sq:getY(), sq:getZ()) else trozo:removeGeneratorPos(sq:getX(), sq:getY(), sq:getZ()) end
                    end)
                end
            end
        end
    end
end

--- Antes de un cambio de corriente: la comida de las neveras envejece hasta ahora con lo que había.
function Puente.envejecerFrio()
    for _, o in ipairs(vista and vista.aparatos or {}) do
        for i = 0, (sigue(o) and o:getContainerCount() or 0) - 1 do
            local c = o:getContainerByIndex(i)
            if c:getType() == "fridge" or c:getType() == "freezer" then
                local cosas = c:getItems()
                for j = 0, cosas:size() - 1 do if instanceof(cosas:get(j), "Food") then cosas:get(j):updateAge() end end
            end
        end
    end
end

--- Tras el cambio: cada aparato mira si tiene luz.
function Puente.avisarCorriente()
    for _, o in ipairs(vista and vista.aparatos or {}) do if sigue(o) then o:checkHaveElectricity() end end
    triggerEvent("OnElectricityChanged")
end

--- Lo que gastan por hora los aparatos a los que el generador no llegaría solo. El juego cobra los demás.
function Puente.consumoLejano()
    local radio, alto = alcance()
    local total, dan = 0, {}
    for _, g in ipairs(generadores()) do if g:isActivated() then dan[#dan + 1] = g:getSquare() end end
    for _, o in ipairs(vista and vista.aparatos or {}) do
        local sq = sigue(o) and o:getSquare()
        local lejos = sq ~= false
        for _, g in ipairs(lejos and dan or {}) do
            local dx, dy = g:getX() - sq:getX(), g:getY() - sq:getY()
            if dx * dx + dy * dy <= radio * radio and math.abs(g:getZ() - sq:getZ()) <= alto then lejos = false break end
        end
        if lejos then total = total + o:getGeneratorPowerConsumption() end
    end
    return total * (SandboxVars.GeneratorFuelConsumption or 1)
end

function Puente.gastarGenerador(g, litros) g:setFuel(math.max(0, g:getFuel() - litros)) end

return Puente
