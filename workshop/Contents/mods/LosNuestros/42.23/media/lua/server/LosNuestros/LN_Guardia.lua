-- Guardias de noche. Cada puesto que pones se cubre al oscurecer con alguien que trabaje en la base; se le
-- releva cuando se cansa y al amanecer vuelve a lo suyo. Se guarda con la partida.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_Lugares"
require "LosNuestros/LN_Refugio"
require "LosNuestros/LN_Luz"
require "LosNuestros/LN_Equipo"
require "LosNuestros/LN_PuenteGuardia"
require "LosNuestros/LN_PuenteHorario"

local Guardia = {}
LN.Guardia = Guardia

local CADA_MS = 2000
local RELEVO, FRESCO, DESPERTAR = 0.7, 0.5, 0.35 -- Cansancio: deja el puesto, puede entrar, se le puede despertar.
local NECESIDAD, SALUD = 0.6, 0.6
local OTRA_COSA = { w = true, r = true, e = true, s = true } -- En su horario toca algo que no es guardia.
local NADIE, SOLO_NOCHE = 1, 2 -- Valores del ajuste Guardias.

local function datos() return LN.Estado.datos().guardia end
local function clave(p) return p.x .. "," .. p.y .. "," .. p.z end

--- Cuanto menos, mejor. nil: no puede.
local function nota(id, jugador, modo)
    if datos().libre[tostring(id)] or LN.Refugio.esta(id) or not LN.Puente.puedeGuardar(id) then return nil end
    local p, turno, toca = LN.Puente.integrante(id, jugador), LN.Puente.turno(id), LN.Puente.bloque(id)
    if toca and toca ~= "g" and toca ~= "a" then return nil end
    if not p or not p.cansancio or p.mordida or (p.salud or 1) < SALUD or p.hambre >= NECESIDAD or p.sed >= NECESIDAD then return nil end
    if (turno == "day" and toca ~= "g") or (modo == SOLO_NOCHE and turno ~= "night") then return nil end
    if p.cansancio >= FRESCO or (p.duerme and p.cansancio >= DESPERTAR) then return nil end
    return p.cansancio + (p.duerme and 0.5 or 0) - (turno == "night" and 1 or 0) - (toca == "g" and 2 or 0) - (LN.Puente.linterna(id) == "lista" and 0.2 or 0)
end

local function terminar(id, g)
    LN.Puente.quitarGuardia(id, g.antes)
    datos().gente[tostring(id)] = nil
    LN.Equipo.recoger(id)
end

--- Recibe otra orden tuya: esta noche no se le vuelve a poner de guardia.
function Guardia.dejar(id)
    local g = datos().gente[tostring(id)]
    if not g then return end
    terminar(id, g)
    datos().libre[tostring(id)] = true
end

function Guardia.paso(jugador)
    if not jugador or jugador:isDead() then return end
    local d, modo, puestos = datos(), LN.Config.valor("Guardias"), {}
    local toca = modo ~= NADIE and LN.Puente.esNoche()
    -- El puesto con alguien asignado por ti en Enhanced lo lleva Enhanced.
    local libres, asignados = {}, {}
    for _, p in ipairs(LN.Lugares.guardia()) do if p.quien then asignados[p.quien] = true else libres[#libres + 1], puestos[clave(p)] = p, p end end
    local cubierto, estan = {}, {}
    for _, id in ipairs(LN.Puente.miembros()) do
        estan[tostring(id)] = true
        local g = d.gente[tostring(id)]
        -- A cubierto o en alarma, su orden está guardada: se decide al terminar.
        if g and not LN.Refugio.esta(id) and not LN.Puente.enAlarma(id) then
            if not LN.Puente.deGuardia(id) then
                d.gente[tostring(id)], d.libre[tostring(id)] = nil, true
            elseif not toca or not puestos[g.puesto] or LN.Puente.cansancio(id) >= RELEVO or OTRA_COSA[LN.Puente.bloque(id) or "a"] then terminar(id, g) end
        end
        g = d.gente[tostring(id)]
        if g then cubierto[g.puesto] = true end
    end
    local fuera = {}
    for k in pairs(d.gente) do if not estan[k] then fuera[#fuera + 1] = k end end
    for _, k in ipairs(fuera) do d.gente[k] = nil end
    if not toca then
        d.libre = {}
        return
    end
    for _, p in ipairs(libres) do
        if not cubierto[clave(p)] then
            local mejor, menos = nil, nil
            for _, id in ipairs(LN.Puente.miembros()) do
                local n = not d.gente[tostring(id)] and not asignados[id] and nota(id, jugador, modo)
                if n and (not menos or n < menos) then mejor, menos = id, n end
            end
            if not mejor then return end
            d.gente[tostring(mejor)] = { puesto = clave(p), antes = LN.Puente.ponerGuardia(mejor, p) }
            LN.Equipo.preparar({ mejor }, "noche", function() end)
            LN.info("Guardia: %s en %s", tostring(mejor), clave(p))
        end
    end
end

local proximo = 0
function Guardia.vigilar()
    local ahora = getTimestampMs()
    if ahora < proximo then return end
    proximo = ahora + CADA_MS
    Guardia.paso(getSpecificPlayer(0))
end

--- Quién cubre un puesto, por su nombre, o nil.
function Guardia.en(p)
    for k, g in pairs(datos().gente) do if g.puesto == clave(p) then return LN.Puente.nombre(tonumber(k) or k) end end
    return nil
end

function Guardia.empezar()
    proximo = 0
    LN.Puente.guardiasDespiertas()
end

return Guardia
