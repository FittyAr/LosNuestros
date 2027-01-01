-- Adaptador, parte de bolsas y cajas: LOS solo ve lo que está suelto en los muebles. Cuando de algo útil no queda nada suelto
-- pero lo hay en una bolsa, en una caja de cosecha o en una caja cerrada, alguien saca un puñado o la abre, y LOS lo guarda
-- en su sitio. Lo demás se queda donde estaba. Los cartones y fardos los abre Enhanced.

require "LosNuestros/LN_Paquetes"
require "LosNuestros/LN_PuenteDespensa"
require "LosNuestros/LN_PuenteTareas"

local Puente, Paquetes = LN.Puente, LN.Paquetes
local Tareas = Puente.Tareas
local function los() return LastOnesStanding end

local PESO = 0.54                              -- Un poco antes que las obras, que usan lo que se saca.
local ESPERA, ESPERA_FALLO = 45000, 300000     -- Milisegundos entre intentos de una persona.
local REPASO_MS = 60000                        -- Descanso entre una vuelta a la base y la siguiente.
local DESCANSO_MS = 600000                     -- Lo que tarda en volver a mirarse un tipo ya sacado: da tiempo a guardarlo.
local POR_PASO = 20                            -- Casillas del suelo que se miran cada vez.
local HONDO = 2                                -- Bolsas dentro de bolsas.

local urgencia, cuantos = {}, {}
for i, c in ipairs(Paquetes.SACAR) do urgencia[c[1]], cuantos[c[1]] = i, c[2] end

-- Lo que hay ----------------------------------------------------------------------------------------------

-- { sueltos = { [tipo] = true }, bolsas = { { c, sq, tipos } }, cajas = { { it, c, sq, tipo } } }
local foto, vuelta, proxima = nil, nil, 0
local descansa = {} -- [tipo] = hasta cuándo no se vuelve a sacar.

local function reservado(it)
    if it:isFavorite() then return true end
    local md = it:hasModData() and it:getModData()
    return md and (md.LOS_Given or md.LOS_AutoLock or md.LOS_Haul or md.LOS_StockOf) and true or false
end

local function mirarBolsa(f, bolsa, sq, hondo)
    local c, b = bolsa:getItemContainer(), nil
    local cosas = c and c:getItems()
    for i = 0, cosas and cosas:size() - 1 or -1 do
        local it = cosas:get(i)
        if not reservado(it) then
            if instanceof(it, "InventoryContainer") then
                if hondo < HONDO then mirarBolsa(f, it, sq, hondo + 1) end
            elseif not (instanceof(it, "Food") and it:isRotten()) then
                b = b or { c = c, sq = sq, tipos = {} }
                b.tipos[it:getFullType()] = true
            end
        end
    end
    if b then f.bolsas[#f.bolsas + 1] = b end
end

local function mirarMueble(f, e)
    local cosas = e.c:getItems()
    for i = 0, cosas:size() - 1 do
        local it = cosas:get(i)
        local tipo = it:getFullType()
        local p = Paquetes.LISTA[tipo]
        f.sueltos[tipo] = true
        if not reservado(it) then
            if p and p.abre then f.cajas[#f.cajas + 1] = { it = it, c = e.c, sq = e.sq, tipo = tipo }
            elseif instanceof(it, "InventoryContainer") then mirarBolsa(f, it, e.sq, 1) end
        end
    end
end

-- En el suelo solo se abren cajas y bolsas de las que no se llevan puestas: una mochila suelta suele ser de alguien.
local function mirarSuelo(f, sq)
    local cosas = sq:getWorldObjects()
    for i = 0, cosas and cosas:size() - 1 or -1 do
        local it = cosas:get(i):getItem()
        if it and instanceof(it, "InventoryContainer") and not reservado(it) and (it:canBeEquipped() == nil or it:canBeEquipped() == "") then mirarBolsa(f, it, sq, 1) end
    end
end

--- Mira los muebles y el suelo de la base por partes: unos pocos cada vez.
function Puente.mirarPaquetes(ahora)
    if not vuelta then
        if ahora < proxima then return end
        proxima = ahora + REPASO_MS
        if not LN.Config.valor("SacarDeBolsas") or not los().Auto.hasBase() then
            foto = nil
            return
        end
        local v, b = { f = { sueltos = {}, bolsas = {}, cajas = {} }, suelo = {}, i = 0 }, los().Storage.base()
        v.muebles = Puente.recorrerCajas(Puente.contenedoresBase(), function(e) mirarMueble(v.f, e) end, function() end)
        los().eachSquare(b and b.parts or {}, function(sq)
            v.suelo[#v.suelo + 1] = sq
            return false
        end)
        vuelta = v
        return
    end
    local v = vuelta
    if not v.hechos then
        v.hechos = v.muebles(ahora + 1)
        return
    end
    for _ = 1, POR_PASO do
        v.i = v.i + 1
        if not v.suelo[v.i] then
            foto, vuelta = v.f, nil
            return
        end
        mirarSuelo(v.f, v.suelo[v.i])
    end
end

local function libre(tipo, ahora) return not foto.sueltos[tipo] and (descansa[tipo] or 0) <= ahora end

-- Lo más urgente que solo está en una bolsa: { c, sq, tipos = { [tipo] = cuántos } }, o nil.
local function deBolsa(ahora)
    local mejor, antes = nil, nil
    for _, b in ipairs(foto.bolsas) do
        local tipos, orden = {}, nil
        for tipo in pairs(b.tipos) do
            local cual = libre(tipo, ahora) and Puente.categoriaDe(tipo)
            if cual and urgencia[cual] then
                tipos[tipo] = cuantos[cual]
                if not orden or urgencia[cual] < orden then orden = urgencia[cual] end
            end
        end
        if orden and (not antes or orden < antes) then mejor, antes = { c = b.c, sq = b.sq, tipos = tipos }, orden end
    end
    return mejor
end

-- Una caja cerrada de algo que no queda suelto.
local function cerrada(ahora)
    for _, e in ipairs(foto.cajas) do
        if libre(Paquetes.LISTA[e.tipo].da, ahora) and e.c:contains(e.it) then return e end
    end
    return nil
end

--- Lo que se haría ahora mismo: { caja = tipo } o { tipos }, o nil.
function Puente.porSacar(ahora)
    if not foto then return nil end
    local e = cerrada(ahora)
    if e then return { caja = e.it, c = e.c, sq = e.sq, tipo = e.tipo } end
    return deBolsa(ahora)
end

-- La tarea ------------------------------------------------------------------------------------------------

local function quiere(c)
    local br, L = c.br, los()
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnPaquete then return PESO end
    if not foto or c.cur or c.now < (br.lnPaqueteEn or 0) or not Puente.esNuestro(c.id) or L.Orders.of(c.rec).kind ~= "chores" or c.npc:getVehicle() then return nil end
    br.lnPaqueteEn = c.now + ESPERA
    if br.asleep or not L.Auto.isNearBase(c.npc:getX(), c.npc:getY(), 0) or L.Scavenge.weightRoom(c.npc) < 1 then return nil end
    local job = Puente.porSacar(c.now)
    if not job then return nil end
    -- Se apunta antes de llegar: así no va otra persona a lo mismo.
    job.apartados = {}
    for tipo in pairs(job.tipos or { [Paquetes.LISTA[job.tipo].da] = 1 }) do
        job.apartados[#job.apartados + 1], descansa[tipo] = tipo, c.now + DESCANSO_MS
    end
    if not Tareas.hacia(c.npc, job, "abrir", job.sq) then
        br.lnPaqueteEn = c.now + ESPERA_FALLO
        return nil
    end
    br.lnPaquete = job
    return PESO
end

local function acabar(c, espera)
    c.br.lnPaquete, c.br.lnPaqueteEn = nil, c.now + espera
    return false
end

-- Lo marca como carga del grupo: LOS lo lleva al contenedor que le toca.
local function repartir(it) it:getModData().LOS_Haul = true end

local function sacar(c, job)
    local cosas, toma, van = job.c:getItems(), {}, {}
    for i = 0, cosas:size() - 1 do
        local it = cosas:get(i)
        local tipo = it:getFullType()
        if job.tipos[tipo] and (van[tipo] or 0) < job.tipos[tipo] and not reservado(it) then
            van[tipo] = (van[tipo] or 0) + 1
            toma[#toma + 1] = it
        end
    end
    local n = 0
    for _, it in ipairs(toma) do
        if los().Scavenge.weightRoom(c.npc) >= it:getUnequippedWeight() and Tareas.tomar(c.npc, job.c, it) then
            repartir(it)
            n = n + 1
        end
    end
    if n > 0 then LN.info("Paquetes: %s saca %d cosas de una bolsa", tostring(c.id), n) end
    return acabar(c, n > 0 and ESPERA or ESPERA_FALLO)
end

local function abrir(c, job)
    local inv, p = c.npc:getInventory(), Paquetes.LISTA[job.tipo]
    if job.abriendo then
        -- Solo lo que ha salido de esta caja: lo que ya llevaba encima es suyo.
        local cosas, n = inv:getItems(), 0
        for i = 0, cosas:size() - 1 do
            local it = cosas:get(i)
            if it:getFullType() == p.da and not job.suyos[it] then
                repartir(it)
                n = n + 1
            end
        end
        if inv:contains(job.caja) then repartir(job.caja) end
        LN.info("Paquetes: %s abre %s y saca %d", tostring(c.id), job.tipo, n)
        return acabar(c, n > 0 and ESPERA or ESPERA_FALLO)
    end
    local receta = getScriptManager():getCraftRecipe(p.abre)
    if not receta or not Tareas.tomar(c.npc, job.c, job.caja) then return acabar(c, ESPERA_FALLO) end
    job.abriendo, job.suyos = true, {}
    local cosas, de = inv:getItems(), ArrayList.new()
    for i = 0, cosas:size() - 1 do if cosas:get(i):getFullType() == p.da then job.suyos[cosas:get(i)] = true end end
    de:add(inv)
    local a = los().handcraft(c.npc, receta, de)
    a.tag = "lnPaquete"
    ISTimedActionQueue.add(a)
    return true
end

local function trabajar(c)
    local job = c.br.lnPaquete
    if c.cur then return c.cur.tag == "lnPaquete" end
    if not job then return false end
    if job.abriendo then return abrir(c, job) end
    local r = Tareas.andar(c, job, "lnPaquete", "to unpack supplies")
    if r == "busy" then return true end
    if r == "failed" then return acabar(c, ESPERA_FALLO) end
    if job.caja then return abrir(c, job) end
    return sacar(c, job)
end

function Puente.vigilarPaquetes()
    if not Puente.tiene("paquetes") then return end
    Tareas.registrar({ nombre = "lnPaquete", quiere = quiere, trabajar = trabajar, soltar = function(c)
        local job = c.br.lnPaquete
        if job.abriendo and c.npc:getInventory():contains(job.caja) then repartir(job.caja) end
        acabar(c, ESPERA_FALLO)
    end })
end

return Puente
