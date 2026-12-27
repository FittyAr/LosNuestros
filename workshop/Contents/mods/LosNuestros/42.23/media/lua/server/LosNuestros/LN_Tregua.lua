-- Alto el fuego temporal con un grupo enemigo (máquina de estados).
--
--   pidiendo  Los tuyos bajan las armas; ellos aún no. Es el momento de riesgo.
--   tregua    Nadie dispara. Dura lo que diga el ajuste, o menos si te mienten.
--
-- La rompe apuntarles, golpearles o pedirlo. Romperla tiene consecuencias.
-- El reloj avanza con OnTick, así que la pausa no gasta la tregua.
-- No se guarda con la partida: al cargar, quien era enemigo lo sigue siendo.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteTrato"

local Tregua = {}
LN.Tregua = Tregua

local DECIDIR_MIN, DECIDIR_MAX = 1500, 3500
local AVISAR_APUNTAR, ROMPE_APUNTAR = 500, 2500
local AVISO_FIN = 12000
local ENFADO = 45000              -- tras un no, tiempo hasta poder insistir
local LEJOS = 45
local MEMORIA_HORAS = 168         -- una semana recordando que rompiste tu palabra
local TRAICION_DESDE, TRAICION = 0.6, 25

local reloj, ultimo = 0, nil
local activas = {}   -- [clave] = tregua
local porId = {}     -- [id] = tregua
local negados = {}   -- [clave] = { hasta, veces }
local cuantas = 0

local function voz(id, clave)
    LN.Puente.decir(id, LN.T("Voz_" .. clave .. "_" .. tostring(ZombRand(3) + 1)))
end

--- Cuántas veces rompiste una tregua en la última semana.
function Tregua.faltas()
    local n, hora = 0, getGameTime():getWorldAgeHours()
    for _, h in ipairs(LN.Estado.datos().traiciones) do if hora - h < MEMORIA_HORAS then n = n + 1 end end
    return n
end

--- Probabilidad de 5 a 90 de que acepten. d viene de Puente.ponderar.
function Tregua.posibilidad(d, faltas, insistencias)
    local c = 50
    c = c - 50 * (d.agresividad - 0.5) - 20 * (d.valor - 0.5) + 25 * (d.trato - 0.5)
    -- Quien va perdiendo tiene más motivos para parar.
    c = c + math.max(-20, math.min(20, (d.nosotros - d.ellos) * 7))
    if d.salud < 0.35 then c = c + 25 elseif d.salud < 0.6 then c = c + 12 end
    -- Un enemigo común ayuda a entenderse.
    if d.zombis >= 5 then c = c + 20 elseif d.zombis >= 2 then c = c + 10 end
    c = c + 15 * d.temor + 2 * d.mando
    c = c - 12 * math.min(3, d.muertos) - 20 * math.min(3, faltas) - 10 * math.min(3, insistencias)
    if d.saqueadores then c = c - 15 end
    if d.asalto then c = c - 10 end
    return math.max(5, math.min(90, math.floor(c + 0.5)))
end

local function insistencias(clave)
    local n = negados[clave]
    return n and n.veces or 0
end

function Tregua.posibilidadCon(g, jugador)
    local d = LN.Puente.ponderar(g, jugador)
    return d and Tregua.posibilidad(d, Tregua.faltas(), insistencias(g.clave)) or nil
end

--- "pidiendo", "tregua" o nil, y los segundos que quedan.
function Tregua.estado(clave)
    local t = activas[clave]
    if not t then return nil end
    -- Si te mienten, el tiempo que ves es el que prometieron.
    return t.fase, math.max(0, math.ceil(((t.prometido or t.hasta) - reloj) / 1000))
end

--- Segundos hasta poder volver a pedirla, o nil.
function Tregua.espera(clave)
    local n = negados[clave]
    return n and n.hasta > reloj and math.ceil((n.hasta - reloj) / 1000) or nil
end

local function quitar(t)
    activas[t.clave] = nil
    for _, id in ipairs(t.ids) do if porId[id] == t then porId[id] = nil end end
    cuantas = cuantas - 1
end

local function poner(clave, ids, portavoz, fase, dura)
    if activas[clave] then quitar(activas[clave]) end
    local t = { clave = clave, ids = ids, portavoz = portavoz, fase = fase, hasta = reloj + dura, apunta = 0 }
    activas[clave] = t
    for _, id in ipairs(ids) do porId[id] = t end
    cuantas = cuantas + 1
    return t
end

--- Pide el alto el fuego. La respuesta llega unos segundos después.
function Tregua.pedir(g, jugador)
    if activas[g.clave] then return false end
    local t = poner(g.clave, LN.Puente.miembrosDe(g.clave, g.presentes), g.portavoz, "pidiendo", DECIDIR_MIN + ZombRand(DECIDIR_MAX - DECIDIR_MIN))
    t.posible = Tregua.posibilidadCon(g, jugador) or 5
    t.agresividad = (LN.Puente.ponderar(g, jugador) or {}).agresividad or 0.5
    LN.Puente.hablar(jugador, LN.T("Voz_jugador_alto"), 25)
    return true
end

--- Tregua corta sin preguntar: para quien se rindió y lo dejas ir.
function Tregua.conceder(clave, ids, segundos)
    if #ids > 0 then poner(clave, ids, ids[1], "tregua", segundos * 1000).callada = true end
end

--- Acaba sin rencor: hubo paz.
function Tregua.terminar(clave)
    if activas[clave] then quitar(activas[clave]) end
    negados[clave] = nil
end

function Tregua.alargar(clave, segundos)
    local t = activas[clave]
    if not t then return end
    t.hasta, t.prometido, t.miente, t.avisado = math.max(t.hasta, reloj + segundos * 1000), nil, nil, true
end

--- La tregua se acaba. porTi: la rompiste tú y lo recordarán.
function Tregua.romper(clave, porTi)
    local t = activas[clave]
    if not t then return false end
    quitar(t)
    if porTi and t.fase == "tregua" then
        LN.Puente.traicionados(t.ids)
        table.insert(LN.Estado.datos().traiciones, getGameTime():getWorldAgeHours())
        voz(t.portavoz, "rota")
    end
    negados[clave] = { hasta = reloj + ENFADO, veces = insistencias(clave) + 1 }
    LN.info("Tregua con %s terminada%s", clave, porTi and " por el jugador" or "")
    return true
end

local function resolver(t)
    if ZombRand(100) >= t.posible then
        voz(t.portavoz, "no")
        LN.info("Tregua con %s: no (posibilidad %d)", t.clave, t.posible)
        Tregua.romper(t.clave, false)
        return
    end
    local dura = LN.Config.valor("DuracionTregua") * 1000
    t.fase, t.hasta, t.apunta, t.avisado = "tregua", reloj + dura, 0, nil
    if LN.Config.valor("Traiciones") and t.agresividad >= TRAICION_DESDE and ZombRand(100) < TRAICION then
        t.miente, t.prometido, t.hasta = true, t.hasta, reloj + 8000 + ZombRand(12000)
    end
    voz(t.portavoz, "si")
    LN.info("Tregua con %s: si (posibilidad %d)", t.clave, t.posible)
end

local function vigilar(t, jugador, paso)
    -- Apuntarles: primero avisan y, si insistes, se acabó.
    if LN.Puente.apuntando(jugador, t.ids) then
        local antes = t.apunta
        t.apunta = antes + paso
        if antes < AVISAR_APUNTAR and t.apunta >= AVISAR_APUNTAR then voz(t.portavoz, "baja") end
        if t.apunta >= ROMPE_APUNTAR then return Tregua.romper(t.clave, t.fase == "tregua") end
    else
        t.apunta = math.max(0, t.apunta - paso)
    end
    if t.fase == "pidiendo" then
        if reloj >= t.hasta and t.apunta < AVISAR_APUNTAR then resolver(t) end
        return
    end
    if reloj >= t.hasta then
        if not t.callada then voz(t.portavoz, t.miente and "traicion" or "fin") end
        return Tregua.romper(t.clave, false)
    end
    if not (t.miente or t.avisado or t.callada) and t.hasta - reloj <= AVISO_FIN then
        t.avisado = true
        voz(t.portavoz, "acaba")
    end
    local d = LN.Puente.distanciaA(jugador, t.portavoz)
    if not d then
        -- El portavoz ya no está: habla otro o no queda nadie.
        for _, id in ipairs(t.ids) do
            if LN.Puente.distanciaA(jugador, id) then t.portavoz = id return end
        end
        Tregua.romper(t.clave, false)
    elseif d > LEJOS then
        Tregua.romper(t.clave, false)
    end
end

--- Un paso del reloj. ahora: getTimestampMs().
function Tregua.paso(jugador, ahora)
    local paso = ultimo and math.min(250, math.max(0, ahora - ultimo)) or 0
    ultimo = ahora
    reloj = reloj + paso
    if cuantas == 0 then return end
    if not jugador or jugador:isDead() then return end
    local lista = {}
    for _, t in pairs(activas) do lista[#lista + 1] = t end
    for _, t in ipairs(lista) do vigilar(t, jugador, paso) end
end

--- ¿id no debe atacar? objetivo: id del blanco, o nil si es el jugador.
function Tregua.perdona(id, objetivo)
    if cuantas == 0 then return false end
    local suya = porId[id]
    if suya then
        return suya.fase == "tregua" and (objetivo == nil or LN.Puente.esNuestro(objetivo))
    end
    -- Los nuestros se contienen desde que lo pides.
    return objetivo ~= nil and porId[objetivo] ~= nil and LN.Puente.esNuestro(id)
end

function Tregua.empezar()
    LN.Puente.vigilarTregua(Tregua.perdona, function(id)
        local t = porId[id]
        if t then Tregua.romper(t.clave, true) end
    end)
end

return Tregua
