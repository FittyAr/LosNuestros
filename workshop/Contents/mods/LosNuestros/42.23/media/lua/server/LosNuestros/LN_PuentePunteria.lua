-- Adaptador, parte de la puntería contra personas: Gunsmith deja el acierto de cada arma en una parte del que tendría.
-- Con los zombis casi no se nota; contra una persona, un tiro fallado no hace nada. Esto devuelve lo recortado solo al
-- arma de tu personaje y solo mientras sale un tiro hacia alguien hostil.

require "LosNuestros/LN_Puente"
require "LosNuestros/LN_Config"

local Puente = LN.Puente
local function los() return LastOnesStanding end

-- El juego calcula el tiro al momento, pero LOS repasa en el fotograma siguiente los que el juego dejó sin blanco.
local FOTOGRAMAS = 2

local subida = nil -- { arma, antes, puesto, quedan }

local function bajar()
    local s = subida
    subida = nil
    -- Si Gunsmith la recalculó entre tanto, vale lo suyo.
    if s and s.arma:getHitChance() == s.puesto then s.arma:setHitChance(s.antes) end
end

--- Lo que Gunsmith le quitó al acierto del arma, en puntos. 0 si no es suya o no la recorta.
function Puente.recorteArma(arma)
    local G = Gunsmith
    if not G or not G.IsGun(arma) then return 0 end
    local escalas, def = G.ACCURACY and G.ACCURACY.baseScale, G.GunDef(arma)
    local base, escala = def and def.base and def.base.HitChance, escalas and escalas[G.GunClass(arma)]
    if type(base) ~= "number" or type(escala) ~= "number" then return 0 end
    return math.max(0, base * (1 - escala))
end

--- Si la primera persona a la que apunta es hostil. Con alguien de los tuyos delante no se ayuda al tiro.
function Puente.apuntaAHostil(jugador, arma)
    local dir, lejos = jugador:getForwardDirection(), arma:getMaxRange(jugador)
    local cono = type(Gunsmith.AimCone) == "function" and Gunsmith.AimCone(arma) or arma:getMinAngle()
    local x, y, piso = jugador:getX(), jugador:getY(), math.floor(jugador:getZ())
    local quien, a = nil, lejos
    for _, npc in pairs(los().Bodies.byId) do
        if not npc:isDead() and math.floor(npc:getZ()) == piso then
            local dx, dy = npc:getX() - x, npc:getY() - y
            local d = math.sqrt(dx * dx + dy * dy)
            if d > 0.01 and d <= a and (dx * dir:getX() + dy * dir:getY()) / d >= cono then quien, a = npc, d end
        end
    end
    return quien ~= nil and los().IsHostileNPC(quien) == true
end

local function alDisparar(quien, arma)
    if not LN.Config.valor("AyudaPunteria") or quien ~= getSpecificPlayer(0) then return end
    if not arma or not instanceof(arma, "HandWeapon") or not arma:isAimedFirearm() or quien:isDoShove() then return end
    bajar()
    local puntos = math.floor(Puente.recorteArma(arma) * LN.Config.valor("FuerzaPunteria") / 100)
    if puntos <= 0 or not Puente.apuntaAHostil(quien, arma) then return end
    local antes = arma:getHitChance()
    arma:setHitChance(antes + puntos)
    subida = { arma = arma, antes = antes, puesto = arma:getHitChance(), quedan = FOTOGRAMAS }
end

local function paso()
    if not subida then return end
    subida.quedan = subida.quedan - 1
    if subida.quedan <= 0 then bajar() end
end

--- Se engancha al empezar la partida, solo si Gunsmith tiene lo que hace falta. Devuelve si quedó puesta.
function Puente.ayudarPunteria()
    for _, ruta in ipairs(LN.CONTRATO_PUNTERIA) do
        local en = _G
        for parte in string.gmatch(ruta, "[^%.]+") do en = type(en) == "table" and en[parte] or nil end
        if type(en) ~= "function" then return false end
    end
    Events.OnWeaponSwingHitPoint.Add(function(quien, arma) LN.cada("Punteria", alDisparar, quien, arma) end)
    Events.OnTick.Add(function() LN.cada("Punteria", paso) end)
    return true
end

return Puente
