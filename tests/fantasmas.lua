-- Las siluetas y los iconos sobre el escenario, y sus pruebas.
return function(J)
local M = {}

function M.mods(L)
    Core = Core or {} Core.getTileScale = function() return 2 end getCore().getZoom = function() return J.zoom or 1 end
    screenToIsoX, screenToIsoY = function(_, x) return (x - 960) / 64 end, function(_, _, y, z) return (y - 540 + z * 96) / 32 end
    L.Walls.GATE = { key = "LogGate" }
    L.Walls.gateOf = function(k)
        local _, de = L.Walls.segments() local s, g = de[k], L.elMuro.gates if g[k] then return k end
        for _, o in pairs(de) do if g[o.key] and s.north == o.north and (s.north and s.y == o.y and s.x == o.x + 1 or not s.north and s.x == o.x and s.y == o.y + 1) then return o.key end end
    end
    L.Walls.stateOf = function(s) return L.tramos and L.tramos[s.key] or "todo" end
end

function M.pruebas(P)
    local prueba, igual, L = P.prueba, P.igual, nil
    local function pinta() J.siluetas, J.pintado = {}, {} J.reloj = J.reloj + 3000 LN.Fantasmas.dibujar() return J.siluetas end
    local function ajustes() LN.Fantasmas.vigilar(LN.Canal.pedir("ajustes")) end

    prueba("fantasmas: una obra se ve hasta que esta hecha", function()
        P.base() L = P.L() L.niveles, L.Auto.isNearBase = {}, function() return true end L.elMuro, L.datos.puestos = nil, nil local d = LN.Estado.datos().obras ajustes() igual(#pinta(), 0)
        igual(LN.Canal.pedir("obra", { id = "estanteria", x = 5, y = 3, z = 0, lado = 1 }).ok, true) local s = pinta() igual(#s, 2, "sus dos piezas") igual(s[1].x, 960 + 5 * 64 - 64) igual(s[1].y, 540 + 3 * 32 - 192) igual(s[1].escala, 1)
        J.zoom = 2 igual(pinta()[1].escala, 0.5) igual(J.siluetas[1].x, 960 + 5 * 64 - 32) J.zoom = nil
        local o = d.lista[1] igual(LN.Trazas.ver().piezas[1].estado, "espera") for _, m in ipairs(o.materiales) do if m[1] ~= "Base.Hammer" then o.puesto[m[1]] = m[2] / 2 end end igual(LN.Trazas.ver().piezas[1].hecho, 0.5) igual(LN.Trazas.ver().piezas[1].estado, "enMarcha")
        o.pausa = getGameTime():getWorldAgeHours() + 3 igual(LN.Trazas.ver().piezas[1].estado, "fallo") o.pausa = nil o.z = 1 igual(#pinta(), 0, "en otra planta no") o.z = 0 o.x = 300 igual(#pinta(), 0, "ni lejos") o.x = 5
        LN.Config.fijar("FantasmasObras", false) igual(#pinta(), 0) LN.Config.fijar("FantasmasObras", true) igual(#pinta(), 2) LN.Obras.terminar(o, 1, true) igual(#d.lista, 0) igual(#pinta(), 0, "construida, ya no") P.fueraBase()
    end)

    prueba("fantasmas: el muro, tramo a tramo", function()
        P.base() L = P.L() L.elMuro = nil ajustes() LN.Canal.pedir("trazarmuro", { x = 3, y = 3, z = 0, x2 = 6, y2 = 5 }) igual(#LN.Trazas.ver().piezas, 14, "el borde de 4 por 3") local n = #pinta() assert(n > 0)
        LN.Canal.pedir("puertamuro", { x = 4, y = 3, z = 0 }) local t = LN.Trazas.ver().piezas igual(#t, 13, "la puerta ocupa dos") local puertas = 0 for _, p in ipairs(t) do if p.que == "LogGate" then puertas = puertas + 1 end end igual(puertas, 1)
        L.tramos = { ["6,3,N"] = "built", ["3,3,W"] = "going", ["3,4,W"] = "house" } igual(#LN.Trazas.ver().piezas, 13, "se mira por trozos") LN.Puente.seguirTramos() t = LN.Trazas.ver().piezas igual(#t, 11) for _, p in ipairs(t) do if p.x == 3 and p.y == 3 and p.lado == 1 then igual(p.estado, "enMarcha") end end
        L.tramos, L.elMuro = nil, nil igual(#pinta(), 0) P.fueraBase()
    end)

    prueba("fantasmas: un icono en cada sitio, con su nombre", function()
        P.base() L = P.L() L.elMuro, L.datos.puestos = nil, nil L.Auto.isNearBase = function() return true end ajustes() local antes = #LN.Trazas.ver().sitios igual(LN.Canal.pedir("lugar", { cual = "aparcar", x = 7, y = 4, z = 0 }).ok, true) igual(#LN.Trazas.ver().sitios, antes + 1)
        local function iconos() local n = 0 J.trazo = function(que) if que == "imagen" then n = n + 1 end end pinta() J.trazo = nil return n end local con = iconos() assert(con > 0) local s = LN.Trazas.ver().sitios[1] J.mx, J.my = 960 + 7.5 * 64, 540 + 4.5 * 32 - LN.Tema.icono pinta() local leido = false for _, x in ipairs(J.pintado) do leido = leido or x == s.nombre end igual(leido, true, "con el raton encima, su nombre") J.mx, J.my = 0, 0
        local p = LN.Panel.instancia if p then p:setVisible(false) end LN.Config.fijar("SitiosEscenario", 2) ajustes() igual(iconos(), 0) LN.UI.Marcador.empezar({ cual = "quema" }) assert(iconos() > 0, "mientras se marca, si") LN.UI.Marcador.terminar()
        LN.Config.fijar("SitiosEscenario", 3) ajustes() igual(#LN.Trazas.ver().sitios, 0) LN.Config.fijar("SitiosEscenario", 1) ajustes() LN.Estado.datos().lugares.aparcar = nil P.fueraBase()
    end)

    prueba("fantasmas: cada pieza cae donde dice el juego, y solo se eligen otra vez si algo cambia", function()
        P.base() L = P.L() L.elMuro = nil ajustes() LN.Canal.pedir("trazarmuro", { x = 3, y = 3, z = 0, x2 = 6, y2 = 5 })
        local ax, ay, sx, sy, tex = isoToScreenX, isoToScreenY, screenToIsoX, screenToIsoY, getTexture local cx, cy, n = 4, 4, 0
        -- La vista del juego: x e y se cruzan, y cada respuesta sale redondeada.
        local function r(v) return math.floor(v * 32 + 0.5) / 32 end
        isoToScreenX, isoToScreenY = function(_, x, y) return r(900.3 + (x - y) * 42.7) end, function(_, x, y, z) return r(200.1 + (x + y) * 21.35 - z * 128.1) end
        screenToIsoX, screenToIsoY = function() return cx end, function() return cy end getTexture = function(k) n = n + 1 return tex(k) end
        local s = pinta() local m = #s assert(m > 5) local c, vistos = 2, {} for _, p in ipairs(s) do vistos[math.floor(p.x + 0.5) .. "," .. math.floor(p.y + 0.5)] = true end
        igual(vistos[math.floor(isoToScreenX(0, 3, 3) - 32 * c + 0.5) .. "," .. math.floor(isoToScreenY(0, 3, 3, 0) - 96 * c + 0.5)], true)
        igual(vistos[math.floor(isoToScreenX(0, 6, 3) - 32 * c + 0.5) .. "," .. math.floor(isoToScreenY(0, 6, 3, 0) - 96 * c + 0.5)], true)
        -- Sin datos nuevos ni mover la vista no se busca nada.
        n = 0 J.siluetas = {} J.reloj = J.reloj + 600 LN.Fantasmas.dibujar() igual(n, 0) igual(#J.siluetas, m) cx = 5 J.reloj = J.reloj + 600 LN.Fantasmas.dibujar() igual(n, 0, "un paso no cambia nada")
        cx = 9 J.reloj = J.reloj + 600 LN.Fantasmas.dibujar() assert(n > 0, "la vista se fue") n = 0 LN.Fantasmas.refrescar() LN.Fantasmas.dibujar() assert(n > 0, "algo cambió")
        isoToScreenX, isoToScreenY, screenToIsoX, screenToIsoY, getTexture = ax, ay, sx, sy, tex L.elMuro = nil pinta() P.fueraBase()
    end)
end

--- El escenario con lo encargado, para la captura: las siluetas salen como cajas del color que les toca.
function M.escena(L)
    isoToScreenX, isoToScreenY = function(_, x, y) return 700 + (x - y) * 64 end, function(_, x, y, z) return 120 + (x + y) * 32 - z * 192 end
    screenToIsoX, screenToIsoY = function() return 5 end, function() return 5 end
    J.trazo("nueve", 0, 0, 1300, 760, 0.29, 0.32, 0.26, 1)
    L.niveles, L.Auto.isNearBase, L.elMuro = {}, function() return true end, nil
    J.jugador.getX, J.jugador.getY = function() return 5 end, function() return 5 end
    LN.Canal.pedir("trazarmuro", { x = 1, y = 1, z = 0, x2 = 9, y2 = 9 }) LN.Canal.pedir("puertamuro", { x = 4, y = 1, z = 0 }) L.tramos = { ["6,1,N"] = "going", ["7,1,N"] = "blocked", ["1,4,W"] = "built" }
    LN.Canal.pedir("obra", { id = "estanteria", x = 5, y = 5, z = 0, lado = 1 }) local o = LN.Estado.datos().obras.lista[1] o.puesto["Base.Plank"] = 3
    LN.Canal.pedir("lugar", { cual = "guardia", x = 3, y = 6, z = 0, dir = "SE" }) LN.Canal.pedir("lugar", { cual = "aparcar", x = 8, y = 3, z = 0 }) LN.Canal.pedir("lugar", { cual = "quema", x = 8, y = 8, z = 0 })
    J.mx, J.my = isoToScreenX(0, 5.5, 5.5), isoToScreenY(0, 5.5, 5.5, 0) - LN.Tema.icono
    LN.Fantasmas.vigilar(LN.Canal.pedir("ajustes")) J.reloj = J.reloj + 5000 LN.Fantasmas.dibujar()
end

return M
end
