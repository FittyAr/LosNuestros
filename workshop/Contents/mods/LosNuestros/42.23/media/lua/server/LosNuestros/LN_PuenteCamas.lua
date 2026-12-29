-- Adaptador, parte de las camas y del agua corriente.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

-- Turno de sueño: quien vigila de noche duerme de día.
local function duermeDeDia(id)
    local rec = los().Records.get(id)
    return rec ~= nil and rec.shift == "night"
end

-- Cuántos de los que duermen en esa cama lo hacen a la vez que id.
local function aLaVez(ids, id)
    local n = 0
    for _, x in ipairs(ids) do if x ~= id and duermeDeDia(x) == duermeDeDia(id) then n = n + 1 end end
    return n
end

local function seComparte(cama)
    local ids, tuya = los().Beds.sleepers(cama.key)
    return not tuya and not los().Beds.isSickBed(cama.key), ids
end

-- Quien ya no duerme en otro turno que su compañero de cama la deja libre.
local function separar(camas)
    for _, cama in ipairs(camas) do
        local _, ids = seComparte(cama)
        for i = #ids, 1, -1 do
            if #ids > cama.sleeps and aLaVez(ids, ids[i]) >= cama.sleeps then los().Beds.unassign(ids[i]) end
        end
    end
end

-- Quien vigila de noche usa la cama de quien duerme de noche. LOS no reparte así: se escribe en su lista.
local function porTurnos(camas)
    local n = 0
    for _, id in ipairs(Puente.sinCama()) do
        for _, cama in ipairs(camas) do
            local si, ids = seComparte(cama)
            if si and #ids >= cama.sleeps and #ids < cama.sleeps * 2 and aLaVez(ids, id) < cama.sleeps then
                table.insert(los().Orders.playerFaction().beds[cama.key].ids, id)
                n = n + 1
                break
            end
        end
    end
    return n
end

-- Las parejas, juntas: en la cama de uno de los dos si queda sitio o en una doble vacía.
local function parejas(camas)
    local B, de = los().Beds, {}
    for _, cama in ipairs(camas) do de[cama.key] = cama end
    for _, a in ipairs(Puente.miembros()) do
        local rec = los().Records.get(a)
        local b = rec and rec.partner
        if b and a < b and Puente.esNuestro(b) and (B.bedOf(a) == nil or B.bedOf(a) ~= B.bedOf(b)) then
            local puesta = false
            for _, par in ipairs({ { a, b }, { b, a } }) do
                local cama = not puesta and de[B.bedOf(par[1])]
                local si, ids = false, nil
                if cama then si, ids = seComparte(cama) end
                if si and #ids < cama.sleeps then
                    B.assign(par[2], cama.key, cama.sleeps)
                    puesta = true
                end
            end
            for _, cama in ipairs(camas) do
                local si, ids = seComparte(cama)
                if not puesta and si and cama.sleeps > 1 and #ids == 0 then
                    B.assign(a, cama.key, cama.sleeps)
                    B.assign(b, cama.key, cama.sleeps)
                    puesta = true
                end
            end
        end
    end
end

--- Reparte las camas libres de la base entre quienes no tienen. LOS respeta la tuya, las de enfermería y las ya
-- asignadas. Devuelve cuántas repartió y cuántas plazas quedan. repartir: falso para solo contarlas.
function Puente.repartirCamas(repartir)
    local B = los().Beds
    local camas = B.scan()
    Puente.olvidarCamas()
    local juntos = repartir and LN.Config.valor("CamasCompartidas")
    if juntos then
        separar(camas)
        parejas(camas)
    end
    local dadas, libres = repartir and B.fill(camas) or 0, 0
    if juntos then dadas = dadas + porTurnos(camas) end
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
