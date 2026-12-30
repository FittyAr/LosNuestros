-- Pruebas de la práctica en los ratos libres y de aprender lo que piden las obras.
return function(J)
local M = {}

function M.mods() end

function M.pruebas(P)
    local prueba, igual, L = P.prueba, P.igual, P.L

    local function puesto()
        P.base() local l = L() l.Auto.isNearBase = function() return true end for id, n in pairs(l.Bodies.byId) do n.nivel = id == 2 and 1 or 0 n.getPerkLevel = function(_, h) return h == "Woodwork" and n.nivel or 0 end n.getZ = function() return 0 end n.hasTrait = function() return false end end
        local npc, br = l.Bodies.byId[2], {} l.Brain.state[2], l.fichas[2].order = br, { kind = "chores" } for _, r in pairs(l.fichas) do r.studyFor = nil end
        local inv = npc:getInventory() for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end
        local caja = J.mueble("crate", 3, 0, 999) J.deposito(l, { caja }) l.Storage.mark(caja, 0, "tools", true)
        local function hace(horas) local k, n = l.propias.lnPractica, 0 J.hora, J.reloj, J.llamadas = J.hora + (horas or 0), J.reloj + 310000, {} local x = { id = 2, npc = npc, br = br, rec = l.fichas[2], role = "companion", now = J.reloj }
            while k.wants(x) and n < 30 do k.run(x) J.reloj, x.now, n = J.reloj + 3000, J.reloj + 3000, n + 1 end local xp = {} for _, c in ipairs(J.llamadas) do if c[1] == "xp" then xp[#xp + 1] = c end end return #xp, xp[1] end
        return l, npc, caja, hace
    end
    local function tablas(caja) local n = 0 for _, it in ipairs(caja.c.t) do if it.tipo == "Base.Plank" then n = n + 1 end end return n end

    prueba("aprender: ensayan con lo que sobra, dos veces al dia", function()
        local l, npc, caja, hace = puesto() J.hora = 400 LN.Formacion.empezar() for _ = 1, 11 do caja.c:AddItem(J.cosa("Base.Plank", "tools", 1)) end
        igual(hace(), 0, "sin meta, no") igual(LN.Canal.pedir("meta", { id = 2, habilidad = "Woodwork", nivel = 3 }), true)
        local n, xp = hace() igual(n, 1) igual(xp[2], 2) igual(tablas(caja), 10, "gasta una") igual(#npc:getInventory().t, 0) igual(hace(1), 0, "aun no toca") igual(hace(12), 0, "las ultimas diez no") for _ = 1, 5 do caja.c:AddItem(J.cosa("Base.Plank", "tools", 1)) end
        LN.Config.fijar("Practica", false) igual(hace(), 0) LN.Config.fijar("Practica", true) local bloque = LN.Puente.bloque LN.Puente.bloque = function() return "w" end igual(hace(), 0, "en horas de trabajo no") LN.Puente.bloque = function() return "r" end igual(hace(), 1) LN.Puente.bloque = bloque
        LN.Estado.datos().obras.lista[1] = { n = 1, id = "silla", que = "Wood_Chair_Lvl1", x = 1, y = 1, z = 0, materiales = { { "Base.Plank", 2 } }, puesto = {} } igual(hace(13), 0, "lo esperan las obras") LN.Estado.datos().obras.lista[1] = nil igual(hace(), 1)
        npc.nivel = 3 igual(hace(13), 0, "ya sabe") l.fichas[2].studyFor, l.Brain.state[2] = nil, nil P.fueraBase()
    end)

    prueba("aprender: lo que piden las obras y nadie sabe", function()
        local l = puesto() l.niveles = { Wood_Bed = 4 } local craft = l.Skills.nameOf l.Skills.nameOf = function() return "Woodwork" end LN.Estado.datos().obras.lista[1] = { n = 1, id = "cama", que = "Wood_Bed", x = 1, y = 1, z = 0, materiales = {}, puesto = {} }
        igual(#LN.Obras.sinSaber(), 1) igual(LN.Obras.sinSaber()[1].nivel, 4) LN.Config.fijar("MetasPorObras", false) LN.Formacion.repasar(J.jugador) igual(l.fichas[2].studyFor, nil) LN.Config.fijar("MetasPorObras", true)
        LN.Formacion.repasar(J.jugador) igual(l.fichas[2].studyFor.Woodwork, 4, "quien mas sabe") LN.Formacion.repasar(J.jugador) for id, r in pairs(l.fichas) do if id ~= 2 then igual(r.studyFor, nil, "con una persona basta") end end
        l.fichas[2].studyFor, l.niveles, l.Skills.nameOf, LN.Estado.datos().obras.lista[1], l.Brain.state[2] = nil, {}, craft, nil, nil P.fueraBase()
    end)
end

return M
end
