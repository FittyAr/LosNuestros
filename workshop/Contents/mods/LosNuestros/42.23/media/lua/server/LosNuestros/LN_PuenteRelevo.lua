-- Adaptador, parte del relevo: seguir la partida como uno de los tuyos. El personaje lo crea el juego, igual que cuando
-- se empieza de nuevo en el mismo mundo; el aspecto, la ropa, las habilidades y las heridas salen de la ficha de LOS.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

--- Quien siga con vida y dando señales.
function Puente.puedeRelevar(id)
    local rec = los().Records.get(id)
    return rec ~= nil and Puente.esNuestro(id) and not (rec.dead or rec.lost or rec.fallen or rec.pending) and rec.x ~= nil
end

--- Deja listo el próximo personaje: con el aspecto de esa persona y donde está. Todavía no la quita.
function Puente.prepararRelevo(id)
    local L = los()
    L.Bodies.capture(id)
    local rec = L.Records.get(id)
    local desc = SurvivorFactory.CreateSurvivor()
    desc:setFemale(rec.female == true)
    desc:setForename(rec.forename or "?")
    desc:setSurname(rec.surname or "")
    desc:setVoicePrefix(rec.female and "VoiceFemale" or "VoiceMale")
    if rec.voiceType then desc:setVoiceType(rec.voiceType) end
    L.Bodies.applyFace(desc, rec)
    desc:getWornItems():clear()
    desc:setCharacterProfession(CharacterProfession.UNEMPLOYED) -- La suya la pone LOS después, sin regalar nada.
    local w = getWorld()
    w:setLuaPosX(math.floor(rec.x))
    w:setLuaPosY(math.floor(rec.y))
    w:setLuaPosZ(math.floor(rec.z or 0))
    w:setLuaPlayerDesc(desc)
    w:getLuaTraits():clear()
    L.Records.data().losAutoHeirRespawn = nil -- El heredero de Enhanced lo llevaría a la base.
end

--- Número del personaje para LOS, o nil si es nuevo.
function Puente.personaje(jugador) return jugador:getModData().LOS_CharId end

--- Da al personaje su número antes que LOS. Si lo hiciera él, disolvería el grupo y todos olvidarían quién eres.
function Puente.numerarPersonaje(jugador)
    local d = los().Records.data()
    d.nextChar = (d.nextChar or 0) + 1
    d.lastChar = d.nextChar
    jugador:getModData().LOS_CharId = d.nextChar
    return d.nextChar
end

local function vestir(jugador, rec)
    local inv = jugador:getInventory()
    for _, e in ipairs(rec.worn or {}) do
        local it = los().Items.make(e)
        if it then
            inv:AddItem(it)
            local donde = it:getBodyLocation()
            if not donde and instanceof(it, "InventoryContainer") then donde = it:canBeEquipped() end
            if donde then jugador:setWornItem(donde, it) end
        end
    end
    local arma = rec.weapon and los().Items.make(rec.weapon)
    if arma then
        inv:AddItem(arma)
        jugador:setPrimaryHandItem(arma)
        if arma:isTwoHandWeapon() then jugador:setSecondaryHandItem(arma) end
    end
    los().Items.fillContainer(inv, rec.carried)
end

--- El jugador pasa a ser esa persona, que deja de existir como compañera. false si ya no está.
function Puente.encarnar(jugador, id)
    local L = los()
    if not Puente.puedeRelevar(id) then return false end
    L.Bodies.despawn(id, "relevo") -- Guarda cómo está en este momento.
    local rec = L.Records.get(id)
    L.Bodies.delete(id)
    jugador:setPrimaryHandItem(nil)
    jugador:setSecondaryHandItem(nil)
    jugador:clearWornItems()
    jugador:getInventory():clear()
    -- Cada parte por separado: si una falla, las demás se conservan.
    LN.intentar("Relevo: habilidades", L.Background.apply, jugador, rec)
    LN.intentar("Relevo: ropa y objetos", vestir, jugador, rec)
    if rec.health then LN.intentar("Relevo: salud", L.Health.restore, jugador, rec.health) end
    jugador:getInventory():setDrawDirty(true)
    jugador:resetModel()
    return true
end

--- Cómo acabó el personaje anterior, para el recuerdo.
function Puente.despedida(jugador)
    local desc = jugador:getDescriptor()
    return {
        nombre = tostring(desc:getForename()) .. " " .. tostring(desc:getSurname()), causa = jugador:getBodyDamage():IsInfected() and "infeccion" or "heridas",
        dias = math.floor(jugador:getHoursSurvived() / 24), zombis = jugador:getZombieKills(),
        x = math.floor(jugador:getX()), y = math.floor(jugador:getY()), z = math.floor(jugador:getZ()),
    }
end

return Puente
