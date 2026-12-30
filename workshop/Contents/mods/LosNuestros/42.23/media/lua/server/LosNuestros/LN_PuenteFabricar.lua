-- Adaptador, parte de fabricar: qué recetas dan un objeto, quién puede hacerlas ahora y encargarlas.
-- El trabajo lo hace LOS (Craft): reúne los materiales del almacén, fabrica, guarda y vuelve a su orden anterior.

require "LosNuestros/LN_PuenteBase"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local MIRANDO_MS = 60000 -- La ventana de fabricar de LOS comparte la cuenta: no se le pisa mientras calcula.

local recetas = nil -- [tipo] = { { receta, nombre, da } }

local function indice()
    if recetas then return recetas end
    recetas = {}
    for _, r in ipairs(los().Craft.recipes()) do
        local salidas = r:getOutputs()
        for i = 0, salidas:size() - 1 do
            local s = salidas:get(i)
            local cosas = s:getResourceType() == ResourceType.Item and s:getPossibleResultItems()
            -- Si puede salir una cosa u otra, no sirve para completar una cantidad.
            if cosas and cosas:size() == 1 then
                local tipo = cosas:get(0):getFullName()
                recetas[tipo] = recetas[tipo] or {}
                table.insert(recetas[tipo], { receta = r, nombre = r:getScriptObjectFullType(), da = math.max(1, s:getIntAmount()) })
            end
        end
    end
    return recetas
end

--- Recetas que dan ese objeto: { { receta, nombre, da } }.
function Puente.recetasDe(tipo) return Puente.tiene("fabricarsolo") and indice()[tipo] or {} end

--- Si alguna de esas recetas está al alcance de lo que sabe la persona.
function Puente.sabeHacer(id, lista)
    local npc = los().Bodies.byId[id]
    if not npc then return false end
    for _, r in ipairs(lista) do if los().Craft.able(npc, r.receta) then return true end end
    return false
end

--- Cuántas veces podría hacer cada receta ahora mismo: { [nombre] = veces }. nil si hay que esperar.
function Puente.puedeHacer(id, lista)
    local C = los().Craft
    local otra = C.work(0)
    if otra and not otra.done and getTimestampMs() - (otra.now or 0) < MIRANDO_MS then return nil end
    local m, t = C.look(id), {}
    if m.done then return t end
    m.recipes = {}
    for _, r in ipairs(lista) do m.recipes[#m.recipes + 1] = r.receta end
    while not m.done do m = C.work(50) end
    for _, e in ipairs(m.list) do t[e.name] = e.count end
    return t
end

--- Le encarga una receta. Al terminar vuelve a lo que hacía.
function Puente.fabricar(id, nombre, veces) return los().Craft.start(id, nombre, veces, false) == true end

--- La receta que está haciendo, o nil.
function Puente.fabricando(id)
    local rec = los().Records.get(id)
    local o = rec and rec.order
    return o and o.kind == "craft" and o.recipe or nil
end

--- Si está despierto, en calma y sin una necesidad urgente.
local HORARIO = { s = true, e = true, g = true } -- Horas que no se interrumpen con clases ni encargos.
function Puente.enForma(id, jugador)
    local L = los()
    local p, br = L.Bodies.byId[id] and Puente.integrante(id, jugador), L.Brain.state[id]
    return p ~= nil and p ~= false and not p.perdido and not p.duerme and p.hambre < 0.6 and p.sed < 0.6 and p.cansancio < 0.7 and (br == nil or L.Brain.calm(br, getTimestampMs())) and not HORARIO[Puente.bloque(id) or "a"]
end

--- Si está en condiciones de ponerse con un encargo de la base.
function Puente.disponible(id, jugador) return Puente.trabajaEnBase(id) and Puente.enForma(id, jugador) end

--- El nombre de un objeto por su tipo.
function Puente.nombreObjeto(tipo)
    local i = getScriptManager():FindItem(tipo)
    return i and i:getDisplayName() or tipo
end

return Puente
