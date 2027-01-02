-- Ayuda de puntería contra personas: lo que Gunsmith quita, devuelto solo mientras sale el tiro de tu personaje.
return function(J)
local M = {}

function M.pruebas(P)
    local prueba, igual = P.prueba, P.igual

    local function arma(que, base, tiene)
        local a = { es = "HandWeapon", que = que, base = base, h = tiene, cambios = 0 }
        a.isAimedFirearm = function() return que ~= "hacha" end
        a.getHitChance, a.setHitChance = function() return a.h end, function(_, n) a.h = math.floor(n) a.cambios = a.cambios + 1 end
        a.getMaxRange, a.getMinAngle = function() return 20 end, function() return 0.9 end
        return a
    end
    local function gente(x, y, hostil, z)
        return { hostil = hostil, getX = function() return x end, getY = function() return y end, getZ = function() return z or 0 end, isDead = function(s) return s.muerta == true end }
    end

    -- Con los avisos del juego en la mano: dispara como él, primero el aviso y luego el cálculo.
    local function con(fn)
        P.base()
        local L, antes = P.L(), { g = Gunsmith, j = getSpecificPlayer, pega = Events.OnWeaponSwingHitPoint, tick = Events.OnTick }
        local cuerpos, hostil = L.Bodies.byId, L.IsHostileNPC
        local m = { pega = {}, tick = {} }
        rawset(Events, "OnWeaponSwingHitPoint", { Add = function(f) table.insert(m.pega, f) end }) rawset(Events, "OnTick", { Add = function(f) table.insert(m.tick, f) end })
        local yo = { getX = function() return 10 end, getY = function() return 10 end, getZ = function() return 0 end, isDoShove = function() return m.empuja == true end }
        yo.getForwardDirection = function() return { getX = function() return 1 end, getY = function() return 0 end } end
        m.yo = yo getSpecificPlayer = function() return yo end
        L.IsHostileNPC = function(n) return n.hostil end
        Gunsmith = { ACCURACY = { baseScale = { handgun = 0.25, rifle = 0.42 } }, IsGun = function(a) return a.que ~= "ajena" end, GunClass = function(a) return a.que end, GunDef = function(a) return { base = { HitChance = a.base } } end }
        function m.frente(...) L.Bodies.byId = { ... } end
        function m.dispara(a, quien) for _, f in ipairs(m.pega) do f(quien or yo, a) end return a.h end
        function m.pasa() for _, f in ipairs(m.tick) do f() end end
        local ok, e = pcall(fn, m)
        Gunsmith, getSpecificPlayer = antes.g, antes.j L.Bodies.byId, L.IsHostileNPC = cuerpos, hostil
        rawset(Events, "OnWeaponSwingHitPoint", antes.pega) rawset(Events, "OnTick", antes.tick)
        LN.Config.fijar("AyudaPunteria", true) LN.Config.fijar("FuerzaPunteria", 100)
        if not ok then error(e, 0) end
    end

    prueba("puntería: contra alguien hostil, el arma recupera lo que le quitó Gunsmith y luego queda como estaba", function() con(function(m)
        igual(LN.Puente.ayudarPunteria(), true) local g, r = arma("handgun", 50, 12), arma("rifle", 45, 18)
        m.frente(gente(20, 10, true)) igual(m.dispara(g), 49) m.pasa() igual(g.h, 49, "LOS repasa los tiros en el fotograma siguiente") m.pasa() igual(g.h, 12)
        igual(m.dispara(r), 44) m.pasa() m.pasa() igual(r.h, 18)
        -- En ráfaga no se suma dos veces, y lo que recalcula Gunsmith a mitad se respeta.
        m.dispara(g) igual(m.dispara(g), 49) m.pasa() igual(m.dispara(g), 49) g:setHitChance(7) m.pasa() m.pasa() igual(g.h, 7)
        m.dispara(g) igual(m.dispara(r), 44) igual(g.h, 7, "al cambiar de arma, la otra queda bien") m.pasa() m.pasa() igual(r.h, 18)
    end) end)

    prueba("puntería: solo tus tiros y solo contra gente hostil", function() con(function(m)
        LN.Puente.ayudarPunteria() local g = arma("handgun", 50, 12)
        local function no(porque) local n = g.cambios m.dispara(g) igual(g.cambios, n, porque) end
        m.frente() no("zombis o nadie") m.frente(gente(20, 10, false)) no("de los tuyos") m.frente(gente(15, 10, false), gente(20, 10, true)) no("uno de los tuyos delante")
        m.frente(gente(0, 10, true)) no("detrás") m.frente(gente(10, 20, true)) no("a un lado") m.frente(gente(40, 10, true)) no("fuera de alcance") m.frente(gente(20, 10, true, 1)) no("en otro piso")
        local muerto = gente(20, 10, true) muerto.muerta = true m.frente(muerto) no("ya muerto")
        m.frente(gente(20, 10, true)) m.empuja = true no("empujar no es disparar") m.empuja = false
        igual(m.dispara(g, { es = "IsoPlayer" }), 12, "los demás apuntan como siempre") igual(m.dispara(arma("hacha", 50, 12)), 12) igual(m.dispara(arma("ajena", 50, 50)), 50, "un arma que no es de Gunsmith no está recortada")
        igual(m.dispara(g), 49)
    end) end)

    prueba("puntería: se apaga, se gradúa y sin Gunsmith no hace nada", function() con(function(m)
        LN.Puente.ayudarPunteria() local g = arma("handgun", 50, 12) m.frente(gente(20, 10, true))
        LN.Config.fijar("AyudaPunteria", false) igual(m.dispara(g), 12) igual(g.cambios, 0) LN.Config.fijar("AyudaPunteria", true)
        LN.Config.fijar("FuerzaPunteria", 50) igual(m.dispara(g), 30) m.pasa() m.pasa() igual(g.h, 12) LN.Config.fijar("FuerzaPunteria", 100)
        -- Si Gunsmith deja de recortar, o cambia por dentro, el arma queda como él diga.
        Gunsmith.ACCURACY.baseScale.handgun = 1 igual(m.dispara(g), 12) Gunsmith.ACCURACY = nil igual(m.dispara(g), 12)
        m.pega, m.tick = {}, {} Gunsmith.GunClass = nil igual(LN.Puente.ayudarPunteria(), false) Gunsmith = nil igual(LN.Puente.ayudarPunteria(), false) igual(#m.pega + #m.tick, 0)
    end) end)

    prueba("modo dios: las balas de la gente no te quitan nada, a los demás sí", function() con(function(m)
        local L, B = P.L(), P.L().BulletHit local original, dados, ficha, dios = B.npcShot, 0, {}, false
        B.npcShot = function(_, a, _, dano, ...) dados = dados + 1 return "suyo", dano, ... end
        m.yo.getModData, m.yo.isGodMod = function() return ficha end, function() return dios end
        LN.Puente.respetarModoDios() LN.Puente.respetarModoDios() local function tiro(a) local n = dados local r = B.npcShot("npc", a, "arma", 3, true, "golpe") return dados - n, r end
        igual(select(1, tiro(m.yo)), 1, "sin modo dios, todo como siempre, y una sola vez") igual(select(2, tiro(m.yo)), "suyo")
        dios = true igual(select(1, tiro(m.yo)), 0) igual(select(2, tiro(m.yo)), true, "con false LOS pegaría por otro camino") igual(select(1, tiro({})), 1, "a otro le da") dios = false
        -- CheatMenuSP lo guarda en la ficha: si ya no está el mod, no vale.
        ficha.CheatMenu = { toggle_god = true } igual(select(1, tiro(m.yo)), 1) CheatMenuSP = {} igual(select(1, tiro(m.yo)), 0) ficha.CheatMenu.toggle_god = false igual(select(1, tiro(m.yo)), 1) CheatMenuSP = nil
        CMR = { state = { godMode = true } } igual(select(1, tiro(m.yo)), 0) CMR.state.godMode = false igual(select(1, tiro(m.yo)), 1) CMR = nil
        m.yo.isGodMod = nil igual(select(1, tiro(m.yo)), 1, "si el juego cambia el nombre, no falla") B.npcShot, B.lnModoDios = original, nil
    end) end)
end

return M
end
