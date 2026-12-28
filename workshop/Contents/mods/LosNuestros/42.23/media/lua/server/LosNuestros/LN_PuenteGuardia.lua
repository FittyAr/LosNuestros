-- Adaptador, parte de las guardias: poner a alguien en su puesto, que aguante despierto y devolverlo a lo suyo.
-- LN_Guardia decide quién y cuándo.

require "LosNuestros/LN_PuenteRefugio"
require "LosNuestros/LN_PuenteLuz"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local JUNTO = 18
local AGOTADO = 0.8 -- Con este cansancio LOS los acuesta estén donde estén.

function Puente.deGuardia(id)
    local rec = los().Records.get(id)
    return rec ~= nil and type(rec.order) == "table" and rec.order.lnGuardia == true
end

--- Si está en la base, trabajando en ella y sin nada entre manos que no pueda dejar.
function Puente.puedeGuardar(id)
    local L = los()
    local npc, br = L.Bodies.byId[id], L.Brain.state[id]
    if not npc or npc:isDead() or npc:getVehicle() or not br or br.cookJob then return false end
    if not Puente.trabajaEnBase(id) or Puente.puestoDe(id) or Puente.enAlarma(id) or Puente.esMenorPara(id, "patrol") then return false end
    return L.Auto.isNearBase(npc:getX(), npc:getY(), JUNTO) == true
end

--- De 0 a 1; 0 si está lejos y no se sabe.
function Puente.cansancio(id)
    local npc = los().Bodies.byId[id]
    return npc and npc:getStats():get(CharacterStat.FATIGUE) or 0
end

--- Lo manda a su puesto. Devuelve la orden que tenía, para Puente.quitarGuardia.
function Puente.ponerGuardia(id, p)
    local L = los()
    local rec, br = L.Records.get(id), L.Brain.state[id]
    local antes = LN.copiar(rec.order)
    L.Auto.Jobs.release(id)
    if br.asleep then L.Sleep.wake(id, L.Bodies.byId[id], br, "guard change", false, true) end
    br.chore = nil
    rec.order = { kind = "guard", x = p.x, y = p.y, z = p.z, lnGuardia = true }
    return antes
end

--- Deja el puesto y retoma lo de antes. Si ya tiene otra orden, no se toca.
function Puente.quitarGuardia(id, antes)
    if not Puente.deGuardia(id) then return end
    los().Records.get(id).order = type(antes) == "table" and LN.copiar(antes) or { kind = "chores" }
end

--- LOS acuesta de noche a quien está de guardia sin tener ese turno. Los nuestros aguantan hasta el relevo.
function Puente.guardiasDespiertas()
    local S = los().Sleep
    if not Puente.tiene("guardias") or S.lnGuardias then return end
    S.lnGuardias = true
    local original = S.wants
    S.wants = function(npc, rec, role)
        if rec and type(rec.order) == "table" and rec.order.lnGuardia and npc:getStats():get(CharacterStat.FATIGUE) < AGOTADO then return false end
        return original(npc, rec, role)
    end
end

return Puente
