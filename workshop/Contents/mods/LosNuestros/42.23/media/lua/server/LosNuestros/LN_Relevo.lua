-- Relevo: cuando mueres, seguir la partida como uno de los tuyos.
--   datos = nil | { id, numero, antes }: a quién se releva, el personaje que nació para ello y cómo acabó el anterior.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_Ordenes"
require "LosNuestros/LN_Diario"
require "LosNuestros/LN_PuenteRelevo"

local Relevo = {}
LN.Relevo = Relevo

local ESPERA = 10 -- Fotogramas: el juego y los mods también tocan al personaje recién creado.

local function datos() return LN.Estado.datos() end
local nuevo, fotogramas

--- Con quién se puede seguir, o nil si no estás muerto o no queda nadie.
function Relevo.ver(jugador)
    if not (jugador and jugador:isDead() and LN.Config.valor("Relevo") and LN.Puente.tiene("relevo")) then return nil end
    local t = {}
    for _, p in ipairs(LN.Ordenes.integrantes(jugador)) do if LN.Puente.puedeRelevar(p.id) then t[#t + 1] = p end end
    return #t > 0 and { gente = t } or nil
end

--- Elige a alguien. El personaje lo crea el juego justo después. Devuelve { ok, motivo }.
function Relevo.elegir(id, jugador)
    if not Relevo.ver(jugador) or not LN.Puente.puedeRelevar(id) then return { ok = false, motivo = "noDisponible" } end
    LN.Puente.prepararRelevo(id)
    datos().relevo = { id = id, antes = LN.Puente.despedida(jugador) }
    LN.info("Relevo: sigue como %s (%s)", LN.Puente.nombre(id), tostring(id))
    return { ok = true }
end

--- Al crearse un personaje, también al cargar la partida.
function Relevo.alNacer(jugador)
    local r = datos().relevo
    if not r or not jugador or jugador:isDead() then return end
    local numero = LN.Puente.personaje(jugador)
    if numero == nil then r.numero = LN.Puente.numerarPersonaje(jugador)
    elseif numero ~= r.numero then return end
    nuevo, fotogramas = jugador, 0
end

--- En cada fotograma: cuando el sitio está cargado, pasa a ser esa persona.
function Relevo.avanzar()
    if not nuevo then return end
    fotogramas = fotogramas + 1
    if fotogramas < ESPERA or not nuevo:getCurrentSquare() then return end
    local jugador, r = nuevo, datos().relevo
    nuevo, datos().relevo = nil, nil
    if not r or jugador:isDead() then return end
    local nombre = LN.Puente.nombre(r.id)
    LN.Salidas.olvidar(r.id)
    if not LN.Puente.encarnar(jugador, r.id) then return LN.Puente.anunciar("gente", LN.T("Relevo_Tarde"), true) end
    LN.Diario.relevar(r.id, nombre, r.antes)
    LN.Puente.anunciar("gente", LN.T("Relevo_Hecho", nombre), true)
end

function Relevo.empezar()
    nuevo = nil
    Relevo.alNacer(getSpecificPlayer(0))
end

return Relevo
