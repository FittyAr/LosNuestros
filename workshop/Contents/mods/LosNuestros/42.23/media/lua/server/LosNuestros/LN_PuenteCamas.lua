-- Adaptador, parte de las camas y del agua corriente.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

--- Reparte las camas libres de la base entre quienes no tienen. LOS respeta la tuya, las de enfermería y las ya
-- asignadas. Devuelve cuántas repartió y cuántas plazas quedan. repartir: falso para solo contarlas.
function Puente.repartirCamas(repartir)
    local B = los().Beds
    local camas = B.scan()
    Puente.olvidarCamas()
    local dadas, libres = repartir and B.fill(camas) or 0, 0
    for _, cama in ipairs(camas) do
        local ids, tuya = B.sleepers(cama.key)
        if not tuya and not B.isSickBed(cama.key) then libres = libres + math.max(0, cama.sleeps - #ids) end
    end
    return dadas, libres
end

--- Quiénes del grupo no tienen cama. Sin base no se les pide.
function Puente.sinCama()
    local t = {}
    if not Puente.tiene("camas") or not los().Auto.hasBase() then return t end
    for _, id in ipairs(Puente.miembros()) do
        local rec = los().Records.get(id)
        if rec and not rec.lost and not los().Beds.bedOf(id) then t[#t + 1] = id end
    end
    return t
end

-- Se pregunta en cada fotograma por cada persona: se mira de una vez y se recuerda un rato.
local MIRAR_MS = 3000
local faltan, proxima = {}, 0
function Puente.olvidarCamas() proxima = 0 end
function Puente.leFaltaCama(id)
    local ahora = getTimestampMs()
    if ahora >= proxima then
        proxima, faltan = ahora + MIRAR_MS, {}
        if LN.Config.valor("AvisarCama") then for _, x in ipairs(Puente.sinCama()) do faltan[x] = true end end
    end
    return faltan[id] == true
end

local NUNCA = 5000 -- Con el corte desactivado, el juego pone un número de días enorme.

--- Días que quedan de agua corriente: 0 si ya se cortó, nil si no se corta nunca.
function Puente.diasDeAgua()
    local corte = SandboxVars.WaterShutModifier
    if type(corte) ~= "number" or corte > NUNCA then return nil end
    local pasados = getGameTime():getWorldAgeHours() / 24 + ((SandboxVars.TimeSinceApo or 1) - 1) * 30
    return math.max(0, corte - pasados)
end

return Puente
