-- Qué hacen los nuestros cuando llega una horda o el helicóptero. Máquina de dos estados: tranquilo o
-- a cubierto. Se guarda con la partida: si sales en mitad de una horda, al volver recuerdan lo que hacían.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteRefugio"

local Refugio = {}
LN.Refugio = Refugio

local CADA_MS = 2000
local LEJOS = 60        -- El helicóptero te sigue a ti: si estás más lejos de la base, no va con ellos.
local PLANES = { "refugio", "contigo", "defender" } -- Valores de PlanHorda y PlanHelicoptero.
local HORAS = 1 / 60    -- Un minuto del juego.

local zombis, helicoptero = 0, false

local function datos() return LN.Estado.datos().refugio end
local function hora() return getGameTime():getWorldAgeHours() end

function Refugio.activo() return datos().motivo ~= nil end

--- Si está a cubierto (o contigo) por el peligro. Lo consulta la conducta en cada pensamiento.
function Refugio.esta(id)
    local d = datos()
    return d.motivo ~= nil and type(d.gente[tostring(id)]) == "table"
end

--- El motivo y el plan que tocan ahora, o nil si no hay peligro.
local function peligro(jugador)
    local C = LN.Config.valor
    if helicoptero and LN.Puente.enBase(jugador, LEJOS) and PLANES[C("PlanHelicoptero")] ~= "defender" then return "helicoptero", PLANES[C("PlanHelicoptero")] end
    if zombis >= C("HordaDesde") and PLANES[C("PlanHorda")] ~= "defender" then return "horda", PLANES[C("PlanHorda")] end
    return nil
end

-- Pone a cubierto a quien esté en la base y todavía no lo esté.
local function cubrir()
    local d, faltan = datos(), {}
    for _, id in ipairs(LN.Puente.miembros()) do
        if d.gente[tostring(id)] == nil and LN.Puente.puedeRefugiarse(id) then faltan[#faltan + 1] = id end
    end
    if #faltan == 0 then return 0 end
    local ocupados = 0
    for _ in pairs(d.gente) do ocupados = ocupados + 1 end
    local sitios = d.plan == "refugio" and LN.Puente.sitiosRefugio(LN.Estado.datos().lugares.refugio, ocupados + #faltan) or {}
    for i, id in ipairs(faltan) do
        -- Sin sitio bajo techo, mejor contigo que quietos en la calle.
        d.gente[tostring(id)] = LN.Puente.refugiar(id, sitios[ocupados + i] or sitios[#sitios])
    end
    return #faltan
end

local function empezar(motivo, plan)
    local d = datos()
    d.motivo, d.plan, d.calma, d.gente = motivo, plan, nil, {}
    local n = cubrir()
    LN.info("Peligro en la base (%s, %d zombis): %s, %d personas", motivo, zombis, plan, n)
    if n > 0 and motivo ~= "orden" then LN.Diario.anotar("peligro", LN.T("Diario_peligro", LN.T("Refugio_Motivo_" .. motivo))) end
    if n > 0 then LN.Puente.anunciar("peligro", LN.T("Refugio_Aviso_" .. plan, LN.T("Refugio_Motivo_" .. motivo)), true, plan == "refugio" and LN.Avisos.lugar(LN.Estado.datos().lugares.refugio, LN.T("Lugar_Uno_refugio")) or { va = "pagina", pagina = "base/peligro" }) end
    return n
end

--- Todos vuelven a lo que hacían. ignorar: el peligro sigue y no hay que volver a empezar por él.
function Refugio.terminar(ignorar)
    local d = datos()
    if not d.motivo then return false end
    for clave, antes in pairs(d.gente) do
        if type(antes) == "table" then LN.Puente.salirDelRefugio(tonumber(clave) or clave, antes, true) end
    end
    d.motivo, d.plan, d.calma, d.gente, d.ignorar = nil, nil, nil, {}, ignorar and true or nil
    LN.info("Fin del peligro en la base")
    return true
end

--- A cubierto porque lo pides tú: dura hasta que digas que pasó.
function Refugio.pedir()
    if Refugio.activo() then return true end
    return empezar("orden", "refugio") > 0
end

--- Alguien recibe otra orden tuya: deja el refugio y no se le vuelve a meter mientras dure este peligro.
function Refugio.dejar(id)
    local d = datos()
    local antes = d.gente[tostring(id)]
    if d.motivo and type(antes) == "table" then
        LN.Puente.salirDelRefugio(id, antes, true)
        d.gente[tostring(id)] = false
    end
end

function Refugio.paso(jugador)
    if not jugador or jugador:isDead() then return end
    local C = LN.Config.valor
    helicoptero, zombis = LN.Puente.helicoptero(), LN.Puente.zombisEnBase(C("HordaRadio"))
    local d = datos()
    local motivo, plan = peligro(jugador)
    if not d.motivo then
        if not motivo then d.ignorar = nil elseif not d.ignorar then empezar(motivo, plan) end
        return
    end
    if d.motivo == "orden" then cubrir() return end
    -- Se sale cuando quedan pocos, no al bajar de uno en uno del límite: si no, entrarían y saldrían.
    if motivo or zombis * 3 > C("HordaDesde") then
        d.calma = nil
        cubrir()
        return
    end
    d.calma = d.calma or hora()
    if hora() - d.calma >= C("CalmaRefugio") * HORAS then
        Refugio.terminar()
        LN.Puente.anunciar("peligro", LN.T("Refugio_Fin"))
    end
end

--- Para la interfaz.
function Refugio.ver()
    local d, n = datos(), 0
    for _, antes in pairs(d.gente) do if type(antes) == "table" then n = n + 1 end end
    return { motivo = d.motivo, plan = d.plan, gente = n, zombis = zombis, helicoptero = helicoptero, calma = d.calma ~= nil }
end

local proximo = 0
function Refugio.vigilar()
    local ahora = getTimestampMs()
    if ahora < proximo then return end
    proximo = ahora + CADA_MS
    Refugio.paso(getSpecificPlayer(0))
end

return Refugio
