-- Los planos: que las medidas cuadren en todas las posturas y que entre varias personas se terminen.
return function(J)
local M = {}

local ANCHO = { Wood_TableLvl2 = { 2, 1 }, Wood_TableLvl3 = { 2, 1 }, Wood_Bed = { 2, 1 }, Wood_TableLvl1 = { 2, 1 }, FeedingTroughDouble = { 2, 1 }, ChickenHutch = { 2, 2 }, Wood_Stairs = { 3, 1 } }
-- Las caras que tiene cada pieza en el juego: 0 norte, 1 oeste, 2 sur y 3 este.
local CARAS = { Wood_TableLvl2 = { [2] = 1, [3] = 1 }, Wood_TableLvl3 = { [2] = 1, [3] = 1 }, Wood_TableSmall_Lvl1 = { [2] = 1 }, Wood_TableSmall_Lvl2 = { [2] = 1 }, Wood_TableSmall_Lvl3 = { [2] = 1 }, Wood_Crate_Lvl2 = { [2] = 1 }, Campfire = { [1] = 1 }, Wood_Bed = { [2] = 1, [3] = 1 }, Wood_TableLvl1 = { [2] = 1, [3] = 1 }, FeedingTroughDouble = { [2] = 1, [3] = 1 }, FeedingTroughSimple = { [2] = 1, [3] = 1 }, ChickenHutch = { [1] = 1 }, Wood_Stairs = { [1] = 1, [2] = 1 }, Wood_Crate_Lvl1 = { [2] = 1 } }

local function info(nombre)
    local r = { nombre = nombre, getTimedActionScript = function() end, needToBeLearn = function() return false end, getTime = function() return 200 end, getRequiredSkillCount = function() return 1 end, getRequiredSkill = function() return { getPerk = function() return { getName = function() return "Carpinteria" end } end, getLevel = function() return (LastOnesStanding.niveles or {})[nombre] or 1 end } end }
    r.nivel = function() return (LastOnesStanding.niveles or {})[nombre] or 1 end
    return { getRecipe = function() return { getCraftRecipe = function() return r end } end, getFace = function(_, n)
        if CARAS[nombre] and not CARAS[nombre][n] then return nil end
        local a = ANCHO[nombre] or { 1, 1 } if n == 1 or n == 3 then a = { a[2], a[1] } end
        return { getzLayers = function() return 1 end, getWidth = function() return a[1] end, getHeight = function() return a[2] end, getTileInfo = function() return { getSpriteName = function() return nombre .. n end } end }
    end }
end

function M.mods() end

function M.pruebas(P)
    local prueba, igual = P.prueba, P.igual
    local function k(...) return table.concat({ ... }, ",") end
    local FLOJA = { vano = true, puerta = true, porton = true }

    local function revisar(id, lado, acabado)
        local ancho, alto = LN.Planos.medidas(id, lado)
        local bordes, llenas, paso, suelo, alta = {}, {}, {}, {}, 0
        local function donde(p) return id .. " " .. lado .. ": " .. p.que .. " en " .. k(p.x, p.y, p.z) end
        local piezas = LN.Planos.piezas(id, lado, acabado)
        local hacen = {} for _, que in ipairs(LN.Planos.tipos(id, acabado)) do hacen[que] = true end
        for _, p in ipairs(piezas) do
            alta = math.max(alta, p.z)
            assert(LN.Planos.MATERIALES[p.que], donde(p)) local valen = LN.Planos.valen(p) assert(hacen[valen[#valen]], "no se cuenta lo que hay que saber: " .. donde(p))
            if p.clase == "suelo" or p.clase == "techo" then
                assert(p.x >= 0 and p.y >= 0 and p.x < ancho and p.y < alto, donde(p)) assert(not suelo[k(p.x, p.y, p.z)], "repetido " .. donde(p)) suelo[k(p.x, p.y, p.z)] = true
            elseif p.clase == "poste" then
                igual(p.z, 0, "un poste arriba no tiene en qué apoyarse") assert(p.x >= 0 and p.y >= 0 and p.x <= ancho and p.y <= alto, donde(p)) assert(not bordes[k(p.x, p.y, "poste")], "repetido " .. donde(p)) bordes[k(p.x, p.y, "poste")] = true
            elseif p.clase == "mueble" or p.clase == "escalera" then
                for _, c in ipairs(LN.Puente.ocupa(p.que, p.lado)) do
                    local x, y = p.x + c.x, p.y + c.y
                    assert(x >= 0 and y >= 0 and x < ancho and y < alto, "se sale " .. donde(p)) assert(not llenas[k(x, y, p.z)], "pisa " .. donde(p)) llenas[k(x, y, p.z)] = p.clase
                    if p.clase == "escalera" then llenas[k(x, y, p.z + 1)] = "hueco" end
                end
            else
                assert(p.lado == 1 or p.lado == 2, donde(p)) local c = k(p.x, p.y, p.z, p.lado) if p.clase == "valla" or p.clase == "porton" or p.clase == "muro" or p.clase == "marco" then assert(not bordes[c], "repetido " .. donde(p)) end bordes[c] = true if FLOJA[p.clase] then paso[c] = true end
                assert(p.x >= 0 and p.y >= 0 and p.x <= ancho and p.y <= alto, donde(p))
            end
        end
        for _, p in ipairs(piezas) do if p.clase == "mueble" and p.z > 0 then for _, c in ipairs(LN.Puente.ocupa(p.que, p.lado)) do assert(suelo[k(p.x + c.x, p.y + c.y, p.z)], "en el aire " .. donde(p)) end end end
        -- Arriba solo se pone algo donde el techo de abajo hace de suelo.
        for z, d in ipairs(LN.Planos.de(id).plantas) do if z > 1 and d.mapa and lado == 1 then for y, fila in ipairs(d.mapa) do igual(#fila, ancho, id) for x = 1, #fila do
            local e = LN.Planos.de(id).plantas[z - 1].escalera local hueco = e and x - 1 == e[1] and y - 1 >= e[2] and y - 1 <= e[2] + 2 if fila:sub(x, x) ~= "." and not hueco then assert(suelo[k(x - 1, y - 1, z - 1)], id .. ": en el aire " .. k(x, y, z)) end
        end end end end
        -- Desde la calle, abajo, y desde el final de la escalera, arriba, se llega a cada casilla libre.
        for z = 0, alta do
            local cola, visto = {}, {}
            local function entra(x, y) if x >= -1 and y >= -1 and x <= ancho and y <= alto and not visto[k(x, y)] and not llenas[k(x, y, z)] and (z == 0 or suelo[k(x, y, z)]) then visto[k(x, y)] = true cola[#cola + 1] = { x, y } end end
            if z == 0 then entra(-1, -1) else for _, p in ipairs(piezas) do if p.clase == "escalera" then if p.lado == 1 then entra(p.x, p.y - 1) else entra(p.x - 1, p.y) end end end end
            local i = 1
            while cola[i] do
                local x, y = cola[i][1], cola[i][2] i = i + 1
                for _, d in ipairs({ { 0, -1, k(x, y, z, 2) }, { -1, 0, k(x, y, z, 1) }, { 0, 1, k(x, y + 1, z, 2) }, { 1, 0, k(x + 1, y, z, 1) } }) do if not bordes[d[3]] or paso[d[3]] then entra(x + d[1], y + d[2]) end end
            end
            if #cola > 0 then for x = 0, ancho - 1 do for y = 0, alto - 1 do if (z == 0 or suelo[k(x, y, z)]) and not llenas[k(x, y, z)] then assert(visto[k(x, y)], id .. " " .. lado .. ": no se llega a " .. k(x, y, z)) end end end end
        end
        return #piezas
    end

    local function con(fn)
        local antes = SpriteConfigManager.GetObjectInfo SpriteConfigManager.GetObjectInfo = info
        local ocupa = LN.Puente.ocupa LN.Puente.ocupa = function(que, lado) local cara for _, n in ipairs(LN.CARAS[lado]) do cara = cara or info(que):getFace(n) end local t = {} for x = 0, cara:getWidth() - 1 do for y = 0, cara:getHeight() - 1 do t[#t + 1] = { x = x, y = y, z = 0 } end end return t end
        local ok, por = pcall(fn) SpriteConfigManager.GetObjectInfo, LN.Puente.ocupa = antes, ocupa if not ok then error(por, 0) end
    end

    prueba("planos: caben, no se pisan y se llega a todo, en cada postura", function()
        local mal = {} con(function() for _, p in ipairs(LN.Planos.LISTA) do local ok, por = pcall(function()
            for a = J.parte or 1, #LN.Planos.ACABADOS, J.parte and 3 or 1 do local n for lado = 1, LN.Planos.giros(p.id) do local van = revisar(p.id, lado, a) n = n or van igual(van, n, p.id) end end
            assert(#LN.Planos.vista(p.id, 1) > 0, p.id) assert(LN.TO("Obra_" .. p.id), p.id) end) if not ok then mal[#mal + 1] = string.gsub(por, "^.-:%d+: ", "") end
        end end) if #mal > 0 then error(table.concat(mal, " | "), 0) end
        igual(LN.Planos.giros("torre"), 2, "el juego no tiene escaleras hacia el sur") igual(LN.Planos.giros("dormitorio"), 4)
    end)

    prueba("planos: los acabados cambian la pieza y no lo que cuesta", function() con(function()
        local function cuantas(id, a) local t = {} for _, p in ipairs(LN.Planos.piezas(id, 1, a)) do t[p.que] = (t[p.que] or 0) + 1 end return t end
        local uno, dos, tres, troncos = cuantas("casal", 1), cuantas("casal", 2), cuantas("casal", 3), cuantas("casal", 4)
        assert(uno.WoodenWallLvl1 > 20) igual(dos.WoodenWallLvl2, uno.WoodenWallLvl1) igual(tres.WoodenWallLvl3, uno.WoodenWallLvl1) igual(tres.WoodFloorLvl3, uno.WoodFloorLvl1) igual(tres.WoodenWallLvl1, nil) igual(tres.Wood_Bookcase_Lvl2, uno.Wood_Bookcase_Lvl1)
        assert(uno.WoodenWindowFrameLvl1 > 4, "ventanas solas") assert(uno.WoodenPole >= 2, "postes") igual(troncos.LogWall, uno.WoodenWallLvl1) igual(troncos.WoodenWallFrame, nil, "los troncos no llevan armazon")
        local function suma(a) local t = {} for _, m in ipairs(LN.Planos.materiales("casal", a)) do t[m[1]] = m[2] end return t end
        for tipo, n in pairs(suma(1)) do igual(suma(3)[tipo], n, tipo) end assert(suma(4)["Base.Log"] > 50)
        igual(#LN.Planos.piezas("casal", 1), #LN.Planos.piezas("casal", 1, 99), "sin acabado o con uno que no existe, el rustico")
        -- Un mueble se hace con lo que se sepa; una pared, no.
        local l = P.L() P.base() l.niveles = { WoodenDoorLvl3 = 9, WoodenDoorLvl2 = 9 } local sabe = LN.Puente.sabeConstruir LN.Puente.sabeConstruir = function(_, que) return not l.niveles[que] end
        local o = { id = "casal", lado = 1, acabado = 3, x = 0, y = 0, z = 0 } for i, p in ipairs(LN.Planos.piezas("casal", 1, 3)) do if p.clase == "puerta" then igual(LN.ObrasPlano.pieza(o, i).que, "WoodenDoorLvl3") igual(LN.ObrasPlano.pieza(o, i, 1).que, "WoodenDoorLvl1") break end end
        igual(#LN.Planos.valen({ clase = "pared", que = "WoodenWallLvl3" }), 1) LN.Puente.sabeConstruir, l.niveles = sabe, {} P.fueraBase()
    end) end)

    prueba("planos: el catalogo los trae con sus acabados y la muestra los dibuja", function() con(function()
        P.base() local l = P.L() l.niveles = {} local veces, antes = 0, LN.Planos.piezas LN.Planos.piezas = function(...) veces = veces + 1 return antes(...) end
        local t, grupos = LN.Canal.pedir("obras"), {} igual(veces, 0, "abrir el menu no calcula las casas") LN.Planos.piezas = antes
        local casal for _, o in ipairs(t) do grupos[o.grupo] = (grupos[o.grupo] or 0) + 1 if o.id == "casal" then casal = o end end
        for g, n in pairs({ bases = 15, ambientes = 15, patios = 7, corrales = 7, estructura = 12 }) do assert((grupos[g] or 0) >= n, g .. ": " .. tostring(grupos[g])) end igual(#casal.acabados, 9) igual(casal.acabado, 3, "el mejor que saben")
        local m = LN.Canal.pedir("muestraplano", { id = "casabalcon", lado = 1, acabado = 2 }) igual(m.plantas, 2) assert(#m.piezas > 200 and #m.materiales > 2) assert(LN.Canal.esSimple(m)) igual(LN.Canal.pedir("muestraplano", { id = "nada" }), nil)
        -- El dibujo: se prepara una vez, cabe en su sitio y se gira con un clic.
        local u = LN.UI.Muestra.crear({ addChild = function() end }) u:colocar(0, 0, 400, 300) local imagen, pinta, n = getTexture, u.drawTextureScaledUniform, 0 getTexture = function(x) return x end
        u.drawTextureScaledUniform = function(_, _, x, y, escala) n = n + 1 assert(x + 64 * escala >= 0 and x + 64 * escala <= 400 and y + 192 * escala >= 0 and y + 192 * escala <= 300, x .. "," .. y) end
        u:dibujar() igual(n, 0) u:poner(casal, 3) u:dibujar() assert(n > 150, n) local lista = u.lista u:dibujar() igual(u.lista, lista) u:onMouseUp() igual(u.lado, 2) u:dibujar() assert(u.lista ~= lista)
        local fuera = #u.lista u:otraPlanta() igual(u.planta, 0) u:dibujar() assert(#u.lista < fuera, "por dentro no hay techo") u:otraPlanta() igual(u.planta, nil) u:poner(nil) u:dibujar() getTexture = imagen P.fueraBase()
    end) end)

    prueba("planos: se encargan, se construyen entre varias personas y se cierran", function() con(function()
        P.base() local l = P.L() l.Auto.isNearBase, J.hora, l.niveles = function(x) return x < 60 end, 300, {}
        local mundo, hechas, suelo, zonas = {}, {}, {}, 0
        local estado, levantar, zona, casilla = LN.Puente.estadoPieza, LN.Puente.levantar, LN.Puente.zonaAnimal, J.casilla
        local function c(p) return k(p.clase, p.x, p.y, p.z, p.lado) end
        LN.Puente.estadoPieza = function(p) if mundo[c(p)] then return "hecha" end if mundo.piedra == k(p.x, p.y) and p.clase == "suelo" then return "estorba" end if p.clase == "pared" and not mundo[k("marco", p.x, p.y, p.z, p.lado)] then return "espera" end return "falta" end
        LN.Puente.levantar = function(npc, p, m) assert(#m > 1) if mundo[c(p)] then return false, "estorba" end mundo[c(p)] = true hechas[#hechas + 1] = { p.clase, npc.id } return true end
        LN.Puente.zonaAnimal = function(_, x, y, z, ancho, alto) zonas = zonas + 1 igual(ancho, 7) igual(alto, 6) return true end
        J.casilla = function(x, y) local sq = casilla(x, y) sq.AddWorldInventoryItem = function(_, tipo) suelo[tipo] = (suelo[tipo] or 0) + 1 end return sq end
        LN.Obras.empezar() local caja, tarea = J.mueble("crate", 4, 4, 100000) J.deposito(l, { caja }) l.Storage.mark(caja, 0, "tools", true)
        local function mete(tipo, n, extra) for _ = 1, n do caja.c:AddItem(J.cosa(tipo, "materiales", 1, extra)) end end
        local quienes = { 1, 2 } for _, id in ipairs(quienes) do l.Brain.state[id], l.fichas[id].order = {}, { kind = "chores" } end
        tarea = l.propias.obra
        local function vuelta(veces) for _ = 1, veces do J.reloj, J.hora = J.reloj + 31000, J.hora + 0.01 for _, id in ipairs(quienes) do local x = { id = id, npc = l.Bodies.byId[id], br = l.Brain.state[id], rec = l.fichas[id], role = "companion", now = J.reloj } if tarea.wants(x) then for _ = 1, 4 do tarea.run(x) end end end end end
        local pide = function(id, x, y, lado, probar) return LN.Canal.pedir("obra", { id = id, x = x, y = y, z = 0, lado = lado, probar = probar }) end

        igual(pide("dormitorio", 58, 10).motivo, "fueraDeBase") local r = pide("corralcerdos", 10, 10, 2, true) igual(r.ok, true) igual(r.zona.x2, 15) igual(r.zona.y2, 16) igual(#LN.Estado.datos().obras.lista, 0)
        igual(LN.Canal.pedir("obra", { id = "corralcerdos", x = 10, y = 10, z = 0, acabado = 2 }).ok, true) igual(pide("cama", 12, 12).motivo, "estorba", "dentro de un plano no") igual(pide("silla", 30, 12).ok, true) local lista = LN.Estado.datos().obras.lista LN.Obras.quitar(lista[2].n)
        local o = lista[1] igual(o.acabado, 2) igual(LN.Canal.pedir("girarobra", { n = o.n }), true) igual(o.lado, 2) for _ = 1, 3 do LN.Canal.pedir("girarobra", { n = o.n }) end igual(o.lado, 1)
        local v = LN.Canal.pedir("base", { parte = "obras" }).obras.lista[1] igual(v.estado, "sinMaterial") igual(v.van, 0) local total = v.son assert(total > 30, total) assert(LN.Canal.esSimple(v))
        local falta = {} for _, f in ipairs(LN.Obras.faltan()) do falta[f.clave] = f.cantidad end igual(falta["t:Base.Plank"], 40, "de tanda en tanda")
        local tablas for _, m in ipairs(o.materiales) do if m[1] == "Base.Plank" then tablas = m[2] end end
        mete("Base.Plank", tablas + 3) mete("Base.Nails", 400) mete("Base.Hinge", 2) mete("Base.Doorknob", 1) mete("Base.Hammer", 2, { etiqueta = "martillo" })
        vuelta(6) assert(#hechas > 5, #hechas .. " piezas") assert(o.van > 0) igual(LN.Canal.pedir("girarobra", { n = o.n }), false, "empezado no se gira") local t = LN.Trazas.ver().piezas[1] igual(t.id, "corralcerdos") assert(#t.piezas > 0 and t.hecho > 0 and t.hecho < 1)
        vuelta(900) igual(#lista, 0, "terminado: " .. #hechas .. " de " .. total) igual(#hechas, total) igual(zonas, 1) local quien, orden = {}, 0 for _, h in ipairs(hechas) do quien[h[2]] = true end igual(quien[1] and quien[2], true, "entre dos")
        for i, h in ipairs(hechas) do if h[1] == "mueble" then orden = i break end end assert(orden > #hechas - 6, "los muebles, al final")

        -- Lo que ya hay se aprovecha, y lo que estorba no detiene lo demás.
        igual(pide("corralcerdos", 10, 10).motivo, "yaHecho") hechas = {} igual(pide("suelo", 30, 10).ok, true) mundo.piedra = "31,11" mete("Base.Plank", 30) vuelta(300)
        igual(#hechas, 15) o = lista[1] igual(o.fallo, "estorba") igual(LN.Canal.pedir("base", { parte = "obras" }).obras.lista[1].estado, "fallo") mundo.piedra = nil igual(LN.Canal.pedir("insistirobra", { n = o.n }), true) vuelta(100) igual(#lista, 0) igual(#hechas, 16)
        -- Se mueve por su centro, y al quitarlo el material se queda.
        igual(pide("suelo", 40, 10).ok, true) o = lista[1] o.puesto["Base.Plank"] = 2 igual(LN.Canal.pedir("obra", { mueve = o.n, x = 44, y = 15, z = 0 }).ok, true) igual(lista[1].x, 42) igual(lista[1].en.y, 15) suelo = {} igual(LN.Canal.pedir("quitarobra", { n = o.n }), true) igual(suelo["Base.Plank"], 2)
        for _, id in ipairs(quienes) do l.Brain.state[id] = nil end l.niveles = {}
        LN.Puente.estadoPieza, LN.Puente.levantar, LN.Puente.zonaAnimal, J.casilla = estado, levantar, zona, casilla P.fueraBase()
    end) end)

    prueba("planos: que hay en una casilla", function()
        local que, norte = {}, nil local antes = J.casilla
        J.casilla = function(x, y) local sq = antes(x, y) sq.getDoorOrWindow = function(_, n) return n and que.hoja or nil end sq.getGarageDoor = function() return nil end sq.getHoppable = function() return nil end
            sq.getWall = function(_, n) return n and que.pared and { getSprite = function() return { getProperties = function() return { has = function() return que.vano == true end } end } end } or nil end
            sq.getSpecialObjects = function() return J.lista(que.marco and { { es = "IsoThumpable", getNorth = function() return true end, getName = function() return que.marco end, isDoor = function() return que.marco == "puerta" end, isDoorFrame = function() return false end, isWindow = function() return que.marco == "ventana" end, isHoppable = function() return false end } } or {}) end sq.isVehicleIntersecting = function() return que.coche == true end
            sq.hasNaturalFloor = function() return not que.suelo end sq.HasTree = function() return que.arbol == true end sq.HasStairsBelow = function() return false end return sq end
        norte = function(clase) return LN.Puente.estadoPieza({ clase = clase, que = "x", x = 1, y = 1, z = 0, lado = 2 }) end
        local viejo = instanceof instanceof = function(o, c) return type(o) == "table" and o.es == c end IsoFlagType = IsoFlagType or {} IsoFlagType.DoorWallN, IsoFlagType.DoorWallW = "vanoN", "vanoW"
        igual(norte("marco"), "falta") igual(norte("pared"), "espera") igual(norte("puerta"), "espera") igual(norte("suelo"), "falta") que.arbol = true igual(norte("suelo"), "estorba") que.suelo = true igual(norte("suelo"), "hecha")
        que.marco = "WoodenWallFrame" igual(norte("marco"), "hecha") igual(norte("pared"), "falta") que.marco, que.pared = nil, true igual(norte("pared"), "hecha") igual(norte("marco"), "hecha", "una casa que ya estaba") que.vano = true igual(norte("puerta"), "falta") igual(norte("vano"), "hecha") que.hoja = {} igual(norte("puerta"), "hecha") que = { coche = true } igual(norte("valla"), "estorba") que = { marco = "ventana" } igual(norte("pared"), "hecha") que.marco = "puerta" igual(norte("puerta"), "hecha")
        -- Una pared mas basta se cambia por la buena; una igual o mejor, no.
        que = { marco = "WoodenWallLvl1" } local function pared(nivel) return LN.Puente.estadoPieza({ clase = "pared", que = "WoodenWallLvl" .. nivel, x = 1, y = 1, z = 0, lado = 2 }) end
        que.pared = true igual(pared(1), "hecha") igual(pared(3), "falta") que.marco = "WoodenWallLvl3" igual(pared(2), "hecha") igual(pared(3), "hecha") que = {} igual(norte("muro"), "falta", "sin armazon") que.pared = true igual(norte("muro"), "hecha") que = {}
        local celda = getCell getCell = function() return { getGridSquare = function(_, x, y, z) return z == 0 and J.casilla(x, y) or nil end } end igual(LN.Puente.estadoPieza({ clase = "marco", que = "x", x = 1, y = 1, z = 1, lado = 2 }), "falta") igual(LN.Puente.estadoPieza({ clase = "pared", que = "x", x = 1, y = 1, z = 1, lado = 2 }), "espera") getCell = celda
        instanceof, J.casilla = viejo, antes
    end)
end

return M
end
