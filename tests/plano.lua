-- El plano de la base y sus pruebas.
return function(J)
local M = {}

-- Una casa de 10 x 8 con un tabique, dos puertas y una ventana.
function J.casita(x, y, b)
    local dentro = x >= 4 and x <= 13 and y >= 3 and y <= 10
    if not b then return dentro end
    if b == "DoorWallN" then return x == 8 and y == 11 elseif b == "DoorWallW" then return x == 9 and y == 6 elseif b == "WindowN" then return (x == 6 or x == 11) and y == 3
    elseif b == "collideN" then return x >= 4 and x <= 13 and (y == 3 or y == 11) elseif b == "collideW" then return y >= 3 and y <= 10 and (x == 4 or x == 9 or x == 14) end
    return false
end

local function monta(L)
    L.partes, J.casa = { { x1 = 0, y1 = 0, x2 = 20, y2 = 15 } }, J.casita
    L.Auto.isNearBase = function() return true end L.datos.puestos = nil
    for _, p in ipairs({ { 2, 2, "NW" }, { 16, 12, "SE" } }) do LN.Puente.ponerPuesto({ x = p[1], y = p[2], z = 0, dir = p[3] }, "Puesto " .. p[1]) end
    LN.Estado.datos().lugares.quema[1], LN.Estado.datos().lugares.refugio = { x = 18, y = 1, z = 0 }, { x = 11, y = 8, z = 0 }
    table.insert(LN.Estado.datos().obras.lista, { n = 7, id = "cama", que = "Wood_Bed", x = 6, y = 8, z = 0, lado = 1, materiales = {}, puesto = { ["Base.Plank"] = 2 } })
    L.elMuro = { own = { { x1 = 0, y1 = 0, x2 = 20, y2 = 15 } }, gates = { ["8,16,N"] = true, ["0,5,W"] = true } }
end
local function desmonta(L)
    local d = LN.Estado.datos() L.partes, J.casa, L.elMuro, L.datos.puestos = nil, nil, nil, nil
    d.lugares.quema, d.lugares.refugio, d.lugares.aparcar = {}, nil, {} for i = #d.obras.lista, 1, -1 do table.remove(d.obras.lista, i) end
    J.mx, J.my = 0, 0
end

function M.pruebas(P)
    local prueba, igual, llamadas, L = P.prueba, P.igual, P.llamadas, nil
    local function planta(z) local r, n = nil, 0 repeat r, n = LN.Canal.pedir("planta", { z = z, nueva = n == 0 }), n + 1 until r or n > 60 return r, n end

    prueba("plano: la casa se lee por trozos y queda en pocas piezas", function()
        P.base() L = P.L() monta(L) local r, n = planta(0) assert(n > 1, "de una vez daria un tiron") assert(n < 10, n)
        igual(#r.suelos, 1) local s = r.suelos[1] igual(s.x1, 4) igual(s.x2, 13) igual(s.y1, 3) igual(s.y2, 10) igual(s.tipo, "dentro") igual(r.visto, true)
        local hay = {} for _, w in ipairs(r.paredes) do hay[w.tipo] = (hay[w.tipo] or 0) + 1 assert(w.x1 == w.x2 or w.y1 == w.y2) end igual(hay.puerta, 2) igual(hay.ventana, 2) igual(hay.pared, 9) assert(LN.Canal.esSimple(r))
        L.partes = { { x1 = 200, y1 = 0, x2 = 210, y2 = 9 } } igual(planta(0).visto, false, "lejos no se ve") L.base = false igual(LN.Canal.pedir("plano"), nil) igual(LN.Canal.pedir("planta", { z = 0 }), nil) L.base = true desmonta(L) P.fueraBase()
    end)

    prueba("plano: mover conserva lo que es de cada cosa", function()
        P.base() L = P.L() monta(L) local d = LN.Estado.datos() local function mueve(cual, n, x, y, probar) return LN.Canal.pedir(cual == "obra" and "obra" or "lugar", { cual = cual, mueve = n, x = x, y = y, z = 0, probar = probar }) end
        L.datos.puestos[1].assignedId, L.datos.puestos[1].mode = 2, "night" igual(mueve("guardia", 1, 3, 2, true).ok, true, "el propio no estorba") igual(L.datos.puestos[1].x, 2, "probar no mueve") igual(mueve("guardia", 1, 16, 13).motivo, "puestoCerca")
        igual(mueve("guardia", 1, 5, 1).ok, true) igual(#L.datos.puestos, 2) local p = L.datos.puestos[2] igual(p.x, 5) igual(p.name, "Puesto 2") igual(p.assignedId, 2) igual(p.mode, "night") igual(p.dir, "NW") igual(LN.Canal.pedir("girarlugar", { n = 2 }), true) igual(p.dir, "N") igual(LN.Canal.pedir("girarlugar", { n = 9 }), false)
        igual(mueve("quema", 1, 17, 2).ok, true, "junto a donde estaba") igual(#d.lugares.quema, 1) igual(d.lugares.quema[1].x, 17) igual(mueve("quema", 4, 1, 1).ok, false) igual(#d.lugares.quema, 1) igual(mueve("refugio", 1, 10, 9).ok, true) igual(d.lugares.refugio.x, 10)
        local vieja = d.obras.lista[1] vieja.fallo, vieja.pausa = "estorba", 99 igual(mueve("obra", 7, 6, 8, true).ok, true) igual(mueve("obra", 7, 7, 8).ok, true) local o = d.obras.lista[1] igual(#d.obras.lista, 1) igual(o.x, 7) igual(o.n, 7) igual(o.fallo, nil) igual(o.puesto["Base.Plank"], 2, "lo llevado cuenta") igual(vieja.quitada, true) igual(mueve("obra", 3, 7, 8).ok, false)
        for i = 1, 5 do d.lugares.aparcar[i] = { x = i * 5, y = 25, z = 0 } end igual(mueve("aparcar", 5, 26, 25).ok, true, "lleno, pero no es uno mas") igual(#d.lugares.aparcar, 5)
        local function muro(x, y, x2, y2, probar) return LN.Canal.pedir("cambiarmuro", { n = 1, x = x, y = y, x2 = x2, y2 = y2, probar = probar }) end
        igual(muro(0, 0, 25, 15, true).ok, true) igual(L.elMuro.own[1].x2, 20) igual(muro(0, 0, 0, 15).motivo, "zonaChica") igual(muro(0, 0, 90, 15).motivo, "zonaGrande") igual(muro(2, 0, 25, 15).ok, true) igual(L.elMuro.own[1].x2, 25) igual(L.elMuro.gates["8,16,N"], true, "esa puerta sigue") igual(L.elMuro.gates["0,5,W"], nil, "esa se quedo sin muro")
        igual(LN.Canal.pedir("cambiarmuro", { n = 4, x = 0, y = 0, x2 = 9, y2 = 9 }).ok, false) desmonta(L) P.fueraBase()
    end)

    prueba("plano: arrastrar, poner, elegir y acercar", function()
        P.base() L = P.L() monta(L) local d, p = LN.Estado.datos(), nil LN.Panel.abrir() p = LN.Panel.instancia p:irA("base/plano") local v = p.plano igual(v.visible, true) igual(p.columna.visible, false)
        local function pinta() for _ = 1, 12 do J.pintar(v) end end local function ve(x, y) J.mx, J.my = v:getAbsoluteX() + x, v:getAbsoluteY() + y end
        local function a(x, y) ve(v:aX(x + 0.5), v:aY(y + 0.5)) end local function baja() v:onMouseDown(J.mx - v:getAbsoluteX(), J.my - v:getAbsoluteY()) end local function mueve(x, y) a(x, y) v:onMouseMove(1, 1) pinta() end
        local function pulsa(id) pinta() for _, b in ipairs(v.botones) do if b.id == id then ve(b.x + 3, b.y + 3) baja() v:onMouseUp() return true end end return false end
        pinta() assert(v.planta) igual(#v.datos.sitios, 5) igual(v.z, 0) a(18, 1) baja() v:onMouseUp() igual(v:elegido().cual, "quema") igual(d.lugares.quema[1].x, 18, "un clic solo elige") pinta() igual(pulsa("girar"), false, "una pila no se gira")
        baja() a(18, 1) baja() mueve(12, 1) igual(d.lugares.quema[1].x, 18, "hasta soltar") v:onMouseUp() igual(d.lugares.quema[1].x, 12) a(12, 1) baja() mueve(13, 1) v:onMouseUpOutside() igual(d.lugares.quema[1].x, 12, "fuera no se suelta")
        a(12, 1) baja() v:onMouseUp() J.llamadas = {} igual(pulsa("senalar"), true) igual(#llamadas("flecha"), 1) igual(pulsa("quitar"), true) igual(#d.lugares.quema, 0) igual(v:elegido(), nil)
        a(2, 2) baja() v:onMouseUp() igual(pulsa("girar"), true) igual(L.datos.puestos[1].dir, "N") a(6, 8) baja() v:onMouseUp() igual(v:elegido().cual, "obra") igual(pulsa("girar"), true) igual(d.obras.lista[1].lado, 2)
        ve(v:aX(21), v:aY(6)) baja() mueve(24, 6) v:onMouseUp() igual(L.elMuro.own[1].x2, 24, "el borde del muro") igual(L.elMuro.own[1].y2, 15)
        for _, f in ipairs(v:filas({ irA = function() end })) do if f.icono == "aparcar" then f.pulsar() end end igual(v.modo, "aparcar") pinta() mueve(3, 13) igual(#d.lugares.aparcar, 0) baja() v:onMouseUp() igual(#d.lugares.aparcar, 1) igual(d.lugares.aparcar[1].y, 13) igual(v.modo, "aparcar", "se puede seguir") v:onRightMouseDown() igual(v.modo, nil)
        v:ponerModo("puerta") mueve(12, 15) baja() v:onMouseUp() igual(L.elMuro.gates["12,16,N"], true) v:ponerModo("puerta")
        pulsa("ajustar") local ox, esc = v.ox, v.esc a(10, 7) v:onMouseWheel(-1) assert(v.esc > esc) local cx = v:casilla(J.mx - v:getAbsoluteX(), J.my - v:getAbsoluteY()) igual(cx, 10, "acerca donde esta el raton") pinta() a(8, 13) baja() v:arrastrar() ve(J.mx - v:getAbsoluteX() + 40, J.my - v:getAbsoluteY()) v:onMouseMove(1, 1) v:onMouseUp() assert(v.ox < ox + 20) igual(pulsa("ajustar"), true) igual(v.esc, esc)
        igual(pulsa("subir"), true) igual(v.z, 1) pinta() a(2, 2) baja() v:onMouseUp() igual(v:elegido(), nil, "lo de otra planta no se toca") igual(pulsa("bajar"), true) igual(v.z, 0)
        L.base = false p:actualizar() pinta() L.base = true p:irA("base/lugares") igual(v.visible, false) igual(p.columna.visible, true) p:setVisible(false) desmonta(L) P.fueraBase()
    end)

    prueba("plano: barato, que se ve todo el rato", function()
        P.base() L = P.L() monta(L) local r = P.coste(function() LN.Canal.pedir("plano") end) assert(r <= 75, "plano: " .. r) -- Con una casilla siempre igual: crear las del simulador costaría más que leerlas.
        local una, celda = { getRoom = function() end, has = function() return false end }, getCell getCell = function() return { getGridSquare = function() return una end } end local ok, c = pcall(P.coste, function() LN.Canal.pedir("planta", { z = 0, nueva = true }) end) getCell = celda assert(ok, c) assert(c <= 900, "un trozo de planta: " .. c) desmonta(L) P.fueraBase()
    end)
end

--- Para la captura: base plano.
function M.escena(p, L)
    J.jugador.getX, J.jugador.getY = function() return 10 end, function() return 13 end for i, x in ipairs({ 6, 12, 15, 1 }) do local n = L.Bodies.byId[i] or {} n.getX, n.getY = function() return x + 0.5 end, function() return 5.5 end end
    monta(L) L.base = true p:irA("base/plano") for _ = 1, 12 do J.pintar(p.plano) end
    p.plano.cual = "guardia1"
end

return M
end
