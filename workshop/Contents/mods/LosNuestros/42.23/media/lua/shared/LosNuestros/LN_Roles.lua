-- Roles de la comunidad: solo datos y la cuenta que decide cuál encaja mejor.
--   oficios      oficios de LOS que encajan
--   habilidades  habilidades del juego que cuentan
--   prioridades  categorías de trabajo de Enhanced: 1 (primero) a 4 (lo último)
-- Lo que un rol no nombra queda en RESTO: ayuda si no hay nada propio que hacer.

require "LosNuestros/LN_Nucleo"

local Roles = {}
LN.Roles = Roles

Roles.LISTA = {
    { id = "medico", oficios = { "medic" }, habilidades = { "Doctor" }, prioridades = { medical = 1, cleanup = 3, food = 3 } },
    { id = "cocinero", oficios = { "cook" }, habilidades = { "Cooking" }, prioridades = { food = 1, logistics = 2, farming = 3 } },
    { id = "carpintero", oficios = { "carpenter", "welder" }, habilidades = { "Woodwork", "MetalWelding" }, prioridades = { defense = 1, woodwork = 1, utilities = 3 } },
    { id = "mecanico", oficios = { "mechanic", "electrician" }, habilidades = { "Mechanics", "Electricity" }, prioridades = { utilities = 1, crafts = 1, logistics = 3 } },
    { id = "granjero", oficios = { "farmer" }, habilidades = { "Farming", "Husbandry" }, prioridades = { farming = 1, forage = 2, food = 3 } },
    { id = "sastre", oficios = { "tailor" }, habilidades = { "Tailoring" }, prioridades = { crafts = 1, cleanup = 2, logistics = 3 } },
    { id = "trampero", oficios = { "trapper" }, habilidades = { "Trapping", "Fishing", "PlantScavenging" }, prioridades = { outdoors = 1, forage = 1, food = 3 } },
    { id = "guardia", oficios = {}, habilidades = { "Aiming", "Reloading" }, militar = true, prioridades = { patrol = 1, defense = 2, cleanup = 3 } },
    { id = "saqueador", oficios = {}, habilidades = { "Sneak", "Nimble", "Lightfoot" }, prioridades = { scavenge = 1, forage = 2, logistics = 2 } },
    -- Sin prioridades propias: Enhanced lo reparte donde haga falta.
    { id = "ayudante", oficios = {}, habilidades = {}, prioridades = {} },
}

Roles.RESTO = 4
-- Estas categorías se dejan como las tenga Enhanced si el rol no las nombra:
-- atender heridos es urgente y salir a saquear o patrullar se activa a propósito.
Roles.LIBRES = { medical = true, scavenge = true, patrol = true }

local POR_OFICIO, POR_MILITAR, POR_REPETIDO, MINIMO = 6, 4, 2.5, 3

Roles.porId = {}
for _, r in ipairs(Roles.LISTA) do Roles.porId[r.id] = r end

--- Prioridad que quiere el rol para una categoría, o nil si la deja libre.
function Roles.prioridad(rol, categoria)
    if rol.id == "ayudante" then return nil end
    local p = rol.prioridades[categoria]
    if p then return p end
    return not Roles.LIBRES[categoria] and Roles.RESTO or nil
end

local function encaja(rol, persona, ocupados)
    local n = 0
    for _, o in ipairs(rol.oficios) do if persona.oficio == o then n = POR_OFICIO end end
    if rol.militar and persona.militar then n = n + POR_MILITAR end
    local mejor, suma = 0, 0
    for _, h in ipairs(rol.habilidades) do
        local v = persona.habilidades[h] or 0
        mejor, suma = math.max(mejor, v), suma + v
    end
    return n + mejor + (suma - mejor) * 0.3 - (ocupados[rol.id] or 0) * POR_REPETIDO
end

--- Rol para alguien nuevo. persona: { oficio, militar, habilidades = { Doctor = 3 } }.
-- ocupados: cuántos hay ya de cada rol, para no repetir si otro encaja parecido.
function Roles.elegir(persona, ocupados)
    local mejor, puntos = nil, MINIMO
    for _, rol in ipairs(Roles.LISTA) do
        local n = encaja(rol, persona, ocupados)
        if rol.id ~= "ayudante" and n >= puntos and (not mejor or n > puntos) then mejor, puntos = rol.id, n end
    end
    return mejor or "ayudante"
end

return Roles
