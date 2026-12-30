-- Equipo por ocasión: qué ropa y arma lleva cada uno y qué objetos toman todos antes de una misión, una salida o una
-- guardia. Se preparan solos y, al volver, dejan lo que sobró.
--   datos = { ropa = { ["id"] = { [ocasion] = hueco } }, llevar = { [ocasion] = { { tipo, n } } }, puesto = { ["id"] = ocasion }, mision }

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_PuenteEquipo"
require "LosNuestros/LN_PuenteDespensa"
require "LosNuestros/LN_PuenteLuz"

local Equipo = {}
LN.Equipo = Equipo

--- "base" es lo que se vuelven a poner al regresar. Añadir una es añadir su id y sus textos Ocasion_.
Equipo.OCASIONES = { "saqueo", "combate", "noche", "base" }
local PARA_MISION = { "auto", "saqueo", "combate", "noche", "nada" }
local LIMITE_MS, PASO_MS = 90000, 1000 -- Lo que se espera a alguien antes de salir como esté.
local MAXIMO, TOPE = 12, 50            -- Objetos por ocasión y cantidad de cada uno.

local esOcasion = {}
for _, o in ipairs(Equipo.OCASIONES) do esOcasion[o] = true end

local function datos() return LN.Estado.datos().equipo end
local function huecoDe(id, ocasion)
    local suyo = datos().ropa[tostring(id)]
    return suyo and suyo[ocasion] or nil
end
local function llevar(ocasion) return datos().llevar[ocasion] or {} end

local function definida(ocasion)
    if #llevar(ocasion) > 0 then return true end
    for _, id in ipairs(LN.Puente.miembros()) do if LN.Puente.conjunto(id, huecoDe(id, ocasion)) then return true end end
    return false
end

--- Lo que toca al salir ahora: de noche lo de la noche, si hay algo preparado.
function Equipo.deSalida() return LN.Puente.esNoche() and definida("noche") and "noche" or "saqueo" end

function Equipo.deMision()
    local m = datos().mision or "auto"
    if m == "auto" then return Equipo.deSalida() end
    return m ~= "nada" and m or nil
end

function Equipo.rotarMision(sentido)
    local i = 1
    for n, m in ipairs(PARA_MISION) do if m == (datos().mision or "auto") then i = n end end
    datos().mision = PARA_MISION[(i - 1 + sentido) % #PARA_MISION + 1]
    return true
end

function Equipo.paraMision() return LN.Puente.tiene("equipo") and LN.Config.valor("EquipoMision") and (datos().mision or "auto") or nil end

-- Prepararse ----------------------------------------------------------------------------------------------

local grupos, proximo = {}, 0 -- { gente = { { id, fase } }, ids, ocasion, hasta, fin(ids) }

local function empezarFase(p, ocasion)
    if p.fase == "llevar" then
        local falta = LN.Puente.leFalta(p.id, llevar(ocasion))
        if LN.Puente.dotar(p.id, falta) then return end
        p.fase = "ropa"
    end
    local hueco = huecoDe(p.id, ocasion)
    if p.fase == "ropa" and LN.Puente.conjunto(p.id, hueco) and LN.Puente.vestir(p.id, hueco, function() p.fase = "lista" end) then return end
    p.fase = "lista"
end

--- Se preparan y después fin(ids), con quienes siguen dispuestos. Devuelve cuántos lo necesitan; con 0, fin ya se llamó.
function Equipo.preparar(ids, ocasion, fin)
    local g = { gente = {}, ids = LN.copiar(ids), ocasion = ocasion, hasta = getTimestampMs() + LIMITE_MS, fin = fin }
    if ocasion and LN.Puente.tiene("equipo") and LN.Config.valor("EquipoMision") then
        for _, id in ipairs(ids) do
            if LN.Puente.puedeEquiparse(id) and (LN.Puente.conjunto(id, huecoDe(id, ocasion)) or #LN.Puente.leFalta(id, llevar(ocasion)) > 0) then
                if ocasion == "base" then LN.Puente.devolverEquipo(id) end
                datos().puesto[tostring(id)] = ocasion ~= "base" and ocasion or nil
                local p = { id = id, fase = "llevar" }
                empezarFase(p, ocasion)
                g.gente[#g.gente + 1] = p
            end
        end
    end
    if #g.gente == 0 then fin(g.ids) return 0 end
    grupos[#grupos + 1] = g
    return #g.gente
end

function Equipo.preparando(id)
    for _, g in ipairs(grupos) do for _, x in ipairs(g.ids) do if x == id or id == nil then return true end end end
    return false
end

--- Recibe otra orden: no espera ni sale con los demás.
function Equipo.soltar(id)
    for _, g in ipairs(grupos) do
        for i = #g.ids, 1, -1 do if g.ids[i] == id then table.remove(g.ids, i) end end
        for i = #g.gente, 1, -1 do if g.gente[i].id == id then table.remove(g.gente, i) end end
    end
    if LN.Puente.tiene("equipo") then LN.Puente.noDotar(id) end
end

local function listos(g)
    local todos = true
    for _, p in ipairs(g.gente) do
        if p.fase == "llevar" and not LN.Puente.dotando(p.id) then
            p.fase = "ropa"
            empezarFase(p, g.ocasion)
        end
        todos = todos and p.fase == "lista"
    end
    return todos
end

function Equipo.vigilar()
    local ahora = getTimestampMs()
    if #grupos == 0 or ahora < proximo then return end
    proximo = ahora + PASO_MS
    for i = #grupos, 1, -1 do
        local g = grupos[i]
        if listos(g) or ahora > g.hasta then
            table.remove(grupos, i)
            for _, p in ipairs(g.gente) do LN.Puente.noDotar(p.id) end
            LN.intentar("Salir ya con el equipo", g.fin, g.ids)
        end
    end
end

--- De vuelta: deja lo que sobró y se pone lo de la base, si lo tiene.
function Equipo.recoger(id)
    if not LN.Puente.tiene("equipo") or not datos().puesto[tostring(id)] then return end
    datos().puesto[tostring(id)] = nil
    LN.Puente.devolverEquipo(id)
    Equipo.preparar({ id }, "base", function() end)
end

-- Configurar -------------------------------------------------------------------------------------------------

local function nuestro(id)
    for _, x in ipairs(LN.Puente.miembros()) do if x == id then return true end end
    return false
end

--- Guarda lo que lleva puesto ahora para esa ocasión. Devuelve { ok, motivo }.
function Equipo.guardar(id, ocasion)
    if not esOcasion[ocasion] or not nuestro(id) then return { ok = false, motivo = "ausente" } end
    local k, actual = tostring(id), huecoDe(id, ocasion)
    if actual and not LN.Puente.conjunto(id, actual) then actual = nil end
    local hueco = LN.Puente.guardarConjunto(id, actual, LN.T("Ocasion_" .. ocasion))
    if not hueco then return { ok = false, motivo = LN.Puente.puedeEquiparse(id) and "sinHueco" or "lejos" } end
    datos().ropa[k] = datos().ropa[k] or {}
    datos().ropa[k][ocasion] = hueco
    return { ok = true }
end

function Equipo.olvidar(id, ocasion)
    local hueco = huecoDe(id, ocasion)
    if not hueco then return false end
    datos().ropa[tostring(id)][ocasion] = nil
    LN.Puente.quitarConjunto(id, hueco)
    return true
end

--- Cambia cuántos toma cada uno. Sin n, lo quita.
function Equipo.poner(ocasion, tipo, n)
    if not esOcasion[ocasion] or ocasion == "base" or type(tipo) ~= "string" then return false end
    datos().llevar[ocasion] = datos().llevar[ocasion] or {}
    local lista = datos().llevar[ocasion]
    for i, x in ipairs(lista) do
        if x.tipo == tipo then
            if n then x.n = math.max(1, math.min(TOPE, n)) else table.remove(lista, i) end
            return true
        end
    end
    if not n or #lista >= MAXIMO or not LN.Puente.existeObjeto(tipo) then return false end
    lista[#lista + 1] = { tipo = tipo, n = math.max(1, math.min(TOPE, n)) }
    return true
end

--- Que se preparen ya quienes estén en la base. Devuelve cuántos.
function Equipo.ahora(ocasion)
    if not esOcasion[ocasion] then return 0 end
    local ids = {}
    for _, id in ipairs(LN.Puente.miembros()) do if LN.Puente.puedeEquiparse(id) and not Equipo.preparando(id) then ids[#ids + 1] = id end end
    return Equipo.preparar(ids, ocasion, function() end)
end

function Equipo.ver(jugador)
    if not LN.Puente.tiene("equipo") then return nil end
    local claves, t = {}, {}
    for _, o in ipairs(Equipo.OCASIONES) do for _, x in ipairs(llevar(o)) do claves[#claves + 1] = "t:" .. x.tipo end end
    local hay = #claves > 0 and jugador and LN.Puente.guardados(claves, jugador) or {}
    for i, o in ipairs(Equipo.OCASIONES) do
        local e = { id = o, llevar = {}, gente = {} }
        for j, x in ipairs(llevar(o)) do
            local g = hay["t:" .. x.tipo]
            e.llevar[j] = { tipo = x.tipo, n = x.n, hay = g and g.n or 0 }
        end
        for j, id in ipairs(LN.Puente.miembros()) do
            local q = LN.Puente.conjunto(id, huecoDe(id, o))
            e.gente[j] = { id = id, nombre = LN.Puente.nombre(id), prendas = q and q.prendas, arma = q and q.armas[1] and LN.Puente.nombreObjeto(q.armas[1]) or nil, puesto = datos().puesto[tostring(id)] == o, cerca = LN.Puente.puedeEquiparse(id) }
        end
        t[i] = e
    end
    return t
end

function Equipo.empezar()
    grupos, proximo = {}, 0
    LN.Puente.vigilarEquipo()
    LN.Salidas.alCerrar.equipo = function(s) for _, id in ipairs(s.ids or {}) do Equipo.recoger(id) end end
end

return Equipo
