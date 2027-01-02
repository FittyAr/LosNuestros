-- Formación: qué sabe la comunidad, qué le falta y quién aprende qué. La meta la guarda LOS; aquí se busca el libro que
-- falta, se reúne a maestro y alumno una vez al día, se practica en los ratos libres y se explica en qué punto está cada
-- uno. Si una obra pide algo que nadie sabe, alguien se pone a aprenderlo.
--   datos = { clases = { ["id"] = hora de la última }, ensayos = igual }

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_PuenteFormacion"
require "LosNuestros/LN_PuentePractica"
require "LosNuestros/LN_Obras"

local Formacion = {}
LN.Formacion = Formacion

local MAXIMO = 10
local VENTAJA = 2      -- Niveles que debe llevar quien enseña.
local CADA = 24        -- Horas entre clases de un mismo alumno.
local JUNTOS = 30      -- Casillas.
local FLOJO = 3        -- Desde aquí se defiende.
local ENSAYO, SOBRA = 12, 10 -- Horas entre ensayos de una persona y lo que tiene que quedar en el almacén.
-- Con qué se ensaya. Lo que no está aquí se aprende trabajando.
local GASTA = {
    Woodwork = "Base.Plank", Tailoring = "Base.RippedSheets", Doctor = "Base.RippedSheets", Electricity = "Base.ElectronicsScrap",
    MetalWelding = "Base.ScrapMetal", Mechanics = "Base.ScrapMetal", Masonry = "Base.Stone2",
}

local function clases() return LN.Estado.datos().formacion.clases end
local function ensayos()
    local d = LN.Estado.datos().formacion
    d.ensayos = d.ensayos or {}
    return d.ensayos
end

local function conocida(habilidad)
    for _, h in ipairs(LN.Puente.habilidades()) do if h.id == habilidad then return h end end
    return nil
end

local function esNuestro(id)
    for _, x in ipairs(LN.Puente.miembros()) do if x == id then return true end end
    return false
end

--- Hasta qué nivel debe aprender; un nivel que ya tiene quita la meta.
function Formacion.fijar(id, habilidad, nivel)
    if not conocida(habilidad) or not esNuestro(id) then return false end
    if nivel ~= nil and (type(nivel) ~= "number" or nivel ~= math.floor(nivel) or nivel < 0 or nivel > MAXIMO) then return false end
    if nivel and nivel <= LN.Puente.nivelDe(id, habilidad) then nivel = nil end
    return LN.Puente.fijarMeta(id, habilidad, nivel)
end

-- El mejor de los demás que le lleve ventaja.
local function maestroDe(id, habilidad, vale)
    local mio, mejor, nivel = LN.Puente.nivelDe(id, habilidad), nil, 0
    for _, x in ipairs(LN.Puente.miembros()) do
        local n = x ~= id and LN.Puente.nivelDe(x, habilidad) or 0
        if n >= mio + VENTAJA and n > nivel and (not vale or vale(x)) then mejor, nivel = x, n end
    end
    return mejor
end

-- Cada meta con su libro: f(id, habilidad, nivel, meta, libro).
local function cadaMeta(f)
    for _, id in ipairs(LN.Puente.miembros()) do
        for habilidad, meta in pairs(LN.Puente.metasDe(id)) do
            local nivel = LN.Puente.nivelDe(id, habilidad)
            if conocida(habilidad) and nivel < meta then f(id, habilidad, nivel, meta, LN.Puente.libroPara(habilidad, nivel)) end
        end
    end
end

local function enBase(tipos, jugador)
    local claves = {}
    for _, tipo in ipairs(tipos) do claves[#claves + 1] = "t:" .. tipo end
    return #claves > 0 and jugador and LN.Puente.guardados(claves, jugador) or {}
end

--- Libros que hacen falta y no están: { { clave, cantidad, parte } } para las salidas de la base.
function Formacion.faltan()
    local t, tipos, vistos = {}, {}, {}
    if not LN.Config.valor("BuscarLibros") or not LN.Puente.tiene("formacion") then return t end
    cadaMeta(function(id, _, _, _, libro)
        if libro and not vistos[libro.tipo] and LN.Puente.lectura(id, libro) == nil then
            vistos[libro.tipo] = true
            tipos[#tipos + 1] = libro.tipo
        end
    end)
    table.sort(tipos)
    local hay = enBase(tipos, getSpecificPlayer(0))
    for _, tipo in ipairs(tipos) do if not hay["t:" .. tipo] then t[#t + 1] = { clave = "t:" .. tipo, cantidad = 1, parte = 0.5 } end end
    return t
end

--- Qué puede ensayar ahora esa persona: { habilidad, gasta } o nil. No toca lo que esperan las obras ni lo último que queda.
function Formacion.practica(id)
    if not LN.Config.valor("Practica") or getGameTime():getWorldAgeHours() - (ensayos()[tostring(id)] or -ENSAYO) < ENSAYO then return nil end
    for _, h in ipairs(LN.Puente.habilidades()) do
        local meta, tipo = LN.Puente.metasDe(id)[h.id], GASTA[h.id]
        if meta and tipo and LN.Puente.nivelDe(id, h.id) < meta and not LN.Obras.gastan(tipo) then
            local hay = enBase({ tipo }, getSpecificPlayer(0))["t:" .. tipo]
            if hay and hay.n > SOBRA then return { habilidad = h.id, gasta = tipo } end
        end
    end
    return nil
end

--- Si le toca ensayar mecánica con un vehículo del taller: quiere aprenderla y hace rato que no ensaya nada.
function Formacion.mecanica(id)
    if not LN.Config.valor("Practica") or getGameTime():getWorldAgeHours() - (ensayos()[tostring(id)] or -ENSAYO) < ENSAYO then return false end
    local meta = LN.Puente.metasDe(id).Mechanics
    return meta ~= nil and LN.Puente.nivelDe(id, "Mechanics") < meta
end

function Formacion.practicado(id, que)
    ensayos()[tostring(id)] = getGameTime():getWorldAgeHours()
    LN.Puente.ensayo(id, que.habilidad, LN.Config.valor("PracticaAvance") / 100)
end

-- Quien más sabe, si no es menor ni está aprendiendo ya otra cosa. menos: alguien que no cuenta.
local function aprendiz(habilidad, menos)
    local mejor, nivel = nil, -1
    for _, id in ipairs(LN.Puente.miembros()) do
        local ocupado = false
        for otra, meta in pairs(LN.Puente.metasDe(id)) do ocupado = ocupado or otra ~= habilidad and LN.Puente.nivelDe(id, otra) < meta end
        local n = LN.Puente.nivelDe(id, habilidad)
        if id ~= menos and not ocupado and n > nivel and not LN.Puente.esMenorPara(id, "chores") then mejor, nivel = id, n end
    end
    return mejor
end

-- Si una obra espera a que alguien aprenda y nadie lo intenta, se lo propone a sí misma la persona que más cerca está.
local function porObras()
    if not LN.Config.valor("MetasPorObras") then return end
    for _, q in ipairs(LN.Obras.sinSaber()) do
        local alguien = not conocida(q.habilidad)
        for _, id in ipairs(LN.Puente.miembros()) do alguien = alguien or (LN.Puente.metasDe(id)[q.habilidad] or 0) >= q.nivel end
        local id = not alguien and aprendiz(q.habilidad)
        if id and Formacion.fijar(id, q.habilidad, q.nivel) then
            LN.Puente.anunciar("gente", LN.T("Meta_PorObra", LN.Puente.nombre(id), conocida(q.habilidad).nombre, tostring(q.nivel), q.nombre), nil, { va = "pagina", pagina = "comunidad/formacion" })
            return
        end
    end
end

-- Lo que una comunidad necesita que alguien sepa, por orden, y si sin ello peligra la vida.
local CLAVES = {
    { "Doctor", true }, { "Cooking", true }, { "Farming", true }, { "Woodwork", true }, { "Mechanics" }, { "Electricity" }, { "MetalWelding" }, { "Tailoring" }, { "Trapping" }, { "Fishing" },
}
local OBJETIVO = 4 -- Hasta dónde se propone aprender.

--- Lo que falta: { { id, nombre, que, vital, aprende, propone } }. aprende: si alguien lo está aprendiendo; propone: quién
-- podría, si no.
-- que: "nadie" (nadie llega a defenderse) o "uno" (si falta esa persona, no queda quien lo haga).
function Formacion.carencias()
    local t, gente = {}, LN.Puente.miembros()
    if not LN.Puente.tiene("formacion") or #gente == 0 then return t end
    for _, c in ipairs(CLAVES) do
        local h = conocida(c[1])
        local saben, mejor, nivel, aprende = 0, nil, 0, false
        for _, id in ipairs(h and gente or {}) do
            local n = LN.Puente.nivelDe(id, h.id)
            if n >= FLOJO then saben = saben + 1 end
            if n > nivel then mejor, nivel = id, n end
            if n < FLOJO and (LN.Puente.metasDe(id)[h.id] or 0) >= FLOJO then aprende = true end
        end
        local que = saben == 0 and "nadie" or saben == 1 and #gente > 1 and "uno" or nil
        if h and que then
            t[#t + 1] = { id = h.id, nombre = h.nombre, que = que, vital = c[2], aprende = aprende, propone = not aprende and aprendiz(h.id, que == "uno" and mejor or nil) or nil }
        end
    end
    return t
end

-- Un aviso cuando cambia lo vital que nadie sabe y nadie está aprendiendo. A lo sumo, uno al día.
function Formacion.avisarCarencias()
    if not LN.Config.valor("AvisarCarencias") then return end
    local d, ahora, faltan = LN.Estado.datos().formacion, getGameTime():getWorldAgeHours(), {}
    if ahora - (d.avisado or -CADA) < CADA then return end
    for _, c in ipairs(Formacion.carencias()) do if c.que == "nadie" and c.vital and not c.aprende then faltan[#faltan + 1] = c.nombre end end
    local s = table.concat(faltan, ", ")
    if s == (d.faltaban or "") then return end
    d.faltaban, d.avisado = s, ahora
    if s ~= "" then LN.Puente.anunciar("gente", LN.T("Carencia_Aviso", s), nil, { va = "pagina", pagina = "comunidad/formacion" }) end
end

--- Cada diez minutos: como mucho una clase, entre dos que estén en la base y en calma.
function Formacion.repasar(jugador)
    if LN.Puente.tiene("formacion") then porObras() end
    LN.Obras.explicar(jugador)
    if not LN.Config.valor("Clases") or not jugador or not LN.Puente.tiene("formacion") or not LN.Puente.enBase(jugador, JUNTOS * 2) then return end
    local ahora, dada = getGameTime():getWorldAgeHours(), false
    cadaMeta(function(id, habilidad)
        if dada or ahora - (clases()[tostring(id)] or -CADA) < CADA or not LN.Puente.enForma(id, jugador) then return end
        local maestro = maestroDe(id, habilidad, function(x) return LN.Puente.juntos(id, x, JUNTOS) and LN.Puente.enForma(x, jugador) end)
        if not maestro then return end
        local materia = conocida(habilidad).nombre
        dada = LN.Puente.clase(maestro, id, habilidad, LN.Config.valor("ClasesAvance") / 100, LN.T("Clase_Dice", materia), LN.T("Clase_Responde"))
        if dada then
            clases()[tostring(id)] = ahora
            LN.Puente.anunciar("gente", LN.T("Clase_Aviso", LN.Puente.nombre(maestro), LN.Puente.nombre(id), materia), nil, { va = "pagina", pagina = "comunidad/formacion" })
        end
    end)
end

local function buscandolo(tipo)
    for _, s in ipairs(LN.Salidas.abiertas()) do
        for _, p in ipairs(s.lista) do if p.clave == "t:" .. tipo then return true end end
    end
    return false
end

-- En qué punto está una meta y qué hace falta.
local function punto(id, habilidad, nivel, jugador)
    local libro = LN.Puente.libroPara(habilidad, nivel)
    if not libro then return "practica" end
    local como = LN.Puente.lectura(id, libro)
    if como == "leido" then return "practica" elseif como == "lejos" or como == "noLee" then return como end
    if como == "encima" or enBase({ libro.tipo }, jugador)["t:" .. libro.tipo] then return "leera", libro.tipo end
    return buscandolo(libro.tipo) and "buscando" or "sinLibro", libro.tipo
end

function Formacion.empezar() LN.Puente.vigilarPractica(Formacion.practica, Formacion.practicado) end

-- Otra habilidad que esté aprendiendo, o nil.
local function otraMeta(id, habilidad)
    for _, h in ipairs(LN.Puente.habilidades()) do
        if h.id ~= habilidad and LN.Puente.nivelDe(id, h.id) < (LN.Puente.metasDe(id)[h.id] or 0) then return h.nombre end
    end
    return nil
end

-- Hasta dónde se le propone aprender; nil si ya no puede más.
local function hasta(nivel) return nivel < MAXIMO and math.min(MAXIMO, math.max(OBJETIVO, nivel + 1)) or nil end

--- Cada habilidad con quien más sabe, qué falta (que y vital, como en carencias) y quién la aprende (alumnos).
-- abierta: la única de la que se da el detalle por persona (gente).
function Formacion.ver(abierta, jugador)
    if not LN.Puente.tiene("formacion") then return nil end
    local t, gente, faltan = {}, LN.Puente.miembros(), {}
    for _, c in ipairs(Formacion.carencias()) do faltan[c.id] = c end
    for _, h in ipairs(LN.Puente.habilidades()) do
        local falta = faltan[h.id] or {}
        local e = { id = h.id, nombre = h.nombre, nivel = 0, aprenden = 0, que = falta.que, vital = falta.vital, alumnos = {} }
        for _, id in ipairs(gente) do
            local n, meta = LN.Puente.nivelDe(id, h.id), LN.Puente.metasDe(id)[h.id]
            if n > e.nivel then e.nivel, e.quien = n, LN.Puente.nombre(id) end
            if meta and meta > n then
                e.aprenden = e.aprenden + 1
                e.alumnos[e.aprenden] = { id = id, nombre = LN.Puente.nombre(id), nivel = n, meta = meta }
            else meta = nil end
            if h.id == abierta then
                e.gente = e.gente or {}
                local p = { id = id, nombre = LN.Puente.nombre(id), nivel = n, meta = meta, hasta = hasta(n), recomendada = falta.propone == id, otra = otraMeta(id, h.id), menor = LN.Puente.esMenorPara(id, "chores") == true }
                if meta then
                    p.estado, p.libro = punto(id, h.id, n, jugador)
                    local m = maestroDe(id, h.id)
                    p.maestro = m and LN.Puente.nombre(m) or nil
                end
                e.gente[#e.gente + 1] = p
            end
        end
        t[#t + 1] = e
    end
    return t
end

return Formacion
