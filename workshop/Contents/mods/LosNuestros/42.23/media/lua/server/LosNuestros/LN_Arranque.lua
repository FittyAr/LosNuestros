-- Arranque de la partida y servicios que puede pedir la interfaz.

require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Dependencias"
require "LosNuestros/LN_Ordenes"

local revision = nil

local function revisar()
    local lista, grave = LN.Dependencias.revisar()
    local juego = LN.Dependencias.juego()
    LN.Dependencias.registrar(lista)
    if juego.estado == "nueva" then LN.aviso("Project Zomboid %s es posterior a la version probada", juego.version) end
    revision = { lista = lista, grave = grave, juego = juego, unJugador = LN.Puente.unJugador(), rotas = {} }
    if LN.Puente.unJugador() then
        LN.Puente.revisarContrato()
        revision.rotas = LN.Puente.partesRotas()
    else
        LN.aviso("Multijugador: el mod queda desactivado")
    end
    revision.listo = LN.Puente.listo()
    for _, r in ipairs(lista) do if r.estado == "falta" then revision.listo = false end end
    return revision
end

local function listo() return (revision or revisar()).listo end

local C = LN.Canal
C.atender("dependencias", function() return revision or revisar() end)
C.atender("listo", listo)
C.atender("ajustes", function() return LN.Config.todos() end)
C.atender("ajuste", function(d) return LN.Config.fijar(d.id, d.valor) end)
C.atender("restablecer", function() return LN.Config.restablecer() end)
C.atender("panel", function(d, jugador)
    if not jugador or not listo() then return nil end
    return LN.Ordenes.panel(d.ids, jugador)
end)
C.atender("orden", function(d, jugador)
    if not listo() then return { ok = false, motivo = "noDisponible" } end
    return LN.Ordenes.dar(d.orden, d.ids, jugador)
end)

Events.OnGameStart.Add(function()
    LN.info("Los Nuestros %s", LN.VERSION)
    LN.intentar("Revisar dependencias", revisar)
    if listo() then
        LN.Puente.ruedas(function() return LN.Config.valor("OcultarRuedas") end)
    end
end)
