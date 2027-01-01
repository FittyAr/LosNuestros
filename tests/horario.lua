-- Horario y puestos de guardia de Enhanced, linternas colgadas, y sus pruebas.
return function(J)
local M = {}

local PRE = { day = "sssssswwwwwwwwwwwwrrrass", night = "wwwwwwrrssssssssaawwwwww", watch = "ggggggrrssssssssaawwwwgg", pt = "ssssssewwwwwwwwwwwrrrass" }

function M.mods(L)
    local A = L.Auto
    A.Schedule = {
        effectiveSchedule = function(r) return r.losAutoSchedule or PRE[r.shift] or string.rep("a", 24) end,
        hasCustomSchedule = function(r) return r.losAutoSchedule ~= nil end,
        getHourBlock = function(r, h) return r.losAutoSchedule and string.sub(r.losAutoSchedule, h + 1, h + 1) or nil end,
        setSchedule = function(id, s) assert(s == nil or #s == 24, "horario de otro largo") L.fichas[id].losAutoSchedule = s return true end,
        applyPreset = function(id, k) L.fichas[id].losAutoSchedule = PRE[k] return true end,
    }
    A.MAX_GUARD_POSTS = 24
    A.guardPosts = function() return L.datos.puestos or {} end
    A.nearestGuardDir = function(dx, dy) return math.abs(dx) > math.abs(dy) and (dx > 0 and "E" or "W") or dy > 0 and "S" or "N" end
    A.addGuardPost = function(x, y, z, dir, nombre)
        assert(dir, "un puesto mira a algun lado")
        local t = L.datos.puestos or {}
        L.datos.puestos, L.siguientePuesto = t, (L.siguientePuesto or 0) + 1
        t[#t + 1] = { id = L.siguientePuesto, x = x, y = y, z = z, dir = dir, fx = 0, fy = -1, name = nombre }
        return t[#t]
    end
    local function puesto(id) for _, p in ipairs(A.guardPosts()) do if p.id == id then return p end end end
    A.setGuardPostMode = function(id, m) puesto(id).mode = m return true end
    A.setGuardPostDir = function(id, d) if puesto(id) then puesto(id).dir = d return true end return false end
    A.assignGuardPost = function(id, quien) puesto(id).assignedId = quien return true end
    A.removeGuardPost = function(id) for i, p in ipairs(A.guardPosts()) do if p.id == id then table.remove(L.datos.puestos, i) return true end end return false end
end

function M.pruebas(P)
    local prueba, igual, llamadas, L, base, fueraBase = P.prueba, P.igual, P.llamadas, nil, nil, P.fueraBase
    function base() P.base() L = P.L() end
    prueba("horario: una sola tabla con Enhanced", function()
        base() local function h(id) return L.fichas[id].losAutoSchedule end
        local r = LN.Canal.pedir("horario", {}) igual(#r.gente, #LN.Puente.miembros()) igual(r.gente[1].propio, false) igual(#r.gente[1].cadena, 24) assert(LN.Canal.esSimple(r))
        LN.Canal.pedir("horario", { id = 1, cadena = PRE.night }) igual(h(1), PRE.night) igual(h(2), nil) igual(LN.Puente.turno(1), "night", "duerme de dia") igual(LN.Puente.integrante(1, J.jugador).id, 1)
        LN.Canal.pedir("horario", { preajuste = "day" }) igual(h(2), PRE.day) igual(LN.Puente.turno(1), "day") LN.Canal.pedir("horario", { preajuste = "default" }) igual(h(1), nil) igual(LN.Puente.turno(1), "any")
        -- Lo que toca a esta hora manda sobre salidas, clases y guardias.
        L.fichas[1].order = { kind = "chores" } local todo = function(c) L.fichas[1].losAutoSchedule = string.rep(c, 23) .. "w" end
        todo("r") igual(LN.Puente.ocupadoPorHorario(1), "ocio") todo("s") igual(LN.Puente.ocupadoPorHorario(1), "dormir") igual(LN.Puente.enForma(1, J.jugador), false) todo("w") igual(LN.Puente.ocupadoPorHorario(1), nil) igual(LN.Puente.enForma(1, J.jugador), true)
        L.fichas[1].order.auto = true L.ocio[1] = "Recreation (schedule)" igual(LN.Puente.trabajo(1), "ocio") L.ocio[1] = nil
        L.fichas[1].losAutoSchedule = nil fueraBase()
    end)

    prueba("horario: pintar horas en el panel", function()
        base() local F, t, dicho = LN.UI.FilasHorario, {}, nil
        F.seccion(t, { actualizar = function() end, decir = function(x) dicho = x end })
        local fila = nil for _, d in ipairs(t) do if d.cadena and not fila then fila = d end end
        igual(F.horaEn(10, 720), nil) igual(F.horaEn(719 - LN.Tema.margen, 720), 23)
        local function x(h) return 216 + (h + 0.5) * (720 - 216 - LN.Tema.margen) / 24 end
        fila.pulsar(fila, x(3), 720) igual(L.fichas[1].losAutoSchedule, "aaaw" .. string.rep("a", 20))
        isShiftKeyDown = function() return true end fila.cadena = L.fichas[1].losAutoSchedule fila.pulsar(fila, x(6), 720) igual(L.fichas[1].losAutoSchedule, "aaawwww" .. string.rep("a", 17), "con Mayus, el tramo") isShiftKeyDown = function() return false end
        local tira = nil for i, d in ipairs(t) do if d.nombre == LN.T("Horario_Todos") then tira = t[i + 1] end end tira.pulsar(tira, 499, 500) igual(L.fichas[2].losAutoSchedule, PRE.watch) assert(dicho)
        LN.Canal.pedir("horario", { preajuste = "default" }) fueraBase()
    end)

    prueba("guardias: la lista es la de Enhanced", function()
        base() LN.Guardia.empezar() local d = LN.Estado.datos()
        d.lugares.guardia = { { x = 5, y = 3, z = 0 } } LN.Lugares.empezar() igual(d.lugares.guardia, nil, "los de antes pasan a la suya") igual(#L.datos.puestos, 1) igual(L.datos.puestos[1].dir, "N", "mira hacia fuera")
        for id = 1, 2 do L.Brain.state[id] = {} L.fichas[id].order = { kind = "chores" } L.Bodies.byId[id].getStats = function() return { get = function() return 0.1 end } end end
        LN.Canal.pedir("lugar", { cual = "guardia", x = 12, y = 3, z = 0, dir = "SE" }) igual(L.datos.puestos[2].dir, "SE")
        L.datos.puestos[1].assignedId = 2 J.noche = true LN.Guardia.paso(J.jugador) local o = L.fichas[1].order igual(o.kind, "keep") igual(o.x, 12, "solo el que no tiene a nadie") igual(o.fy, -1)
        local v = LN.Canal.pedir("base").lugares.guardia igual(v[1].quien, LN.Puente.nombre(2)) igual(v[1].fijo, true) igual(v[2].quien, LN.Puente.nombre(1))
        L.fichas[1].losAutoSchedule = string.rep("s", 24) LN.Guardia.paso(J.jugador) igual(L.fichas[1].order.kind, "chores", "le toca dormir") LN.Guardia.paso(J.jugador) igual(L.fichas[1].order.kind, "chores")
        L.fichas[1].losAutoSchedule = string.rep("g", 24) LN.Guardia.paso(J.jugador) igual(L.fichas[1].order.kind, "keep")
        L.fichas[1].losAutoSchedule, J.noche = nil, nil LN.Guardia.paso(J.jugador) LN.Lugares.olvidar(function() return true end) igual(#L.datos.puestos, 0) L.datos.puestos = nil fueraBase()
    end)

    prueba("linternas: se cuelgan para que alumbren", function()
        base() J.noche = true local npc, linterna = L.Bodies.byId[1], J.linterna(0.5) local inv = npc:getInventory()
        igual(LN.Puente.colgarLinterna(1), false) inv:AddItem(linterna) igual(LN.Puente.colgarLinterna(1), true) igual(npc.colgado["Walkie Belt Right"], linterna) igual(linterna.sitio, "Walkie Belt Right")
        igual(LN.Puente.colgarLinterna(1), true) igual(npc.colgado["Walkie Belt Left"], nil, "una sola") inv:Remove(linterna) linterna.caja = nil LN.Puente.colgarLinterna(1) igual(npc.colgado["Walkie Belt Right"], nil, "la que ya no tiene") J.noche = nil fueraBase()
    end)

    prueba("agotados: los de la base se acuestan y el resto en un solo aviso", function()
        base() local V = LN.Vigilancia for id = 1, 2 do L.fichas[id].order = { kind = "follow" } L.Bodies.byId[id].getStats = function() return { get = function(_, k) return k == CharacterStat.FATIGUE and J.fatiga or 0.1 end } end end
        J.fatiga = 0.1 V.avisarAgotados(J.jugador) J.fatiga, J.sueno, J.llamadas = 0.9, 0.9, {} V.avisarAgotados(J.jugador) igual(#llamadas("acuesta"), 2) igual(#llamadas("halo"), 0)
        LN.Config.fijar("DormirSolos", false) J.llamadas = {} V.avisarAgotados(J.jugador) igual(#llamadas("halo"), 1, "un aviso para los dos") igual(#llamadas("acuesta"), 0)
        J.fatiga = 0.1 V.avisarAgotados(J.jugador) J.fatiga = 0.9 L.fichas[1].order, L.fichas[2].order = { kind = "chores" }, { kind = "chores" } J.llamadas = {} V.avisarAgotados(J.jugador) igual(#llamadas("halo"), 0, "quien trabaja en la base se acuesta sin ayuda")
        J.fatiga, J.sueno = nil, nil LN.Config.fijar("DormirSolos", true) fueraBase()
    end)
end

return M
end
