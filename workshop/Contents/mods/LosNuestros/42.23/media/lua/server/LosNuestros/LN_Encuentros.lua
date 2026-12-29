-- Ventana rápida: qué se puede hacer con cada contacto y cómo se hace.
-- Situaciones: hostil, pidiendo, tregua, calma, radio y mios (tu propio grupo).

require "LosNuestros/LN_Tratos"
require "LosNuestros/LN_Tregua"
require "LosNuestros/LN_Ordenes"

local Encuentros = {}
LN.Encuentros = Encuentros

local function situacion(g)
    if g.radio then return "radio" end
    if g.mios then return "mios" end
    local fase = LN.Tregua.estado(g.clave)
    if fase then return fase end
    if g.enemigos then return "hostil" end
    return "calma"
end

-- Motivo por el que no se puede, o nil. Cada función mira solo lo suyo.
local IMPIDE = {
    alto = function(g)
        if LN.Puente.fanatico(g.portavoz) then return "fanaticos" end
        if LN.Tregua.espera(g.clave) then return "acabanDeDecirNo" end
    end,
    manosarriba = function(g, j, x) if not (x.armado or x.conmigo) then return "sinArma" end end,
    rendirme = function(_, j) if not LN.Puente.puedeRendirse(j) then return "nadieTeVe" end end,
    paz = function(g)
        if g.saqueadores then return "saqueadores" end
        if LN.Puente.enGuerra(g.portavoz) then return "enGuerra" end
    end,
    unirse = function(_, _, x) if not x.desconocido then return "noSeUnen" end end,
    comerciar = function(_, _, x) if not x.comercia then return "noTratan" end end,
    marchar = function(_, _, x) if not x.marchable then return "noDisponible" end end,
}
IMPIDE.amenazar = IMPIDE.manosarriba

local function posibilidad(a, g, jugador, x)
    if a.id == "alto" then return LN.Tregua.posibilidadCon(g, jugador) end
    if a.id == "unirse" or a.id == "unirsetodos" then return x[a.id] end
    return nil
end

--- Datos que deciden qué aparece y qué se puede.
local function contexto(g, sit, jugador)
    local x = sit == "calma" and LN.Puente.opciones(g, jugador) or {}
    x.conmigo = LN.Puente.acompanantes(jugador) > 0
    x.armado = LN.Puente.vaArmado(jugador)
    x.rendidos, x.enemigos = g.rendidos > 0, g.enemigos
    return x
end

local function evaluar(a, g, jugador, x)
    local motivo = nil
    if not LN.Puente.tiene(a.parte) then motivo = "noDisponible"
    elseif a.alcance and g.distancia > a.alcance then motivo = a.alcance <= 4 and "acercate" or "lejos"
    elseif IMPIDE[a.id] then motivo = IMPIDE[a.id](g, jugador, x) end
    return { id = a.id, ok = motivo == nil, motivo = motivo, posible = not motivo and LN.Config.valor("MostrarPosibilidades") and posibilidad(a, g, jugador, x) or nil }
end

--- Órdenes para todo tu grupo: las mismas reglas que en el panel.
local function accionesMios(g, jugador)
    local personas, exigir, t = {}, LN.Config.valor("ExigirContacto"), {}
    local conducta = LN.Conducta.delGrupo(jugador)
    for _, p in ipairs(g.presentes) do personas[#personas + 1] = LN.Puente.integrante(p.id, jugador) end
    for _, a in ipairs(LN.Tratos.LISTA) do
        if a.en.mios then
            local e = a.orden and LN.Ordenes.evaluar(LN.Catalogo.porId[a.orden], personas, #personas, exigir) or { ok = true }
            local o = a.orden and LN.Catalogo.porId[a.orden]
            t[#t + 1] = { id = a.id, ok = e.ok, motivo = not e.ok and e.motivo or nil, de = a.de or 1, actual = o ~= nil and o.via == "conducta" and o.kind == conducta }
        end
    end
    return t
end

local function acciones(g, sit, jugador)
    if sit == "mios" then return accionesMios(g, jugador) end
    local t, x = {}, contexto(g, sit, jugador)
    for _, a in ipairs(LN.Tratos.LISTA) do
        if a.en[sit] and (not a.aparece or x[a.aparece]) and #t < LN.Tratos.MAXIMO then t[#t + 1] = evaluar(a, g, jugador, x) end
    end
    return t
end

local function miGrupo(jugador)
    local ids = LN.Puente.miembros()
    if #ids == 0 then return nil end
    local g = { clave = "mios", mios = true, presentes = {}, armados = 0, rendidos = 0, nombre = #ids == 1 and LN.Puente.nombre(ids[1]) or nil }
    for _, id in ipairs(ids) do
        g.presentes[#g.presentes + 1] = { id = id }
        local d = LN.Puente.distanciaA(jugador, id)
        if d and d < (g.distancia or 1e9) then g.distancia = math.floor(d + 0.5) end
    end
    return g
end

--- Primero la gente ajena, luego los tuyos y al final la radio.
local function todos(jugador)
    local t = LN.Puente.contactos(jugador)
    t[#t + 1] = miGrupo(jugador)
    for _, g in ipairs(LN.Puente.contactosRadio(jugador)) do t[#t + 1] = g end
    return t
end

-- Riesgo, de menor a mayor. Cada uno tiene su color en la interfaz.
local RIESGO = { "nadie", "calma", "atencion", "peligro", "critico" }
local CERCA = 12

--- Riesgo de un grupo ajeno, como posición en RIESGO. nosotros: tú y los que te acompañan.
function Encuentros.riesgoGente(g, sit, nosotros)
    if sit == "calma" then return g.nivel == "wary" and 3 or 2 end
    local enPie = #g.presentes - g.rendidos
    if sit ~= "hostil" or enPie < 1 then return 3 end
    return (enPie > nosotros or (g.armados > 0 and g.distancia <= CERCA)) and 5 or 4
end

function Encuentros.riesgoZombis(persiguen, encima)
    if persiguen >= 12 or encima >= 4 then return 5 elseif persiguen >= 5 or encima >= 1 then return 4 end
    return persiguen >= 1 and 3 or 1
end

--- Resumen para la pestaña: el riesgo mayor, qué lo causa, cuántos son y a qué distancia.
function Encuentros.resumen(jugador)
    local r = { riesgo = RIESGO[1], cuantos = 0, zombis = 0, grupo = #LN.Puente.miembros() }
    if r.grupo > 0 and LN.Puente.tiene("conducta") then r.conducta = LN.Conducta.delGrupo(jugador) end
    local peor = 1
    if LN.Config.valor("PestanaZombis") then
        local persiguen, encima = LN.Puente.zombis(jugador)
        r.zombis, peor = persiguen, Encuentros.riesgoZombis(persiguen, encima)
        if peor > 1 then r.causa = "zombis" end
    end
    if LN.Puente.tiene("encuentros") then
        local nosotros = 1 + LN.Puente.acompanantes(jugador)
        for _, g in ipairs(LN.Puente.contactos(jugador)) do
            local sit = situacion(g)
            local n = Encuentros.riesgoGente(g, sit, nosotros)
            r.cuantos = r.cuantos + #g.presentes
            -- A igual riesgo manda la gente: es con quien puedes hacer algo desde aquí.
            if n > peor or (n == peor and r.causa ~= "gente") then
                peor, r.causa, r.situacion, r.distancia = n, "gente", sit, g.distancia
            end
            if not r.distancia then r.distancia = g.distancia end
        end
    end
    r.riesgo = RIESGO[peor]
    return r
end

--- Lo que muestra la ventana: contactos y acciones del elegido (o del primero).
function Encuentros.ver(clave, jugador)
    if not LN.Puente.tiene("encuentros") then return { contactos = {}, motivo = "noDisponible" } end
    local lista, elegido = todos(jugador), nil
    for _, g in ipairs(lista) do if g.clave == clave then elegido = g end end
    elegido = elegido or lista[1]
    local r = { contactos = {}, acciones = {} }
    for _, g in ipairs(lista) do
        local _, quedan = LN.Tregua.estado(g.clave)
        r.contactos[#r.contactos + 1] = {
            clave = g.clave, nombre = g.nombre, distancia = g.distancia, cuantos = #g.presentes, armados = g.armados,
            rendidos = g.rendidos, saqueadores = g.saqueadores, radio = g.radio, nivel = g.nivel, situacion = situacion(g), quedan = quedan,
        }
    end
    if elegido then
        r.elegido = elegido.clave
        r.acciones = acciones(elegido, situacion(elegido), jugador)
    end
    return r
end

-- Ejecución ------------------------------------------------------------------------
-- Cada una devuelve ok y la clave del texto que explica qué esperar (o nil).

local HACER = {}

function HACER.alto(g, jugador) return LN.Tregua.pedir(g, jugador), "alto" end

function HACER.manosarriba(g, jugador)
    LN.Puente.hablar(jugador, LN.T("Voz_jugador_manosarriba"), 20)
    return LN.Puente.exigirRendicion(g)
end
HACER.amenazar = HACER.manosarriba

function HACER.rendirme(_, jugador)
    LN.Puente.hablar(jugador, LN.T("Voz_jugador_rendirme"), 15)
    LN.Puente.gestoJugador(jugador, "surrender")
    return true, "rendirme"
end

function HACER.paz(g, jugador)
    LN.Puente.hablar(jugador, LN.T("Voz_jugador_paz"))
    local si, porque = LN.Puente.pedirPaz(g.portavoz, jugador)
    LN.Puente.decir(g.portavoz, LN.T(si and "Voz_paz_si" or (porque and "Voz_paz_pronto" or "Voz_paz_no")))
    if si then LN.Tregua.terminar(g.clave) end
    return true, si and "pazSi" or "pazNo"
end

function HACER.separarse(g, jugador)
    LN.Puente.hablar(jugador, LN.T("Voz_jugador_separarse"))
    local d = LN.Puente.ponderar(g, jugador)
    local posible = 95 - 45 * (d and d.agresividad or 0.5) - (g.saqueadores and 15 or 0)
    if ZombRand(100) >= posible then
        LN.Puente.decir(g.portavoz, LN.T("Voz_separarse_no"))
        return true, "separarseNo"
    end
    local ids = {}
    for _, p in ipairs(g.presentes) do ids[#ids + 1] = p.id end
    LN.Tregua.alargar(g.clave, 120)
    LN.Puente.retirarse(ids, jugador)
    LN.Puente.decir(g.portavoz, LN.T("Voz_separarse_si"))
    return true, "separarseSi"
end

function HACER.dejarir(g, jugador)
    LN.Puente.hablar(jugador, LN.T("Voz_jugador_dejarir"))
    local ids = LN.Puente.soltar(g)
    if #ids == 0 then return false end
    -- Recogen su arma al irse: sin esta tregua, un enemigo volvería a disparar.
    if g.enemigos and not LN.Tregua.estado(g.clave) then
        local clave = #ids == #g.presentes and g.clave or "l" .. tostring(ids[1])
        LN.Tregua.conceder(clave, ids, 60)
        LN.Puente.retirarse(ids, jugador)
    end
    return true, "dejarir"
end

function HACER.romper(g) return LN.Tregua.romper(g.clave, true), "romper" end

local function alosmios(a, jugador) return LN.Puente.gritar(jugador, a.kind, nil) end

--- Hace una acción con un contacto. Devuelve { ok, motivo, aviso }.
function Encuentros.hacer(idAccion, clave, jugador)
    local a = LN.Tratos.porId[idAccion]
    if not a or not LN.Puente.tiene("encuentros") then return { ok = false, motivo = "noDisponible" } end
    if jugador:isDead() or jugador:isAsleep() then return { ok = false, motivo = "noPuedes" } end
    local g = nil
    for _, uno in ipairs(todos(jugador)) do if uno.clave == clave then g = uno end end
    if not g then return { ok = false, motivo = "ausente" } end
    if a.orden then
        if not g.mios then return { ok = false, motivo = "cambio" } end
        local ids = {}
        for _, p in ipairs(g.presentes) do ids[#ids + 1] = p.id end
        return LN.Ordenes.dar(a.orden, ids, jugador)
    end
    -- La situación pudo cambiar desde que se dibujó la ventana.
    local sit = situacion(g)
    local x = contexto(g, sit, jugador)
    if not a.en[sit] or (a.aparece and not x[a.aparece]) then return { ok = false, motivo = "cambio" } end
    local e = evaluar(a, g, jugador, x)
    if not e.ok then return { ok = false, motivo = e.motivo } end
    local ok, aviso
    if HACER[a.id] then ok, aviso = HACER[a.id](g, jugador)
    elseif a.kind then ok = alosmios(a, jugador)
    elseif a.pregunta then ok = LN.Puente.porRadio(jugador, g.llamada, a.pregunta)
    else ok = LN.Puente.tratar(a.id, g.portavoz, jugador) end
    LN.info("Trato %s con %s: %s", a.id, clave, ok and "hecho" or "no")
    return { ok = ok == true, motivo = not ok and "rechazada" or nil, aviso = aviso }
end

return Encuentros
