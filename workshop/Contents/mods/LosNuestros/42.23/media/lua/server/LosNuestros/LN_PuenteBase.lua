-- Adaptador, parte de la base: turnos, trabajo automático de Enhanced y lo que hay guardado.

require "LosNuestros/LN_PuenteSalidas"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local TRABAJO = { chores = true, tidy = true }
local LEJOS = 60 -- Casillas a las que el juego ya puede no tener cargado todo el almacén.

--- Si está ocupándose de la base sin una tarea concreta que le hayas dado.
function Puente.trabajaEnBase(id)
    local rec = los().Records.get(id)
    return rec ~= nil and TRABAJO[los().Orders.of(rec).kind] == true
end

function Puente.fijarTurno(id, turno) return los().Auto.Squad.setShift(id, turno) == true end

function Puente.hayBase() return los().Auto.hasBase() == true, los().Storage.anyStore() == true end

function Puente.automatico() return los().Auto.isEnabled() == true end
function Puente.fijarAutomatico(v, jugador) return los().Auto.setEnabled(v, jugador) == true end

--- Por qué LOS no saldría ahora (mordedura, heridas, sin balas, de noche), o nil.
function Puente.desanimo(id)
    local npc = los().Bodies and los().Bodies.byId[id]
    return npc and los().Mind.quitWhy(npc) or nil
end

--- Sale a un edificio cercano sin registrar. Falso si no hay ninguno seguro.
function Puente.explorar(id, hora) return los().Expedition.explore(id, hora) == true end

--- Cuántos objetos de cada categoría hay guardados, o nil si la base no está cargada.
function Puente.existencias(jugador)
    local L = los()
    local ancla = L.Auto.hasBase() and L.Auto.baseAnchor()
    if not ancla or IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), ancla.x, ancla.y) > LEJOS then return nil end
    local f = Puente.despensa(jugador)
    return f and f.muebles > 0 and LN.copiar(f.categorias) or nil
end

return Puente
