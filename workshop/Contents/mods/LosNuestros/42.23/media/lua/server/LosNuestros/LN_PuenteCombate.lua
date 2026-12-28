-- Adaptador, parte del combate contra zombis y del estado físico de cada integrante.
-- LOS decide en una lista de conductas, por orden. Aquí se envuelven algunas: tras elegir
-- objetivo ("target") se pregunta si hay que ocuparse de él y, si no, se usa su propia conducta
-- de replegarse ("stayBack"), que lo deja en paz y vuelve contigo. Huir, soltarse o curarse
-- van antes en esa lista, así que siguen funcionando.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local function delGrupo(quien, jugador)
    if quien == nil then return false end
    if quien == jugador then return true end
    local id = los().idOf(quien)
    return id ~= nil and Puente.esNuestro(id)
end

--- Datos simples de un zombi para LN.Conducta.ataca.
local function mirar(zombi, distancia, br, jugador, ahora)
    local L = los()
    local victima = L.targetOf(zombi)
    local contra = delGrupo(victima, jugador)
    return {
        distancia = distancia, contraGrupo = contra, aVictima = contra and zombi:DistTo(victima) or 1e9,
        aTi = zombi:DistTo(jugador), senalado = L.Team ~= nil and L.Team.helping ~= nil and L.Team.helping(br, zombi, ahora) == true,
    }
end

-- Pone o quita el "no dispares" sin tocar el que haya ordenado el jugador, que vive en su ficha.
local function callar(c, si)
    local br = c.br
    if si then
        br.holdFire, br.lnCallado = true, true
    elseif br.lnCallado then
        br.holdFire, br.lnCallado = c.rec and c.rec.holdFire or nil, nil
    end
end

local function envolver(nombre, hacer)
    for _, b in ipairs(los().Behaviours.of("danger")) do
        if b.name == nombre then
            if not b.lnEnvuelta then
                b.lnEnvuelta = true
                local original = b.run
                b.run = function(c) return hacer(c, original) end
            end
            return true
        end
    end
    LN.error("Last Ones Standing ya no tiene la conducta '%s'", nombre)
    return false
end

-- Nadie se queda mirando ------------------------------------------------------------------------
-- Con un arma de fuego en la mano y orden de no disparar (la nuestra, la tuya o la que da Knox Dominion a todos),
-- LOS solo empuja. Ante un zombi caído al que no llega el pisotón, o con otro de pie al lado, se queda mirándolo
-- sin fin. Aquí se remata y, si pasa el tiempo sin resolverse, se deja en paz o se permite disparar.

local ALCANCE, PISOTON = 1.6, 1.35    -- Casillas a las que un zombi agarra y a las que llega el pisotón de LOS.
local ALREDEDOR = 2.5
local PACIENCIA_MS, OLVIDO_MS, HUECO_MS = 12000, 15000, 3000
local AGARRADO_MS, NUEVO_MS = 2500, 5000 -- Lo que aguanta a empujones, y lo que tarda en poder dejar a un recién llegado.
local PISAR_MS, PASO_MS, CAMBIO_MS = 900, 1000, 5000

local function sinDisparar(c)
    return c.role == "companion" and c.target ~= nil and not c.human and c.ranged and c.br.holdFire == true
end

-- El zombi de pie más cercano, sin contar los que ya se han dejado.
local function dePie(c, dejados)
    local L, npc, mejor, cerca = los(), c.npc, nil, ALREDEDOR
    local lista = getCell():getZombieList()
    for i = 0, lista:size() - 1 do
        local z = lista:get(i)
        local d = npc:DistTo(z)
        if d <= cerca and not z:isDead() and not (dejados and dejados[z]) and not L.isDown(z) and L.deadOnLevel(npc:getZ(), z, npc) and not L.notOneOfTheDead(z) then
            mejor, cerca = z, d
        end
    end
    return mejor, cerca
end

-- Si ese zombi ya tiene agarrado a alguien del grupo, y a quién.
local function agarra(z, jugador)
    local victima = los().targetOf(z)
    if delGrupo(victima, jugador) and z:DistTo(victima) <= ALCANCE then return victima end
    return nil
end

--- Tras elegir objetivo: cuenta cuánto lleva así y, si es demasiado, cambia de idea.
local function noAtascarse(c)
    local br, now = c.br, c.now
    c.lnDispara = nil
    if not sinDisparar(c) then return end
    local z, t = c.target, br.lnAtasco
    local victima = agarra(z, c.player)
    local dejados = br.lnDejados
    if dejados and dejados[z] then
        if now < dejados[z] and not victima then
            c.target, c.td = dePie(c, dejados)
            return
        end
        dejados[z] = nil
    end
    -- Matar a uno es avanzar: se empieza a contar de nuevo.
    if not t or now - t.visto > HUECO_MS or t.z ~= z and t.z:isDead() then
        t = { desde = now, llegada = {} }
        br.lnAtasco = t
    end
    t.z, t.visto = z, now
    t.llegada[z] = t.llegada[z] or now
    -- Lo tienen agarrado: un empujón y, si no basta, dispara. Sin nada para golpear, aguantar es dejarse morder.
    t.agarrado = victima == c.npc and (t.agarrado or now) or nil
    if t.agarrado and now - t.agarrado >= AGARRADO_MS then
        c.lnDispara, br.nextGunStomp = true, now + PASO_MS
        return
    end
    if now - t.desde < PACIENCIA_MS then return end
    if not victima and now - t.llegada[z] >= NUEVO_MS then
        LN.info("Combate: %s deja un zombi con el que no podia", tostring(c.id))
        local quedan = { [z] = now + OLVIDO_MS }
        for otro, hasta in pairs(dejados or {}) do if hasta > now then quedan[otro] = hasta end end
        dejados = quedan
        br.lnDejados, br.lnAtasco = dejados, nil
        c.target, c.td = dePie(c, dejados)
    end
end

--- Remata al caído. true si ya se ha ocupado.
local function rematar(c)
    local L, npc, br, now, cur = los(), c.npc, c.br, c.now, c.cur
    if not sinDisparar(c) or not L.isDown(c.target) or L.Team and L.Team.helping and L.Team.helping(br, c.target, now) then return false end
    if cur and (cur.Type == "LOSStomp" or cur.Type == "LOSShove") then return true end
    local palo = now >= (br.weaponHoldUntil or 0) and L.Loadout.backupMelee(npc, true)
    if palo then
        br.quietGun, br.weaponHoldUntil = c.w, now + CAMBIO_MS
        ISTimedActionQueue.clear(npc)
        L.Bodies.equip(npc, palo)
        return true
    end
    local otro, d = dePie(c)
    if otro then
        c.target, c.td = otro, d -- Primero el que está de pie: LOS lo empuja.
        return false
    end
    if c.td <= PISOTON then
        if now >= (br.nextGunStomp or 0) and LOSStomp then
            br.nextGunStomp = now + PISAR_MS
            ISTimedActionQueue.clear(npc)
            ISTimedActionQueue.add(LOSStomp:new(npc, c.target))
        end
        return true
    end
    local sq = c.target:getCurrentSquare()
    if sq and (not cur or cur.tag ~= "lnRematar" or now >= (br.lnPaso or 0)) then
        br.lnPaso = now + PASO_MS
        if L.Brain.ctx.standUp(npc, br, "lnRematar") then return true end
        L.Brain.ctx.orderMove(npc, sq, false, "lnRematar")
    end
    return true
end

--- activa(id, { orden, distancia }) -> conducta, evitaDisparar. ataca(conducta, zombi) -> boolean.
-- Un fallo nuestro deja a LOS actuar como siempre.
function Puente.vigilarConducta(activa, ataca)
    if not Puente.tiene("conducta") then return end
    local function decidir(c)
        local jugador = c.player
        if c.role ~= "companion" or jugador ~= getSpecificPlayer(0) or not jugador or jugador:isDead() then return callar(c, false) end
        local conducta, evita = activa(c.id, { orden = los().Orders.of(c.rec).kind, distancia = c.npc:DistTo(jugador) })
        c.lnConducta = conducta
        local zombi = c.target and not c.human and c.target or nil
        callar(c, conducta ~= nil and evita == true and zombi ~= nil)
        c.lnDejar = conducta ~= nil and zombi ~= nil and not ataca(conducta, mirar(zombi, c.td or 0, c.br, jugador, c.now))
    end
    local remata = Puente.tiene("rematar")
    envolver("target", function(c, original)
        c.lnConducta, c.lnDejar = nil, nil
        local r = original(c)
        LN.cada("Conducta", decidir, c)
        if remata then LN.cada("Atasco", noAtascarse, c) end
        return r
    end)
    if remata then
        envolver("holdFire", function(c, original)
            if c.lnDispara then return false end
            local ok, hecho = LN.cada("Rematar", rematar, c)
            if ok and hecho then return true end
            return original(c)
        end)
    end
    envolver("stayBack", function(c, original)
        if not c.lnDejar then return original(c) end
        local antes = c.br.stayBack
        c.br.stayBack = true
        local r = original(c)
        c.br.stayBack = antes
        return r
    end)
    -- Lo que los llevaría lejos de ti por su cuenta. Los cócteles molotov atraen a todos.
    for _, nombre in ipairs({ "molotovDead", "help", "radioCall", "noise" }) do
        envolver(nombre, function(c, original)
            if c.lnConducta then return false end
            -- De noche y sin linterna no se va a ver qué ha sonado.
            if nombre == "noise" and c.role == "companion" and LN.Config.valor("PrudenciaNoche") and LN.Luz and LN.Luz.aOscuras(c.id) then return false end
            return original(c)
        end)
    end
end

-- Estado físico y posición ---------------------------------------------------------

--- "sinarma", "sinmunicion" o nil.
function Puente.faltaArma(id)
    if not Puente.tiene("armas") then return nil end
    local L = los()
    local npc = L.Bodies and L.Bodies.byId[id]
    if not npc or npc:isDead() then return nil end
    local w = L.weaponOf(npc)
    if not w then return "sinarma" end
    if w.isRanged and w:isRanged() and L.Ammo.status(npc, w) == "dry" then return "sinmunicion" end
    return nil
end

--- Dónde dibujar algo sobre cada integrante cercano: { { id, x, y, z, agachado, habla } }.
function Puente.posiciones(jugador, alcance)
    local L, t, planta = los(), {}, math.floor(jugador:getZ())
    for _, id in ipairs(Puente.miembros()) do
        local npc = L.Bodies and L.Bodies.byId[id]
        if npc and not npc:isDead() and math.floor(npc:getZ()) == planta and npc:DistTo(jugador) <= alcance then
            t[#t + 1] = { id = id, x = npc:getX(), y = npc:getY(), z = npc:getZ(), agachado = npc:isSneaking() == true, habla = npc:isSpeaking() == true }
        end
    end
    return t
end

--- Zombis que persiguen al jugador y los que ya tiene encima.
function Puente.zombis(jugador)
    local st = jugador:getStats()
    return st:getNumChasingZombies(), st:getNumVeryCloseZombies()
end

return Puente
