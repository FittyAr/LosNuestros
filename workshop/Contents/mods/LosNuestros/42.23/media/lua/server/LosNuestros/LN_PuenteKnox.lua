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

--- El nombre de la facción de alguien ajeno, o nil.
function Puente.faccionDe(rec)
    local F = rec and rec.fwFaction and knox()
    return F and F.ownerName(rec.fwFaction) or nil
end

local function nombreRegion(F, zid)
    local z = F.zone(zid)
    return z and F.zoneName(z.name) or tostring(zid)
end

--- El puesto de uno de los tuyos: "lider", "guardia", "viaje" o "espia", y su región. nil si no tiene.
function Puente.puestoDe(id)
    local F = knox()
    local rec = F and LastOnesStanding.Records.get(id)
    if not rec then return nil end
    if rec.fwSpy then return "espia", nombreRegion(F, rec.fwSpy.zid) end
    if rec.fwTravel then return "viaje", nombreRegion(F, rec.fwTravel.to) end
    if rec.fwLeaderOf and F.ownerOf(rec.fwLeaderOf) == F.PLAYER then return "lider", nombreRegion(F, rec.fwLeaderOf) end
    local estado = F.state()
    for zs, de in pairs(estado.owners) do
        if de == F.PLAYER then
            for _, x in ipairs((estado.desks[zs] or {}).stationed or {}) do
                if x == id then return "guardia", nombreRegion(F, tonumber(zs)) end
            end
        end
    end
    return nil
end

--- Deja libre su puesto, como al llamarlo desde la radio de Knox Dominion.
function Puente.dejarPuesto(id)
    local F = knox()
    local rec = F and LastOnesStanding.Records.get(id)
    if rec then F.releasePerson(id, rec) end
end

return Puente
