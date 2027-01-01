-- Pruebas de la huerta (abono, secadero y molino) y del ejercicio por días.
return function(J)
local M = {}

function M.mods(L)
    L.parcelas = {}
    L.Farm = {
        plots = function() return L.parcelas end, careOn = function(p, que) return not (p.careOff and p.careOff[que]) end,
        plotReport = function(p) return { growing = p.crece or 0, sown = p.sembradas or 0, unfed = p.sin or 0, tile = p.tile or {} } end,
    }
    L.Workout = { weight = function() return 9 end, able = function(npc) return npc ~= nil end }
    L.Auto.Schedule.canExerciseNow = function(_, rec, npc) return L.Workout.able(npc, rec) end
end

function M.pruebas(P)
    local prueba, igual = P.prueba, P.igual

    prueba("huerta: lo que falta para abonar y para comer el cereal", function()
        P.base() local l = P.L() l.Auto.isNearBase = function() return true end l.partes = { { x1 = 0, y1 = 0, x2 = 9, y2 = 9 } }
        local function falta(id) for _, f in ipairs(LN.Almacen.faltas()) do if f.id == id then return f end end end
        local function mira() LN.Puente.olvidarRonda() LN.Puente.olvidarDespensa() J.reloj = J.reloj + 5000 LN.Huerta.repasar(J.jugador) end
        mira() igual(LN.Huerta.ver(), nil, "sin parcelas, nada") igual(falta("abono"), nil)
        l.parcelas[1] = { crece = 4, sembradas = 6, sin = 6, tile = { ["1,1"] = { kind = "Potatoes" } } } mira()
        igual(falta("abono").dato, "6") igual(LN.Huerta.faltan()[1].clave, "t:Base.Fertilizer") igual(falta("secadero"), nil, "las papas se comen tal cual") igual(LN.Huerta.ver().plantas, 10)
        LN.Config.fijar("CuidarHuerta", false) igual(falta("abono"), nil) igual(#LN.Huerta.faltan(), 0) LN.Config.fijar("CuidarHuerta", true)
        l.parcelas[1].careOff = { feed = true } mira() igual(falta("abono"), nil, "si no quieres abonar, no se pide") l.parcelas[1].careOff = nil
        local caja = J.mueble("crate", 1, 0, 99) caja.c:AddItem(J.cosa("Base.Fertilizer", "garden", 5)) J.deposito(l, { caja }) l.Storage.mark(caja, 0, "garden", true) mira() igual(falta("abono"), nil, "ya hay")
        l.parcelas[1].tile["2,2"] = { kind = "Wheat" } mira() igual(falta("secadero").construir, "Simple_Drying_Rack") igual(falta("molino").construir, "Stone_Quern")
        -- Lo que ya está en la cola o en la base no se vuelve a pedir.
        table.insert(LN.Estado.datos().obras.lista, { n = 99, id = "libre", que = "Stone_Quern", x = 1, y = 1, z = 0, materiales = {}, puesto = {} }) igual(falta("molino"), nil) table.remove(LN.Estado.datos().obras.lista)
        local antes = l.eachSquare l.eachSquare = function(_, f) local sq = J.casilla(3, 3) sq.getObjects = function() return J.lista({ { getEntityScript = function() return { getName = function() return "Drying_Rack" end } end } }) end f(sq) end
        mira() igual(falta("secadero"), nil) assert(falta("molino")) l.eachSquare = antes
        local t = {} LN.UI.FilasCocina.cocina(t, LN.Canal.pedir("base", { parte = "cocina" }), { decir = function() end, actualizar = function() end }) local vista = false for _, d in ipairs(t) do vista = vista or d.icono == "cultivar" end igual(vista, true)
        l.parcelas, l.partes = {}, nil J.deposito(l, {}) LN.Huerta.empezar() LN.Puente.olvidarRonda() LN.Puente.olvidarDespensa() J.reloj = J.reloj + 5000 P.fueraBase()
    end)

    prueba("ejercicio: nadie entrena si no está en su plan", function()
        P.base() local l = P.L() LN.Ejercicio.empezar() local A, npc, f = l.Auto.Schedule, {}, l.fichas[1] f.id, l.fichas[2].id = 1, 2 l.Brain.state[1] = l.Brain.state[1] or {}
        igual(l.Workout.weight(npc, f), 0, "por su cuenta, no") igual(l.Workout.able(npc, f), false, "ni con pesas") igual((A.canExerciseNow(1, f, npc)), true, "el horario si puede")
        l.Brain.state[1].leisureAsk = { kind = "workout" } igual(l.Workout.able(npc, f), true, "si se lo pides") l.Brain.state[1].leisureAsk = nil l.Brain.state[1].leisure = { kind = "workout" } igual(l.Workout.able(npc, f), true, "empezado, sigue") l.Brain.state[1].leisure = nil
        LN.Config.fijar("EjercicioLibre", true) igual(l.Workout.weight(npc, f), 9) igual(l.Workout.able(npc, f), true) LN.Config.fijar("EjercicioLibre", false)
        igual(LN.Canal.pedir("horario", {}).gente[1].dias, "0000000") igual(LN.Ejercicio.poner(1, "x"), false)
        local antes = getGameTime local y, m, d = 1993, 6, 8 getGameTime = function() local t = antes() t.getYear = function() return y end t.getMonth = function() return m end t.getDay = function() return d end return t end
        igual(LN.Puente.diaSemana(), 5, "el 9 de julio de 1993 fue viernes") y, m, d = 2000, 1, 28 igual(LN.Puente.diaSemana(), 2, "29 de febrero") y, m, d = 1993, 6, 8
        LN.Canal.pedir("horario", { id = 1, dias = "1010100" }) igual(f.losAutoSchedule, "aaaaaaae" .. string.rep("a", 16)) igual(A.getHourBlock(f, 7), "e") d = 9 igual(A.getHourBlock(f, 7), "a", "el sabado no") igual(A.getHourBlock(f, 8), "a")
        LN.Canal.pedir("horario", { id = 2, preajuste = "day" }) LN.Canal.pedir("horario", { dias = "1111111" }) igual(string.sub(l.fichas[2].losAutoSchedule, 1, 9), "sssssseww", "al levantarse") igual(A.getHourBlock(f, 7), "e")
        igual(#LN.Canal.pedir("horario", {}).gente[1].dias, 7)
        local F, t = LN.UI.FilasHorario, {} F.ejercicio(t, { actualizar = function() end, decir = function() end }) local fila = nil for _, x in ipairs(t) do if x.dias and not fila then fila = x end end
        igual(F.diaEn(10, 720), nil) igual(F.diaEn(719 - LN.Tema.margen, 720), 7) fila.pulsar(fila, 230, 720) igual(LN.Ejercicio.dias(1), "0111111") assert(LN.Canal.esSimple(LN.Canal.pedir("horario", {})))
        LN.Canal.pedir("horario", { dias = "0000000" }) igual(string.find(f.losAutoSchedule, "e", 1, true), nil) igual(LN.Estado.datos().ejercicio["1"], nil) igual(LN.Ejercicio.dias(1), "0000000")
        getGameTime = antes LN.Canal.pedir("horario", { preajuste = "default" }) P.fueraBase()
    end)
end

return M
end
