-- La ventana flotante de avisos y sus pruebas.
return function(J)
local M = {}

local function ajustes() return LN.Canal.pedir("ajustes") end
local function ver() LN.VentanaAvisos.vigilar(ajustes()) local v = LN.VentanaAvisos.instancia J.mx, J.my = -50, -50 return v end
-- Un fotograma con el cursor en ese punto de la pantalla.
local function raton(v, x, y) J.mx, J.my = x, y J.pintar(v) if v.barra:getIsVisible() then J.pintar(v.barra) end end

function M.pruebas(P)
    local prueba, igual, llamadas = P.prueba, P.igual, P.llamadas
    local function limpia() LN.Estado.datos().avisos = {} J.hora = 100 J.llamadas = {} end

    prueba("avisos: van a la ventana y solo lo urgente sobre el personaje", function()
        P.base() LN.Config.fijar("AvisosSobre", 2) limpia() LN.Puente.anunciar("base", "uno") igual(#llamadas("halo"), 0) LN.Puente.anunciar("peligro", "horda", true) igual(#llamadas("halo"), 1)
        LN.Config.fijar("AvisosSobre", 1) LN.Puente.anunciar("peligro", "otra", true) igual(#llamadas("halo"), 1) LN.Config.fijar("VentanaAvisos", false) LN.Puente.anunciar("base", "dos") igual(#llamadas("halo"), 2, "sin ventana, sobre el personaje")
        LN.Config.fijar("VentanaAvisos", true) LN.Config.fijar("AvisosSobre", 2) local t = LN.Canal.pedir("avisos") assert(LN.Canal.esSimple(t)) igual(#t, 4) igual(t[1].texto, "dos") igual(t[3].tipo, "peligro") igual(t[3].urgente, true)
        J.hora = 130 igual(#LN.Canal.pedir("avisos"), 0, "los de ayer se quitan") LN.Config.fijar("AvisosHoras", 0) igual(#LN.Canal.pedir("avisos"), 4) LN.Config.fijar("AvisosHoras", 24)
        limpia() LN.Diario.anotar("caida", "Ana ha muerto") LN.Diario.anotar("obra", "nada") igual(#LN.Canal.pedir("avisos"), 1) limpia() P.fueraBase()
    end)

    prueba("avisos: la ventana no estorba y se mueve por su barra", function()
        P.base() limpia() local v = ver() igual(v:getIsVisible(), true) igual(rawget(LN.VentanaAvisos, "onMouseDown"), nil, "los clics la atraviesan") J.pintar(v)
        local alto, pie = v.height, v.y + v.height LN.Puente.anunciar("base", string.rep("palabra ", 40)) ver() J.pintar(v) assert(v.height > alto and #v.filas[1].lineas == 3) igual(v.y + v.height, pie, "crece hacia arriba")
        igual(v.barra:getIsVisible(), false) raton(v, v.x + 5, v.y + 5) igual(v.barra:getIsVisible(), true) igual(v.barra.y + v.barra.height, v.y)
        J.apunta = true raton(v, v.x + 5, v.y + 5) igual(v.barra:getIsVisible(), false, "apuntando no sale") J.apunta = nil raton(v, v.x + 5, v.y + 5)
        local b = v.barra local x, y = v.x, v.y J.mx, J.my = b.x + 5, b.y + 5 b:onMouseDown(5, 5) J.mx, J.my = J.mx + 300, 60 b:onMouseMove() igual(v.x, x + 300) assert(v.y < y) b:onMouseUp() igual(v.abajo, false) local arriba = v.y LN.Puente.anunciar("base", "corto") ver() igual(v.y, arriba, "arriba crece hacia abajo")
        local d = {} v:SaveLayout("", d) v.x0, v.borde, v.abajo = 0, 0, true v:RestoreLayout("", d) ver() igual(v.x, x + 300) igual(v.y, arriba)
        local function boton(n) raton(v, v.x + 5, v.y + 5) raton(v, b.x + b.width - (n - 0.5) * (LN.Tema.icono + LN.Tema.margen), b.y + 5) b:onMouseDown(0, 0) igual(b.pulsada, false) b:onMouseUp() end
        boton(3) igual(LN.Config.valor("AvisosFijar"), true) raton(v, v.x + 5, v.y + 5) igual(b:getIsVisible(), false, "fijada") LN.Config.fijar("AvisosFijar", false) ver()
        boton(1) igual(LN.Config.valor("VentanaAvisos"), false) igual(v:getIsVisible(), false) LN.Config.fijar("VentanaAvisos", true) LN.VentanaAvisos.vigilar(nil) igual(v:getIsVisible(), false) J.mx, J.my = 0, 0 limpia() P.fueraBase()
    end)

    prueba("avisos: los errores del mod, solo si se pide", function()
        P.base() limpia() local antes = #J.registro LN.error("aviso de prueba 1") igual(#LN.Canal.pedir("avisos"), 0) LN.Config.fijar("ErroresEnAvisos", true) LN.Config.depurar() LN.error("aviso de %s 2", "prueba") local t = LN.Canal.pedir("avisos") igual(#t, 1) igual(t[1].tipo, "fallo") igual(t[1].texto, "aviso de prueba 2")
        local de = LN.Avisos.anotar LN.Avisos.anotar = function() LN.error("aviso de prueba 3") end LN.error("aviso de prueba 4") LN.Avisos.anotar = de assert(LN.alFallar) LN.Config.fijar("ErroresEnAvisos", false) LN.Config.depurar() igual(LN.alFallar, nil) assert(#J.registro > antes) limpia() J.hora = nil P.fueraBase()
    end)
end

--- Para la captura.
function M.escena(que)
    LN.Estado.datos().avisos = {} J.hora = 90 LN.Puente.anunciar("vecinos", "Los del puente esperan respuesta: piden comida") J.hora = 97 LN.Puente.anunciar("gente", "Ana se acostó: estaba agotada")
    J.hora = 98.6 LN.Puente.anunciar("base", "Ana cocinó 4 raciones: están en la mesa") LN.Puente.anunciar("base", "Ana cocinó 4 raciones: están en la mesa") J.hora = 99.6 LN.Puente.anunciar("salida", "Beto sale a buscar medicina porque quedan menos de las que pide la reserva de la base") J.hora = 100 LN.Puente.anunciar("peligro", "Se acerca una horda: a cubierto", true)
    local v = ver() if que then raton(v, v.x + 5, v.y + 5) J.pintar(v.barra) end
    return v
end

return M
end
