-- Tu personaje conduce solo hasta la base o hasta un punto del mapa. Se pide con clic derecho en el vehículo: va hasta él,
-- sube, espera a quienes te siguen y arranca. Cualquier mando del vehículo te lo devuelve al momento. No se guarda: al cargar la partida conduces tú.
--   viaje = { conductor, clave, modelo, nombre, cocheId, fase, desde, limpio, intentos, meta, tramo, a, dicho, marca }   a: el punto elegido; nil, la base
--   marca = { x, y, pasos }: dónde estaba cuando avanzó por última vez, y las veces que se miró desde entonces
-- Fases: "subiendo", "esperando" (a los pasajeros y a que sueltes las teclas) y "conduciendo".

require "LosNuestros/LN_PuenteConductor"
require "LosNuestros/LN_PuenteDestino"
require "LosNuestros/LN_Lugares"
require "LosNuestros/LN_Bitacora"

local Conductor = {}
LN.Conductor = Conductor

local PACIENCIA_MS, EMPIEZA_MS = 60000, 1500 -- Lo que puede tardar en subir, y cuándo se mira si dejó de intentarlo.
local LIMPIOS = 2       -- Pasos sin tocar los mandos antes de cederlos: lo que esté pulsado entonces se quedaría pulsado.
local CADA_MS = 1000
local CALLA_MS, REPITE_MS = 1500, 6000 -- Cuándo dice qué está esperando y cada cuánto lo repite.
local AVANZA = 25       -- Con estas casillas recorridas, los intentos vuelven a empezar.
local QUIETO = 40       -- Pasos de CADA_MS sin avanzar antes de volver a empezar. LOS ya intentó salir por su cuenta.
local LLEGA = 30        -- A esta distancia de la meta ya ha llegado.
local INTENTOS = 3
local viaje, proximo = nil, 0

local function decir(clave, bien, ...)
    local texto, yo = LN.T(clave, ...), getSpecificPlayer(0)
    if bien then HaloTextHelper.addGoodText(yo, texto) else HaloTextHelper.addBadText(yo, texto) end
end

-- Deja de conducir sin que lo pidas: se dice, queda en los avisos y en el registro de viajes.
local function rendirse(v, clave)
    viaje = nil
    LN.Puente.soltarVolante()
    LN.Bitacora.fallo(v, clave)
    LN.Puente.anunciar("salida", LN.T("Conductor_Fin", LN.T("Conductor_Fin_" .. clave)), true)
end

-- Mientras algo impide salir se dice qué es: en silencio parece que no funciona.
local function esperar(v, ahora, clave, ...)
    if v.espera ~= clave then v.espera, v.dicho = clave, ahora - REPITE_MS + CALLA_MS end
    if ahora - v.dicho < REPITE_MS then return end
    v.dicho = ahora
    decir("Conductor_Espera_" .. clave, true, ...)
end

local function otraVez(v, ahora) v.fase, v.limpio, v.desde, v.marca = "esperando", 0, ahora, nil end

local function destino(v)
    if v.a then return v.a end
    local b = LN.Puente.puntoBase()
    return b and LN.Lugares.dondeDejarlo(v, b.x, b.y)
end

--- Lo que enseña el menú: { conduciendo, mapa } | { base, motivo, mapa, motivoMapa } | nil si no viene a cuento.
-- base: si se puede pedir ir a ella, que no se está ya allí. mapa: si hay dónde elegir otro punto.
function Conductor.menu(cocheId, jugador)
    local mapa = LN.Puente.hayMapa()
    if viaje then return viaje.cocheId == cocheId and { conduciendo = true, mapa = mapa } or nil end
    local v, b = LN.Puente.cochePorId(cocheId), LN.Puente.puntoBase()
    if not v then return nil end
    local t = { base = b ~= nil and not LN.Puente.juntoABase(v.x, v.y), mapa = mapa }
    if t.base then t.motivo = LN.Puente.impideConducir(cocheId, jugador, b.x, b.y) end
    if mapa then t.motivoMapa = LN.Puente.impideConducir(cocheId, jugador, v.x, v.y) end
    return (t.base or mapa) and t or nil
end

--- a: { x, y }, un punto del mapa; nil, la base. Si ya conduce ese vehículo, cambia de destino sin parar.
function Conductor.ir(cocheId, jugador, a)
    local b = a or LN.Puente.puntoBase()
    if not b then return { ok = false, motivo = "sinBase" } end
    local motivo = LN.Puente.impideConducir(cocheId, jugador, b.x, b.y)
    local v = viaje
    if v and v.cocheId == cocheId and v.fase == "conduciendo" then
        if motivo then return { ok = false, motivo = motivo } end
        v.a, v.intentos = a, 1
        v.meta = destino(v) or v.meta
        LN.Puente.conducir(v, v.meta.x, v.meta.y)
        decir("Conductor_Cambia", true)
        return { ok = true }
    end
    Conductor.parar()
    if motivo then return { ok = false, motivo = motivo } end
    viaje = LN.Puente.irAlVolante(cocheId, jugador)
    viaje.fase, viaje.desde, viaje.limpio, viaje.intentos, viaje.a = "subiendo", getTimestampMs(), 0, 0, a
    -- El camino se busca mientras sube.
    local m = destino(viaje)
    if m then LN.Puente.guiar(viaje, m.x, m.y) end
    LN.info("Tu personaje conduce a %s en %s", a and a.x .. "," .. a.y or "la base", viaje.modelo)
    return { ok = true }
end

--- Abre el mapa para elegir a dónde ir. La ruta se ve antes de salir.
function Conductor.elegir(cocheId, jugador)
    return LN.Puente.elegirDestino(cocheId, jugador, function(a)
        local r = Conductor.ir(cocheId, jugador, a)
        if not r.ok then decir("Motivo_" .. r.motivo, false) end
    end)
end

--- Devuelve si estaba conduciendo o a punto.
function Conductor.parar()
    if not viaje then return false end
    viaje = nil
    LN.Puente.soltarVolante()
    return true
end

local function alTerminar(v, ok, motivo)
    if viaje ~= v then return end
    LN.info("Fin de tu trayecto: %s", tostring(motivo))
    local en, m = LN.Puente.cocheEn(v), v.meta
    if en and (IsoUtils.DistanceTo(en.x, en.y, m.x, m.y) <= LLEGA or (not v.a and LN.Puente.juntoABase(en.x, en.y))) then
        viaje = nil
        return decir(v.a and "Conductor_LlegaPunto" or "Conductor_Llega", true)
    end
    -- Acabó un tramo antes de pedir el siguiente, o LOS se rindió: desde cero busca otra salida.
    local clave = LN.Puente.porqueParo(motivo)
    if (ok or clave == "atascado") and v.intentos < INTENTOS then return otraVez(v, getTimestampMs()) end
    rendirse(v, clave)
end

local function subiendo(v, jugador, ahora)
    if LN.Puente.yaAlVolante(v, jugador) then
        v.fase, v.desde = "esperando", ahora
        return
    end
    local pasa = ahora - v.desde
    if pasa > PACIENCIA_MS or (pasa > EMPIEZA_MS and not LN.Puente.haciendoAlgo(jugador)) then
        rendirse(v, "noSube")
    end
end

local function esperando(v, jugador, ahora)
    if not LN.Puente.yaAlVolante(v, jugador) then
        Conductor.parar()
        return decir("Conductor_Tuyo", true)
    end
    v.meta = destino(v)
    if not v.meta then return rendirse(v, "sinBase") end
    -- Se busca también mientras espera a lo demás.
    local camino = LN.Puente.guiar(v, v.meta.x, v.meta.y)
    v.limpio = LN.Puente.mandosPulsados(jugador) and 0 or v.limpio + 1
    if v.limpio == 0 then return esperar(v, ahora, "mandos") end
    if v.limpio < LIMPIOS then return end
    if LN.Puente.haciendoAlgo(jugador) then return esperar(v, ahora, "algo") end
    local falta = v.intentos == 0 and ahora - v.desde < LN.Config.valor("EsperaSubir") * 1000 and LN.Puente.faltaSubir(v)
    if falta then return esperar(v, ahora, "gente", falta) end
    if not camino then return esperar(v, ahora, "ruta") end
    if LN.Puente.sinCamino(v, v.meta.x, v.meta.y) then return rendirse(v, "sinCamino") end
    v.fase, v.intentos = "conduciendo", v.intentos + 1
    if not LN.Puente.tomarVolante(v, jugador, v.meta.x, v.meta.y, function(ok, motivo) alTerminar(v, ok, motivo) end) then
        return rendirse(v, "otro")
    end
    if v.intentos == 1 then decir(v.a and "Conductor_SalePunto" or "Conductor_Sale", true) end
end

local function conduciendo(v, jugador, ahora)
    local porque = LN.Puente.debeSoltar(v, jugador)
    if porque then
        Conductor.parar()
        if jugador:isDead() then return end
        if porque == "tuyo" then return decir("Conductor_Tuyo", true) end
        return rendirse(v, "sinGasolina")
    end
    if ahora < proximo then return end
    proximo = ahora + CADA_MS
    v.meta = destino(v) or v.meta
    LN.Puente.seguirTramo(v, v.meta.x, v.meta.y)
    if LN.Puente.buscaPaso() then esperar(v, ahora, "paso") else v.espera = nil end
    local en, m = LN.Puente.cocheEn(v), v.marca
    if not en then return end
    if not m or IsoUtils.DistanceTo(m.x, m.y, en.x, en.y) >= AVANZA then
        if m then v.intentos = 1 end
        v.marca = { x = en.x, y = en.y, pasos = 0 }
        return
    end
    m.pasos = m.pasos + 1
    if m.pasos > QUIETO then
        if v.intentos >= INTENTOS then return rendirse(v, "atascado") end
        LN.Puente.soltarVolante()
        otraVez(v, ahora)
    end
end

--- En cada instante, solo mientras conduce.
function Conductor.paso(ahora)
    if not viaje then return end
    local jugador = getSpecificPlayer(0)
    if not jugador then return end
    if viaje.fase == "conduciendo" then return conduciendo(viaje, jugador, ahora) end
    if jugador:isDead() then return Conductor.parar() end
    if viaje.fase == "subiendo" then subiendo(viaje, jugador, ahora) else esperando(viaje, jugador, ahora) end
end

function Conductor.empezar()
    viaje, proximo = nil, 0
    LN.Puente.soltarVolante()
end

return Conductor
