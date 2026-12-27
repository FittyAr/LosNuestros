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

--- "any", "day" o "night".
function Puente.turno(id)
    return Puente.tiene("turnos") and los().Auto.Squad.getShift(los().Records.get(id)) or "any"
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
    local t, de = {}, {}
    local n = L.Storage.eachStore(function(c)
        local cosas = c:getItems()
        for i = 0, cosas:size() - 1 do
            local it = cosas:get(i)
            if not (instanceof(it, "Food") and it:isRotten()) then
                local tipo = it:getFullType()
                if de[tipo] == nil then
                    local cat = LN.Categorias.buscar(Puente.queEs(tipo))
                    de[tipo] = cat and cat.id or false
                end
                if de[tipo] then t[de[tipo]] = (t[de[tipo]] or 0) + 1 end
            end
        end
    end)
    return n > 0 and t or nil
end

return Puente
