-- Elegir tarea por trozos, lo que se mira de fondo y no pisar lo sembrado. El reloj corre con lo que cuesta cada cosa.
return function(J)
local M = {}

function M.mods(L)
    L.Auto.isIdCard = function(it) J.preguntas = (J.preguntas or 0) + 1 return it.tipo == "Base.IDcard" end
    L.Auto.Unpack = { hasWork = function() return false end, step = function() return false end, invalidate = function() end }
end

function M.pruebas(P)
    local prueba, igual = P.prueba, P.igual
    local L, hechas, miradas, empieza, necesita, cuesta, cajas, hora

    -- Un planificador como el de Enhanced: recorre JOB_ORDER, puntúa, ordena y empieza la primera que salga.
    local function planificador()
        local A = L.Auto
        A.JOB_ORDER = { "a", "b", "c", "d", "e" }
        A.JOBS = { a = { category = "food" }, b = { category = "food" }, c = { category = "logistics" }, d = { category = "defense" }, e = { category = "defense" } }
        A.getPriority = function(_, cat) return ({ food = 2, logistics = 1, defense = 3 })[cat], false end
        L.Leisure.study = function() hechas[#hechas + 1] = "ocio" return false end
        A.Jobs.step = function(id, _, br, _, _, cur)
            if J.ocupado then return true end
            A.computeAutoMatrix()
            local t = {}
            for _, k in ipairs(A.JOB_ORDER) do
                local meta, nivel = A.JOBS[k], 3
                if meta then nivel = A.getPriority(id, meta.category) end
                if nivel and meta then
                    miradas[#miradas + 1] = k
                    J.reloj = J.reloj + (cuesta[k] or 0)
                    if necesita[k] then t[#t + 1] = { kind = k, prio = nivel, score = necesita[k] } end
                end
            end
            table.sort(t, function(x, y) if x.prio ~= y.prio then return x.prio < y.prio end return x.score > y.score end)
            for _, x in ipairs(t) do
                hechas[#hechas + 1] = x.kind
                if empieza[x.kind] then br.chore = x.kind return true end
            end
            if br.chore == "patrol" and cur and cur.tag == "patrol" then return true end
            if J.planFalla then error("fallo de prueba", 0) end
            return L.Leisure.study()
        end
    end
    -- Un repaso como el de ordenar: todas las casillas y luego todos los objetos, y se recuerda un rato.
    local function ordenador()
        local St, B, visto, cuando = L.Storage, {}, nil, 0
        local base = { parts = { { x1 = 0, y1 = 0, x2 = 3, y2 = 9 } } }
        St.base = function() return L.base and base or nil end
        St.typeOf = function(it) J.reloj = J.reloj + 1 return it.clase end
        L.eachSquare = function(p, fn) for _, r in ipairs(p) do for y = r.y1, r.y2 do for x = r.x1, r.x2 do if fn(J.casilla(x, y), x, y, 0) then return true end end end end return false end
        local function mira(ahora)
            if visto and ahora - cuando < 12000 then return visto end
            J.barridos = J.barridos + 1
            local t = {}
            L.eachSquare(base.parts, function() J.casillas = J.casillas + 1 end)
            for _, c in ipairs(cajas) do for i = 0, c:getItems():size() - 1 do local it = c:getItems():get(i) assert(it, "fuera de la lista") if St.typeOf(it) == "suelto" then t[#t + 1] = it end end end
            visto, cuando = t, ahora
            return t
        end
        B.hasWork = function(ahora) return #mira(ahora) > 0 end
        B.step = function(_, _, br, _, _, _, ahora) if br.baseSortJob then br.baseSortJob = nil end if #mira(ahora) == 0 then return false end br.baseSortJob = {} return true end
        B.invalidate = function(todo) if todo == false and visto then cuando = math.min(cuando, J.reloj - 8500) else visto = nil end end
        L.Auto.BaseSort = B
    end
    local function prepara()
        P.base() L = P.L() hechas, miradas, empieza, necesita, cuesta, cajas = {}, {}, {}, {}, {}, {}
        J.barridos, J.casillas, J.ocupado, J.planFalla, hora, L.lnPlanes = 0, 0, nil, nil, nil, nil
        planificador() ordenador() LN.Puente.repartirPlanes()
    end
    local function piensa(id, br, cur) J.reloj = J.reloj + 1 return L.Auto.Jobs.step(id or 1, {}, br, {}, "companion", cur, J.reloj, {}) end
    local function lista(t) return table.concat(t, " ") end
    local function deFondo(n) local peor = 0 for _ = 1, n or 400 do local a = J.reloj LN.Puente.pensarDeFondo() peor = math.max(peor, J.reloj - a) J.reloj = J.reloj + 1 end return peor end
    local function llena(n, clase) local c = J.bolsa("crate") for i = 1, n do c:AddItem(J.cosa("Base.Cosa" .. i, i == n and clase or "bien", 1)) end cajas[#cajas + 1] = c return c end
    local function acaba() L.Auto.Jobs.step = function() return false end P.fueraBase() end

    prueba("planes: lo barato se decide en el momento y se elige lo mismo que Enhanced", function()
        prepara() necesita, empieza = { a = 1, b = 5, d = 9 }, { b = true } local br = {}
        igual(piensa(1, br), true) igual(br.chore, "b", "el nivel manda sobre la nota") igual(lista(hechas), "b")
        hechas, br = {}, {} necesita.c, empieza.b = 1, nil igual(piensa(1, br), false) igual(lista(hechas), "c b a d ocio", "el ocio, al final y una vez")
        igual(table.concat(L.Auto.JOB_ORDER), "abcde") J.ocupado, miradas = true, {} igual(piensa(1, {}), true) igual(#miradas, 0) acaba()
    end)

    prueba("planes: lo caro se reparte en varios fotogramas sin empezar nada a medias", function()
        prepara() necesita, empieza = { a = 1, c = 1 }, { a = true, c = true } for _, k in ipairs(L.Auto.JOB_ORDER) do cuesta[k] = 100 end
        local br, peor = {}, 0
        for i = 1, 5 do local a = J.reloj igual(piensa(i % 2 + 1, br), true) peor = math.max(peor, J.reloj - a) igual(br.chore, nil) end
        igual(peor, 101, "una por fotograma") igual(lista(miradas), "a b c d e") igual(#hechas, 0)
        cuesta = {} piensa(1, br) igual(br.chore, "c", "y se empieza la primera de todas") igual(lista(hechas), "c")
        -- Lo que se mira vale un rato para todos: el siguiente no lo repite.
        miradas = {} piensa(2, {}) igual(lista(miradas), "c") acaba()
    end)

    prueba("planes: quien patrulla sigue mirando todo, y un fallo no deja nada cambiado", function()
        prepara() necesita, empieza = { d = 1 }, { d = true } local br = { chore = "patrol" } piensa(1, br, { tag = "patrol" }) igual(br.chore, "d")
        necesita = {} local A = L.Auto local antes = { A.getPriority, A.computeAutoMatrix, L.Leisure.study, table.sort, A.JOB_ORDER }
        J.planFalla = true igual(pcall(piensa, 1, {}), false) J.planFalla = nil
        for i, v in ipairs({ A.getPriority, A.computeAutoMatrix, L.Leisure.study, table.sort, A.JOB_ORDER }) do igual(v == antes[i], true, "igual que antes " .. i) end acaba()
    end)

    prueba("planes: lo que hay que ordenar se mira de fondo, por trozos", function()
        prepara() llena(60, "suelto") llena(40) local B = L.Auto.BaseSort
        igual(B.hasWork(J.reloj), false, "aun no se sabe") igual(J.barridos, 0) igual(deFondo() <= 8, true, "unos milisegundos por fotograma") igual(J.barridos, 1)
        B.invalidate() B.hasWork(J.reloj) deFondo(3) B.hasWork(J.reloj) deFondo() igual(J.barridos, 2, "preguntar mientras se mira no lo repite")
        igual(B.hasWork(J.reloj), true) igual(LN.Puente.faltaOrdenar(J.reloj), true) local br = {} igual(B.step(1, {}, br, {}, "companion", nil, J.reloj), true) igual(J.barridos, 2)
        -- Caducado: quien acaba un viaje no repasa la base entera, y se vuelve a mirar de fondo.
        J.reloj = J.reloj + 60000 igual(B.step(1, {}, br, {}, "companion", nil, J.reloj), true) igual(J.casillas, 80, "solo las de los dos repasos")
        igual(B.step(1, {}, {}, {}, "companion", nil, J.reloj), false) igual(LN.Puente.faltaOrdenar(J.reloj), true, "vale lo ultimo que se supo") acaba()
    end)

    prueba("planes: si una caja cambia a mitad se empieza de nuevo, y una marca nueva obliga a mirar", function()
        prepara() local c = llena(60, "suelto") local B = L.Auto.BaseSort B.hasWork(J.reloj) deFondo(8) igual(J.barridos, 1)
        for _ = 1, 50 do c:Remove(c:getItems():get(0)) end deFondo() igual(J.barridos >= 2, true) igual(B.hasWork(J.reloj), true)
        local n = J.barridos B.invalidate() igual(B.hasWork(J.reloj), false) deFondo() igual(J.barridos, n + 1) igual(B.hasWork(J.reloj), true)
        B.invalidate(false) igual(B.hasWork(J.reloj), true, "ordenar algo no obliga en el acto") J.reloj = J.reloj + 4000 igual(B.hasWork(J.reloj), false)
        L.base = false igual(B.hasWork(J.reloj), false) L.base = true acaba()
    end)

    prueba("planes: si falla de fondo tres veces, se mira como antes", function()
        prepara() llena(4, "suelto") local tipo, B = L.Storage.typeOf, L.Auto.BaseSort L.Storage.typeOf = function() error("fallo de prueba", 0) end
        for _ = 1, 3 do B.hasWork(J.reloj) deFondo(3) end L.Storage.typeOf = tipo igual(B.hasWork(J.reloj), true) acaba()
    end)

    prueba("planes: si Enhanced envuelve algo mientras se mira de fondo, se respeta", function()
        prepara() llena(60, "suelto") local St, antes, envuelta = L.Storage, L.Storage.typeOf, nil
        St.typeOf = function(it) if not envuelta then local suya = St.typeOf envuelta = function(o) return suya(o) end St.typeOf = envuelta end return antes(it) end
        L.Auto.BaseSort.hasWork(J.reloj) deFondo() igual(St.typeOf == envuelta, true) for _ = 1, 20 do igual(St.typeOf(cajas[1]:getItems():get(0)), "bien", "fuera no se detiene") end acaba()
    end)

    prueba("planes: los documentos se preguntan una vez por tipo", function()
        prepara() J.preguntas = 0 local carne, clavo = J.cosa("Base.IDcard", "x", 1), J.cosa("Base.Nails", "x", 1)
        for _ = 1, 5 do igual(L.Auto.isIdCard(carne), true) igual(L.Auto.isIdCard(clavo), false) end igual(J.preguntas, 2) acaba()
    end)

    prueba("cultivos: la ruta rodea las parcelas y los surcos, y nadie aparca encima", function()
        P.base() L = P.L() J.reloj = J.reloj + 20000 LN.Puente.preferirCarretera()
        local plots = L.Farm.plots L.Farm.plots = function() return { { x1 = 30, y1 = 30, x2 = 35, y2 = 32, z = 0 }, { x1 = 90, y1 = 90, x2 = 95, y2 = 92, z = 1 } } end
        _G.SFarmingSystem = { instance = { getLuaObjectCount = function() return 1 end, getLuaObjectByIndex = function() return { x = 61, y = 61, z = 0 } end } }
        local K = 100000
        for _, o in ipairs({ { own = {} }, { own = {}, town = true }, { guia = true } }) do
            local r = L.Roads.plan(0, 0, 90, 90, o)
            igual(rawget(r.costs, 10 * K + 10), 500) igual(r.cars[10 * K + 10], 0, "ni recorta por encima") igual(rawget(r.costs, 9 * K + 9), 500, "con margen") igual(rawget(r.costs, 8 * K + 10), nil)
            igual(rawget(r.costs, 20 * K + 20), 500, "un surco suelto") igual(rawget(r.costs, 30 * K + 30), nil, "lo de otra planta no cuenta")
        end
        igual(rawget(L.Roads.plan(0, 0, 90, 90, {}).costs, 10 * K + 10), nil, "solo quien conduce de verdad")
        igual(LN.Puente.sembrado(30, 30), true) igual(LN.Puente.sembrado(29, 30), false, "justo al lado si se puede aparcar")
        L.Farm.plots, _G.SFarmingSystem = plots, nil J.reloj = J.reloj + 20000 igual(LN.Puente.sembrado(30, 30), false) P.fueraBase()
    end)
end

return M
end
