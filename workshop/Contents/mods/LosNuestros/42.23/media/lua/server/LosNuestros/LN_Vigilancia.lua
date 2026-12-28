-- Qué debe saberse de cada integrante de un vistazo: los iconos que se dibujan sobre ellos.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Conducta"
require "LosNuestros/LN_PuenteCombate"
require "LosNuestros/LN_Luz"

local Vigilancia = {}
LN.Vigilancia = Vigilancia

local ALCANCE = 35        -- El mismo que las etiquetas con el nombre de Enhanced.
local GRAVE = 0.7         -- Necesidad que ya perjudica mucho.
local CANSANCIO = 0.6     -- El juego avisa del cansancio más tarde que del hambre.
local SALUD_BAJA = 0.45
local MAXIMO = 6

--- De lo más urgente a lo menos. p: copia de Puente.integrante; a: ajustes; arma: clave o nil.
-- sinLuz: es de noche y no lleva linterna. Devuelve { { icono, nivel } }, con nivel "mal", "regular" o "info".
function Vigilancia.de(p, a, arma, conducta, sinLuz)
    local t = {}
    local function pon(icono, nivel) if #t < MAXIMO then t[#t + 1] = { icono = icono, nivel = nivel } end end
    if a.IconosHeridas then
        if p.sangra then pon("sangra", "mal") end
        if p.mordida then pon("mordida", "mal") end
        if p.salud and p.salud < SALUD_BAJA then pon("salud", "mal") end
        if (p.heridas or 0) > 0 and not p.sangra and not p.mordida then pon("herida", "regular") end
    end
    if a.IconosArmas and arma then pon(arma, arma == "sinarma" and "mal" or "regular") end
    if a.IconosArmas and sinLuz and not p.duerme then pon("linternasin", "regular") end
    if a.IconosNecesidades then
        local umbral = a.IconosUmbral / 100
        local function necesidad(icono, v, minimo) if v and v >= minimo then pon(icono, v >= math.max(GRAVE, minimo) and "mal" or "regular") end end
        necesidad("sed", p.sed, umbral)
        necesidad("hambre", p.hambre, umbral)
        necesidad("cansancio", p.cansancio, math.max(umbral, CANSANCIO))
    end
    if p.duerme then pon("duerme", "info") end
    if a.IconosConducta and conducta then pon("conducta" .. conducta, "info") end
    return t
end

--- { ["id"] = iconos } de los que están en el mundo.
function Vigilancia.estados(jugador)
    local a, t = LN.Config.todos(), {}
    if not a.Iconos then return t end
    local conConducta = LN.Puente.tiene("conducta")
    for _, id in ipairs(LN.Puente.miembros()) do
        local ok, p = LN.cada("Leer estado", LN.Puente.integrante, id, jugador)
        if ok and p and p.presente then
            local _, arma = LN.cada("Leer arma", LN.Puente.faltaArma, id)
            t[tostring(id)] = Vigilancia.de(p, a, arma, conConducta and LN.Conducta.de(id) or nil, a.Linternas and LN.Luz.aOscuras(id))
        end
    end
    return t
end

function Vigilancia.posiciones(jugador) return LN.Puente.posiciones(jugador, ALCANCE) end

return Vigilancia
