-- El generador de la base: que no le falte gasolina, que se encienda y que dé luz a toda la base, no solo a lo que tiene cerca.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteGenerador"
require "LosNuestros/LN_PuenteKnox"

local Generador = {}
LN.Generador = Generador

local REPASO_MS = 2000      -- Cada cuánto se comprueba y se renueva: el juego puede haberlo borrado al cargar una zona.
local COBRO = 1 / 6         -- Horas entre cobros de lo que gasta lo lejano.
local MAXIMO = 24           -- Horas que se cobran de una vez como mucho.
local POCA = 40

local proxima, vez, dando, zonas, clave, cobrado = 0, nil, nil, nil, nil, nil

local function hora() return getGameTime():getWorldAgeHours() end

local function claveDe(z)
    local t = {}
    for i, p in ipairs(z) do t[i] = p.x1 .. "," .. p.y1 .. "," .. p.x2 .. "," .. p.y2 end
    return table.concat(t, ";")
end

local function apagar(cambia)
    if cambia then LN.Puente.envejecerFrio() end
    if zonas then LN.Puente.repartirCorriente(zonas, false) end
    if cambia then LN.Puente.avisarCorriente() end
    dando = false
end

local function cobrar(g)
    local ahora = hora()
    local horas = math.min(MAXIMO, ahora - (cobrado or ahora))
    if cobrado and horas < COBRO then return end
    cobrado = ahora
    local gasto = horas > 0 and LN.Puente.consumoLejano() * horas or 0
    if gasto > 0 then LN.Puente.gastarGenerador(g, gasto) end
end

--- En cada fotograma.
function Generador.vigilar()
    local ahora = getTimestampMs()
    if not LN.Puente.hayBase() then
        if dando then apagar(true) end
        LN.Puente.olvidarGenerador()
        dando, zonas, clave = nil, nil, nil
        return
    end
    local v = LN.Puente.mirarGenerador(ahora)
    if not v or ahora < proxima then return end
    proxima = ahora + REPASO_MS
    local nueva = v.vez ~= vez
    vez = v.vez
    if nueva then LN.Puente.vigilarGeneradorKnox() end
    if nueva and LN.Config.valor("GeneradorEncender") then LN.Puente.recordarSecos() end
    local z = LN.Puente.zonasBase()
    local k = claveDe(z)
    if k ~= clave then
        if dando then apagar(true) end
        zonas, clave = z, k
    end
    local uno = LN.Config.valor("LuzTodaBase") and LN.Config.valor("UnSoloGenerador")
    local g = LN.Config.valor("LuzTodaBase") and LN.Puente.generadorEnMarcha()
    if g then
        local empieza = dando ~= true
        if empieza then
            LN.Puente.envejecerFrio()
            cobrado = nil
            LN.info("Generador: luz en toda la base")
        end
        LN.Puente.repartirCorriente(zonas, true)
        if empieza or nueva then LN.Puente.avisarCorriente() end
        dando = true
        cobrar(g)
        local apagados = uno and LN.Puente.dejarUnGenerador(g) or 0
        if apagados > 0 then
            LN.info("Generador: sobraban %d encendidos", apagados)
            LN.Puente.anunciar("base", LN.T("Generador_Sobra", tostring(apagados + 1)), nil, { va = "pagina", pagina = "base/estado" })
        end
    elseif dando and v.parcial and #LN.Puente.generadores() == 0 and LN.Config.valor("LuzTodaBase") then
        return -- Está lejos, sin cargar: sigue como estaba.
    elseif dando ~= false or nueva then
        if uno and nueva and LN.Config.valor("GeneradorEncender") and LN.Puente.usarReserva() then LN.info("Generador: toca encender el de reserva") end
        apagar(dando == true)
    end
end

--- { lista = { { parte, encendido, conectado, roto, techo } }, toda, litros, poca }, o nil si todavía no se sabe.
function Generador.ver()
    if not vez or not LN.Puente.tiene("generador") or not LN.Puente.hayBase() then return nil end
    local t = { lista = LN.Puente.generadores(), toda = dando == true, litros = LN.Puente.mirarGenerador(0).litros, poca = nil }
    for _, g in ipairs(t.lista) do if g.conectado and not g.roto and not g.reserva and g.parte < POCA then t.poca = math.min(t.poca or 100, g.parte) end end
    return t
end

function Generador.empezar()
    proxima, vez, dando, zonas, clave, cobrado = 0, nil, nil, nil, nil, nil
    LN.Puente.olvidarGenerador()
    LN.Puente.vigilarGenerador()
    LN.Puente.vigilarGeneradorKnox()
end

return Generador
