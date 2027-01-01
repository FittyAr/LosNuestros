-- Conducir por caminos y repartir las tareas entre todos.
return function(J)
local M = {}

function M.pruebas(P)
    local prueba, igual, llamadas = P.prueba, P.igual, P.llamadas
    local K = 100000

    -- Un mundo de pasto con una calle vertical en x = 30 a 35.
    local function mundo()
        P.grupo() local L = P.L() LN.Config.restablecer()
        J.antesCelda = getCell
        getCell = function() return { getGridSquare = function(_, x, y)
            local calle = x >= 30 and x <= 35
            return { getX = function() return x end, getY = function() return y end, getFloor = function() return { getSprite = function() return { getName = function() return calle and "blends_street_01_48" or x < 0 and "floors_exterior_street_01_1" or "blends_natural_01_64" end } end } end }
        end } end
        J.calle = function(x) return x >= 30 and x <= 35 end
        LN.Puente.preferirCarretera()
        return L
    end
    local function fin() getCell = J.antesCelda J.calle = nil end
    --- Lo que haría LOS al mirar alrededor.
    local function mira(r, cx, cy)
        r.view.cx, r.view.cy = cx, cy
        if cx * 3 + 1 >= 30 and cx * 3 + 1 <= 35 then r.cells[cx * K + cy] = 1 elseif r.cells[cx * K + cy] == nil then r.open[cx * K + cy] = true end
    end

    prueba("ruta: el campo cuesta mucho mas que el camino", function()
        local L = mundo() local r = L.Roads.plan(0, 0, 90, 0, { own = {} })
        for cx = -2, 20 do for cy = 0, 6 do mira(r, cx, cy) end end
        igual(r.costs[3 * K + 3], 40, "campo") igual(r.costs[9 * K + 3], 8, "pegado al camino, para rodear algo") igual(r.costs[10 * K + 3], nil, "la calle la cobra LOS") igual(r.costs[-2 * K + 3], 2, "suelo firme")
        igual(r.costs[50 * K + 3], nil, "lo que no se ve, LOS")
        r.cars[4 * K + 3] = 1 igual(r.costs[4 * K + 3], 55) r.sides[5 * K + 3] = true igual(r.costs[5 * K + 3], 70) r.cells[15 * K + 1] = 4 igual(r.costs[16 * K + 2], 42, "junto a un muro")
        igual(r.opts.town, true, "sin recortar curvas") r.result = {} igual(r.opts.town, false) igual(r.opts.town, true) igual(L.Roads.plan(0, 0, 9, 0, r.opts).opts, r.opts, "no se prepara dos veces")
        -- Lo ya visto se recuerda aunque quede lejos.
        igual(L.Roads.plan(900, 0, 0, 0, { own = {} }).cells[10 * K + 3], 1)
        for _, o in ipairs({ { own = {}, town = true }, {} }) do local n = L.Roads.plan(0, 0, 90, 0, o) mira(n, 3, 3) igual(n.costs[3 * K + 3], nil) igual(n.opts, o) end
        LN.Config.fijar("PorCarretera", false) r = L.Roads.plan(0, 0, 90, 0, { own = {} }) mira(r, 3, 3) igual(r.costs[3 * K + 3], nil, "se puede desactivar") fin()
    end)

    prueba("ruta: recuerda por donde pasas", function()
        local L = mundo() local yo = { getVehicle = function() return { getX = function() return 31 end, getY = function() return 6000 end } end }
        LN.Puente.recordarCamino(yo) LN.Puente.recordarCamino({ getVehicle = function() end })
        local c = L.Roads.plan(0, 0, 9, 0, { own = {} }).cells igual(c[10 * K + 2000], 1) igual(c[11 * K + 2001], 1) igual(c[9 * K + 2000], nil, "al lado hay pasto") fin()
    end)

    prueba("ruta: los tramos salen de la guia y no en linea recta", function()
        local L = mundo() local v = J.coche(7, 0) J.coches = { v } local ido = {} L.Drive = { go = function(_, x, y) ido = { x, y } return true end }
        -- Hay que dar un rodeo: primero al sur y luego al este.
        L.camino = function() return { { x = 0, y = 0 }, { x = 0, y = 300 }, { x = 400, y = 300 } } end L.sinCamino = nil
        local function busca() for _ = 1, 5 do LN.Puente.pasoGuias(J.reloj) end end -- Las de otras pruebas van delante.
        local viaje = { clave = v:getKeyId(), modelo = v:getScriptName(), conductor = 1 }
        igual(LN.Puente.guiar(viaje, 400, 300), false) igual(LN.Puente.conducir(viaje, 400, 300), false, "todavia no la hay: no sale a ciegas") igual(ido[1], nil)
        busca() igual(LN.Puente.guiar(viaje, 400, 300), true) LN.Puente.conducir(viaje, 400, 300) igual(ido[1], 0) igual(ido[2], 110)
        v.getY = function() return 20 end LN.Puente.seguirTramo(viaje, 400, 300) igual(ido[2], 110, "aun falta") v.getY = function() return 80 end LN.Puente.seguirTramo(viaje, 400, 300) igual(ido[2], 190) v.getY = function() return 250 end LN.Puente.conducir(viaje, 400, 300) igual(ido[1], 60, "dobla la esquina") igual(ido[2], 300)
        v.x, v.getY = 330, function() return 300 end LN.Puente.conducir(viaje, 400, 300) igual(viaje.tramo, nil) igual(ido[1], 400) ido = {} LN.Puente.seguirTramo(viaje, 401, 300) igual(ido[1], nil) LN.Puente.seguirTramo(viaje, 420, 300) igual(ido[1], 420, "cambio la meta")
        v.x, v.getY = 200, function() return 0 end LN.Puente.conducir(viaje, 400, 300) busca() LN.Puente.conducir(viaje, 400, 300) igual(LN.Puente.guiar(viaje, 400, 300), false, "perdido: pide otra") J.reloj = J.reloj + 60000 busca() J.coches = {} fin()
    end)

    -- Busca hasta acabar. Devuelve la búsqueda.
    local function porRed(x1, y1, x2, y2, caras) local b = LN.Red.plan(x1, y1, x2, y2, caras) for _ = 1, 200 do if LN.Red.paso(b, 1000) then return b end end error("no acaba") end
    local function pasa(b, x, y, r) for i = 2, #b.puntos do local p, q = b.puntos[i - 1], b.puntos[i] for k = 0, 20 do if IsoUtils.DistanceTo(p.x + (q.x - p.x) * k / 20, p.y + (q.y - p.y) * k / 20, x, y) <= r then return true end end end return false end

    prueba("red: por carreteras que se tocan, aunque sea mas largo", function()
        -- Un cuadrado de calles: por arriba es mas corto, y dentro solo hay campo. La otra punta no toca nada.
        mundo() J.vias = { { 0, 0, 8, 2000 }, { 0, 2000, 3000, 8 }, { 3000, 0, 8, 2008 }, { 0, -8, 1500, 8 }, { 1500, -8, 1508, 8 } }
        local b = porRed(4, 1000, 3004, 1000) igual(#b.puntos >= 4, true) igual(b.largo < 5200, true) igual(b.largo > 4900, true, "no corta por el campo") igual(b.sinMarcar, 0) igual(b.miradas <= 10, true)
        local arriba = pasa(b, 1500, -4, 60) local caras = {} for cx = 400, 600 do for cy = -3, 3 do caras[cx * K + cy], caras[cx * K + cy + 668] = arriba and 500 or nil, not arriba and 500 or nil end end
        b = porRed(4, 1000, 3004, 1000, caras) igual(pasa(b, 1500, arriba and 2004 or -4, 60), true, "evita lo anotado en el mapa")
        b = porRed(40, 1000, 3004, 1000) igual(b.puntos[1].x, 40) igual(b.puntos[2].x <= 8, true, "sale a la calle mas cercana") igual(porRed(1500, 1000, 3004, 1000).puntos, nil, "lejos de todo no hay camino") J.vias = nil fin()
    end)

    prueba("red: los huecos del mapa, de ida y de vuelta", function()
        -- La de la derecha sigue a 500 casillas, pero va de norte a sur: desde ella no se ve la otra.
        mundo() J.vias = { { 0, 0, 1000, 8 }, { 1500, -2000, 8, 4000 } }
        local ida, vuelta = porRed(10, 4, 1504, 1500), porRed(1504, 1500, 10, 4) igual(ida.sinMarcar >= 490 and ida.sinMarcar <= 510, true) igual(vuelta.sinMarcar, ida.sinMarcar) igual(vuelta.puntos[1].y, 1500, "en su orden") igual(vuelta.puntos[#vuelta.puntos].x, 10)
        J.vias = { { 0, 0, 1000, 8 }, { 2500, -2000, 8, 4000 } } igual(porRed(10, 4, 2504, 1500).puntos, nil, "demasiado lejos") J.vias = nil fin()
    end)

    prueba("red: un viaje largo sale enseguida", function()
        local L = mundo() L.sinGuia = true -- LOS no acabaría nunca.
        local v = J.coche(7, 4) J.coches = { v } local ido = {} L.Drive = { go = function(_, x, y) ido = { x, y } return true end }
        J.vias = { { 0, 0, 8, 4000 }, { 0, 4000, 3000, 8 } } local viaje = { clave = v:getKeyId(), modelo = v:getScriptName(), conductor = 1 }
        igual(LN.Puente.conducir(viaje, 2900, 4004), false) for _ = 1, 40 do LN.Puente.pasoGuias(J.reloj) end igual(LN.Puente.sinCamino(viaje, 2900, 4004), false)
        LN.Puente.seguirTramo(viaje, 2900, 4004) igual(ido[2] >= 100 and ido[2] <= 120, true, "arranca al saberlo") igual(ido[1] <= 8, true)
        v.getY = function() return 3950 end LN.Puente.conducir(viaje, 2900, 4004) igual(ido[1] > 40, true, "dobla la esquina") igual(ido[2] >= 4000, true)
        J.vias = nil L.sinGuia, L.sinCamino = nil, true local otro = { clave = viaje.clave, modelo = viaje.modelo, conductor = 1 } LN.Puente.guiar(otro, 2900, 4004) for _ = 1, 40 do LN.Puente.pasoGuias(J.reloj) end igual(LN.Puente.sinCamino(otro, 2900, 4004), true)
        L.sinCamino = nil J.reloj = J.reloj + 60000 for _ = 1, 40 do LN.Puente.pasoGuias(J.reloj) end J.coches = {} fin()
    end)

    prueba("ruta: donde dejar el vehiculo", function()
        mundo() local viaje = { clave = 1, modelo = "x" } local p = LN.Lugares.dondeDejarlo(viaje, 60, 0) igual(p.x >= 30 and p.x <= 35, true, "la calle que se ve") igual(viaje.calle, false)
        table.insert(LN.Lugares.aparcar(), { x = 70, y = 5, z = 0 }) igual(LN.Lugares.dondeDejarlo(viaje, 60, 0).x, 70) J.calle = function() return false end table.remove(LN.Lugares.aparcar()) igual(LN.Lugares.dondeDejarlo(viaje, 60, 0).x, 60) fin()
    end)

    local T = { { id = "curar", esencial = true }, { id = "cocinar", esencial = true }, { id = "cultivar", esencial = true }, { id = "obras", varios = true }, { id = "oficios" }, { id = "guardia", suelta = true } }
    local function alguien(id, sabe, esta, fijas)
        local h = {} for _, t in ipairs(T) do local n = (sabe or {})[t.id] or 0 h[t.id] = { nivel = n, afin = n, oficio = false, fija = (fijas or {})[t.id] } end
        return { id = id, esta = esta ~= false, hace = h }
    end
    local function unos(fila) local n = 0 for _, v in pairs(fila) do if v == 1 then n = n + 1 end end return n end
    local function encargados(r, cat) local n = 0 for _, f in pairs(r) do if f[cat] and f[cat] <= 2 then n = n + 1 end end return n end

    prueba("reparto: nadie acapara y no queda nada sin encargado", function()
        -- Uno es el mejor en todo.
        local r = LN.Reparto.hacer({ alguien(1, { curar = 9, cocinar = 8, cultivar = 7, obras = 6, oficios = 5 }), alguien(2), alguien(3, { obras = 2 }) }, T)
        igual(r[1].curar, 1) igual(r[1].cocinar, 1) igual(unos(r[1]), 2) for _, t in ipairs(T) do if not t.suelta then assert(encargados(r, t.id) >= 1, t.id) end end
        igual(r[1].cultivar, 3, "ayuda, pero no lo primero") igual(encargados(r, "obras"), 2, "admite apoyo") igual(encargados(r, "oficios"), 1)
        local solo = LN.Reparto.hacer({ alguien(1) }, T)[1] igual(unos(solo), 2) igual(solo.guardia, 3) for _, t in ipairs(T) do assert(solo[t.id]) end
    end)

    prueba("reparto: lo fijado a mano, los ausentes y lo que no puede hacer", function()
        local r = LN.Reparto.hacer({ alguien(1, { curar = 9 }, false), alguien(2, { curar = 1 }), alguien(3) }, T) igual(r[2].curar, 1, "la doctora esta fuera") igual(r[1].curar, 3)
        r = LN.Reparto.hacer({ alguien(1, { curar = 9 }), alguien(2, nil, true, { curar = 1 }) }, T) assert(r[1].curar > 1, "ya lo cubre quien elegiste")
        r = LN.Reparto.hacer({ alguien(1, { cocinar = 9 }, true, { cocinar = false }), alguien(2) }, T) igual(r[2].cocinar, 1, "se lo quitaste a mano")
        local nene = alguien(1, { curar = 3 }) nene.hace.guardia = nil r = LN.Reparto.hacer({ nene, alguien(2) }, T) igual(r[1].guardia, nil) igual(r[2].guardia, 3)
        igual(next and next(LN.Reparto.hacer({}, T)) or nil, nil)
    end)

    prueba("reparto: en lugar del automatico de Enhanced", function()
        P.base() local L = P.L() LN.Config.fijar("RepartoEquilibrado", true) L.matriz = { [1] = { food = 4 } } LN.Puente.equilibrarReparto() LN.Puente.equilibrarReparto()
        for _, r in pairs(L.fichas) do r.order = { kind = "chores" } end L.fichas[2].skills, L.fichas[3].trade = { Strength = 9, Cooking = 2 }, "electrician" J.reloj = J.reloj + 5000
        local m = L.Auto.computeAutoMatrix() igual(m[1].medical, 1) igual(m[2].food, 1) igual(m[3].utilities, 1, "Enhanced no cuenta a los electricistas") igual(m[2].woodwork ~= 1, true, "ser fuerte no es saber") igual(m[1].scavenge, false)
        igual(L.Auto.computeAutoMatrix(), m, "se guarda un momento") J.reloj = J.reloj + 5000 L.Auto.setPriority(4, "medical", 1) assert(L.Auto.computeAutoMatrix()[1].medical > 1)
        LN.Comunidad.repasar() igual(LN.Puente.fijadas(1), nil, "no se le fija un rol a quien llega") LN.Config.fijar("RepartoEquilibrado", false) igual(L.Auto.computeAutoMatrix()[1].food, 4) P.fueraBase()
    end)
end

return M
end
