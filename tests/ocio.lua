-- Pruebas del ocio: rocola, recreativas, cine y CD, con una base pequeña y grabaciones inventadas.
return function(J)
local M = {}

function M.mods(L)
    CharacterStat.STRESS, CharacterStat.BOREDOM, CharacterStat.UNHAPPINESS = "e4", "e2", "e3"
    L.Leisure.request = function(id, que) J.llamadas[#J.llamadas + 1] = { "ocio", id, que } L.Brain.state[id].leisure = { kind = que, tv = J.teleOcio } end
end

-- { [identificador] = { video, título } }; los primeros caracteres deciden el género en LN_Discos.
local ROCK, POP, SOUL, BAILE, CLASICA = "c0a6fc65-a", "89108e07-a", "13d6ca10-a", "1f452ba8-a", "8c12c79d-a"
local LIBRO, ACCION, TERROR, ENSENA = "279c63c0-a", "31a726b7-a", "21411665-a", "dedd4e83-a"

function M.pruebas(P)
    local prueba, igual, llamadas, L = P.prueba, P.igual, P.llamadas, nil
    local mundo, antes, caja, npc, br, sonidos, ruidos

    local function dato(id) return { getId = function() return id end, getTranslatedItemDisplayName = function() return "Titulo " .. id end } end
    local function disco(id, video)
        local it = J.cosa(video and "Base.VHS_Retail" or "Base.Disc_Retail", "media", 0.1) it.graba, it.video = id, video == true
        it.isRecordedMedia, it.getMediaData, it.getMediaType = function() return true end, function() return dato(it.graba) end, function() return it.video and 1 or 0 end
        it.setRecordedMediaData = function(_, m) it.graba = m:getId() end
        return it
    end
    local function pon(x, y, lamina, o)
        o = o or {} o.es, o.md = o.es or "IsoObject", {} local k = x .. "," .. y local sq = J.casilla(x, y)
        sq.getObjects = function() return J.lista(mundo[k]) end sq.getRoom = function() return {} end sq.hasGridPower = function() return J.corriente end sq.haveElectricity = function() return false end
        sq.AddWorldInventoryItem = function(_, it) J.suelto[#J.suelto + 1] = it end
        o.getSprite, o.getSquare, o.getObjectIndex, o.getModData = function() return lamina and { getName = function() return lamina end } or nil end, function() return not o.fuera and sq or nil end, function() return o.fuera and -1 or 0 end, function() return o.md end
        o.getFluidAmount = function() return 0 end mundo[k] = { o } return o
    end
    local function aparato(x, y, clase, tipo)
        local dd = { vol = 0 } local o = pon(x, y, nil, { es = clase }) o.dd = dd o.getDeviceData = function() return dd end
        dd.getMediaType, dd.isPlayingMedia, dd.getIsBatteryPowered, dd.getPower, dd.canBePoweredHere = function() return tipo end, function() return dd.pone == true end, function() return false end, function() return 0 end, function() return J.corriente end
        dd.getIsTurnedOn, dd.setIsTurnedOn, dd.getDeviceVolume, dd.setDeviceVolume = function() return dd.on == true end, function(_, v) dd.on = v end, function() return dd.vol end, function(_, v) dd.vol = v end
        dd.hasMedia, dd.getMediaData = function() return dd.dentro ~= nil end, function() return dd.dentro and dato(dd.dentro) end
        dd.addMediaItem = function(_, it) it.caja:Remove(it) dd.dentro = it.graba end dd.removeMediaItem = function(_, c) c:AddItem(disco(dd.dentro, tipo == 1)) dd.dentro, dd.pone = nil, false end
        dd.StartPlayMedia = function() assert(dd.on, "sin encender no reproduce") dd.pone = true end
        return o
    end
    local function segundo(n) for _ = 1, n or 1 do J.reloj = J.reloj + 1100 LN.Ocio.vigilar() end end
    -- Lo que hace alguien en un rato libre, hasta que termina.
    local function rato(horas)
        local k, n = L.propias.lnOcio, 0 J.hora, J.reloj, J.llamadas = J.hora + (horas or 0), J.reloj + 310000, {}
        local x = { id = 2, npc = npc, br = br, rec = L.fichas[2], role = "companion", now = J.reloj }
        while k.wants(x) and n < 30 do k.run(x) J.reloj, x.now, n = J.reloj + 3000, J.reloj + 3000, n + 1 end
        assert(n < 30, "no termina") return n > 0
    end
    local function gustos(t) LN.Discos.gustos = function() local g = {} for _, l in ipairs({ LN.Discos.MUSICA, LN.Discos.CINE, { "juegos" } }) do for _, k in ipairs(l) do g[k] = t[k] or "normal" end end return g end LN.Ocio.empezar() end
    local function rocola() return LN.Estado.datos().ocio.rocolas["5,5,0"] end
    local function usa(accion, d) d = d or {} return LN.Canal.pedir("usarocio", { x = d.x or 5, y = d.y or 5, z = 0, accion = accion, disco = d.disco }) end

    local function empieza()
        P.base() L = P.L() J.hora, J.corriente, J.azar, mundo, sonidos, ruidos, J.suelto = 400, true, 0, {}, {}, 0, {} -- Las cuatro de la tarde.
        antes = { celda = getCell, mundo = getWorld, radio = getZomboidRadio, ins = instanceItem, ruido = addSound, lu = luautils, gustos = LN.Discos.gustos, cerca = L.Auto.isNearBase, noche = L.isNight, base = L.Storage.base, x = J.jugador.getX, y = J.jugador.getY, st = J.jugador.getStats, cosas = J.misCosas }
        getCell = function() return { getGridSquare = function(_, x, y, z) local c = mundo[x .. "," .. y] if z ~= 0 or J.sinCargar then return nil end if c and c[1] then return c[1].getSquare() end local sq = J.casilla(x, y) sq.getObjects = function() return J.lista({}) end return sq end, getZombieList = function() return J.lista({}) end } end
        getWorld = function() return { getFreeEmitter = function() local em = {} em.playSound = function(_, s) sonidos[em] = s return 7 end em.isPlaying = function() return sonidos[em] ~= nil end em.stopSound = function() sonidos[em] = nil end em.setVolume = function(_, _, v) em.v = v J.volumen = v end return em end } end
        getZomboidRadio = function() return { getRecordedMedia = function() return { getMediaData = function(_, id) return dato(id) end } end } end
        instanceItem = function(t) assert(t == "Base.Disc_Retail") return disco("?") end addSound = function(o, _, _, _, r) assert(o) ruidos = r end
        antes.cola = ISTimedActionQueue ISTimedActionQueue = setmetatable({ getTimedActionQueue = function() return { queue = { {} } } end }, { __index = antes.cola })
        luautils = { walkAdj = function() return J.sinPaso ~= true end } L.Auto.isNearBase = function() return true end L.isNight = function() return J.noche == true end
        L.Storage.base = function() return { parts = { { x1 = 0, y1 = 0, x2 = 12, y2 = 12 } } } end J.noche, J.sinCargar, J.sinPaso, J.teleOcio = nil, nil, nil, nil
        J.jugador.getX, J.jugador.getY = function() return 5 end, function() return 5 end J.jugador.isAsleep = function() return false end
        J.jugador.getDescriptor = function() return { getForename = function() return "Yo" end, getSurname = function() return "Mismo" end } end
        J.estados = {} J.jugador.getStats = function() return { add = function(_, k, n) assert(k) J.estados[k] = (J.estados[k] or 0) + n end, get = function() return 0 end, getNumChasingZombies = function() return 0 end, getNumVeryCloseZombies = function() return 0 end } end
        J.misCosas = J.bolsa("none") J.misCosas.getAllEvalRecurse = function(b, f) local t = {} for _, it in ipairs(b.t) do if f(it) then t[#t + 1] = it end end return J.lista(t) end
        caja = J.mueble("crate", 3, 0, 999) J.deposito(L, { caja }) L.Storage.mark(caja, 0, "media", true) L.Storage.placeFor = function() return {}, caja.c, J.casilla(3, 0) end
        npc, br = L.Bodies.byId[2], {} L.Brain.state = { [2] = br } L.fichas[2].order = { kind = "chores" } npc.getY = function() return 5 end
        local inv = npc:getInventory() for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end inv.getFirstEvalRecurse = inv.getFirstEvalRecurse
        LN.Estado.datos().ocio = { rocolas = {}, gente = {}, maquinas = {}, vistas = {}, mios = {} } LN.Puente.Yo.olvidar() gustos({})
    end
    local function mira() LN.Puente.Yo.olvidar() for _ = 1, 40 do segundo() end end
    local function acaba()
        LN.Puente.callarTodo() ISTimedActionQueue = antes.cola getCell, getWorld, getZomboidRadio, instanceItem, addSound, luautils, LN.Discos.gustos = antes.celda, antes.mundo, antes.radio, antes.ins, antes.ruido, antes.lu, antes.gustos
        L.Auto.isNearBase, L.isNight, L.Storage.base, J.jugador.getX, J.jugador.getY, J.jugador.getStats, J.misCosas = antes.cerca, antes.noche, antes.base, antes.x, antes.y, antes.st, antes.cosas
        for _, d in ipairs(LN.Config.LISTA) do if d.grupo == "Animo" then LN.Config.fijar(d.id, d.defecto) end end LN.Puente.Yo.olvidar() J.azar = nil P.fueraBase()
    end
    local function suena() for _, s in pairs(sonidos) do return s end end

    prueba("ocio: generos y gustos", function()
        local D = LN.Discos igual(D.genero(ROCK), "rock") igual(D.genero(LIBRO), "palabra") igual(D.esMusica(LIBRO), false) igual(D.genero(TERROR), "terror")
        RecMedia = { [ENSENA] = { category = "Retail-VHS", lines = { { codes = "BOR-1" }, { codes = "CRP+0.5" } } }, ["casera-1"] = { category = "Home-VHS" }, ["ajena-1"] = { category = "Retail-VHS", lines = { { codes = "BOR-1,STS-1" } } } }
        igual(D.esCine(ENSENA), false, "ensena") igual(D.genero("casera-1"), "familiar") igual(D.genero("ajena-1"), "otros") igual(D.esMusica("ajena-2"), true, "disco de otro mod") RecMedia = nil
        local a, b = D.gustos(7, "Ana Perez"), D.gustos(7, "Ana Perez") for k, v in pairs(a) do igual(b[k], v) end
        for id = 1, 200 do local g, n = D.gustos(id, "P" .. id), { gusta = 0, no = 0, normal = 0 } for _, k in ipairs(D.MUSICA) do n[g[k]] = n[g[k]] + 1 end igual(n.gusta, 2) igual(n.no, 1) end
    end)

    prueba("ocio: tu enciendes la rocola y anima a quien la oye", function()
        empieza() pon(5, 5, "recreational_01_0") gustos({ rock = "gusta" }) segundo() igual(LN.Canal.pedir("muebleocio", { x = 1, y = 1, z = 0 }), nil)
        igual(LN.Canal.pedir("muebleocio", { x = 5, y = 5, z = 0 }).estado, "apagada") igual(rocola(), nil, "mirar no guarda nada") igual(usa("alternar"), true) segundo(6) igual(suena(), "LN_Musica_viejas") igual(ruidos, 14)
        assert(math.abs(J.volumen - 0.455) < 0.001) for _ = 1, 16 do LN.Ocio.repasar(J.jugador) end igual(#llamadas("anima"), 1, "a 0.4 por hora, un punto en dos horas y media") assert(J.estados.e2 < 0 and J.estados.e3 < 0 and J.estados.e4 < 0)
        J.corriente = false segundo() igual(suena(), nil) igual(LN.Canal.pedir("muebleocio", { x = 5, y = 5, z = 0 }).estado, "sinluz") J.corriente = true segundo() igual(suena(), "LN_Musica_viejas", "vuelve sola")
        J.noche = true segundo() igual(suena(), nil) LN.Config.fijar("RocolaNoche", true) segundo() igual(suena(), "LN_Musica_viejas") J.noche = nil
        ruidos = 0 LN.Config.fijar("RocolaAtrae", false) segundo(8) igual(ruidos, 0) igual(usa("alternar"), true) segundo() igual(suena(), nil) LN.Config.fijar("Ocio", false) igual(usa("alternar"), false) igual(LN.Canal.pedir("ocio"), nil) acaba()
    end)

    prueba("ocio: los discos mejoran la rocola", function()
        empieza() local o = pon(5, 5, "recreational_01_1") gustos({ rock = "gusta", pop = "no" }) usa("alternar") for _, id in ipairs({ ROCK, ROCK, POP, LIBRO }) do J.misCosas:AddItem(disco(id)) end J.misCosas:AddItem(disco(ACCION, true))
        igual(#LN.Canal.pedir("muebleocio", { x = 5, y = 5, z = 0 }).nuevos, 3, "los de musica") igual(usa("poner"), true) igual(#rocola().discos, 2, "sin repetir") igual(#J.misCosas.t, 3, "se queda con el repetido, el libro y la cinta")
        local v = LN.Canal.pedir("muebleocio", { x = 5, y = 5, z = 0 }) igual(v.nivel, 2) igual(v.faltan, 3) assert(LN.Canal.esSimple(LN.Canal.pedir("ocio"))) usa("siguiente") segundo() igual(suena(), "LN_Musica_rock") J.hora = J.hora + 1 segundo() igual(suena(), "LN_Musica_pop", "cambia cada hora")
        J.llamadas = {} for _ = 1, 12 do LN.Ocio.repasar(J.jugador) end igual(#llamadas("anima"), 0, "no le gusta el pop") usa("siguiente") segundo() for _ = 1, 12 do LN.Ocio.repasar(J.jugador) end igual(#llamadas("anima"), 2, "el rock, si")
        J.misCosas:AddItem(disco("ajeno-1")) usa("poner") segundo() igual(suena(), "LN_Musica_viejas", "disco de otro mod") igual(usa("sacar", { disco = "ajeno-1" }), true) J.misCosas:Remove(J.misCosas.t[#J.misCosas.t]) igual(usa("sacar", { disco = POP }), true) igual(#rocola().discos, 1) igual(#J.misCosas.t, 4) usa("volumen") igual(rocola().volumen, 3)
        J.emitir("OnObjectAboutToBeRemoved", o) igual(#J.suelto, 1, "caen al suelo") igual(J.suelto[1].graba, ROCK) igual(rocola(), nil) acaba()
    end)

    prueba("ocio: los supervivientes ponen musica y meten discos", function()
        empieza() pon(5, 5, "recreational_01_0") caja.c:AddItem(disco(LIBRO)) caja.c:AddItem(disco(POP)) caja.c:AddItem(disco(ROCK)) mira() gustos({ rock = "gusta" })
        igual(rato(), true) igual(rocola().encendida, true) igual(rato(), false, "luego, a trabajar") igual(rato(5), true) igual(rocola().discos[1], ROCK, "antes el suyo") igual(rato(5), true) igual(#rocola().discos, 2) igual(rato(5), false, "el audiolibro no") igual(#caja.c.t, 1)
        usa("alternar") igual(rato(5), false, "la apagaste tu") igual(rato(8), true) igual(rocola().encendida, true)
        rocola().encendida, J.noche = false, true igual(rato(5), false) J.noche = nil L.fichas[2].order = { kind = "follow" } igual(rato(5), false) L.fichas[2].order = { kind = "chores" } LN.Config.fijar("Ocio", false) igual(rato(5), false) acaba()
    end)

    prueba("ocio: recreativas, por turnos y con records", function()
        empieza() pon(7, 7, "recreational_01_16") pon(9, 9, "recreational_01_25") pon(8, 9, "recreational_01_24") mira() gustos({ juegos = "gusta" }) igual(#LN.Canal.pedir("ocio").muebles, 2, "el pinball cuenta una vez")
        igual(LN.Canal.pedir("muebleocio", { x = 9, y = 9, z = 0 }).x, 8) igual(usa("jugar", { x = 7, y = 7 }), true) local d = LN.Estado.datos().ocio igual(d.maquinas["7,7,0"].quien, "yo") igual(LN.Canal.pedir("muebleocio", { x = 7, y = 7, z = 0 }).tuyo, true) assert(J.estados.e2 < 0)
        J.azar = 79 igual(rato(), true) J.azar = 0 mundo["8,9"], mundo["9,9"] = nil, nil igual(#llamadas("anima"), 1) igual(llamadas("anima")[1][3], 2, "1.5 por 1.5") for _ = 1, 2 do rato(4.5) end igual(d.gente["2"].partidas, 1, "al dia siguiente se empieza de nuevo") igual(d.gente["2"].total, 3)
        br.lnOcio = { plan = { que = "jugar", p = { x = 7, y = 7, z = 0 } } } igual(usa("jugar", { x = 7, y = 7 }), false, "ocupada") br.lnOcio = nil J.corriente = false igual(usa("jugar", { x = 7, y = 7 }), false) J.corriente, J.sinPaso = true, true igual(usa("jugar", { x = 7, y = 7 }), false) acaba()
    end)

    prueba("ocio: cine del genero que gusta, y todo vuelve a su sitio", function()
        empieza() local tv = aparato(8, 3, "IsoTelevision", 1) J.teleOcio = tv RecMedia = { [ENSENA] = { category = "Retail-VHS", lines = { { codes = "CRP+1" } } } } J.jugador.getX = function() return 30 end
        for _, id in ipairs({ ENSENA, ACCION, TERROR }) do caja.c:AddItem(disco(id, true)) end mira() gustos({ terror = "gusta", accion = "no" }) igual(rato(), true) igual(tv.dd.dentro, TERROR) igual(tv.dd.pone, true) igual(tv.md.LOS_TapeFrom.x, 3) igual(#llamadas("ocio"), 1)
        for _ = 1, 6 do LN.Ocio.repasar(J.jugador) end igual(#llamadas("anima"), 3, "tres puntos por hora con lo que le gusta") segundo(8) igual(tv.dd.on, true, "mientras se ve no se toca")
        tv.dd.pone = false segundo(8) igual(tv.dd.on, true, "aun la mira") br.leisure = nil segundo(8) igual(tv.dd.on, false) igual(tv.dd.dentro, nil) igual(#caja.c.t, 3, "la cinta vuelve") igual(rato(5), false, "ya la vio y las otras no le gustan o ensenan") igual(rato(120), true) RecMedia = nil acaba()
    end)

    prueba("ocio: sin rocola, un disco en el reproductor", function()
        empieza() J.jugador.getX = function() return 30 end local r = aparato(4, 8, "IsoWaveSignal", 0) caja.c:AddItem(disco(LIBRO)) caja.c:AddItem(disco(SOUL)) mira() igual(rato(), true) igual(r.dd.dentro, SOUL) J.llamadas = {} for _ = 1, 16 do LN.Ocio.repasar(J.jugador) end igual(#llamadas("anima"), 1)
        r.dd.pone = false segundo(8) igual(r.dd.on, false) igual(#caja.c.t, 2) pon(5, 5, "recreational_01_0") mira() rato(5) igual(rocola().encendida, true) igual(rato(5), true, "mete el disco") igual(rato(5), false, "con rocola no hace falta") acaba()
    end)

    prueba("ocio: tu personaje se distrae solo y cambias sus gustos", function()
        empieza() pon(5, 5, "recreational_01_0") pon(7, 7, "recreational_01_20") mira() igual(LN.Ocio.entretener(J.jugador), true) igual(rocola().encendida, true) for _ = 1, 3 do igual(LN.Ocio.entretener(J.jugador), true) end igual(LN.Ocio.entretener(J.jugador), false, "ya jugo bastante hoy")
        igual(LN.Ocio.gusto("yo", "rock"), "normal") igual(LN.Canal.pedir("gustoocio", { que = "rock" }), true) igual(LN.Ocio.gusto("yo", "rock"), "no") LN.Canal.pedir("gustoocio", { que = "rock" }) igual(LN.Ocio.gusto("yo", "rock"), "gusta") igual(LN.Canal.pedir("gustoocio", { que = "nada" }), false)
        LN.Canal.pedir("gustoocio", { que = "terror" }) LN.Canal.pedir("gustoocio", { que = "terror" }) igual(LN.Ocio.meGusta(disco(TERROR, true)), true) igual(LN.Ocio.meGusta(disco(ACCION, true)), false) acaba()
    end)

    prueba("ocio: el menu del boton derecho", function()
        empieza() local o, m = pon(5, 5, "recreational_01_0"), J.menu() J.misCosas:AddItem(disco(ROCK)) J.misCosas:AddItem(disco(POP)) LN.UI.MenuOcio.llenar(0, m, { o }, false) igual(#m.opciones, 1) local maq = pon(7, 7, "recreational_01_16") local n = J.menu() LN.UI.MenuOcio.llenar(0, n, { maq }, false) igual(#n.opciones, 1) igual(n.opciones[1].notAvailable, false) n.opciones[1].elegir()
        assert(LN.Estado.datos().ocio.maquinas["7,7,0"]) local otro = J.menu() LN.UI.MenuOcio.llenar(0, otro, { { getSquare = function() return J.casilla(1, 1) end } }, false) igual(#otro.opciones, 0) acaba()
    end)
end

--- La sección con un poco de todo, para la captura.
function M.escena(p)
    local function m(d) d.x, d.y, d.z = 1, 1, 0 return d end
    LN.Ocio.ver = function()
        local yo = {} for i, g in ipairs({ "pop", "rock", "country", "soul", "baile", "clasica" }) do yo[i] = { que = g, gusto = i < 3 and "gusta" or i == 6 and "no" or "normal" } end
        return { yo = yo, muebles = {
            m({ tipo = "rocola", nivel = 2, estado = "suena", genero = "rock", encendida = true, volumen = 2, faltan = 1, nuevos = { {}, {} }, discos = { { id = "a", titulo = "CD: The Bojangles - Best of the Bojangles", genero = "rock", suena = true }, { id = "b", titulo = "CD: Every Reason - Your Smile. Your Kiss.", genero = "pop" }, { id = "c", titulo = "CD: Hank Gilman - I Swear", genero = "country" }, { id = "d", titulo = "CD: Yvette Franklin - Get Funky!", genero = "soul" } } }),
            m({ tipo = "maquina", juego = "oids", luz = true, libre = true, puntos = 8200, quien = "Ana Perez" }), m({ tipo = "maquina", juego = "paws", luz = false }),
        }, gente = {
            { id = 1, nombre = "Ana Perez", juegos = "gusta", musica = { gusta = { "rock", "soul" }, no = { "baile" } }, cine = { gusta = { "terror", "accion" }, no = { "drama" } } },
            { id = 2, nombre = "Beto Perez", juegos = "no", musica = { gusta = { "country", "clasica" }, no = { "rock" } }, cine = { gusta = { "comedia", "familiar" }, no = { "terror" } } },
        } }
    end
    p.abiertas.ocio = "r1" p:irA("comunidad/ocio")
end

return M
end
