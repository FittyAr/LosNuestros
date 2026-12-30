-- La vista libre: una cámara como la del juego y sus pruebas.
return function(J)
local M = {}

function M.mods()
    J.teclas, J.camara = {}, { x = 0, y = 0, con = true }
    for i, k in ipairs({ "KEY_LEFT", "KEY_RIGHT", "KEY_UP", "KEY_DOWN", "KEY_HOME" }) do Keyboard[k] = 200 + i end
    for _, k in ipairs({ "FORWARD", "BACKWARD", "LEFT", "RIGHT", "RUN" }) do KeybindId[k] = k end
    isKeyDown = function(k) assert(k, "tecla nula") return J.teclas[k] == true end
    isMouseButtonDown = function(n) return J.central == true and n == 2 end
    isGamePaused = function() return J.pausa == true end
    IsoUtils = IsoUtils or {} IsoUtils.XToScreen = function(x, y, _, n) assert(n == 0) return (x - y) * 64 end IsoUtils.YToScreen = function(x, y, z, n) assert(n == 0) return (x + y) * 32 - z * 192 end
    IsoCamera = {
        setOffX = function(v) assert(v == math.floor(v)) J.camara.x = v end, setOffY = function(v) J.camara.y = v end,
        getOffscreenWidth = function() return 1920 end, getOffscreenHeight = function() return 1080 end, clearCameraCharacter = function() J.camara.con = false end,
    }
    J.jugador.setBlockMovement = function(_, si) J.quieto = si end
end

function M.pruebas(P)
    local prueba, igual, L = P.prueba, P.igual, nil
    local function ajustes() return LN.Canal.pedir("ajustes") end
    local function pasa(ms, tecla) J.teclas = tecla and { [tecla] = true } or {} for _ = 1, ms / 50 do J.reloj = J.reloj + 50 LN.Camara.enMarcha() end J.teclas = {} end
    local function donde() local a, b = (J.camara.x + 960) / 64, (J.camara.y + 540) / 32 return (a + b) / 2, (b - a) / 2 end
    local function cerca(a, b, que) assert(math.abs(a - b) < 0.1, (que or "") .. " esperaba " .. b .. " y hay " .. a) end
    local function empieza()
        P.base() L = P.L() L.elMuro = nil L.Storage.base = function() return { parts = { { x1 = 0, y1 = 0, x2 = 30, y2 = 20 } } } end
        J.jugador.getX, J.jugador.getY = function() return 10 end, function() return 10 end LN.Camara.vigilar(ajustes())
    end
    local function acaba() LN.Camara.cerrar() igual(J.quieto, false) J.jugador.getX, J.jugador.getY = nil, nil P.fueraBase() end

    prueba("vista libre: se mueve por la base y no pasa de ella", function()
        local gx, gy, de = J.jugador.getX, J.jugador.getY, nil empieza() de = L.Storage.base
        igual(LN.Camara.activa(), false) LN.Camara.enMarcha() LN.Camara.alternar() igual(LN.Camara.activa(), true) igual(J.quieto, true, "las teclas son de la vista") pasa(50) local x, y = donde() cerca(x, 10) cerca(y, 10)
        pasa(500, "RIGHT") local x2, y2 = donde() assert(x2 > x and y2 < y, "a la derecha de la pantalla") cerca(x2 - x, y - y2) pasa(500, Keyboard.KEY_LEFT) x2 = donde() cerca(x2, 10, "y vuelta")
        pasa(20000, "BACKWARD") x2, y2 = donde() cerca(x2, 43, "tope") cerca(y2, 33) pasa(40000, "FORWARD") x2, y2 = donde() cerca(x2, -12) cerca(y2, -12)
        J.pausa, J.camara.con = true, true J.camara.x = 0 LN.Camara.siempre() igual(J.camara.con, false, "en pausa el juego no la centra") assert(J.camara.x ~= 0) J.pausa = nil J.camara.con = true LN.Camara.siempre() igual(J.camara.con, true)
        LN.Camara.ir(10, 10) J.central, J.mx, J.my = true, 500, 500 pasa(0) J.reloj = J.reloj + 50 LN.Camara.enMarcha() J.mx = 372 J.reloj = J.reloj + 50 LN.Camara.enMarcha() x2, y2 = donde() cerca(x2, 11, "arrastre") cerca(y2, 9) J.central, J.mx, J.my = nil, 0, 0
        LN.Camara.alternar() igual(LN.Camara.activa(), false) igual(J.quieto, false) acaba() J.jugador.getX, J.jugador.getY = gx, gy
    end)

    prueba("vista libre: vuelve sola si hay peligro y no se abre lejos", function()
        local gx, gy = J.jugador.getX, J.jugador.getY empieza() igual(LN.Camara.abrir(), true) J.persiguen = 2 pasa(1000) igual(LN.Camara.activa(), false) igual(J.quieto, false) J.persiguen = 0
        LN.Config.fijar("CamaraPeligro", false) LN.Camara.vigilar(ajustes()) LN.Camara.abrir() J.persiguen = 2 pasa(1000) igual(LN.Camara.activa(), true) J.persiguen = 0 LN.Config.fijar("CamaraPeligro", true) LN.Camara.vigilar(ajustes())
        local de = J.jugador.getVehicle J.jugador.getVehicle = function() return {} end pasa(500) igual(LN.Camara.activa(), false) local ok, texto = LN.Camara.abrir() igual(ok, false) assert(texto) J.jugador.getVehicle = de
        J.jugador.getX = function() return 69 end ok, texto = LN.Camara.abrir() igual(ok, false) igual(texto, LN.T("Motivo_baseLejos")) igual(LN.Camara.abrir({ marcando = true }), true, "para marcar, alrededor") pasa(30000, "RIGHT") local x = donde() assert(x > 69 and x < 71, "hasta donde hay algo cargado") LN.Camara.cerrar()
        local roto = IsoCamera.setOffX LN.Camara.abrir({ marcando = true }) IsoCamera.setOffX = nil local n = #J.registro pasa(50) igual(LN.Camara.activa(), false, "un fallo la cierra") igual(J.quieto, false) IsoCamera.setOffX = roto for i = #J.registro, n + 1, -1 do table.remove(J.registro, i) end J.reloj = J.reloj + 60000 pasa(50)
        acaba() J.jugador.getX, J.jugador.getY = gx, gy
    end)

    prueba("vista libre: se abre al marcar, con lo nuestro y con lo de los otros mods", function()
        local gx, gy = J.jugador.getX, J.jugador.getY empieza() local a = ajustes() LN.UI.Marcador.empezar({ cual = "quema" }) LN.Camara.vigilar(a) igual(LN.Camara.activa(), true) LN.UI.Marcador.terminar() LN.Camara.vigilar(a) igual(LN.Camara.activa(), false)
        L.BaseTool = { marker = {} } LN.Camara.vigilar(a) igual(LN.Camara.activa(), true) LN.Camara.cerrar() LN.Camara.vigilar(a) igual(LN.Camara.activa(), false, "si la cierras no insiste") L.BaseTool = nil LN.Camara.vigilar(a)
        LN.Camara.abrir() L.Auto.ZonesTab = { marker = {} } LN.Camara.vigilar(a) L.Auto.ZonesTab = nil LN.Camara.vigilar(a) igual(LN.Camara.activa(), true, "abierta a mano, sigue") LN.Camara.cerrar()
        LN.Config.fijar("CamaraAlMarcar", false) LN.UI.Marcador.empezar({ cual = "quema" }) LN.Camara.vigilar(ajustes()) igual(LN.Camara.activa(), false) LN.UI.Marcador.terminar() LN.Config.fijar("CamaraAlMarcar", true) LN.Camara.vigilar(ajustes())
        acaba() J.jugador.getX, J.jugador.getY = gx, gy
    end)

    prueba("vista libre: su barra y la tecla Esc", function()
        local gx, gy = J.jugador.getX, J.jugador.getY empieza() LN.Camara.abrir() local b for i = #J.ventanas, 1, -1 do if J.ventanas[i].Type == "LN_BarraCamara" then b = J.ventanas[i] break end end assert(b)
        J.pintar(b) LN.Camara.ir(20, 15) local ancho = LN.Tema.icono + LN.Tema.margen b:onMouseUp(b.width - ancho * 1.5, 5) pasa(50) local x = donde() cerca(x, 10, "mirar al personaje") b:onMouseUp(20, 5) igual(LN.Camara.activa(), true)
        J.cursor = {} igual(b:isKeyConsumed(Keyboard.KEY_ESCAPE), false, "primero se suelta lo que lleva") b:onKeyRelease(Keyboard.KEY_ESCAPE) igual(LN.Camara.activa(), true) J.cursor = nil b:onKeyRelease(Keyboard.KEY_ESCAPE) igual(LN.Camara.activa(), false)
        LN.Camara.abrir() b = nil acaba() J.jugador.getX, J.jugador.getY = gx, gy
    end)
end

--- La barra, para la captura.
function M.escena()
    local L = LastOnesStanding
    L.Storage.base = function() return { parts = { { x1 = 0, y1 = 0, x2 = 90, y2 = 90 } } } end
    J.trazo("nueve", 300, 0, 1300, 80, 0.29, 0.32, 0.26, 1)
    local puesto local de = ISUIElement.addToUIManager ISUIElement.addToUIManager = function(e) puesto = e return de(e) end
    LN.Piloto.estado = { encendida = true, activa = true, que = "botellas", texto = LN.T("Auto_botellas") }
    assert(LN.Camara.abrir({ marcando = true })) ISUIElement.addToUIManager = de
    J.pintar(puesto)
end

return M
end
