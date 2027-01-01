-- Lo que pasa mientras un carro rueda: frena en la tierra, los zombis lo oyen y suena. Vale igual para el jugador
-- y para cualquier superviviente que lo lleve en las manos.

require "LosNuestrosCarros/LNC_Nucleo"

local Rodar = {}
LNC.Rodar = Rodar

-- Freno -------------------------------------------------------------------------------------------------

local function enTierra(chr)
    local sq = chr:getCurrentSquare()
    return sq ~= nil and sq:hasNaturalFloor()
end

-- Unified Carts da un número m tal que el juego frena p = (1 - m) * (2 + lleno), siendo lleno lo que lleva entre lo
-- que le cabe; con uno ligero, en una sola mano, la mitad. Se deshace la cuenta, se suma el terreno y se rehace.
local function frenar(carro, chr, m)
    local extra = LNC.valor("FrenoTierra") / 100
    if extra <= 0 or not chr or not enTierra(chr) then return m end
    local cabe = math.max(1, carro:getEffectiveCapacity(chr) or 1)
    local k = (2 + carro:getContentsWeight() / cabe) / (UnifiedCarts.isLight(carro, chr) and 2 or 1)
    local tope = UnifiedCarts.Speed.MAX_SLOWDOWN or 0.8
    return 1 - math.min(tope, (1 - m) * k + extra) / k
end

function Rodar.instalar()
    local S = UnifiedCarts.Speed
    if S.lncEnvuelta then return end
    S.lncEnvuelta = true
    local original = S.modifierFor
    S.modifierFor = function(carro, chr)
        local m = original(carro, chr)
        local ok, r = LNC.intentar("Freno en tierra", frenar, carro, chr, m)
        return ok and r or m
    end
end

-- Ruido -------------------------------------------------------------------------------------------------

local CADA_MS, HUECO_MS = 600, 2500
local CORRE, ESPRINTA = 2.4, 4.2 -- Casillas por segundo. Para quien no usa el correr del juego, como los supervivientes.
local QUIETO = 0.3
local VACIO, LLENO = 0.75, 0.5   -- Parte del ruido sin carga, y lo que suma ir a tope: a media carga es 1.
local EN_TIERRA, AGACHADO, A_TOPE = 0.7, 0.5, 1.5

local andando = {} -- [personaje] = { x, y, antes, toca }

--- A cuántas casillas se oye. paso: "andar", "correr" o "esprintar".
function Rodar.alcance(paso, lleno, tierra, agachado)
    local r = LNC.valor(paso == "andar" and "RuidoAndar" or "RuidoCorrer")
    if paso == "esprintar" then r = r * A_TOPE end
    r = r * (VACIO + LLENO * lleno)
    if tierra then r = r * EN_TIERRA end
    if agachado then r = r * AGACHADO end
    return math.floor(r + 0.5)
end

function Rodar.paso(chr, velocidad)
    if chr:isSprinting() or velocidad >= ESPRINTA then return "esprintar" end
    if chr:isRunning() or velocidad >= CORRE then return "correr" end
    return "andar"
end

local function sonar(chr, paso, tierra, agachado)
    local e = chr:getEmitter()
    if not e then return end
    local id = e:playSound(paso == "andar" and "LNC_Rodar" or "LNC_Traquetear")
    if id and id ~= 0 then e:setVolume(id, (tierra and 0.6 or 1) * (agachado and 0.5 or 1)) end
end

local function rodar(chr, carro, ahora)
    local x, y = chr:getX(), chr:getY()
    local a = andando[chr]
    if not a or ahora - a.antes > HUECO_MS then
        andando[chr] = { x = x, y = y, antes = ahora, toca = ahora + CADA_MS }
        return
    end
    local d = IsoUtils.DistanceTo(a.x, a.y, x, y)
    -- Con el tiempo acelerado se recorre más en los mismos segundos.
    local v = d / math.max(1, getGameTime():getTrueMultiplier()) * 1000 / math.max(1, ahora - a.antes)
    a.x, a.y, a.antes, a.toca = x, y, ahora, ahora + CADA_MS
    if v < QUIETO or chr:getVehicle() then return end
    local paso, tierra, agachado = Rodar.paso(chr, v), enTierra(chr), chr:isSneaking()
    local r = Rodar.alcance(paso, UnifiedCarts.Speed.share(carro), tierra, agachado)
    if r > 0 then addSound(chr, math.floor(x), math.floor(y), math.floor(chr:getZ()), r, r) end
    if LNC.valor("SonidoRuedas") then sonar(chr, paso, tierra, agachado) end
end

-- Corre en cada instante de cada personaje: casi siempre termina en la primera comprobación.
function Rodar.alMover(chr)
    if not chr then return end
    if not chr:getSecondaryHandItem() then
        if andando[chr] then andando[chr] = nil end
        return
    end
    local a, ahora = andando[chr], getTimestampMs()
    if a and ahora < a.toca then return end
    local it = LNC.enManos(chr)
    if not it or chr:isDead() then return end
    LNC.intentar("Ruido de las ruedas", rodar, chr, it, ahora)
end

Events.OnGameStart.Add(function()
    andando = {}
    LNC.info("Los Nuestros: carros %s (Unified Carts %s)", LNC.VERSION, tostring(UnifiedCarts.VERSION))
    if not LNC.listo() or Rodar.enMarcha then return end
    Rodar.enMarcha = true
    Rodar.instalar()
    Events.OnPlayerUpdate.Add(Rodar.alMover)
end)

return Rodar
