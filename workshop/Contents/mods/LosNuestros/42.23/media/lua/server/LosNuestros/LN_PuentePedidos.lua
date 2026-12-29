-- Adaptador, parte de lo que te piden: LOS pide «medicina» a quien no lleva vendas o está algo herido, aunque las
-- haya en la base. Aquí se calla lo que la base ya tiene y se mira qué cura necesita cada herida.

require "LosNuestros/LN_PuenteDespensa"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local EN_BASE = 6 -- Casillas alrededor de la base en las que cuenta lo que hay guardado.
local DOLOR = 2   -- Nivel del estado de dolor desde el que LOS toma analgésicos.

-- Cada cura: qué trozo del botiquín la cubre, qué objetos valen y cuál se busca.
local CURAS = {
    { id = "vendas", tipos = { "Base.Bandage", "Base.AlcoholBandage", "Base.RippedSheets", "Base.AlcoholRippedSheets", "Base.BandageBox" }, tiene = function(k) return k.bandage end },
    { id = "aguja", tipos = { "Base.SutureNeedle", "Base.SutureNeedleBox" }, tiene = function(k) return k.canStitch end },
    { id = "ferula", tipos = { "Base.Splint" }, tiene = function(k) return k.canSplint end },
    { id = "pinzas", tipos = { "Base.Tweezers", "Base.SutureNeedleHolder" }, tiene = function(k) return k.glass or k.bullet end },
    { id = "desinfectante", tipos = { "Base.AlcoholWipes", "Base.Disinfectant", "Base.AlcoholedCottonBalls" }, tiene = function(k) return k.alc end },
    { id = "antibioticos", tipos = { "Base.Antibiotics", "Base.AntibioticsBox" }, tiene = function(k) return k.antibiotics end },
    { id = "analgesicos", tipos = { "Base.Pills" }, tiene = function(k) return k.pain end },
}
Puente.CURAS = {}
for _, c in ipairs(CURAS) do Puente.CURAS[c.id] = c end

-- Lo que necesita, como { [id de cura] = true }, y si necesita algo.
local function heridas(npc)
    local t, partes = {}, npc:getBodyDamage():getBodyParts()
    for i = 0, partes:size() - 1 do
        local p = partes:get(i)
        local vendada = p:bandaged()
        if p:bleeding() and not vendada or vendada and (p:isBandageDirty() or p:getBandageLife() <= 0) then t.vendas = true end
        if p:haveGlass() or p:haveBullet() then t.pinzas = true
        elseif p:deepWounded() and not p:stitched() then t.aguja = true end
        if p:getFractureTime() > 0 and p:getSplintFactor() <= 0 then t.ferula = true end
        if p:isInfectedWound() then
            t.antibioticos = true
            if p:getAlcoholLevel() <= 0 then t.desinfectante = true end
        end
    end
    if npc:getMoodles():getMoodleLevel(MoodleType.PAIN) >= DOLOR then t.analgesicos = true end
    for _ in pairs(t) do return t, true end
    return t, false
end

--- Lo que necesita y no tienen ni esa persona ni la base: { id de cura, ... }.
function Puente.curasQueFaltan(id, jugador)
    local t, npc = {}, los().Bodies.byId[id]
    if not Puente.tiene("pedidos") or not npc or npc:isDead() then return t end
    local h, algo = heridas(npc)
    if not algo then return t end
    local lleva, claves = los().SelfCare.kit(npc), {}
    for _, c in ipairs(CURAS) do if h[c.id] then for _, tipo in ipairs(c.tipos) do claves[#claves + 1] = "t:" .. tipo end end end
    local hay = Puente.guardados(claves, jugador)
    for _, c in ipairs(CURAS) do
        local falta = h[c.id] and not c.tiene(lleva)
        for _, tipo in ipairs(c.tipos) do falta = falta and not hay["t:" .. tipo] end
        if falta then t[#t + 1] = c.id end
    end
    return t
end

--- Que alguien lo diga en voz alta. Devuelve si estaba a la vista.
function Puente.decirDe(id, texto)
    local npc = los().Bodies.byId[id]
    if not npc or npc:isDead() then return false end
    los().sayRaw(npc, texto)
    return true
end

-- Lo que pide LOS -> cómo se busca en el almacén.
local MIRAR = { ammo = { rounds = 1 }, weapon = { weapon = 1 } }

--- Mientras LOS decide si pide algo se le tapa lo que la base tiene y la «medicina», que se pide con su nombre.
function Puente.callarPedidos()
    local L = los()
    if not Puente.tiene("pedidos") or L.Mind.lnCallado then return end
    L.Mind.lnCallado = true
    local paso, falta, tapado = L.Mind.step, L.Trade.shortOf, nil
    L.Trade.shortOf = function(npc, ...)
        local t = falta(npc, ...)
        for clase in pairs(tapado or {}) do t[clase] = nil end
        return t
    end
    local function tapar(npc)
        local t = { medical = true }
        if L.Auto.hasBase() and L.Auto.isNearBase(npc:getX(), npc:getY(), EN_BASE) then
            for clase, busca in pairs(MIRAR) do if L.Storage.resupplySource(npc, busca) then t[clase] = true end end
        end
        return t
    end
    L.Mind.step = function(id, npc, br, rec, role, cur, ahora)
        -- Solo cuando LOS va a mirarlo de verdad, cada quince segundos.
        if role ~= "companion" or cur or ahora < (br.nextAsk or 0) or not Puente.esNuestro(id) or not LN.Config.valor("PedirConcreto") then
            return paso(id, npc, br, rec, role, cur, ahora)
        end
        local ok, t = LN.cada("Pedidos", tapar, npc)
        tapado = ok and t or nil
        local r = { pcall(paso, id, npc, br, rec, role, cur, ahora) }
        tapado = nil
        if not r[1] then error(r[2], 0) end
        return r[2]
    end
end

return Puente
