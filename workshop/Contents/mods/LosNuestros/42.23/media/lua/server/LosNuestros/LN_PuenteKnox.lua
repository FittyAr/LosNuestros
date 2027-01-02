-- Adaptador, parte de Knox Dominion (opcional): regiones, facciones y puestos de los tuyos.
-- Sin el mod, o en una partida que no usa su comienzo, todo responde nil.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local avisado = false

local function knox()
    local F = FactionWar
    if type(F) ~= "table" then return nil end
    for _, ruta in ipairs(LN.CONTRATO_KNOX) do
        if type(F[string.sub(ruta, #"FactionWar." + 1)]) ~= "function" then
            if not avisado then LN.aviso("Knox Dominion sin %s: no se usa", ruta) end
            avisado = true
            return nil
        end
    end
    return F.on() and F or nil
end

function Puente.hayKnox() return knox() ~= nil end

--- El nombre que le ha puesto el jugador a los suyos, o nil si no les ha puesto ninguno.
function Puente.nombreGrupo()
    local F = knox()
    local e = F and F.state()
    local n = e and e.playerName
    return type(n) == "string" and n ~= "" and n or nil
end

--- La región de un punto: { nombre, dueno, trato }. trato: "tuya", "guerra", "libre" u "otra".
function Puente.regionEn(x, y)
    local F = knox()
    local zid = F and F.zoneAt(x, y)
    local z = zid and F.zone(zid)
    if not z then return nil end
    local de = F.ownerOf(zid)
    local trato = de == F.PLAYER and "tuya" or not de and "libre" or (F.isRebel(de) or F.hostileToPlayer(de)) and "guerra" or "otra"
    return { nombre = F.zoneName(z.name), dueno = de and F.ownerName(de) or nil, trato = trato }
end

-- Sin red eléctrica, Knox pone un generador ya encendido junto a la radio de cada base, también en la tuya y aunque ya tengas.
local function sobraGenerador(zid, d)
    local F = knox()
    if not F or F.ownerOf(zid) ~= F.PLAYER or not LN.Config.valor("UnSoloGenerador") or not Puente.tiene("generador") then return false end
    if not d.x or not LastOnesStanding.Storage.inBase(d.x, d.y) then return false end
    return Puente.generadoresVistos() ~= 0 -- Lo vuelve a intentar cada minuto: mientras no se sepa, que espere.
end

function Puente.vigilarGeneradorKnox()
    local F = knox()
    if not F or F.lnGenerador then return end
    F.lnGenerador = true
    local poner = F.placeGenerator
    F.placeGenerator = function(zid, d, ...)
        local ok, sobra = LN.cada("Generador de Knox", sobraGenerador, zid, d)
        if ok and sobra then return nil end
        return poner(zid, d, ...)
    end
end

--- Si en esa región no tiene sentido otra mesa de mando: ya la hay, o la región es de alguien.
function Puente.falloMesaKnox(x, y)
    local F = knox()
    local zid = F and F.zoneAt(x, y)
    return not zid or F.ownerOf(zid) ~= nil or F.state().desks[tostring(zid)] ~= nil
end

--- El nombre de la facción de alguien ajeno, o nil.
function Puente.faccionDe(rec)
    local F = rec and rec.fwFaction and knox()
    return F and F.ownerName(rec.fwFaction) or nil
end

local function nombreRegion(F, zid)
    local z = F.zone(zid)
    return z and F.zoneName(z.name) or tostring(zid)
end

-- Quién guarda cada región. Son 175 regiones: se recorren como mucho una vez por segundo.
local guardias, de, hasta = {}, nil, 0
local function guardiaEn(F, id)
    local ahora = getTimestampMs()
    if de ~= F or ahora >= hasta then
        guardias, de, hasta = {}, F, ahora + 1000
        local estado = F.state()
        for zs, dueno in pairs(estado.owners) do
            if dueno == F.PLAYER then
                for _, x in ipairs((estado.desks[zs] or {}).stationed or {}) do guardias[x] = tonumber(zs) end
            end
        end
    end
    return guardias[id]
end

--- El puesto de uno de los tuyos: "lider", "guardia", "viaje" o "espia", y su región. nil si no tiene.
function Puente.puestoDe(id)
    local F = knox()
    local rec = F and LastOnesStanding.Records.get(id)
    if not rec then return nil end
    if rec.fwSpy then return "espia", nombreRegion(F, rec.fwSpy.zid) end
    if rec.fwTravel then return "viaje", nombreRegion(F, rec.fwTravel.to) end
    if rec.fwLeaderOf and F.ownerOf(rec.fwLeaderOf) == F.PLAYER then return "lider", nombreRegion(F, rec.fwLeaderOf) end
    local zid = guardiaEn(F, id)
    if zid then return "guardia", nombreRegion(F, zid) end
    return nil
end

-- La radio de mando ------------------------------------------------------------------------------

local EN_MESA, ALCANCE_MESA = 15, 7500 -- Casillas alrededor de la mesa, y el alcance de una emisora corriente.

-- Distancia a tu mesa de mando más cercana, o nil.
local function mesaCercana(F, x, y)
    local mejor = nil
    for zs, d in pairs(F.state().desks or {}) do
        if d.x and F.ownerOf(tonumber(zs) or zs) == F.PLAYER then
            local lejos = IsoUtils.DistanceTo(x, y, d.x, d.y)
            if not mejor or lejos < mejor then mejor = lejos end
        end
    end
    return mejor
end

--- El alcance de la radio de tu mesa de mando, si está junto a una. nil si no.
function Puente.mesaDeMando(x, y)
    local F = knox()
    local d = F and mesaCercana(F, x, y)
    return d and d <= EN_MESA and ALCANCE_MESA or nil
end

--- Los mensajes de Knox Dominion: { mensajes, puede }. nil sin el mod o sin ninguna mesa tuya.
-- puede: tu radio funciona y alcanza una mesa, lo mismo que pide su propio menú.
function Puente.mandoKnox(jugador, mia)
    local F = knox()
    local d = F and mesaCercana(F, jugador:getX(), jugador:getY())
    if not d then return nil end
    return { mensajes = F.unread(), puede = d <= EN_MESA or mia.alcance ~= nil and d <= mia.alcance }
end

--- Abre su radio de mando. Devuelve si pudo.
function Puente.abrirMando(jugador)
    local m = Puente.mandoKnox(jugador, Puente.miRadio(jugador))
    if not m or not m.puede then return false end
    knox().openRadio(jugador, "regions", nil, true)
    return true
end

--- Deja libre su puesto, como al llamarlo desde la radio de Knox Dominion.
function Puente.dejarPuesto(id)
    local F = knox()
    local rec = F and LastOnesStanding.Records.get(id)
    if not rec then return end
    F.releasePerson(id, rec)
    hasta = 0
end

return Puente
