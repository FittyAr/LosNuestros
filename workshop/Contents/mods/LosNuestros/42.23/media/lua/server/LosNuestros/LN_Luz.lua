-- La noche: que lleven linterna, que a oscuras no lo vean todo y que no salgan a pelear donde no se ve.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Medidor"
require "LosNuestros/LN_Refugio"
require "LosNuestros/LN_PuenteLuz"
require "LosNuestros/LN_PuenteTrabajo"

local Luz = {}
LN.Luz = Luz

local CADA_MS, CONTAR_MS = 1000, 10000
local noche, vista, buscar = false, false, false
local proximo, proximaCuenta, cuenta = 0, 0, nil

--- Si es de noche y no lleva una linterna que alumbre.
function Luz.aOscuras(id)
    local tiene = noche and LN.Puente.linterna(id)
    return tiene ~= nil and tiene ~= false and tiene ~= "lista"
end

-- De noche y sin linterna nadie va a buscar pelea a un rincón oscuro de la base.
local function prudencia()
    local puede = noche and LN.Config.valor("PrudenciaNoche")
    local zombis = puede and LN.Puente.zombisJuntoABase() or {}
    for _, id in ipairs(LN.Puente.miembros()) do
        -- A cubierto o en alarma mandan otros; al terminar se revisa.
        if not LN.Refugio.esta(id) and not LN.Puente.enAlarma(id) then
            LN.Puente.prudente(id, #zombis > 0 and Luz.aOscuras(id) and not LN.Puente.leIncumbe(id, zombis))
        end
    end
end

--- Cuántos llevan linterna, cuántos están sin pila y cuántas quedan guardadas.
local function contar()
    local t = { gente = 0, listas = 0, sinPila = 0 }
    for _, id in ipairs(LN.Puente.miembros()) do
        local e = LN.Puente.linterna(id)
        if e == "sinPila" and LN.Puente.cambiarPila(id) then e = "lista" end
        if e == "lista" then LN.Puente.colgarLinterna(id) end
        if e then
            t.gente = t.gente + 1
            if e == "lista" then t.listas = t.listas + 1 elseif e == "sinPila" then t.sinPila = t.sinPila + 1 end
        end
    end
    t.guardadas = LN.Puente.linternasGuardadas()
    return t
end

prudencia, contar = LN.Medidor.envolver("nuestro", "Luz: prudencia", prudencia), LN.Medidor.envolver("nuestro", "Luz: contar", contar)

function Luz.vigilar()
    local ahora = getTimestampMs()
    if ahora < proximo then return end
    proximo = ahora + CADA_MS
    local C = LN.Config.valor
    noche = LN.Puente.esNoche()
    vista, buscar = noche and C("VistaNocturna"), noche and C("BuscarLuz")
    if LN.Puente.tiene("vista") then prudencia() end
    if ahora >= proximaCuenta then
        proximaCuenta = ahora + CONTAR_MS
        cuenta = C("Linternas") and contar() or nil
        LN.Puente.pedirLinternas(cuenta ~= nil and cuenta.gente - cuenta.listas > cuenta.guardadas)
    end
end

--- Cada diez minutos del juego.
function Luz.gastar()
    if not LN.Puente.esNoche() or not LN.Config.valor("GastoPilas") then return end
    for _, id in ipairs(LN.Puente.miembros()) do LN.Puente.gastarPila(id) end
end

--- Para la interfaz: { gente, listas, sinPila, guardadas } o nil si no se pide que las lleven.
function Luz.ver() return LN.Puente.tiene("linternas") and cuenta and LN.copiar(cuenta) or nil end

function Luz.empezar()
    proximo, proximaCuenta, cuenta = 0, 0, nil
    LN.Puente.repartirLinternas(function() return LN.Config.valor("Linternas") end)
    LN.Puente.verSegunLuz(function() return vista end)
    LN.Puente.acercarALuz(function() return buscar end)
end

return Luz
