-- Adaptador, parte de formación: lo que sabe cada uno, lo que quiere aprender y los libros que le sirven.
-- La meta es la de LOS (rec.studyFor): con ella buscan el libro en la base y lo leen en su tiempo libre.

require "LosNuestros/LN_PuenteFabricar"

local Puente = LN.Puente
local function los() return LastOnesStanding end

-- Lo que no se aprende leyendo ni lo enseña un compañero.
local FUERA = { LOSLeadership = true, LOSTactics = true, Strength = true, Fitness = true, Music = true }

local lista, libros = nil, nil

-- Alguna traducción del juego perdió las tildes (la de Argentina, en 42.23): un nombre estropeado se cambia por el nuestro.
local ROTO = "\239\191\189"
local function nombreDe(id, nombre)
    return string.find(nombre, ROTO, 1, true) and LN.TO("Habilidad_" .. id) or nombre
end

--- Habilidades: { { id, nombre } }.
function Puente.habilidades()
    if lista then return lista end
    lista = {}
    for _, id in ipairs(los().Skills.PERKS) do
        local perk = not FUERA[id] and Perks[id]
        if perk then lista[#lista + 1] = { id = id, nombre = nombreDe(id, perk:getName()) } end
    end
    return lista
end

-- [habilidad] = { { tipo, desde, hasta, paginas } }. Una sola vez por partida.
local function biblioteca()
    if libros then return libros end
    libros = {}
    local todos = getScriptManager():getAllItems()
    for i = 0, todos:size() - 1 do
        local s = todos:get(i)
        local it = tostring(s:getDisplayCategory()) == "SkillBook" and not s:getObsolete() and instanceItem(s:getFullName())
        local materia = it and instanceof(it, "Literature") and SkillBook[it:getSkillTrained()]
        local id = materia and los().Skills.nameOf(materia.perk)
        if id and it:getNumberOfPages() > 0 then
            libros[id] = libros[id] or {}
            table.insert(libros[id], { tipo = it:getFullType(), desde = it:getLvlSkillTrained(), hasta = it:getMaxLevelTrained(), paginas = it:getNumberOfPages() })
        end
    end
    return libros
end

--- El libro que ayuda a pasar de ese nivel al siguiente, o nil.
function Puente.libroPara(habilidad, nivel)
    for _, l in ipairs(biblioteca()[habilidad] or {}) do if l.desde <= nivel + 1 and l.hasta >= nivel + 1 then return l end end
    return nil
end

--- Nivel de una persona; lejos, el último que apuntó LOS.
function Puente.nivelDe(id, habilidad)
    local L = los()
    local npc, rec = L.Bodies.byId[id], L.Records.get(id)
    if npc then return L.Skills.level(npc, habilidad) end
    return rec and rec.skills and rec.skills[habilidad] or 0
end

function Puente.metasDe(id)
    local rec = los().Records.get(id)
    return rec and rec.studyFor or {}
end

--- Fija hasta qué nivel quiere aprender; nil para quitarlo.
function Puente.fijarMeta(id, habilidad, nivel)
    local rec = los().Records.get(id)
    if not rec then return false end
    local t = {}
    for k, v in pairs(rec.studyFor or {}) do t[k] = v end
    t[habilidad] = nivel
    local alguna = false
    for _ in pairs(t) do alguna = true end
    rec.studyFor = alguna and t or nil
    return true
end

--- Cómo va con un libro: "lejos", "noLee", "leido", "encima" o nil si no lo tiene.
function Puente.lectura(id, libro)
    local npc = los().Bodies.byId[id]
    if not npc then return "lejos" end
    if npc:hasTrait(CharacterTrait.ILLITERATE) then return "noLee" end
    if npc:getAlreadyReadPages(libro.tipo) >= libro.paginas then return "leido" end
    return npc:getInventory():contains(libro.tipo) and "encima" or nil
end

--- Una clase: parte (de 0 a 1) de la experiencia que falta para el nivel siguiente, y lo que dice cada uno.
function Puente.clase(maestro, alumno, habilidad, parte, dice, responde)
    local L = los()
    local m, a, perk = L.Bodies.byId[maestro], L.Bodies.byId[alumno], Perks[habilidad]
    if not (m and a and perk) then return false end
    L.Skills.addXp(a, perk, perk:getXpForLevel(L.Skills.level(a, habilidad) + 1) * parte, false)
    m:faceThisObject(a)
    a:faceThisObject(m)
    L.sayRaw(m, dice)
    L.sayRaw(a, responde)
    return true
end

--- Si dos personas están a esa distancia o menos.
function Puente.juntos(a, b, casillas)
    local x, y = los().Bodies.byId[a], los().Bodies.byId[b]
    return x ~= nil and y ~= nil and x:DistTo(y) <= casillas and math.floor(x:getZ()) == math.floor(y:getZ())
end

return Puente
