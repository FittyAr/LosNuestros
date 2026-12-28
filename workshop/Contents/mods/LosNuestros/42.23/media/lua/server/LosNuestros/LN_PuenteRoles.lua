-- Adaptador, parte de los roles: capacidades en LOS y prioridades en Enhanced.

require "LosNuestros/LN_Puente"
require "LosNuestros/LN_Roles"

local Puente = LN.Puente
local function los() return LastOnesStanding end

--- Copia simple de lo que sabe hacer, para LN.Roles.elegir.
function Puente.capacidades(id)
    local L = los()
    local rec, npc = L.Records.get(id), L.Bodies and L.Bodies.byId[id]
    if not rec then return nil end
    local t = { oficio = L.Background.tradeOf(rec) or nil, habilidades = {} }
    t.militar = (rec.soldier or rec.background == "veteran" or rec.background == "police") and true or false
    for _, rol in ipairs(LN.Roles.LISTA) do
        for _, h in ipairs(rol.habilidades) do
            local nivel = rec.skills and tonumber(rec.skills[h]) or 0
            if npc and Perks and Perks[h] then nivel = math.max(nivel, npc:getPerkLevel(Perks[h]) or 0) end
            t.habilidades[h] = nivel
        end
    end
    return t
end

--- Pasa el rol a las prioridades de Enhanced y devuelve las que quedan puestas.
-- aplicadas: las que puso el rol anterior. Lo que cambiaste a mano se respeta, salvo
-- la tarea principal del rol cuando lo eliges tú (aProposito).
function Puente.aplicarRol(id, rol, aplicadas, aProposito)
    local A, rec = los().Auto, los().Records.get(id)
    local tabla = A.prioritiesTable()
    local nuevas = {}
    if not (rec and tabla) then return nuevas end
    for _, cat in ipairs(A.CATEGORY_ORDER or {}) do
        local fila = tabla[tostring(id)]
        local ahora = fila and fila[cat]
        local quiere = rol and LN.Roles.prioridad(rol, cat) or nil
        if quiere and not A.categoryAllowedFor(rec, cat) then quiere = nil end
        local nuestra = ahora == nil or ahora == aplicadas[cat]
        if nuestra or (aProposito and quiere == 1) then
            if ahora ~= quiere then A.setPriority(id, cat, quiere) end
            nuevas[cat] = quiere
        end
    end
    return nuevas
end

--- fn(id) cuando alguien se une al grupo.
function Puente.alUnirse(fn)
    if Puente.escuchaUniones or not (los().Hooks and los().Hooks.on) then return end
    Puente.escuchaUniones = true
    los().Hooks.on("joined", function(ev) LN.intentar("Rol al unirse", fn, ev.id) end)
end

--- Texto breve sobre el jugador.
function Puente.anunciar(texto)
    local j = getSpecificPlayer(0)
    if j and HaloTextHelper then HaloTextHelper.addGoodText(j, texto) end
end

-- Señal en el mundo hacia algo que se busca: una flecha y un círculo, hasta llegar o que pase el tiempo.
local SENAL_MS, LLEGA = 30000, 1.8
local senal = nil

local function quitarSenal()
    if not senal then return end
    senal.flecha:remove()
    if senal.circulo then senal.circulo:remove() end
    senal = nil
end

function Puente.senalar(jugador, x, y, z)
    quitarSenal()
    local m, sq = getWorldMarkers(), getCell():getGridSquare(x, y, z)
    senal = { x = x, y = y, hasta = getTimestampMs() + SENAL_MS, flecha = m:addPlayerHomingPoint(jugador, x, y, 0.56, 0.85, 0.42, 1) }
    senal.circulo = sq and m:addGridSquareMarker(sq, 0.56, 0.85, 0.42, true, 0.6) or nil
    return true
end

function Puente.vigilarSenal(jugador)
    if not senal then return end
    if getTimestampMs() >= senal.hasta or not jugador or IsoUtils.DistanceTo(jugador:getX(), jugador:getY(), senal.x + 0.5, senal.y + 0.5) <= LLEGA then quitarSenal() end
end

return Puente
