-- Adaptador, parte del diario: qué ha hecho cada uno y cómo murió. Solo lee.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local CAUSA = { zombies = "zombis", people = "personas", sickness = "infeccion", hunger = "hambre" }

--- { nombre, zombis, personas, arma, mordida, perdido } de alguien del grupo, o nil.
function Puente.hazanas(id)
    local rec = los().Records.get(id)
    if not rec then return nil end
    local D = los().Auto.DossierData
    local d, armas, npc = D.get(id) or {}, D.sortedWeapons(id), los().Bodies.byId[id]
    return {
        nombre = Puente.nombre(id), zombis = d.killsZ or 0, personas = d.killsH or 0, arma = armas[1] and armas[1].name or nil,
        mordida = npc and npc:getBodyDamage():IsInfected() or nil, perdido = rec.lost and true or nil,
    }
end

--- Cómo y dónde murió quien ya no está: { causa, x, y, z }. Nil si no murió, o no se sabe.
function Puente.muerteDe(id)
    local f = (los().Records.data().fallen or {})[tostring(id)]
    if not f then return nil end
    return { causa = CAUSA[f.cause] or "desconocida", x = f.x, y = f.y, z = f.z or 0 }
end

--- fn(id, { causa, x, y, z }) cuando muere a la vista alguien de LOS.
function Puente.alMorir(fn)
    Events.OnCharacterDeath.Add(function(quien)
        if instanceof(quien, "IsoZombie") then return end
        LN.intentar("Muerte", function()
            local id = los().idOf(quien)
            if not id then return end
            local por = quien:getAttackedBy()
            local causa = quien:getBodyDamage():IsInfected() and "infeccion" or "heridas"
            if por and por ~= quien then causa = instanceof(por, "IsoZombie") and "zombis" or "personas" end
            fn(id, { causa = causa, x = math.floor(quien:getX()), y = math.floor(quien:getY()), z = math.floor(quien:getZ()) })
        end)
    end)
end

return Puente
