-- Reparte en el tiempo lo que el mod hace solo. Si todos los repasos de cada diez minutos del juego corren en el mismo
-- fotograma, la pantalla se detiene unas décimas de segundo aunque cada uno cueste poco: eso es un tirón, y el contador de
-- fotogramas por segundo no lo enseña. Aquí esperan en fila y pasa uno cada pocos fotogramas.
--   Turnos.repaso(nombre, fn): cada diez minutos del juego. Si aún espera el anterior, no se repite (al dormir el tiempo vuela).
--   Turnos.seguido(nombre, fn, cada): cada tantos milisegundos como mucho, y 0 en cuanto le toque. Comparten un tiempo por
--     fotograma: lo que no cabe pasa al siguiente, primero lo que lleva más esperando.
-- Lo que se ve moverse o responde al jugador (conducir, guías, treguas) no va aquí: corre en cada fotograma.

require "LosNuestros/LN_Nucleo"

local Turnos = {}
LN.Turnos = Turnos

local ENTRE_MS = 60 -- Entre un repaso y el siguiente.
local CABE_MS = 3   -- Pasado esto, en un fotograma no empieza nada más.
local COMBATE_MS = 5000   -- Tras dejar de apuntar, lo que se espera por si sigue la pelea.
local AGUANTA_MS = 180000 -- Y lo máximo que un repaso espera por ella.

local repasos, seguidos = {}, {}
local espera, toca, vuelta = {}, 0, 1
local pelea, desdeCuando = nil, nil -- Cuándo apuntaste por última vez y desde cuándo esperan los repasos por eso.

function Turnos.repaso(nombre, fn) repasos[#repasos + 1] = { nombre = nombre, fn = fn } end

function Turnos.seguido(nombre, fn, cada) seguidos[#seguidos + 1] = { nombre = nombre, fn = fn, cada = cada or 0, desde = 0 } end

--- Pone en la fila los repasos que no estén ya.
function Turnos.encolar()
    for _, r in ipairs(repasos) do
        if not r.espera then
            r.espera = true
            espera[#espera + 1] = r
        end
    end
end

--- Cuántos repasos esperan.
function Turnos.faltan() return #espera end

--- Estás apuntando: los repasos, que pueden costar un tirón, esperan a que acabe la pelea.
function Turnos.apuntando(ahora) pelea = ahora end

local function enPelea(ahora)
    if not pelea or ahora < pelea or ahora - pelea >= COMBATE_MS then
        pelea, desdeCuando = nil, nil
        return false
    end
    desdeCuando = desdeCuando or ahora
    return ahora - desdeCuando < AGUANTA_MS
end

local function unRepaso(ahora)
    if #espera == 0 or ahora < toca or enPelea(ahora) then return false end
    local r = table.remove(espera, 1)
    r.espera = nil
    toca = ahora + ENTRE_MS
    LN.cada(r.nombre, r.fn)
    return true
end

--- Un fotograma.
function Turnos.paso(ahora)
    if toca > ahora + ENTRE_MS then toca = 0 end -- El reloj del equipo cambió.
    -- Un repaso puede ser pesado: en su fotograma no va nada más.
    if unRepaso(ahora) and getTimestampMs() - ahora >= CABE_MS then return end
    local n = #seguidos
    for _ = 1, n do
        local s = seguidos[vuelta]
        vuelta = vuelta % n + 1
        if ahora - s.desde >= s.cada or ahora < s.desde then
            s.desde = ahora
            LN.cada(s.nombre, s.fn, ahora)
            if getTimestampMs() - ahora >= CABE_MS then return end
        end
    end
end

return Turnos
