-- Adaptador, parte de las guardias: poner a alguien en su puesto, que aguante despierto y devolverlo a lo suyo.
-- LN_Guardia decide quién y cuándo.

require "LosNuestros/LN_PuenteRefugio"
require "LosNuestros/LN_PuenteLuz"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local JUNTO = 18
local AGOTADO = 0.8 -- Con este cansancio LOS los acuesta estén donde estén.

-- Puestos: hay una sola lista, la de Enhanced. A quien asignes tú ahí lo lleva Enhanced; LN_Guardia cubre los demás.

--- { { id, nombre, x, y, z, dir, quien = id asignado o nil } }.
function Puente.puestos()
    local t = {}
    if not Puente.tiene("puestos") then return t end
    for _, p in ipairs(los().Auto.guardPosts()) do
        t[#t + 1] = { id = p.id, nombre = p.name, x = p.x, y = p.y, z = p.z or 0, dir = p.dir, fx = p.fx, fy = p.fy, quien = p.assignedId }
    end
    return t
end

--- Hacia dónde mira quien vigile ahí si no se elige: de espaldas al centro de la base.
function Puente.haciaFuera(p)
    local A = los().Auto
    local centro = A.baseAnchor()
    return A.nearestGuardDir(centro and p.x - centro.x or 0, centro and p.y - centro.y or 0)
end

--- p.dir: "N", "NE"…; sin ella mira hacia fuera de la base. Devuelve si lo ha puesto.
function Puente.ponerPuesto(p, nombre)
    if not Puente.tiene("puestos") then return false end
    return los().Auto.addGuardPost(p.x, p.y, p.z, p.dir or Puente.haciaFuera(p), nombre) ~= nil
end
function Puente.quitarPuesto(id) return Puente.tiene("puestos") and los().Auto.removeGuardPost(id) == true end

--- Lo cambia de sitio con su nombre, su horario y quien lo tenga asignado.
function Puente.moverPuesto(id, p)
    local A, de = los().Auto, nil
    for _, q in ipairs(A.guardPosts()) do if q.id == id then de = { nombre = q.name, dir = q.dir, modo = q.mode, quien = q.assignedId } end end
    if not de or not A.removeGuardPost(id) then return false end
    local nuevo = A.addGuardPost(p.x, p.y, p.z, p.dir or de.dir, de.nombre)
    if not nuevo then return false end
    if de.modo then A.setGuardPostMode(nuevo.id, de.modo) end
    if de.quien then A.assignGuardPost(nuevo.id, de.quien) end
    return true
end

local GIROS = { N = "NE", NE = "E", E = "SE", SE = "S", S = "SW", SW = "W", W = "NW", NW = "N" }
--- Un octavo de vuelta a la derecha.
function Puente.girarPuesto(p) return Puente.tiene("puestos") and los().Auto.setGuardPostDir(p.id, GIROS[p.dir] or "N") == true end

function Puente.topePuestos() return los().Auto.MAX_GUARD_POSTS or 24 end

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

function Puente.estaEnBase(id)
    local npc = los().Bodies.byId[id]
    return npc ~= nil and los().Auto.hasBase() == true and los().Auto.isNearBase(npc:getX(), npc:getY(), 0) == true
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
    rec.order = { kind = "keep", x = p.x, y = p.y, z = p.z, fx = p.fx, fy = p.fy, lnGuardia = true } -- Se cubre y mira hacia fuera.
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
