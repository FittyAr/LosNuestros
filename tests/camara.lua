-- La vista libre: una cámara como la del juego y sus pruebas.
return function(J)
local M = {}

function M.mods()
    J.teclas, J.camara = {}, { x = 0, y = 0 }
    for i, k in ipairs({ "KEY_LEFT", "KEY_RIGHT", "KEY_UP", "KEY_DOWN", "KEY_HOME", "KEY_PRIOR", "KEY_NEXT" }) do Keyboard[k] = 200 + i end
    for _, k in ipairs({ "FORWARD", "BACKWARD", "LEFT", "RIGHT", "RUN", "BRAKE" }) do KeybindId[k] = k end
    isKeyDown = function(k) assert(k, "tecla nula") return J.teclas[k] == true end
    isMouseButtonDown = function(n) return J.central == true and n == 2 end
    isGamePaused = function() return J.pausa == true end
    IsoUtils = IsoUtils or {} IsoUtils.XToScreen = function(x, y, _, n) assert(n == 0) return (x - y) * 64 end IsoUtils.YToScreen = function(x, y, z, n) assert(n == 0) return (x + y) * 32 - z * 192 end
    IsoCamera = {
        setOffX = function(v) assert(v == math.floor(v)) J.camara.x = v end, setOffY = function(v) J.camara.y = v end,
        getOffX = function() return J.camara.x end, getOffY = function() return J.camara.y end,
        getOffscreenWidth = function() return 1920 end, getOffscreenHeight = function() return 1080 end,
    }
    J.jugador.setBlockMovement = function(_, si) J.quieto = si end
end

-- Un dibujo como el del juego: al empezar, Core.StartFrame centra la cámara en el personaje, esté donde esté.
function J.dibujar(sinCentrar)
    local j = J.jugador
    if sinCentrar then J.camara.x, J.camara.y = sinCentrar[1], sinCentrar[2] else J.camara.x = (j:getX() - j:getY()) * 64 - 960 J.camara.y = (j:getX() + j:getY()) * 32 - j:getZ() * 192 - 540 - 56 end
    J.dibujado = { x = j:getX(), y = j:getY(), z = j:getZ() }
    J.emitir("OnPostRender")
end

function M.pruebas(P)
    local prueba, igual, L = P.prueba, P.igual, nil
    local function ajustes() return LN.Canal.pedir("ajustes") end
    local pega
    local function pasa(ms, tecla) J.teclas = tecla and { [tecla] = true } or {} for _ = 1, ms / 50 do J.reloj = J.reloj + 50 LN.Camara.enMarcha() J.dibujar(pega) end J.teclas = {} end
    local function donde() local a, b = (J.camara.x + 960) / 64, (J.camara.y + 540 + 56) / 32 return (a + b) / 2, (b - a) / 2 end
    local function cerca(a, b, que) assert(math.abs(a - b) < 0.1, (que or "") .. " esperaba " .. b .. " y hay " .. a) end
    local j, p, antes, normal = J.jugador, nil, nil, nil
    local function pon(n, f) if antes[n] == nil then antes[n] = rawget(j, n) or false end j[n] = f end
    local function vale() igual(p.x, normal.x) igual(p.y, normal.y) igual(p.z, normal.z) igual(p.lz, normal.lz) igual(p.nx, normal.nx) igual(p.alfa, 1) igual(p.sq, normal.sq) end
    local function esta(x, y, z) p = { x = x, y = y, z = z or 0, nx = x, ny = y, lz = z or 0, alfa = 1, meta = 1, sq = getCell():getGridSquare(math.floor(x), math.floor(y), z or 0) } normal = {} for k, v in pairs(p) do normal[k] = v end end
    local function empieza(x, y)
        P.base() L = P.L() L.elMuro = nil L.Storage.base = function() return { parts = { { x1 = 0, y1 = 0, x2 = 30, y2 = 20 } } } end
        antes = {} esta(x or 10, y or 10)
        for n, k in pairs({ X = "x", Y = "y", Z = "z", NextX = "nx", NextY = "ny", LastZ = "lz" }) do pon("get" .. n, function() return p[k] end) pon("set" .. n, function(_, v) p[k] = v if k == "z" then p.lz = v elseif k == "x" then p.nx = v elseif k == "y" then p.ny = v end end) end
        pon("getAlpha", function(_, i) igual(i, 0) return p.alfa end) pon("getTargetAlpha", function() return p.meta end) pon("setAlpha", function(_, _, v) p.alfa = v end) pon("setTargetAlpha", function(_, _, v) p.meta = v end) pon("setAlphaAndTarget", function(_, _, v) p.alfa, p.meta = v, v end)
        pon("getCurrentSquare", function() return p.sq end) pon("setCurrent", function(_, v) p.sq = v end)
        LN.Camara.vigilar(ajustes())
    end
    local function acaba() LN.Camara.cerrar() igual(J.quieto, false) for n, f in pairs(antes) do j[n] = f or nil end P.fueraBase() end
    local function barra() for i = #J.ventanas, 1, -1 do if J.ventanas[i].Type == "LN_BarraCamara" then return J.ventanas[i] end end end

    prueba("vista libre: se mueve por la base y no pasa de ella", function()
        local de empieza() de = L.Storage.base
        igual(LN.Camara.activa(), false) LN.Camara.enMarcha() LN.Camara.alternar() igual(LN.Camara.activa(), true) igual(J.quieto, true, "las teclas son de la vista") pasa(50) local x, y = donde() cerca(x, 10) cerca(y, 10)
        pasa(500, "RIGHT") local x2, y2 = donde() assert(x2 > x and y2 < y, "a la derecha de la pantalla") cerca(x2 - x, y - y2) pasa(500, Keyboard.KEY_LEFT) x2 = donde() cerca(x2, 10, "y vuelta")
        pasa(20000, "BACKWARD") x2, y2 = donde() cerca(x2, 43, "tope") cerca(y2, 33) pasa(40000, "FORWARD") x2, y2 = donde() cerca(x2, -12) cerca(y2, -12)
        vale() J.pausa = true LN.Camara.siempre() J.dibujar() x2, y2 = donde() cerca(x2, -12, "en pausa igual") vale() J.pausa = nil LN.Camara.siempre() vale()
        LN.Camara.ir(10, 10) J.central, J.mx, J.my = true, 500, 500 J.reloj = J.reloj + 50 LN.Camara.enMarcha() J.dibujar() J.mx = 372 J.reloj = J.reloj + 50 LN.Camara.enMarcha() J.dibujar() x2, y2 = donde() cerca(x2, 11, "arrastre") cerca(y2, 9) J.central, J.mx, J.my = nil, 0, 0
        LN.Camara.alternar() igual(LN.Camara.activa(), false) igual(J.quieto, false) acaba()
    end)

    prueba("vista libre: vuelve sola si hay peligro y no se abre lejos", function()
        empieza() igual(LN.Camara.abrir(), true) J.persiguen = 2 pasa(1000) igual(LN.Camara.activa(), false) igual(J.quieto, false) J.persiguen = 0
        LN.Config.fijar("CamaraPeligro", false) LN.Camara.vigilar(ajustes()) LN.Camara.abrir() J.persiguen = 2 pasa(1000) igual(LN.Camara.activa(), true) J.persiguen = 0 LN.Config.fijar("CamaraPeligro", true) LN.Camara.vigilar(ajustes())
        local de = J.jugador.getVehicle J.jugador.getVehicle = function() return {} end pasa(500) igual(LN.Camara.activa(), false) local ok, texto = LN.Camara.abrir() igual(ok, false) assert(texto) J.jugador.getVehicle = de
        esta(69, 10) ok, texto = LN.Camara.abrir() igual(ok, false) igual(texto, LN.T("Motivo_baseLejos")) igual(LN.Camara.abrir({ marcando = true }), true, "para marcar, alrededor") pasa(30000, "RIGHT") local x = donde() assert(x > 69 and x < 71, "hasta donde hay algo cargado") LN.Camara.cerrar()
        local roto = IsoCamera.setOffX LN.Camara.abrir({ marcando = true }) LN.Camara.ir(60, 12) IsoCamera.setOffX = nil local n = #J.registro pasa(50) igual(LN.Camara.activa(), false, "un fallo la cierra") igual(J.quieto, false) IsoCamera.setOffX = roto for i = #J.registro, n + 1, -1 do table.remove(J.registro, i) end J.reloj = J.reloj + 60000 pasa(50)
        acaba()
    end)

    prueba("vista libre: se abre al marcar, con lo nuestro y con lo de los otros mods", function()
        empieza() local a = ajustes() LN.UI.Marcador.empezar({ cual = "quema" }) LN.Camara.vigilar(a) igual(LN.Camara.activa(), true) LN.UI.Marcador.terminar() LN.Camara.vigilar(a) igual(LN.Camara.activa(), false)
        L.BaseTool = { marker = {} } LN.Camara.vigilar(a) igual(LN.Camara.activa(), true) LN.Camara.cerrar() LN.Camara.vigilar(a) igual(LN.Camara.activa(), false, "si la cierras no insiste") L.BaseTool = nil LN.Camara.vigilar(a)
        LN.Camara.abrir() L.Auto.ZonesTab = { marker = {} } LN.Camara.vigilar(a) L.Auto.ZonesTab = nil LN.Camara.vigilar(a) igual(LN.Camara.activa(), true, "abierta a mano, sigue") LN.Camara.cerrar()
        LN.Config.fijar("CamaraAlMarcar", false) LN.UI.Marcador.empezar({ cual = "quema" }) LN.Camara.vigilar(ajustes()) igual(LN.Camara.activa(), false) LN.UI.Marcador.terminar() LN.Config.fijar("CamaraAlMarcar", true) LN.Camara.vigilar(ajustes())
        acaba()
    end)

    prueba("vista libre: otro piso solo mientras se dibuja", function()
        local de = getCell empieza()
        local casas = {} local function casilla(x, y, z)
            if z < 0 or z > 1 or z == 1 and (x < 14 or x > 18 or y < 8 or y > 12) then return nil end
            local k = x .. " " .. y .. " " .. z casas[k] = casas[k] or { getObjects = function() return J.lista({}) end, getWorldObjects = function() return J.lista({}) end, getX = function() return x end, getY = function() return y end, getZ = function() return z end, getFloor = function() return {} end, getBuilding = function() return x >= 20 and "casa" or nil end, isOutside = function() return true end } return casas[k]
        end
        getCell = function() local c = de() return setmetatable({ getGridSquare = function(_, x, y, z) return casilla(x, y, z) end }, { __index = c }) end
        esta(10.4, 10.6) p.lz, normal.lz = 0.2, 0.2 igual(p.sq, casilla(10, 10, 0))
        assert(LN.Camara.abrir()) pasa(50) vale() igual(LN.Camara.planta(), 0) igual(LN.Camara.cambiarPiso(-1), false) igual(LN.Camara.cambiarPiso(1), true) igual(LN.Camara.planta(), 1) igual(LN.Camara.cambiarPiso(1), false, "no hay más arriba")
        J.reloj = J.reloj + 50 J.emitir("OnTick") igual(p.z, 1, "al dibujar está arriba") igual(p.sq, casilla(14, 8, 1), "desde donde hay suelo") igual(p.x, 10.4, "pero mirando al mismo punto") igual(p.alfa, 0, "y no se ve") J.emitir("OnPostRender") vale() igual(LN.Camara.escondido().z, 0)
        J.eventos.OnTick[#J.eventos.OnTick + 1] = function() end J.emitir("OnPostRender") igual(J.eventos.OnTick[#J.eventos.OnTick], LN.Camara.enMarcha, "siempre el último") J.reloj = J.reloj + 50 J.emitir("OnTick") J.emitir("OnTickEvenPaused") vale() table.remove(J.eventos.OnTick, #J.eventos.OnTick - 1)
        igual(LN.Camara.enPiso(function(a) return a, j:getZ() end, 7), 7) local _, z = LN.Camara.enPiso(function() return 1, j:getZ() end) igual(z, 1, "las herramientas marcan arriba") vale() igual((pcall(LN.Camara.enPiso, function() error("aviso de prueba") end)), false) vale()
        j:setBlockMovement(false) J.emitir("OnPlayerUpdate", j) igual(J.quieto, true, "otro mod no le devuelve las teclas")
        local dio de2 = DoTileBuilding LN.Camara.cerrar() DoTileBuilding = function(_, _, x, y, zz) dio = { x, y, zz } end Events.OnDoTileBuilding_Keyboard.Add(DoTileBuilding) LN.Camara.abrir() LN.Camara.cambiarPiso(1) J.emitir("OnDoTileBuilding_Keyboard", {}, true, 1, 1, 0) igual(dio[3], 1, "se construye en el piso que se mira") igual(#J.eventos.OnDoTileBuilding_Keyboard, 1)
        LN.Camara.cambiarPiso(-1) J.emitir("OnDoTileBuilding_Keyboard", {}, true, 1, 2, 0) igual(dio[2], 2) igual(dio[3], 0) LN.Camara.ir(22, 10) J.reloj = J.reloj + 50 J.emitir("OnTick") igual(p.x, 22) igual(p.sq, casilla(22, 10, 0), "para ver dentro de otro edificio") LN.Camara.cerrar() vale() igual(J.eventos.OnDoTileBuilding_Keyboard[1], DoTileBuilding) igual(#J.eventos.OnPostRender, 0)
        J.eventos.OnDoTileBuilding_Keyboard[1] = nil DoTileBuilding = de2 getCell = de acaba()
    end)

    prueba("vista libre: enseña los grifos de debajo", function()
        empieza() local de, mueble = L.eachSquare, ISWorldObjectContextMenu
        local function o(piped, puesto, nombre) return { getProperties = function() return { has = function(_, f) return piped and f == IsoFlagType.waterPiped end } end, hasModData = function() return false end, getUsesExternalWaterSource = function() return puesto end, nombre = nombre } end
        ISWorldObjectContextMenu = setmetatable({ getMoveableDisplayName = function(x) return x.nombre end }, { __index = mueble }) IsoFlagType.waterPiped = IsoFlagType.waterPiped or "waterPiped"
        L.eachSquare = function(_, fn) for _, q in ipairs({ { 5, 5, o(true, false, "lavabo") }, { 9, 9, o(true, true, "ducha") }, { 5, 6, o(false, false, "mesa") } }) do fn({ getX = function() return q[1] end, getY = function() return q[2] end, getZ = function() return 0 end, getObjects = function() return { size = function() return 1 end, get = function() return q[3] end } end }) end end
        J.reloj = J.reloj + 60000 local t = LN.Canal.pedir("tomas") igual(#t, 2) igual(t[1].nombre, "lavabo") igual(t[2].conectada, true) igual(LN.Puente.alcanza(6, 6, 1), 1, "también desde al lado") igual(LN.Puente.alcanza(7, 6, 1), 0) igual(LN.Puente.alcanza(5, 5, 0), 0)
        L.eachSquare, ISWorldObjectContextMenu = de, mueble J.reloj = J.reloj + 60000 acaba()
    end)

    prueba("vista libre: con ella quieta se mueve el personaje", function()
        empieza() LN.Camara.alternar() local b = assert(barra()) local ancho = LN.Tema.icono + LN.Tema.margen pasa(500, "RIGHT") igual(LN.Camara.libre(), true) assert(J.dibujado.x > 10) assert(LN.Camara.escondido(), "se señala dónde está")
        b:onMouseUp(b.width - ancho * 2.5, 5) igual(LN.Camara.libre(), false) igual(LN.Camara.activa(), true, "la barra sigue") igual(J.quieto, false) J.pintar(b)
        esta(12, 11) pasa(500, "RIGHT") igual(J.dibujado.x, 12, "la cámara lo sigue") igual(LN.Camara.escondido(), nil) j:setBlockMovement(false) J.emitir("OnPlayerUpdate", j) igual(J.quieto, false, "no se le quitan las teclas")
        J.persiguen = 2 pasa(1000) igual(LN.Camara.activa(), true, "ya lo llevas tú") J.persiguen = 0
        b:onMouseUp(b.width - ancho * 2.5, 5) igual(J.quieto, true) pasa(500, "LEFT") assert(J.dibujado.x < 12) vale() b:onMouseUp(b.width - ancho * 1.5, 5) esta(13, 11) pasa(50) igual(J.dibujado.x, 13, "centrada lo sigue")
        LN.Camara.soltar(false) LN.Camara.ir(20, 15) LN.Camara.cerrar() LN.Camara.alternar() igual(LN.Camara.libre(), true, "la tecla la abre suelta") acaba()
    end)

    prueba("vista libre: al recuperar las teclas no da un paso", function()
        empieza() local de = #J.eventos.OnPlayerUpdate LN.Camara.alternar() J.teclas = { FORWARD = true } LN.Camara.cerrar() igual(LN.Camara.activa(), false) igual(J.quieto, true, "podría caerse de un techo") j:setBlockMovement(false) J.emitir("OnPlayerUpdate", j) igual(J.quieto, true)
        J.teclas = {} J.emitir("OnPlayerUpdate", j) igual(J.quieto, false, "al soltarla") J.teclas = { FORWARD = true } J.emitir("OnPlayerUpdate", j) igual(J.quieto, false, "y ya anda") igual(#J.eventos.OnPlayerUpdate, de)
        LN.Camara.alternar() LN.Camara.soltar(false) igual(J.quieto, true) LN.Camara.soltar(true) J.teclas = {} J.emitir("OnPlayerUpdate", j) igual(J.quieto, true, "vuelve a ser de la cámara") acaba()
    end)

    prueba("vista libre: si la cámara no obedece, el personaje no se queda clavado", function()
        empieza() LN.Camara.alternar() local n = #J.registro pega = { -960, 44 } pasa(300, "RIGHT") igual(J.quieto, true) pasa(4000, "RIGHT") pega = nil igual(LN.Camara.libre(), false) J.emitir("OnPlayerUpdate", j) igual(J.quieto, false) igual(LN.Camara.activa(), true) vale()
        assert(#J.registro > n, "queda escrito") for i = #J.registro, n + 1, -1 do table.remove(J.registro, i) end LN.Camara.soltar(true) acaba()
    end)

    prueba("vista libre: su barra y la tecla Esc", function()
        empieza() LN.Camara.abrir() local b = assert(barra())
        J.pintar(b) LN.Camara.ir(20, 15) local ancho = LN.Tema.icono + LN.Tema.margen b:onMouseUp(b.width - ancho * 1.5, 5) pasa(50) local x = donde() cerca(x, 10, "mirar al personaje") b:onMouseUp(20, 5) igual(LN.Camara.activa(), true)
        J.cursor = {} igual(b:isKeyConsumed(Keyboard.KEY_ESCAPE), false, "primero se suelta lo que lleva") b:onKeyRelease(Keyboard.KEY_ESCAPE) igual(LN.Camara.activa(), true) J.cursor = nil b:onKeyRelease(Keyboard.KEY_ESCAPE) igual(LN.Camara.activa(), false)
        LN.Camara.abrir() acaba()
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
