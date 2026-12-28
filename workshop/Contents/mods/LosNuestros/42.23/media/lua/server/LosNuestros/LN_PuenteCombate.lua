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
    envolver("target", function(c, original)
        c.lnConducta, c.lnDejar = nil, nil
        local r = original(c)
        LN.cada("Conducta", decidir, c)
        return r
    end)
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
