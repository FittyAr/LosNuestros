-- Montar una base paso a paso: qué está hecho, qué falta y los dos pasos que se resuelven con un botón.
-- Los sitios se marcan sobre el escenario (LN_Marcador); la página es LN_FilasAsistente.

require "LosNuestros/LN_PuenteFundar"
require "LosNuestros/LN_Lugares"
require "LosNuestros/LN_Base"
require "LosNuestros/LN_Ordenes"

local Asistente = {}
LN.Asistente = Asistente

--- { base, almacen, gente, sinCama, guardias, refugio, quema, trabajan, automatico }.
function Asistente.ver()
    local base, almacen = LN.Puente.hayBase()
    local t = {
        base = base, almacen = base and almacen, gente = #LN.Puente.miembros(), sinCama = #LN.Puente.sinCama(), guardias = #LN.Lugares.guardia(),
        refugio = LN.Lugares.sitios("refugio")[1] ~= nil, quema = #LN.Lugares.quema(), trabajan = 0, automatico = LN.Puente.automatico(),
    }
    for _, id in ipairs(LN.Puente.miembros()) do if LN.Puente.trabajaEnBase(id) then t.trabajan = t.trabajan + 1 end end
    return t
end

--- Reparte las camas que haya. Devuelve la frase que lo cuenta y si fue bien.
function Asistente.camas()
    if not LN.Puente.tiene("camas") or not LN.Puente.hayBase() then return false, LN.T("Motivo_sinBase") end
    local dadas = LN.Puente.repartirCamas(true)
    local sin = #LN.Puente.sinCama()
    if sin > 0 then return dadas > 0, LN.T("Asistente_CamasFaltan", tostring(dadas), tostring(sin)) end
    return true, LN.T("Asistente_CamasBien")
end

--- Todo el grupo a trabajar en la base, con el reparto automático en marcha. Devuelve lo mismo que Ordenes.dar.
function Asistente.trabajar(jugador)
    if not LN.Puente.hayBase() then return { ok = false, motivo = "sinBase" } end
    if not LN.Puente.automatico() then LN.Puente.fijarAutomatico(true, jugador) end
    return LN.Ordenes.dar("asignar", LN.Puente.miembros(), jugador)
end

--- Una sola vez: si ya hay gente y no hay base, se ofrece.
function Asistente.repasar()
    local d = LN.Estado.datos().base
    if d.ofrecida or not LN.Config.valor("Asistente") or #LN.Puente.miembros() == 0 or LN.Puente.hayBase() then return end
    d.ofrecida = true
    LN.Puente.anunciar("base", LN.T("Asistente_Aviso"), nil, { va = "pagina", pagina = "asistente" })
end

return Asistente
