-- El cursor de construcción del juego, el muro de LOS y sus pruebas.
return function(J)
local M = {}

local function clave(x, y, norte) return x .. "," .. y .. "," .. (norte and "N" or "W") end

function M.mods(L)
    KeybindId, Joypad = { ROTATE_BUILDING = "girar" }, { RBumper = 5, LBumper = 4 }
    J.iluminadas, J.fantasmas = {}, {}
    addAreaHighlightForPlayer = function(n, x1, y1, x2, y2, z, r, g, b, a) assert(n == 0 and a, "faltan datos") J.iluminadas[#J.iluminadas + 1] = { x1, y1, x2, y2, z } end
    IsoSprite = { new = function() local s = {} function s:LoadSingleTexture(n) self.n = n end function s:RenderGhostTileColor(x, y, z, r, g, b, a) assert(a) J.fantasmas[#J.fantasmas + 1] = { self.n, x, y } end return s end }
    ISBuildingObject = {}
    function ISBuildingObject:derive(tipo) local o = { Type = tipo } setmetatable(o, self) self.__index = self return o end
    function ISBuildingObject:init() self.nSprite, self.isLeftDown, self.build, self.canBeBuild = 1, false, false, false end
    function ISBuildingObject:reinit() self.isLeftDown, self.canBeBuild, self.build, self.square = false, false, false, nil end
    function ISBuildingObject:getFloorCursorSprite() local s = IsoSprite.new() s.n = "suelo" return s end
    -- Un fotograma con el ratón en esa casilla, en el orden de DoTileBuilding.
    function J.raton(x, y, pulsado)
        local c = J.cursor if not c then return end
        if pulsado then c.isLeftDown = true c:rotateMouse(x, y) else if c.isLeftDown then c.build = c.canBeBuild end c.isLeftDown = false end
        if (c.isLeftDown or c.build) and c.square then x, y = c.square:getX(), c.square:getY() else c.square = J.casilla(x, y) end
        c.canBeBuild = c:isValid(c.square) c:render(x, y, 0, c.square)
        if c.canBeBuild and c.build then c.build = false c:create(x, y, 0) end
        if c.build then c:reinit() end
    end
    -- Muro de LOS: el borde de un solo rectángulo.
    local W = {} L.Walls = W
    local function mio() L.elMuro = L.elMuro or { gates = {} } return L.elMuro end
    W.get, W.keyOf = function() return L.elMuro end, clave
    W.mayWork, W.need = function() return L.elMuro ~= nil end, function() return L.elMuro and L.elMuro.on and 0.8 or 0 end
    W.setOn, W.setPaused = function(si) mio().on = si end, function(si) mio().paused = si end
    W.report = function() return { paused = L.elMuro.paused, done = 12, total = 60, people = { {} } } end
    W.box = function() local p = L.elMuro and L.elMuro.own and L.elMuro.own[1] if p then return p.x1, p.y1, p.x2, p.y2 end end
    W.setLine = function(x1, y1, x2, y2, sumar)
        local p = { x1 = math.min(x1, x2), y1 = math.min(y1, y2), x2 = math.max(x1, x2), y2 = math.max(y1, y2) }
        if sumar and mio().own then table.insert(mio().own, p) else mio().own, mio().gates = { p }, {} end
        return true
    end
    W.segments = function()
        local t, de, p = {}, {}, L.elMuro and L.elMuro.own and L.elMuro.own[1]
        local function pon(x, y, norte, ix, iy) local s = { key = clave(x, y, norte), x = x, y = y, north = norte, ix = ix, iy = iy } t[#t + 1], de[s.key] = s, s end
        if p then
            for x = p.x1, p.x2 do pon(x, p.y1, true, x, p.y1) pon(x, p.y2 + 1, true, x, p.y2) end
            for y = p.y1, p.y2 do pon(p.x1, y, false, p.x1, y) pon(p.x2 + 1, y, false, p.x2, y) end
        end
        return t, de
    end
    W.toggleGate = function(k) if L.muroHecho then return false, "x" end mio().gates[k] = not mio().gates[k] or nil return true end
end

function M.pruebas(P)
    local prueba, igual, llamadas, L = P.prueba, P.igual, P.llamadas, nil
    local function empieza(que) L = P.L() igual(LN.UI.Marcador.empezar(que), true) return J.cursor, LN.UI.Marcador.cursor.cartel end
    local function clic(x, y) J.raton(x, y) J.raton(x, y, true) J.raton(x, y) end

    prueba("marcar: guardias con direccion, varias seguidas", function()
        P.base() L = P.L() getCore().isKey = function(_, k, t) return k == t end L.datos.puestos = nil local c, v = empieza({ cual = "guardia" })
        J.raton(5, 5) igual(#LN.Lugares.guardia(), 0, "mirar no pone") J.iluminadas = {} J.pintar(v) assert(#J.iluminadas >= 3, "casilla y hacia donde mira")
        clic(5, 5) igual(#LN.Lugares.guardia(), 1) igual(J.cursor, c, "se puede seguir") J.pintar(v)
        J.raton(12, 5) J.raton(12, 5, true) J.raton(14, 7, true) J.raton(14, 7) igual(LN.Lugares.guardia()[2].dir, "SE", "arrastrar gira") igual(LN.Lugares.guardia()[2].x, 12)
        J.raton(20, 5) c:rotateKey("otra") igual(c.dir, nil) c:rotateKey("girar") local dir = c.dir assert(dir) c:rotateKey("girar") assert(c.dir ~= dir) c:onJoypadPressButton(0, {}, Joypad.LBumper) igual(c.dir, dir) clic(20, 5) igual(LN.Lugares.guardia()[3].dir, dir) igual(c.dir, nil)
        clic(20, 5) igual(#LN.Lugares.guardia(), 3, "ahi ya hay uno") igual(LN.UI.Marcador.comprobar(c, J.casilla(20, 5)).motivo, "puestoCerca") J.pintar(v)
        J.mx, J.my = v.x + 5, v.y + 5 clic(30, 5) igual(#LN.Lugares.guardia(), 3, "bajo el cartel no") J.mx, J.my = 0, 0
        J.cursor = nil J.pintar(v) igual(LN.UI.Marcador.cursor, nil, "Esc lo quita el juego") igual(v.visible, false) L.datos.puestos = nil P.fueraBase()
    end)

    prueba("marcar: obras con vista previa y giro", function()
        P.base() L = P.L() L.Auto.isNearBase, L.niveles = function() return true end, {} local lista = LN.Canal.pedir("obras") local o for _, x in ipairs(lista) do if x.id == "estanteria" then o = x end end
        LN.UI.FilasObras.marcar(o) local c = J.cursor J.fantasmas = {} J.raton(9, 3) igual(#J.fantasmas, 3, "el suelo y sus dos piezas") igual(J.fantasmas[3][2], 10)
        c:rotateKey("girar") clic(9, 3) local d = LN.Estado.datos().obras.lista igual(#d, 1) igual(d[1].x, 9) igual(d[1].lado, 2) clic(9, 3) igual(#d, 1) clic(11, 3) igual(#d, 2)
        LN.UI.Marcador.terminar() igual(J.cursor, nil) for i = #d, 1, -1 do table.remove(d, i) end P.fueraBase()
    end)

    prueba("marcar: el muro, de esquina a esquina, y sus puertas", function()
        P.base() L = P.L() L.elMuro = nil local c, v = empieza({ cual = "muro" }) local function muro() return LN.Canal.pedir("base", { parte = "obras" }).obras.muro end
        clic(3, 3) igual(L.elMuro, nil, "un clic no basta") J.raton(3, 3) J.raton(3, 3, true) J.raton(9, 8, true) J.pintar(v) igual(L.elMuro, nil) J.raton(9, 8)
        igual(J.cursor, nil, "con uno se termina") local p = L.elMuro.own[1] igual(p.x2, 9) igual(p.y2, 8) igual(muro().activo, false) igual(muro().propio, true) igual(LN.Canal.pedir("muro", { que = "parar" }), false)
        c, v = empieza({ cual = "puerta" }) clic(6, 5) igual(#LN.Puente.trazoMuro().puntos, 0, "lejos del trazado") clic(6, 3) igual(#LN.Puente.trazoMuro().puntos, 2) J.pintar(v) clic(6, 3) igual(#LN.Puente.trazoMuro().puntos, 0, "otra vez la quita")
        L.muroHecho = true clic(6, 3) igual(LN.UI.Marcador.cursor.salioBien, false) L.muroHecho = nil
        empieza({ cual = "ampliar" }) J.raton(12, 3) J.raton(12, 3, true) J.raton(100, 5, true) J.raton(100, 5) igual(#L.elMuro.own, 1, "demasiado grande") J.raton(12, 3) J.raton(12, 3, true) J.raton(14, 5, true) J.raton(14, 5) igual(#L.elMuro.own, 2)
        igual(LN.Canal.pedir("muro", { que = "empezar" }), true) igual(muro().activo, true) LN.UI.Marcador.terminar() L.elMuro = nil P.fueraBase()
    end)

    prueba("marcar: desde el panel, que vuelve al terminar", function()
        P.base() L = P.L() local p = LN.Panel.instancia if p then p:setVisible(true) end
        empieza({ cual = "refugio" }) if p then igual(p:getIsVisible(), false, "no tapa el escenario") end clic(6, 6) igual(LN.Estado.datos().lugares.refugio.x, 6) igual(J.cursor, nil) if p then igual(p:getIsVisible(), true) end
        for cual, t in pairs(LN.UI.Marcador.TIPO) do assert(cual == "obra" or LN.TO("Marcar_" .. cual), cual) assert(LN.TO("Marcar_Hecho_" .. cual), cual) empieza({ cual = cual, nombre = cual == "obra" and "x" or nil }) J.raton(4, 4) J.pintar(LN.UI.Marcador.cursor.cartel) LN.UI.Marcador.terminar() assert(t.icono) end
        LN.Estado.datos().lugares.refugio = nil P.fueraBase()
    end)
end

--- El cartel mientras se marca, para la captura.
function M.escena(cual)
    LN.UI.Marcador.empezar({ cual = cual or "guardia", id = "estanteria", que = "Shelves", nombre = cual == "obra" and LN.T("Obra_estanteria") or nil })
    J.raton(5, 5) if cual == "muro" then J.raton(5, 5, true) J.raton(12, 11, true) end
    return LN.UI.Marcador.cursor.cartel
end

return M
end
