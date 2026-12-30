-- Diplomacia: avisa cuando un grupo espera respuesta o cambia de opinión sobre ti, y prepara la página de vecinos.
--   datos = { niveles = { [clave] = nivel }, asuntos = { [id] = true } }

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Busqueda"
require "LosNuestros/LN_PuenteDiplomacia"

local Diplomacia = {}
LN.Diplomacia = Diplomacia

-- Lo que piden, en las categorías de la búsqueda.
local BUSCAR = { food = "comida", water = "bebida", medical = "medicina", ammo = "municion", guns = "armas", melee = "armas", tools = "herramientas", materials = "materiales" }
local URGENTE = { hostile = true, raiders = true }

local function datos() return LN.Estado.datos().diplomacia end

function Diplomacia.ver(jugador)
    if not jugador or not LN.Puente.tiene("diplomacia") then return nil end
    local t = LN.Puente.vecinos(jugador)
    for _, g in ipairs(t) do g.sePuedeBuscar = g.pide ~= nil and BUSCAR[g.pide] ~= nil end
    return t
end

--- Apunta en la lista de búsqueda lo que pide un grupo.
function Diplomacia.buscar(clave, jugador)
    for _, g in ipairs(LN.Puente.vecinos(jugador)) do
        if g.clave == clave and g.pide and BUSCAR[g.pide] then
            local c = "c:" .. BUSCAR[g.pide]
            for _, r in ipairs(LN.Busqueda.lista()) do if r.clave == c and (r.cantidad == 0 or r.cantidad >= g.faltan) then return true end end
            return LN.Busqueda.poner(c, g.faltan)
        end
    end
    return false
end

--- Cada diez minutos.
function Diplomacia.repasar(jugador)
    if not jugador or not LN.Puente.tiene("diplomacia") then return end
    local avisa, niveles, vistos = LN.Config.valor("AvisosDiplomacia"), {}, {}
    for _, g in ipairs(LN.Puente.vecinos(jugador)) do
        local antes = datos().niveles[g.clave]
        niveles[g.clave] = g.nivel
        if antes and antes ~= g.nivel then
            local texto = LN.T("Vecino_Cambio", g.nombre, LN.T("Nivel_" .. g.nivel))
            LN.Diario.anotar("vecino", texto)
            if avisa then LN.Puente.anunciar("vecinos", texto, URGENTE[g.nivel], { va = "pagina", pagina = "comunidad/vecinos" }) end
        end
        for _, a in ipairs(g.asuntos) do
            local id = tostring(a.id)
            vistos[id] = true
            if avisa and a.horas and not datos().asuntos[id] then
                LN.Puente.anunciar("vecinos", LN.T("Vecino_Espera", g.nombre, LN.T("Asunto_" .. a.tipo, a.otro or "", tostring(a.precio or 0)), tostring(a.horas)), true, { va = "pagina", pagina = "comunidad/vecinos" })
            end
        end
    end
    datos().niveles, datos().asuntos = niveles, vistos
end

return Diplomacia
