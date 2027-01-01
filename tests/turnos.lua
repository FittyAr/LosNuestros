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

    prueba("turnos: el carcaj responde lo mismo sin escribir", function()
        local antes, escrito = print, 0 _G.print = function() escrito = escrito + 1 end local f = LN.Silencio.envolver(function(c, it) print("uno") if not it then error("roto", 0) end return it == 2 end)
        igual(f(1, 2), true) igual(f(1, 3), false) igual(pcall(f, 1), false) print("dos") local n = escrito _G.print = antes igual(n, 1, "solo lo que no es suyo")
    end)
end

return M
end
