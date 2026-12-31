-- Adaptador, parte del registro de viajes: quién de los nuestros conduce ahora y cómo le va.

require "LosNuestros/LN_PuenteConductor"
require "LosNuestros/LN_PuenteRuta"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local function mira(id, t)
    local d = los().Drive.get(id)
    local v = d and d.phase == "drive" and d.car
    if not v or v:isRemovedFromWorld() then return end
    local sigue, trabas = d.follow, d.unstuck
    t[#t + 1] = {
        id = id, clave = v:getKeyId(), coche = Puente.nombreCoche(v), x = v:getX(), y = v:getY(), meta = d.x and { x = d.x, y = d.y } or nil,
        sigue = sigue ~= nil, perdido = sigue ~= nil and sigue.lost == true, atasco = trabas and trabas[#trabas] or nil, campo = Puente.campoEn(v:getX(), v:getY()),
    }
end

--- Los que van al volante, tú incluido si el vehículo te lleva solo.
function Puente.enRuta()
    local t = {}
    for _, id in ipairs(Puente.miembros()) do mira(id, t) end
    mira(Puente.YO, t)
    return t
end

--- ¿Sigue en el mundo? Lejos de ti LOS lo mueve sin dibujarlo.
function Puente.presente(id) return id == Puente.YO or los().Bodies.byId[id] ~= nil end

return Puente
