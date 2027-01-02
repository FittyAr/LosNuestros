-- Pruebas de los tirones: el reparto de los repasos, la ronda por la base, la cuenta de fondo y lo que apunta el medidor.
return function(J)
local raiz = arg[1]
local M = {}

function M.pruebas(P)
    local prueba, igual, L = P.prueba, P.igual, P.L

    -- Que cada consulta del reloj cueste: así se ve lo que cabe en un fotograma. Devuelve cómo quitarlo.
    local function relojLento(ms) local de = getTimestampMs getTimestampMs = function() J.reloj = J.reloj + ms return J.reloj end return function() getTimestampMs = de end end

    prueba("turnos: un repaso cada vez y sin repetirse", function()
        local viejo, hechos = LN.Turnos, {} local T = J.cargar(raiz .. "/server/LosNuestros/LN_Turnos.lua")
        for _, k in ipairs({ "a", "b", "c" }) do T.repaso(k, function() hechos[#hechos + 1] = k end) end
        local t = 1000 T.paso(t) igual(#hechos, 0) T.encolar() T.encolar() igual(T.faltan(), 3, "el que espera no se repite")
        T.paso(t) igual(table.concat(hechos), "a") T.paso(t + 10) igual(#hechos, 1, "deja respirar") T.paso(t + 60) T.encolar() T.paso(t + 120) T.paso(t + 180) T.paso(t + 240) T.paso(t + 300) igual(table.concat(hechos), "abcab")
        -- Un fallo no detiene la fila.
        T.repaso("roto", function() error("aviso de prueba", 0) end) T.repaso("d", function() hechos[#hechos + 1] = "d" end) T.encolar() for i = 6, 14 do T.paso(t + i * 60) end igual(T.faltan(), 0) igual(hechos[#hechos], "d") LN.Turnos = viejo
    end)

    prueba("turnos: mientras apuntas los repasos esperan, pero no para siempre", function()
        local viejo, n = LN.Turnos, 0 local T = J.cargar(raiz .. "/server/LosNuestros/LN_Turnos.lua") T.repaso("a", function() n = n + 1 end)
        T.encolar() T.apuntando(1000) T.paso(1000) T.paso(5900) igual(n, 0, "puede seguir la pelea") T.paso(6000) igual(n, 1)
        T.encolar() local t = 10000 while n == 1 and t < 400000 do T.apuntando(t) T.paso(t) t = t + 500 end igual(t > 180000 and t < 200000, true, "como mucho tres minutos: " .. t)
        local s = 0 T.seguido("s", function() s = s + 1 end) T.apuntando(500000) T.paso(500000) igual(s, 1, "lo demas sigue") LN.Turnos = viejo
    end)

    prueba("combate: tu radio se busca una vez para todos, y nada de quien quedo en la base", function()
        P.base() local l = L() local Rd, A = l.Radio, l.Auto local de = { playerRadio = Rd.playerRadio, inContact = Rd.inContact, companionRadio = Rd.companionRadio } local contacto = A.canContact
        local w, busca, estado = J.walkie({ canal = 90000, pila = 1 }), 0, "out of range (9 of 1 tiles)" w.es = "Radio" local fuera = J.jugador:getInventory() w.getOutermostContainer = function() return fuera end
        local instancia = instanceof instanceof = function(o, c) if o == w then return c == "Radio" or c == "InventoryItem" end return instancia(o, c) end
        Rd.playerRadio = function() busca = busca + 1 if w.d.apagado then return nil end return w:getDeviceData(), w end
        Rd.inContact = function(j) Rd.playerRadio(j) return false, estado end
        Rd.lnEmisora = nil local nexo = { lista = true, alcance = 7500, canal = 90000 } LN.Puente.vigilarRadio(function() return nexo end) LN.Puente.olvidarMiRadio()
        for id = 1, 4 do l.fichas[id].role = "companion" igual((Rd.inContact(J.jugador, id)), true, "por la emisora") end igual(busca, 1, "una busqueda para los cuatro")
        estado = "on another channel" igual((Rd.inContact(J.jugador, 3)), LN.Puente.juntosEnBase(3, J.jugador), "otro canal no pasa por la emisora")
        w.d.apagado = true igual(Rd.playerRadio(J.jugador), nil, "apagarla se nota en el acto") w.d.apagado = false J.reloj = J.reloj + 600 assert(Rd.playerRadio(J.jugador)) fuera = {} local n = busca Rd.playerRadio(J.jugador) igual(busca, n + 1, "y darsela a alguien") J.reloj = J.reloj + 600
        for k, v in pairs(de) do Rd[k] = v end A.canContact, instanceof = contacto, instancia LN.Puente.olvidarMiRadio() LN.Puente.vigilarRadio(LN.Puente.buscarEmisora)
        local lee, leidos = LN.Puente.integrante, {} LN.Puente.integrante = function(id, j) leidos[#leidos + 1] = id return lee(id, j) end LN.Config.fijar("Iconos", true)
        local cuerpo = l.Bodies.byId[1] l.Bodies.byId[1] = nil LN.Vigilancia.estados(J.jugador) for _, id in ipairs(leidos) do assert(id ~= 1, "no esta en el mundo") end assert(#leidos > 0) l.Bodies.byId[1] = cuerpo LN.Puente.integrante = lee P.fueraBase()
    end)

    prueba("combate: con la base descargada no se busca que ordenar", function()
        P.base() local l = L() local O = l.Auto.BaseSort local cargada, ancla = LN.Puente.cargada, l.Auto.baseAnchor l.Auto.baseAnchor = function() return { x = 5.5, y = 5, z = 0 } end
        local hay, paso, lnA = O.hasWork, O.step, l.Steps.lnAccesos local n = 0 O.hasWork = function() n = n + 1 return true end l.Steps.lnAccesos = nil LN.Puente.vigilarAccesos(function() end)
        LN.Puente.cargada = function() return false end igual(O.hasWork(1), false) igual(n, 0) LN.Puente.cargada = function(x) return x == 5 end igual(O.hasWork(1), true) igual(n, 1)
        LN.Puente.cargada, l.Auto.baseAnchor, O.hasWork, O.step, l.Steps.lnAccesos = cargada, ancla, hay, paso, lnA P.fueraBase()
    end)

    prueba("turnos: lo seguido comparte el fotograma", function()
        local viejo, cuenta = LN.Turnos, {} local T = J.cargar(raiz .. "/server/LosNuestros/LN_Turnos.lua")
        for i = 1, 4 do cuenta[i] = 0 T.seguido("s" .. i, function() cuenta[i] = cuenta[i] + 1 J.reloj = J.reloj + 3 end, i == 4 and 500 or 0) end
        for _ = 1, 8 do J.reloj = J.reloj + 16 T.paso(J.reloj) end
        igual(cuenta[1] + cuenta[2] + cuenta[3] + cuenta[4], 8, "uno pesado por fotograma") igual(cuenta[4], 1, "el que espera medio segundo") igual(cuenta[1] >= 2 and cuenta[2] >= 2 and cuenta[3] >= 2, true, "a todos les toca") LN.Turnos = viejo
    end)

    prueba("turnos: la base se recorre por filas y una vez para todos", function()
        P.base() local l = L() local antes, filas, vistas = l.eachSquare, 0, 0 l.partes = { { x1 = 0, y1 = 0, x2 = 9, y2 = 9 } }
        l.eachSquare = function(partes, f, _, y1, y2) for _, p in ipairs(partes) do for y = math.max(p.y1, y1 or p.y1), math.min(p.y2, y2 or p.y2) do filas = filas + 1 for x = p.x1, p.x2 do f(J.casilla(x, y)) end end end end
        LN.Puente.ronda("prueba1", { cada = 5000, empezar = function() return { n = 0 } end, mirar = function(v) v.n = v.n + 1 vistas = vistas + 1 end, acabar = function(v, n) return { n = v.n, todas = n } end })
        LN.Puente.ronda("prueba2", { cada = 5000, empezar = function() return {} end, mirar = function() error("aviso de prueba", 0) end, acabar = function() return 1 end })
        LN.Puente.olvidarRonda() local quita = relojLento(1) local n = 0 repeat n = n + 1 LN.Puente.rondar(J.reloj) until LN.Puente.deRonda("prueba1") or n > 50 quita()
        igual(n > 2, true, "en varios fotogramas") igual(filas, 10, "una sola pasada") igual(LN.Puente.deRonda("prueba1").n, 100) igual(LN.Puente.deRonda("prueba1").todas, 100) igual(LN.Puente.deRonda("prueba2"), nil, "el que falla no estropea al otro")
        -- Con la ronda en marcha, preguntar no recorre nada aunque lo visto sea viejo.
        J.reloj = J.reloj + 6000 LN.Puente.rondar(J.reloj) local f = filas J.reloj = J.reloj + 1 igual(LN.Puente.deRonda("prueba1").n, 100) igual(filas, f) l.eachSquare, l.partes = antes, nil LN.Puente.olvidarRonda() J.reloj = J.reloj + 5000 P.fueraBase()
    end)

    prueba("turnos: lo guardado se cuenta de fondo", function()
        P.base() local l = L() l.Auto.isNearBase = function() return true end local cajas = {} for i = 1, 8 do cajas[i] = J.mueble("crate", i, 0, 99) for _ = 1, 3 do cajas[i].c:AddItem(J.cosa("Base.Nails", "tools", 0.1)) end end J.deposito(l, cajas) for _, c in ipairs(cajas) do l.Storage.mark(c, 0, "tools", true) end
        LN.Puente.olvidarDespensa() local function hay() local t = LN.Puente.guardados({ "t:Base.Nails" }, J.jugador)["t:Base.Nails"] return t and t.n or 0 end
        igual(hay(), 24, "la primera vez, en el momento") J.reloj = J.reloj + 100 LN.Puente.contarDeFondo(J.reloj) cajas[1].c:AddItem(J.cosa("Base.Nails", "tools", 0.1)) J.reloj = J.reloj + 900 igual(hay(), 24, "con la cuenta en marcha vale la última")
        LN.Puente.recontar() local quita, n = relojLento(1), 0 repeat n = n + 1 LN.Puente.contarDeFondo(J.reloj) until hay() == 25 or n > 30 quita() igual(n > 1 and n < 30, true, "en varios fotogramas")
        -- Lejos no se cuenta: lo que no está cargado parecería que falta.
        l.Auto.isNearBase = function() return false end J.reloj = J.reloj + 70000 J.deposito(l, {}) LN.Puente.contarDeFondo(J.reloj) igual(hay(), 25) LN.Puente.olvidarDespensa() J.reloj = J.reloj + 5000 P.fueraBase()
    end)

    prueba("turnos: el medidor cuenta qué corrió en un tirón", function()
        P.grupo() LN.Config.fijar("Medidor", true) local cuadro = J.eventos.OnTick[#J.eventos.OnTick] cuadro() for _ = 1, 30 do J.reloj = J.reloj + 16 cuadro() end local n = #J.registro
        LN.intentar("Lo pesado", function() J.reloj = J.reloj + 60 end) J.reloj = J.reloj + 40 cuadro() igual(#J.registro, n + 1) assert(string.find(J.registro[#J.registro], "Tiron de 100 ms: Lo pesado 60. Del juego y otros mods: 40 ms", 1, true), J.registro[#J.registro])
        J.reloj = J.reloj + 16 cuadro() igual(#J.registro, n + 1) LN.Config.fijar("Medidor", false)
    end)

    prueba("turnos: el medidor nombra la conducta y apunta siempre el peor", function()
        P.grupo() local B, run = L().Behaviours, function() J.reloj = J.reloj + 50 return true end local b = { name = "pesada", layer = "life", run = run } local de = B.of B.of = function(capa) return capa == "life" and { b } or {} end
        LN.Config.fijar("Medidor", true) local cuadro = J.eventos.OnTick[#J.eventos.OnTick] cuadro() for _ = 1, 400 do J.reloj = J.reloj + 16 cuadro() end
        local function tiron(mas) b.run({}) J.reloj = J.reloj + mas cuadro() return J.registro[#J.registro] end
        assert(string.find(tiron(40), "Tiron de 90 ms: Hacer pesada 50.", 1, true), J.registro[#J.registro]) for _ = 1, 25 do tiron(40) end
        local n = #J.registro tiron(40) igual(#J.registro, n, "ya hay muchos") tiron(300) igual(#J.registro, n + 1, "el peor no se pierde")
        LN.Config.fijar("Medidor", false) igual(b.run, run, "apagado vuelve a ser la suya") B.of = de
    end)

    prueba("turnos: el medidor nombra lo que cuesta abrir el mapa y luego lo deja como estaba", function()
        P.grupo() local abrir, cerrar = ISWorldMap.ShowWorldMap, ISWorldMap.close ISWorldMap.ShowWorldMap = function() J.reloj = J.reloj + 500 end local pesado = ISWorldMap.ShowWorldMap
        LN.Config.fijar("Medidor", true) igual(ISWorldMap.ShowWorldMap, pesado, "espera a que los demás se enganchen") local cuadro = J.eventos.OnTick[#J.eventos.OnTick] cuadro() for _ = 1, 30 do J.reloj = J.reloj + 16 cuadro() end
        ISWorldMap.ShowWorldMap(0) J.reloj = J.reloj + 40 cuadro() assert(string.find(J.registro[#J.registro], "Tiron de 540 ms: Mapa: abrir 500. Del juego y otros mods: 40 ms", 1, true), J.registro[#J.registro])
        igual(LN.Canal.pedir("medidor").partes.resto, 100, "sigue contando como del juego") LN.Config.fijar("Medidor", false) igual(ISWorldMap.ShowWorldMap, pesado) igual(ISWorldMap.close, cerrar) ISWorldMap.ShowWorldMap = abrir
    end)

    prueba("turnos: el plan de LOS se vuelve a mirar según lo que tarda", function()
        local antes, tarda, veces = LOSStoragePlan, 10, 0 local W = {} W.__index = W LOSStoragePlan = W
        function W:scan() veces = veces + 1 J.reloj = J.reloj + tarda end
        function W:prerender() if J.reloj >= self.nextScan then self:scan() self.nextScan = J.reloj + 5000 end end
        LN.Puente.aliviarPlan() local scan = W.scan LN.Puente.aliviarPlan() igual(W.scan, scan, "una sola vez")
        local w = setmetatable({ nextScan = 0 }, W) local function espera() w:prerender() return w.nextScan - J.reloj end
        igual(espera(), 5000, "si va rápido, como LOS") w.nextScan, tarda = 0, 900 igual(espera(), 36000) igual(espera(), 36000, "mientras tanto nada") igual(veces, 2)
        w.nextScan = 0 igual(espera(), 36000, "al pulsar algo se mira al momento") igual(veces, 3) w.nextScan, tarda = 0, 5000 igual(espera(), 60000, "con un tope")
        LOSStoragePlan = nil LN.Puente.aliviarPlan() LOSStoragePlan = antes
    end)

    prueba("turnos: el carcaj responde lo mismo sin escribir", function()
        local antes, escrito = print, 0 _G.print = function() escrito = escrito + 1 end local f = LN.Silencio.envolver(function(c, it) print("uno") if not it then error("roto", 0) end return it == 2 end)
        igual(f(1, 2), true) igual(f(1, 3), false) igual(pcall(f, 1), false) print("dos") local n = escrito _G.print = antes igual(n, 1, "solo lo que no es suyo")
    end)
end

return M
end
