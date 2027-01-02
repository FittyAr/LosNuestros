-- Lo que hace falta de LOS para fabricar, y las pruebas de las funciones de comunidad.
return function(J)
local M = {}
local Mudanza, Relevo = J.mudanza, J.relevo

--- Un libro de habilidad para J.objeto.
function M.libro(tipo, materia, desde)
    J.objetos[tipo] = { "books", "SkillBook", tipo }
    local antes = instanceItem
    instanceItem = function(t)
        local it = antes(t)
        if t == tipo then
            it.es = "Literature"
            it.getSkillTrained, it.getLvlSkillTrained = function() return materia end, function() return desde end
            it.getMaxLevelTrained, it.getNumberOfPages = function() return desde + 1 end, function() return 200 end
        end
        return it
    end
end

--- Recetas: L.recetas = { [nombre] = { da = "Base.Bandage", n = 2, puede = { [id] = veces }, sabe = { [id] = true } } }.
function M.mods(L)
    Mudanza.mods(L)
    Relevo.mods(L)
    L.recetas, ResourceType = {}, { Item = "item" }
    local function lista()
        local t = {}
        for nombre, r in pairs(L.recetas) do
            r.objeto = r.objeto or { nombre = nombre, getScriptObjectFullType = function() return nombre end, getOutputs = function()
                return J.lista({ { getResourceType = function() return "item" end, getIntAmount = function() return r.n or 1 end, getPossibleResultItems = function() return J.lista({ { getFullName = function() return r.da end } }) end } })
            end }
            t[#t + 1] = r.objeto
        end
        return t
    end
    -- Habilidades y libros: J.libros = { [tipo] = { materia, desde } }.
    getmetatable("").__index.getName = function(x) return x == "Tailoring" and "Sastrer\239\191\189a" or x end
    getmetatable("").__index.getXpForLevel = function(_, n) return n * 100 end
    CharacterTrait, SkillBook = { ILLITERATE = "noLee" }, { Carpentry = { perk = "Woodwork" }, FirstAid = { perk = "Doctor" } }
    J.leidas = {}
    L.Skills = {
        PERKS = { "Woodwork", "Doctor", "Aiming", "Strength", "Tailoring" }, level = function(npc, h) return npc:getPerkLevel(h) end, nameOf = function(perk) return perk end,
        addXp = function(npc, perk, n) J.llamadas[#J.llamadas + 1] = { "xp", npc.id, perk, n } end,
    }
    L.Leisure = L.Leisure or {}
    L.Leisure.study = function() end
    L.Leisure.endBreak = function(id, br) br.breakUntilH = nil J.llamadas[#J.llamadas + 1] = { "finlibre", id } end
    local function rec(x) return type(x) == "table" and x or L.fichas[x] end
    L.Morale = {
        of = function(r) return r.morale or 65 end, ask = function(id) J.llamadas[#J.llamadas + 1] = { "pregunta", id } end,
        canPromise = function(id) local r = rec(id) return (r.morale or 65) < 25 and r.moraleAsked ~= nil and r.moralePromiseAt == nil end, promise = function(id) rec(id).moralePromiseAt = J.hora end,
        bump = function(r, n, que) J.llamadas[#J.llamadas + 1] = { "anima", r.id, n, que } r.morale = (r.morale or 65) + n end,
    }
    L.Bonds = { closest = function(r) return r.mejor end, kindOf = function() return "close" end, add = function(r, otro, n) J.llamadas[#J.llamadas + 1] = { "vinculo", r.id, otro, n } end }
    -- Grupos vecinos: L.grupos = { [clave] = dueño }, L.oye: si llega la radio.
    L.grupos, L.asuntos, L.tablon, L.oye = {}, {}, {}, true
    local function apunta(...) J.llamadas[#J.llamadas + 1] = { ... } return true end
    L.Standing.byKey, L.Standing.homeOf = function(k) return L.grupos[k] end, function(o) return o.casa end
    L.Yours.open, L.Yours.canDemand = function() return L.asuntos end, function(o) return o.pagara == true end
    L.Board = { taken = function() return L.tablon end }
    L.RadioDesk = {
        groups = function()
            local t = { { special = "call", key = "c1" } }
            for k, o in pairs(L.grupos) do t[#t + 1] = { key = k, owner = o, name = o.id, level = o.nivel, standing = o.valor or 0, channel = o.canal, reach = L.oye, request = o.pide, people = 4 } end
            return t
        end,
        send = function(_, k, que) return apunta("dice", k, que) end, answer = function(_, k, id, r, frase) return apunta("contesta", k, id, r, frase) end,
    }
    -- Conjuntos de Enhanced: L.tarda deja a medias el cambio y guarda en L.acaba cómo terminarlo.
    local G = {} L.Auto.GearBarricade = G
    G.getOutfits = function(id) local r = L.fichas[id] r.conjuntos = r.conjuntos or {} return r.conjuntos end
    G.saveCurrentOutfit = function(id, i, nombre) if not L.Bodies.byId[id] then return false end G.getOutfits(id)[i] = { name = nombre, items = { ["Base.Casco"] = true, ["Base.Chaleco"] = true }, primary = "Base.Hammer" } return true, 2 end
    G.deleteOutfit = function(id, i) G.getOutfits(id)[i] = nil return true end
    G.applyOutfit = function(id, i, quien) apunta("viste", id, i) L.acaba = function() quien:setHaloNote("x") end if not L.tarda then L.acaba() end return true end
    L.Auto.DossierData = { get = function(id) return (L.fichas[id] or {}).ficha end, sortedWeapons = function(id) return { ((L.fichas[id] or {}).ficha or {}).weapon } end }
    -- Obras: J.obras apunta lo que se levanta; L.falloObra, que no se pudo. L.niveles: lo que pide cada una.
    ZombRandFloat = function(a) return a end
    ItemTag.HAMMER, J.obras, L.niveles = "martillo", {}, {}
    local function cara(nombre) return { getzLayers = function() return 1 end, getWidth = function() return ({ Wood_Bed = 2, FW_CommandRadioDesk = 2, Wood_Bookcase_Lvl1 = 2, RainCollector_Tarp = 2 })[nombre] or 1 end, getHeight = function() return 1 end, getTileInfo = function(_, x) return { getSpriteName = function() return nombre .. x end } end } end
    SpriteConfigManager = { GetObjectInfo = function(nombre)
        if nombre == "ChickenHutch" then return nil end
        local function n() return (LastOnesStanding.niveles or {})[nombre] or 0 end
        local r = { nombre = nombre, nivel = n, getTranslationName = function() return nombre end, getTimedActionScript = function() end, needToBeLearn = function() return false end, getTime = function() return 200 end, getRequiredSkillCount = function() return n() > 0 and 1 or 0 end, getRequiredSkill = function() return { getPerk = function() return "Woodwork" end, getLevel = n } end }
        return { getFace = function(_, n) return n == 1 and cara(nombre) or nil end, getRecipe = function() return { getCraftRecipe = function() return r end } end }
    end }
    ISBuildIsoEntity = { new = function(_, _, _, lado) return lado end }
    L.Camps = { buildThing = function(npc, sq, que, con)
        if L.falloObra then return false, "x", L.falloObra == "nunca" end
        J.obras[#J.obras + 1] = { que = que, x = sq:getX(), quien = npc.id, piezas = #con, lado = ISBuildIsoEntity:new(npc, nil, 1) }
        return true
    end }
    local mira
    L.Craft = {
        recipes = lista, able = function(npc, r) if r.nivel then return npc:getPerkLevel("Woodwork") >= r.nivel() end local s = L.recetas[r.nombre].sabe return s == nil or s[npc.id] == true end,
        look = function(id) mira = { id = id, done = false, list = {}, now = J.reloj, recipes = lista() } J.llamadas[#J.llamadas + 1] = { "mira", id } return mira end,
        work = function() if mira and not mira.done then
            for _, r in ipairs(mira.recipes) do local n = (L.recetas[r.nombre].puede or {})[mira.id] if n then table.insert(mira.list, { name = r.nombre, count = n }) end end
            mira.done = true
        end return mira end,
        start = function(id, nombre, n) J.llamadas[#J.llamadas + 1] = { "fabrica", id, nombre, n } L.fichas[id].order = { kind = "craft", recipe = nombre, count = n, was = L.fichas[id].order } return true end,
    }
end

function M.pruebas(P)
    local prueba, igual, L, dar, llamadas = P.prueba, P.igual, P.L, P.dar, P.llamadas
    Mudanza.pruebas(P)
    Relevo.pruebas(P)
    J.horario.pruebas(P)
    J.marcador.pruebas(P)
    J.avisos.pruebas(P)
    J.plano.pruebas(P)
    J.asistente.pruebas(P)
    J.fantasma.pruebas(P)
    J.vista.pruebas(P)
    J.autonomia.pruebas(P)
    J.provisiones.pruebas(P)
    J.planos.pruebas(P)
    J.libres.pruebas(P)
    J.mezcla.pruebas(P)
    J.armas.pruebas(P)
    J.punteria.pruebas(P)
    J.generador.pruebas(P)
    J.platos.pruebas(P)

    prueba("existencias: fabrican lo que falta y buscan lo que no pueden", function()
        P.base() local caja = J.mueble("crate", 41, 60, 99) caja.marca = { types = { medical = true } } J.deposito(L(), { caja }) local l = L()
        for _, id in ipairs({ 1, 2 }) do l.fichas[id].order = { kind = "chores" } LN.Base.asignar(id, true) end
        for _, n in pairs(l.Bodies.byId) do n.getStats = function() return { get = function() return 0.2 end } end end
        local function pasa() J.hora = J.hora + 0.17 J.reloj = J.reloj + 11000 LN.Puente.recontar() J.llamadas = {} LN.Existencias.repasar(J.jugador) end
        local function ver(i) return LN.Canal.pedir("base").existencias[i] end
        l.recetas = { Vendas = { da = "Base.Bandage", n = 2, puede = { [2] = 8 }, sabe = { [2] = true } } } l.guardado = J.contenedor("Base.Hammer")
        igual(LN.Canal.pedir("existencia", { tipo = "Base.Bandage", minimo = 5 }), true) igual(LN.Canal.pedir("existencia", { tipo = "Base.Nada", minimo = 5 }), false) igual(LN.Canal.pedir("existencia", { tipo = "Base.Nails", minimo = 0 }), false)
        igual(ver(1).estado, "pendiente") igual(ver(1).hay, 0) assert(LN.Canal.esSimple(LN.Canal.pedir("base")))
        pasa() pasa() local f = llamadas("fabrica")[1] or {} if not f[2] then pasa() f = llamadas("fabrica")[1] end
        igual(f[2], 2, "quien puede") igual(f[4], 3, "cinco vendas, de dos en dos") igual(ver(1).estado, "haciendo") igual(ver(1).quien, "Beto Perez") igual(#LN.Existencias.faltan(), 0, "no se busca lo que se hace")
        pasa() igual(#llamadas("mira"), 0, "un encargo cada vez") for _ = 1, 6 do caja.c:AddItem(J.objeto("Base.Bandage")) end l.fichas[2].order = l.fichas[2].order.was pasa() igual(ver(1).estado, "bien") igual(#llamadas("fabrica"), 0)
        -- Sin receta: lo trae la salida automática.
        LN.Existencias.poner("Base.Nails", 10) pasa() igual(ver(2).estado, "sinReceta") LN.Puente.existencias = LN.Puente.existencias J.reloj = J.reloj + 11000 igual(LN.Canal.pedir("base").motivo, "saldran") igual(LN.Base.faltas()[1].clave, "t:Base.Nails")
        J.llamadas = {} LN.Base.repasar(J.jugador) igual(#llamadas("explore"), 1) assert(string.find(llamadas("halo")[1][2], "Clavos", 1, true)) igual(ver(2).estado, "buscando") igual(#LN.Base.faltas(), 0)
        LN.Existencias.sumar("Base.Nails", 10) igual(#LN.Existencias.faltan(), 0) LN.Config.fijar("BuscarExistencias", false) igual(#LN.Existencias.faltan(), 0) LN.Config.fijar("BuscarExistencias", true)
        igual(LN.Canal.pedir("existencia", { tipo = "Base.Nails" }), true) igual(#LN.Canal.pedir("base").existencias, 1) P.fueraBase()
    end)

    prueba("reservas: recomendadas hasta que pongas las tuyas", function()
        P.base() LN.Config.fijar("ReservasRecomendadas", true) J.objetos["Base.Nails"], J.objetos["Base.Bandage"] = { "materials", "Material", "Clavo" }, { "medical", "FirstAid", "Venda" }
        local n = #LN.Puente.miembros() local function de(id) for _, r in ipairs(LN.Canal.pedir("base").reservas) do if r.id == id then return r end end end
        local function obj(tipo) for _, r in ipairs(LN.Canal.pedir("base").existencias) do if r.tipo == tipo then return r end end end
        igual(de("comida").minimo, 10 + 10 * n) igual(de("comida").recomendada, true) igual(de("ropa").minimo, 0) igual(obj("Base.Nails").minimo, 50) igual(obj("Base.Nails").categoria, "materiales") igual(obj("Base.Bandage").minimo, 2 + n)
        LN.Canal.pedir("reserva", { id = "comida", cantidad = 0 }) igual(de("comida").minimo, 0, "cero tambien es una eleccion") igual(de("comida").recomendada, false)
        LN.Canal.pedir("existencia", { tipo = "Base.Nails" }) igual(obj("Base.Nails"), nil, "lo quitado no vuelve") LN.Canal.pedir("existencia", { tipo = "Base.Bandage", minimo = 3 }) igual(obj("Base.Bandage").minimo, 3) igual(obj("Base.Bandage").recomendada, false)
        igual(LN.Canal.pedir("recomendadas"), true) igual(de("comida").recomendada, true) igual(obj("Base.Nails").minimo, 50)
        LN.Config.fijar("ReservasRecomendadas", false) igual(de("comida").minimo, 0) igual(obj("Base.Nails"), nil) LN.Estado.datos().existencias.quitados = nil J.objetos["Base.Nails"] = nil P.fueraBase()
    end)

    prueba("existencias: por que no se hace", function()
        P.base() local caja = J.mueble("crate", 41, 60, 99) caja.marca = { types = { medical = true } } J.deposito(L(), { caja }) local l = L() l.fichas[1].order = { kind = "chores" }
        l.Bodies.byId[1].getStats = function() return { get = function() return 0.2 end } end
        local function pasa() J.hora = J.hora + 0.17 J.reloj = J.reloj + 11000 LN.Puente.recontar() J.llamadas = {} LN.Existencias.repasar(J.jugador) return LN.Canal.pedir("base").existencias[1].estado end
        local r = { da = "Base.Bandage", sabe = {} } l.recetas = { Vendas = r } LN.Existencias.poner("Base.Bandage", 5)
        igual(pasa(), "sinSaber") r.sabe = { [1] = true } igual(pasa(), "sinMaterial") l.fichas[1].order = { kind = "follow" } igual(pasa(), "sinGente") igual(#LN.Existencias.faltan(), 0) l.fichas[1].order = { kind = "chores" }
        LN.Config.fijar("Existencias", false) igual(pasa(), "apagadas") LN.Config.fijar("Existencias", true)
        -- Una receta que no aumenta lo que hay no se repite sin fin.
        r.puede = { [1] = 4 } pasa() igual(#llamadas("fabrica"), 1) l.fichas[1].order = { kind = "chores" } igual(pasa(), "sinMaterial") igual(#llamadas("fabrica"), 0) J.hora = J.hora + 25 pasa() igual(#llamadas("fabrica"), 1)
        -- La ventana de fabricar está calculando: se espera.
        l.fichas[1].order = { kind = "chores" } LN.Estado.datos().existencias.encargo = nil l.Craft.look(1) local antes = l.Craft.work l.Craft.work = function() return { done = false, now = J.reloj } end pasa() igual(#llamadas("fabrica"), 0) l.Craft.work = antes P.fueraBase()
    end)

    prueba("formacion: quien aprende, con que libro y que falta", function()
        P.base() M.libro("Base.BookCarpentry1", "Carpentry", 1) M.libro("Base.BookCarpentry2", "Carpentry", 3) local l = L()
        for id, n in pairs(l.Bodies.byId) do n.hasTrait = function() return n.noLee == true end n.getAlreadyReadPages = function(_, t) return (n.leidas or {})[t] or 0 end n.getZ = function() return 0 end n.faceThisObject = function() end end
        local ana, beto = l.Bodies.byId[1], l.Bodies.byId[2] ana.getPerkLevel = function(_, h) return h == "Woodwork" and 5 or 0 end beto.getPerkLevel = function(_, h) return h == "Woodwork" and (beto.nivel or 0) or 0 end
        for _, n in ipairs({ ana, beto }) do n.getStats = function() return { get = function() return 0.2 end } end end
        local function ver() local d = LN.Canal.pedir("formacion", { abierta = "Woodwork" }) for _, x in ipairs(d) do if x.id == "Woodwork" then return x, #d end end end
        local x, cuantas = ver() igual(cuantas, 4, "la fuerza no se estudia") igual(LN.Puente.habilidades()[4].nombre, LN.T("Habilidad_Tailoring"), "el juego lo trae sin tildes") igual(x.quien, "Ana Perez") igual(x.nivel, 5) igual(#x.gente, 4) igual(x.gente[1].hasta, 6) igual(x.gente[2].hasta, 4) igual(#x.alumnos, 0) assert(LN.Canal.esSimple(x))
        igual(LN.Canal.pedir("meta", { id = 2, habilidad = "Strength", nivel = 3 }), false) igual(LN.Canal.pedir("meta", { id = 99, habilidad = "Woodwork", nivel = 3 }), false)
        igual(LN.Canal.pedir("meta", { id = 2, habilidad = "Woodwork", nivel = 4 }), true) igual(l.fichas[2].studyFor.Woodwork, 4, "la meta es la de LOS")
        local p = ver().gente[2] igual(p.estado, "sinLibro") igual(p.libro, "Base.BookCarpentry1") igual(p.maestro, "Ana Perez") igual(ver().alumnos[1].nombre, "Beto Perez") igual(ver().alumnos[1].meta, 4) igual(LN.Formacion.faltan()[1].clave, "t:Base.BookCarpentry1") LN.Canal.pedir("base") igual(LN.Base.faltas()[1].clave, "t:Base.BookCarpentry1")
        LN.Config.fijar("BuscarLibros", false) igual(#LN.Formacion.faltan(), 0) LN.Config.fijar("BuscarLibros", true)
        beto:getInventory():AddItem(J.objeto("Base.BookCarpentry1")) beto:getInventory().contains = function(_, t) return t == "Base.BookCarpentry1" end igual(ver().gente[2].estado, "leera") igual(#LN.Formacion.faltan(), 0)
        beto.leidas = { ["Base.BookCarpentry1"] = 200 } igual(ver().gente[2].estado, "practica") beto.nivel = 2 igual(ver().gente[2].libro, "Base.BookCarpentry2") beto.noLee = true igual(ver().gente[2].estado, "noLee") igual(#LN.Formacion.faltan(), 0)
        -- Clases: una al dia, y solo si los dos pueden.
        J.llamadas = {} LN.Formacion.repasar(J.jugador) local c = llamadas("xp") igual(#c, 1) igual(c[1][2], 2) igual(c[1][4], 30, "una decima parte del nivel 3") LN.Formacion.repasar(J.jugador) igual(#llamadas("xp"), 1)
        J.hora = J.hora + 25 LN.Config.fijar("Clases", false) LN.Formacion.repasar(J.jugador) igual(#llamadas("xp"), 1) LN.Config.fijar("Clases", true) ana.getPerkLevel = function() return 3 end LN.Formacion.repasar(J.jugador) igual(#llamadas("xp"), 1, "un nivel no basta")
        igual(LN.Canal.pedir("meta", { id = 2, habilidad = "Woodwork", nivel = 2 }), true) igual(l.fichas[2].studyFor, nil, "bajar al nivel que tiene la quita") P.fueraBase()
    end)

    prueba("animo: por que, que lo arregla y aviso antes de irse", function()
        P.base() local l = L() J.hora = 100
        for id, n in pairs(l.Bodies.byId) do n.getStats = function() return { get = function() return 0.2 end } end n.getZ = function() return 0 end l.Brain.state[id] = {} end
        for _, id in ipairs({ 1, 2 }) do l.fichas[id].order = { kind = "chores" } end local beto = l.fichas[2] beto.mejor, beto.morale, beto.moraleWhy, beto.moraleWhyName = 1, 22, "grief", "Eva"
        local function ver(id) for _, p in ipairs(LN.Canal.pedir("animo").gente) do if p.id == id then return p end end end
        local p = ver(2) igual(p.nivel, "critico") igual(p.causa, "grief") igual(p.remedio, "amigo") igual(p.amigo, "Ana Perez") igual(p.quedan, nil) igual(ver(1).nivel, "bien") igual(ver(1).causa, nil) assert(LN.Canal.esSimple(LN.Canal.pedir("animo")))
        beto.moraleAsked = 90 igual(ver(2).quedan, 14) igual(ver(2).puedePrometer, true) igual(LN.Canal.pedir("animar", { id = 2, accion = "prometer" }), true) igual(ver(2).promesa, true) igual(LN.Canal.pedir("animar", { id = 2, accion = "prometer" }), false)
        J.llamadas = {} LN.Config.fijar("DiasLibres", false) LN.Animo.repasar(J.jugador) local aviso = llamadas("halo") igual(#aviso, 1) assert(string.find(aviso[1][2], "Eva", 1, true)) LN.Animo.repasar(J.jugador) igual(#llamadas("halo"), 1, "avisa una vez")
        LN.Config.fijar("DiasLibres", true) LN.Animo.repasar(J.jugador) assert(ver(2).libre) igual(#llamadas("anima"), 0, "el premio llega al terminar") J.hora = J.hora + 9 LN.Animo.repasar(J.jugador) igual(llamadas("anima")[1][3], 8) igual(ver(2).libre, nil)
        beto.morale = 30 J.llamadas = {} LN.Animo.repasar(J.jugador) igual(ver(2).libre, nil, "uno cada tres dias") igual(LN.Canal.pedir("animar", { id = 2, accion = "libre" }), true) J.hora = J.hora + 9 LN.Animo.repasar(J.jugador) igual(#llamadas("anima"), 0, "sin premio repetido")
        -- Con un amigo, y otra orden lo termina.
        J.hora = J.hora + 80 igual(LN.Canal.pedir("animar", { id = 2, accion = "amigo" }), true) assert(ver(1).libre and ver(2).libre) dar("seguir", { 1 }) igual(ver(1).libre, nil) J.hora = J.hora + 9 J.llamadas = {} LN.Animo.repasar(J.jugador) igual(#llamadas("anima"), 1)
        igual(LN.Canal.pedir("animar", { id = 3, accion = "libre" }), false, "lejos") igual(LN.Canal.pedir("animar", { id = 99, accion = "hablar" }), false) P.fueraBase()
    end)

    prueba("diplomacia: vecinos, asuntos, encargos y avisos", function()
        P.base() local l = L() local radio = l.Radio.playerRadio J.hora = 500 l.Records.data().yours = { matters = { { id = 7, other = "fCuervos", answerBy = 520.5 } } } LN.Estado.datos().diplomacia = { niveles = {}, asuntos = {} }
        igual(#LN.Canal.pedir("vecinos"), 0)
        l.grupos = { fHalcones = { id = "Halcones", nivel = "friendly", valor = 30, canal = 95000, homeKnown = true, casa = { x = 0, y = -300 }, pide = { kind = "medical", need = 4, got = 1 } }, fCuervos = { id = "Cuervos", nivel = "hostile", valor = -60, canal = 91000, pagara = true } }
        l.asuntos = { { id = 7, key = "fHalcones", kind = "side", answers = { { key = "with", label = "x" }, { key = "out", label = "x" } } } } l.tablon = { { id = "j1", key = "fHalcones", kind = "clear", state = "taken", bx = 50, by = 60 }, { id = "j2", key = "fHalcones", kind = "letter", state = "done", to = "fCuervos" } }
        local function ver(k) local d = LN.Canal.pedir("vecinos") assert(LN.Canal.esSimple(d)) for _, g in ipairs(d) do if g.clave == k then return g end end end
        local h, c = ver("fHalcones"), ver("fCuervos") igual(h.rumbo, "n") igual(h.faltan, 3) igual(h.asuntos[1].otro, "Cuervos") igual(h.asuntos[1].horas, 20) igual(#h.encargos, 1) igual(h.encargos[1].x, 50) igual(c.x, nil) igual(h.sinVoz, "miRadio")
        igual(#c.decir, 1, "en guerra solo cabe la tregua") igual(c.decir[1].id, "truce") igual(LN.Canal.pedir("decirles", { clave = "fCuervos", que = "truce" }).motivo, "miRadio") igual(LN.Canal.pedir("contestar", { clave = "fHalcones", id = 7, respuesta = "with", frase = "si" }).motivo, "miRadio")
        l.Radio.playerRadio = function() return {} end l.oye = false igual(ver("fCuervos").sinVoz, "fueraAlcance") l.oye = true local d = {} for _, x in ipairs(ver("fHalcones").decir) do d[x.id] = x.motivo or "si" end igual(d.need, "si") igual(d.trade, "si") igual(d.help, "soloAliados") igual(d.where, nil) igual(d.truce, nil)
        J.llamadas = {} igual(LN.Canal.pedir("decirles", { clave = "fHalcones", que = "help" }).ok, false) igual(LN.Canal.pedir("decirles", { clave = "fHalcones", que = "need" }).ok, true) igual(LN.Canal.pedir("contestar", { clave = "fHalcones", id = 7, respuesta = "with", frase = "si" }).ok, true) igual(#llamadas("dice"), 1) igual(llamadas("contesta")[1][4], "with") igual(LN.Canal.pedir("contestar", { clave = "fHalcones", id = 8, respuesta = "with" }).motivo, "cambio")
        LN.Busqueda.vaciar() igual(LN.Canal.pedir("buscarvecino", { clave = "fHalcones" }), true) igual(LN.Busqueda.lista()[1].clave, "c:medicina") igual(LN.Busqueda.lista()[1].cantidad, 3) LN.Canal.pedir("buscarvecino", { clave = "fHalcones" }) igual(#LN.Busqueda.lista(), 1) LN.Busqueda.vaciar()
        -- Un aviso por asunto y otro si cambian de opinión.
        J.llamadas = {} LN.Diplomacia.repasar(J.jugador) LN.Diplomacia.repasar(J.jugador) igual(#llamadas("halo"), 1) l.asuntos, l.grupos.fHalcones.nivel = {}, "allied" LN.Diplomacia.repasar(J.jugador) igual(#llamadas("halo"), 2)
        LN.Config.fijar("AvisosDiplomacia", false) l.grupos.fHalcones.nivel = "wary" LN.Diplomacia.repasar(J.jugador) igual(#llamadas("halo"), 2) LN.Config.fijar("AvisosDiplomacia", true) l.Radio.playerRadio, l.grupos = radio, {} P.fueraBase()
    end)

    prueba("equipo: se preparan, salen y lo devuelven", function()
        P.base() local l = L() l.Auto.isNearBase = function() return true end LN.Estado.datos().equipo = { ropa = {}, llevar = {}, puesto = {} } LN.Equipo.empezar()
        local caja = J.mueble("crate", 3, 0, 99) J.deposito(l, { caja }) l.Storage.mark(caja, 0, "tools", true) l.caben = nil J.objetos["Base.Rope"] = { "tools", "Material", "Cuerda" }
        for _, id in ipairs({ 1, 2 }) do local inv = l.Bodies.byId[id]:getInventory() for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end l.Brain.state[id] = {} end
        local function hace(id) local npc, br, k, n = l.Bodies.byId[id], l.Brain.state[id], l.propias.equipo, 0 local x = { id = id, npc = npc, br = br, rec = l.fichas[id], role = "companion", now = J.reloj } while k.wants(x) and n < 40 do k.run(x) J.reloj, x.now, n = J.reloj + 100, J.reloj + 100, n + 1 end end
        local function pasa() J.reloj = J.reloj + 1500 LN.Equipo.vigilar() end
        local van local function fin(ids) van = ids end
        igual(LN.Equipo.preparar({ 1, 2 }, "saqueo", fin), 0) igual(#van, 2, "sin nada preparado salen al momento") igual(LN.Equipo.preparar({ 1 }, nil, fin), 0)
        igual(LN.Canal.pedir("guardarequipo", { id = 1, ocasion = "saqueo" }).ok, true) igual(LN.Canal.pedir("guardarequipo", { id = 1, ocasion = "nada" }).ok, false) igual(LN.Canal.pedir("guardarequipo", { id = 1, ocasion = "base" }).ok, true)
        igual(LN.Canal.pedir("llevarequipo", { ocasion = "saqueo", tipo = "Base.Rope", n = 2 }), true) igual(LN.Canal.pedir("llevarequipo", { ocasion = "saqueo", tipo = "Base.Nada", n = 2 }), false) igual(LN.Canal.pedir("llevarequipo", { ocasion = "base", tipo = "Base.Rope", n = 2 }), false)
        for _ = 1, 3 do caja.c:AddItem(J.cosa("Base.Rope", "tools", 1)) end J.reloj = J.reloj + 11000 LN.Puente.recontar() local d = LN.Canal.pedir("equipos") assert(LN.Canal.esSimple(d)) igual(d[1].gente[1].prendas, 2) igual(d[1].gente[1].arma, "Martillo") igual(d[1].gente[2].prendas, nil) igual(d[1].llevar[1].hay, 3)
        -- Primero toman lo que falta y luego se cambian; hasta entonces no salen.
        van, l.tarda, J.llamadas = nil, true, {} igual(LN.Equipo.preparar({ 1, 2 }, "saqueo", fin), 2) igual(van, nil) assert(LN.Equipo.preparando(1)) pasa() igual(van, nil) hace(1) hace(2)
        local inv = l.Bodies.byId[1]:getInventory() igual(#inv.t, 2) igual(inv.t[1]:getModData().LOS_Given, true) igual(#l.Bodies.byId[2]:getInventory().t, 1, "no quedaban más") pasa() igual(van, nil) igual(#llamadas("viste"), 1) l.acaba() pasa() igual(#van, 2) igual(LN.Equipo.preparando(), false) l.tarda = nil
        LN.Equipo.recoger(1) igual(inv.t[1]:getModData().LOS_Given, nil) igual(inv.t[1]:getModData().LOS_Haul, true) igual(#llamadas("viste"), 2, "se pone lo de la base") J.llamadas = {} LN.Equipo.recoger(1) igual(#llamadas("viste"), 0, "una vez")
        -- Otra orden lo saca del grupo; y no se espera sin fin.
        for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end van, l.tarda = nil, true LN.Equipo.preparar({ 1, 2 }, "saqueo", fin) LN.Equipo.soltar(1) igual(LN.Equipo.preparando(1), false) J.reloj = J.reloj + 91000 LN.Equipo.vigilar() igual(#van, 1) igual(van[1], 2) l.tarda = nil
        igual(LN.Equipo.deMision(), "saqueo") LN.Canal.pedir("equipomision", { sentido = -1 }) igual(LN.Equipo.deMision(), nil) LN.Canal.pedir("equipomision", { sentido = 1 }) igual(LN.Canal.pedir("misiones", { ids = {} }).equipo, "auto") LN.Config.fijar("EquipoMision", false) igual(LN.Equipo.preparar({ 1 }, "saqueo", fin), 0) LN.Config.fijar("EquipoMision", true)
        igual(LN.Canal.pedir("olvidarequipo", { id = 1, ocasion = "saqueo" }), true) igual(LN.Canal.pedir("olvidarequipo", { id = 1, ocasion = "saqueo" }), false) igual(LN.Canal.pedir("ponerequipo", { ocasion = "base" }), 1) LN.Estado.datos().equipo = { ropa = {}, llevar = {}, puesto = {} } P.fueraBase()
    end)

    prueba("diario: llegadas, bajas y recuerdo", function()
        P.base() local l = L() J.hora = 100 local d0 = { gente = {}, muertes = {}, notas = {}, caidos = {} } LN.Estado.datos().diario = d0 l.Records.data().fallen = {}
        local m = l.Orders.playerFaction().members local antes = LN.copiar(m) l.fichas[1].ficha = { killsZ = 12, killsH = 1, weapon = { name = "Hacha", count = 9 } }
        LN.Diario.repasar() igual(#d0.notas, 0, "los que ya estaban no llegan") local d = LN.Canal.pedir("diario") assert(LN.Canal.esSimple(d)) igual(d.zombis, 12) igual(d.gente[1].arma, "Hacha") igual(#d.gente, #m)
        l.fichas[90] = { id = 90, forename = "Nora", surname = "Paz" } m[#m + 1] = 90 LN.Diario.repasar() igual(d0.notas[1].tipo, "llegada")
        l.fichas[90].lost = { cause = "zombies" } LN.Diario.repasar() LN.Diario.repasar() igual(d0.notas[1].tipo, "perdido") igual(#d0.notas, 2) assert(not d0.notas[1].texto:find("zombis"), "no revela la muerte")
        m[#m] = nil l.fichas[90] = nil J.hora = 175 l.Records.data().fallen["90"] = { cause = "zombies", x = 5, y = 6, z = 0 } LN.Diario.repasar() d = LN.Canal.pedir("diario") igual(d.caidos[1].causa, "zombis") igual(d.caidos[1].dias, 3) igual(d.caidos[1].x, 5) igual(d.notas[1].tipo, "caida")
        -- Una muerte a la vista, y alguien que se va sin más.
        d0.muertes["1"] = { causa = "heridas", x = 1, y = 2, z = 0 } d0.gente["1"].mordida = true table.remove(m, 1) table.remove(m, 1) LN.Diario.repasar() d = LN.Canal.pedir("diario") igual(#d.caidos, 2) igual(d.caidos[1].causa, "infeccion") igual(d.caidos[1].personas, 1) igual(d.zombis, 12, "lo suyo se sigue contando") local van = 0 for _, n in ipairs(d.notas) do if n.tipo == "marcha" then van = van + 1 end end igual(van, 1)
        LN.Salidas.alCerrar.diario({ origen = "mision" }, { nombres = { "Ana" }, perdidos = {}, total = 7 }) igual(d0.notas[1].tipo, "mision") LN.Salidas.alCerrar.diario({ origen = "reserva" }, { nombres = { "Ana" }, perdidos = {}, total = 7 }) local n = #d0.notas
        LN.Config.fijar("Diario", false) LN.Diario.anotar("obra", "x") igual(#d0.notas, n) igual(LN.Canal.pedir("diario").apagado, true) LN.Config.fijar("Diario", true) for i = 1, 200 do LN.Diario.anotar("obra", "x") end igual(#d0.notas, 150)
        for i = #m, 1, -1 do m[i] = nil end for i, id in ipairs(antes) do m[i] = id end l.fichas[1].ficha = nil LN.Estado.datos().diario = { gente = {}, muertes = {}, notas = {}, caidos = {} } P.fueraBase()
    end)

    prueba("obras: llevan los materiales y construyen", function()
        P.base() local l = L() l.Auto.isNearBase, J.hora, J.obras = function() return true end, 300, {}
        local caja = J.mueble("crate", 3, 0, 99) J.deposito(l, { caja }) l.Storage.mark(caja, 0, "tools", true) l.niveles, l.falloObra = { RainCollector_Tarp = 3 }, nil
        LN.Obras.empezar() local npc, br, k = l.Bodies.byId[2], {}, l.propias.obra l.Brain.state[2], l.fichas[2].order = br, { kind = "chores" } local inv, nivel = npc:getInventory(), 1 for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end
        for id, n in pairs(l.Bodies.byId) do n.getPerkLevel = function() return id == 2 and nivel or 0 end end
        local function mete(tipo, n, peso, extra) for _ = 1, n do caja.c:AddItem(J.cosa(tipo, "tools", peso, extra)) end end
        local function hace() J.reloj = J.reloj + 310000 J.llamadas = {} local x = { id = 2, npc = npc, br = br, rec = l.fichas[2], role = "companion", now = J.reloj } local n = 0 while k.wants(x) and n < 80 do k.run(x) J.reloj, x.now, n = J.reloj + 3000, J.reloj + 3000, n + 1 end return #J.obras end
        local function ver() J.reloj = J.reloj + 11000 local d = LN.Canal.pedir("base").obras assert(LN.Canal.esSimple(d)) return d.lista[1], d end
        igual(LN.Canal.pedir("obra", { id = "nada" }).motivo, "noDisponible") igual(LN.Canal.pedir("obra", { id = "gallinero" }).motivo, "noDisponible", "el juego no la tiene")
        J.tapadas = function() return true end igual(LN.Canal.pedir("obra", { id = "recolector", x = 9, y = 0, z = 0 }).motivo, "bajoTecho") J.tapadas = nil
        igual(LN.Canal.pedir("obra", { id = "recolector", x = 9, y = 0, z = 0 }).ok, true) igual(LN.Canal.pedir("obra", { id = "silla", x = 9, y = 0, z = 0 }).motivo, "estorba")
        igual(ver().estado, "sinSaber") nivel = 3 igual(ver().estado, "sinMaterial") igual(#ver().materiales, 3) local falta = {} for _, f in ipairs(LN.Obras.faltan()) do falta[f.clave] = f.cantidad end igual(falta["t:Base.Plank"], 4) igual(falta["t:Base.Hammer"], 1)
        LN.Config.fijar("BuscarMateriales", false) igual(#LN.Obras.faltan(), 0) LN.Config.fijar("BuscarMateriales", true)
        -- Con parte de los materiales adelanta trabajo; lo llevado se cuenta y no se pierde.
        mete("Base.Plank", 3, 3) igual(hace(), 0) igual(ver().materiales[1].puesto, 3) igual(#caja.c.t, 0) igual(#inv.t, 0)
        mete("Base.Plank", 2, 3) mete("Base.Nails", 4, 0.1) mete("Base.Tarp", 1, 1) igual(hace(), 0, "sin martillo no") igual(ver().materiales[3].puesto, 1) igual(ver().estado, "espera")
        mete("Base.Hammer", 1, 1, { etiqueta = "martillo", estado = 0 }) igual(hace(), 0, "roto") mete("Base.Hammer", 1, 1, { etiqueta = "martillo" }) LN.Config.fijar("Obras", false) igual(hace(), 0) igual(ver().estado, "apagadas") LN.Config.fijar("Obras", true)
        J.noche = true igual(hace(), 0) J.noche = nil igual(LN.Canal.pedir("girarobra", { n = ver().n }), true) l.falloObra = "ocupado" igual(hace(), 0) igual(ver().estado, "fallo") igual(ver().fallo, "estorba") l.falloObra = nil igual(hace(), 0, "descansa") igual(LN.Canal.pedir("insistirobra", { n = ver().n }), true)
        igual(hace(), 1) igual(J.obras[1].que, "RainCollector_Tarp") igual(J.obras[1].x, 9) igual(J.obras[1].lado, 2, "girada") igual(ISBuildIsoEntity:new(nil, nil, 1), 1, "sin tocar el del juego") igual(ver(), nil) igual(br.lnObra, nil)
        local n = 0 for _, it in ipairs(caja.c.t) do if it.tipo == "Base.Plank" then n = n + 1 end end igual(n, 1, "el tablón que sobra sigue en la caja") igual(inv.t[1].tipo, "Base.Hammer") igual(inv.t[1]:getModData().LOS_Haul, true, "el martillo vuelve")
        P.fueraBase()
    end)

    prueba("obras: quitar, menu del suelo y muro", function()
        P.base() local l = L() l.Auto.isNearBase, l.niveles = function() return true end, {} local caja = J.mueble("crate", 3, 0, 99) J.deposito(l, { caja })
        local suelo, antes = {}, J.casilla J.casilla = function(x, y) local sq = antes(x, y) sq.AddWorldInventoryItem = function(_, tipo) suelo[#suelo + 1] = tipo end return sq end
        igual(LN.Canal.pedir("obra", { id = "cajon", x = 5, y = 5, z = 0 }).ok, true) local o = LN.Estado.datos().obras.lista[1] o.puesto["Base.Plank"] = 2 igual(LN.Canal.pedir("quitarobra", { n = o.n }), true) igual(#suelo, 2) igual(LN.Canal.pedir("quitarobra", { n = o.n }), false) J.casilla = antes
        igual(#LN.Canal.pedir("obras"), #LN.Obras.LISTA - 2 + #LN.Planos.LISTA - 2, "ni las que el juego no tiene ni la de Knox") LN.Config.fijar("ObrasMaximo", 12) for i = 1, 12 do igual(LN.Canal.pedir("obra", { id = "silla", x = i, y = 9, z = 0 }).cupo.van, i) end igual(LN.Canal.pedir("obra", { id = "silla", x = 20, y = 9, z = 0 }).motivo, "muchasObras")
        -- Con la cola llena se dice antes de sacar el cursor; con más tope, vuelve a caber.
        local silla for _, x in ipairs(LN.Canal.pedir("obras")) do if x.id == "silla" then silla = x end end J.cursor = nil igual(LN.UI.FilasObras.marcar(silla), false) igual(J.cursor, nil)
        local d, dicho, ido = LN.Canal.pedir("base", { parte = "obras" }), nil, nil igual(d.obras.cupo.van, 12) assert(LN.Canal.esSimple(d)) local h = { abiertas = {}, decir = function(x) dicho = x end, irA = function(x) ido = x end, actualizar = function() end } local t = {} LN.UI.FilasObras.seccion(t, d, h) igual(t[2].apagada, true) t[2].pulsar() assert(dicho:find("12 de 12"), dicho) igual(ido, nil) igual(t[4].nombre, "Silla 2")
        LN.Config.fijar("ObrasMaximo", 15) t = {} LN.UI.FilasObras.seccion(t, LN.Canal.pedir("base", { parte = "obras" }), h) t[2].pulsar() igual(ido, "obras") igual(LN.Canal.pedir("obra", { id = "silla", x = 20, y = 9, z = 0 }).ok, true)
        -- La elegida se ve a la derecha.
        local lista = LN.Estado.datos().obras.lista local ultima = lista[13].n t = {} LN.UI.FilasObras.seccion(t, LN.Canal.pedir("base", { parte = "obras" }), h) t[15].pulsar(t[15], 5, 400) d = LN.Canal.pedir("base", { parte = "obras" }) t = {} LN.UI.FilasObras.detalle(t, d, h) igual(t[1].nombre, "Silla 13") igual(#t[3].botones, 3)
        for _, que in ipairs({ "muro" }) do h.abiertas.obras = que t = {} LN.UI.FilasObras.detalle(t, d, h) assert(#t > 1, que) end LN.Estado.datos().obras.lista = {} t = {} h.abiertas.obras = 5 LN.UI.FilasObras.detalle(t, LN.Canal.pedir("base", { parte = "obras" }), h) igual(t[1].nombre, "Muro de la base", "sin obras se ve el muro")
        l.elMuro = nil igual(LN.Canal.pedir("base").obras.muro.activo, false) igual(LN.Canal.pedir("muro", { que = "parar" }), false) l.elMuro = { on = true, gates = {}, own = { { x1 = 1, y1 = 1, x2 = 4, y2 = 4 } } } local m = LN.Canal.pedir("base").obras.muro igual(m.hecho, 12) igual(m.total, 60) igual(LN.Canal.pedir("muro", { que = "parar" }), true) igual(LN.Canal.pedir("base").obras.muro.parado, true) l.elMuro = nil
        P.fueraBase()
    end)

    prueba("obras: la mesa de radio de Knox", function()
        P.base() local l = L() l.Auto.isNearBase, l.niveles = function() return true end, {} local caja = J.mueble("crate", 3, 0, 99) J.deposito(l, { caja }) l.Storage.mark(caja, 0, "tools", true)
        local estado = { owners = {}, desks = {} } FactionWar = { PLAYER = "player" } for _, r in ipairs(LN.CONTRATO_KNOX) do local k = string.gsub(r, "FactionWar.", "") FactionWar[k] = function() end end
        FactionWar.on, FactionWar.state, FactionWar.zoneAt, FactionWar.ownerOf = function() return true end, function() return estado end, function() return 1 end, function(z) return estado.owners[tostring(z)] end
        local esta = false for _, o in ipairs(LN.Canal.pedir("obras")) do if o.id == "radioknox" then esta = o.materiales[4].nombre == "radio" end end igual(esta, true)
        local function pide(x, y) return LN.Canal.pedir("obra", { id = "radioknox", x = x, y = y or 9, z = 0, probar = true }).motivo end
        local techo, base = 0, J.casilla J.casilla = function(x, y) local sq = base(x, y) sq.getRoom = function() return x < techo and {} or nil end return sq end igual(pide(5), "sinTecho") techo = 8 igual(pide(5), nil) igual(pide(7), "sinTecho", "ocupa dos casillas") estado.owners["1"] = "convicts" igual(pide(5), "regionConMesa") estado.owners["1"] = nil estado.desks["1"] = {} igual(pide(5), "regionConMesa") estado.desks["1"] = nil
        igual(LN.Canal.pedir("obra", { id = "radioknox", x = 5, y = 9, z = 0 }).ok, true) igual(LN.Canal.pedir("obra", { id = "silla", x = 6, y = 9, z = 0 }).motivo, "estorba")
        caja.c:AddItem(J.cosa("Base.RadioBlack", "radios", 1)) J.reloj = J.reloj + 11000 local d = LN.Canal.pedir("base").obras.lista[1] igual(d.materiales[3].hay, 1, "vale cualquier radio") for _, f in ipairs(LN.Obras.faltan()) do assert(f.clave ~= "t:Base.WalkieTalkie1") end
        local o = LN.Estado.datos().obras.lista[1] o.puesto["Base.WalkieTalkie1"], o.trajo = 1, { ["Base.WalkieTalkie1"] = { "Base.RadioBlack" } } local suelo, antes = {}, J.casilla J.casilla = function(x, y) local sq = antes(x, y) sq.AddWorldInventoryItem = function(_, tipo) suelo[#suelo + 1] = tipo end return sq end
        igual(LN.Canal.pedir("quitarobra", { n = o.n }), true) igual(suelo[1], "Base.RadioBlack", "devuelve la misma") J.casilla, FactionWar = base, nil P.fueraBase()
    end)

    prueba("animo: comer todos juntos", function()
        P.base() J.hora = 200 local antes = LN.Puente.servidos igual(LN.Canal.pedir("animo").cena, "sinPlatos") igual(LN.Canal.pedir("cenar"), false)
        LN.Puente.servidos = function() return { total = 3 } end igual(LN.Canal.pedir("cenar"), true) igual(LN.Canal.pedir("animo").cena, "yaComen") local gente = LN.Puente.comensales() igual(#gente, 0)
        local original = LN.Puente.comensales LN.Puente.comensales = function() return { 1, 2 }, false end J.llamadas = {} LN.Animo.repasar(J.jugador) LN.Puente.comensales = original
        igual(#llamadas("anima"), 2) igual(#llamadas("vinculo"), 2) igual(LN.Puente.comensales(), nil) igual(LN.Canal.pedir("animo").cena, "hacePoco") LN.Puente.servidos = antes P.fueraBase()
    end)
    J.aprender.pruebas(P)
    J.ocio.pruebas(P)
    J.conductor.pruebas(P)
    J.ruta.pruebas(P)
    J.viajes.pruebas(P)
    J.orden.pruebas(P)
    J.desguace.pruebas(P)
    J.turnos.pruebas(P)
    J.alcance.pruebas(P)
    J.taller.pruebas(P)
    J.sacos.pruebas(P)
    J.planes.pruebas(P)
    J.sitios.pruebas(P)
    J.huerta.pruebas(P)
end

--- Escenas para tools/captura.py. Devuelve si la vista era suya.
function M.escena(p, vista, L)
    if vista == "existencias" then
        for tipo, nombre in pairs({ ["Base.RippedSheets"] = "Tiras de tela", ["Base.Plank"] = "Tablón", ["Base.Rope"] = "Cuerda", ["Base.Battery"] = "Pila", ["Base.SpearCrafted"] = "Lanza" }) do J.objetos[tipo] = { "materials", "Material", nombre } end
        LN.Existencias.ver = function() return {
            { tipo = "Base.Bandage", minimo = 20, hay = 12, estado = "haciendo", quien = "Ana Perez" }, { tipo = "Base.Nails", minimo = 100, hay = 140, estado = "bien" },
            { tipo = "Base.Battery", minimo = 5, hay = 1, estado = "buscando" }, { tipo = "Base.SpearCrafted", minimo = 5, hay = 0, estado = "sinMaterial" },
        } end
        LN.Config.fijar("ReservasRecomendadas", true) p.cerradas.reservasin = nil p:irA("base/reservas")
    elseif vista == "ocio" then J.ocio.escena(p)
    elseif J.viajes.escena(p, vista) then return true
    elseif vista == "comunidad" or vista == "formacion" or vista == "aprenden" then
        local function al(id, nombre, nivel, meta) return { id = id, nombre = nombre, nivel = nivel, meta = meta } end
        LN.Formacion.ver = function(abierta) return {
            { id = "Doctor", nombre = "Primeros auxilios", nivel = 1, quien = "Collin Dietz", que = "nadie", vital = true, aprenden = 1, alumnos = { al(1, "Collin Dietz", 1, 4) }, gente = abierta == "Doctor" and {
                { id = 2, nombre = "Darcy Dietz", nivel = 0, hasta = 4, otra = "Agricultura" }, { id = 3, nombre = "Máximo Hooker", nivel = 0, hasta = 4, menor = true }, { id = 4, nombre = "Alvina Fox", nivel = 0, hasta = 4 },
                { id = 1, nombre = "Collin Dietz", nivel = 1, meta = 4, hasta = 4, estado = "sinLibro", libro = "Base.Nails" }, { id = 5, nombre = "Lois Dietz", nivel = 1, hasta = 4, recomendada = true } } or nil },
            { id = "Cooking", nombre = "Cocina", nivel = 0, que = "nadie", vital = true, aprenden = 0, alumnos = {} }, { id = "Farming", nombre = "Agricultura", nivel = 1, quien = "Darcy Dietz", que = "nadie", vital = true, aprenden = 1, alumnos = { al(2, "Darcy Dietz", 1, 4) } },
            { id = "Woodwork", nombre = "Carpintería", nivel = 6, quien = "Brandi Napier", que = "uno", vital = true, aprenden = 0, alumnos = {} }, { id = "Fishing", nombre = "Pesca", nivel = 0, que = "nadie", aprenden = 0, alumnos = {} },
            { id = "Trapping", nombre = "Trampas", nivel = 2, quien = "Collin Dietz", que = "nadie", aprenden = 2, alumnos = { al(4, "Alvina Fox", 0, 4), al(1, "Collin Dietz", 2, 5) } },
            { id = "Axe", nombre = "Hachas", nivel = 0, aprenden = 0, alumnos = {} }, { id = "Nimble", nombre = "Destreza", nivel = 1, quien = "Lois Dietz", aprenden = 0, alumnos = {} },
        } end
        if vista == "formacion" then p.abiertas.formacion = "Doctor" end
        LN.Animo.ver = function() return { cena = "sinPlatos", gente = {
            { id = 1, nombre = "Ana Perez", valor = 72, nivel = "bien", presente = true }, { id = 3, nombre = "Caro Perez", valor = 34, nivel = "mal", causa = "tired", remedio = "libre", libre = 5, presente = true },
            { id = 2, nombre = "Beto Perez", valor = 21, nivel = "critico", causa = "grief", porQuien = "Eva", remedio = "amigo", quedan = 14, amigo = "Ana Perez", vinculo = "close", puedePrometer = true, presente = true },
        } } end
        p.abiertas.animo = "a2" p:irA(vista == "comunidad" and "comunidad/animo" or "comunidad/formacion")
    elseif vista == "vecinos" then
        LN.Diplomacia.ver = function() return {
            { clave = "a", nombre = "Los Halcones", nivel = "friendly", relacion = 38, gente = 6, x = 1, y = 2, z = 0, distancia = 420, rumbo = "ne", pide = "medical", faltan = 3, sePuedeBuscar = true, encargos = { { tipo = "clear", x = 1, y = 1 }, { tipo = "bring", que = "food", van = 2, n = 5, hecho = true } },
                asuntos = { { id = 1, tipo = "side", otro = "Los Cuervos", horas = 20, respuestas = { { id = "with" }, { id = "out" } } } }, decir = { { id = "need" }, { id = "trade" }, { id = "help", motivo = "soloAliados" }, { id = "tribute" } } },
            { clave = "b", nombre = "Los Cuervos", nivel = "hostile", relacion = -60, gente = 9, encargos = {}, asuntos = {}, decir = {} }, { clave = "c", nombre = "Familia Ruiz", nivel = "neutral", relacion = 5, gente = 3, encargos = {}, asuntos = {}, decir = {} },
        } end
        p.abiertas.vecinos = "a" p:irA("comunidad/vecinos")
    elseif vista == "conjuntos" then
        for tipo, nombre in pairs({ ["Base.HandTorch"] = "Linterna", ["Base.Rope"] = "Cuerda" }) do J.objetos[tipo] = { "tools", "Material", nombre } end
        local gente = { { id = 1, nombre = "Ana Perez", prendas = 9, arma = "Hacha", puesto = true }, { id = 2, nombre = "Beto Perez", prendas = 7 }, { id = 3, nombre = "Caro Perez" } }
        LN.Equipo.ver = function() return { { id = "saqueo", llevar = { { tipo = "Base.HandTorch", n = 1, hay = 4 }, { tipo = "Base.Bandage", n = 3, hay = 2 } }, gente = gente }, { id = "combate", llevar = {}, gente = {} }, { id = "noche", llevar = { {} }, gente = {} }, { id = "base", llevar = {}, gente = gente } } end
        p.abiertas.equipo = "saqueo" p:irA("comunidad/equipo")
    elseif vista == "diario" then
        LN.Diario.ver = function() return { dias = 41, zombis = 387, gente = { {}, {}, {} }, caidos = { { nombre = "Nora Paz", dias = 23, fecha = "02/08", causa = "infeccion", zombis = 41, personas = 0, arma = "Hacha", x = 1, y = 1, z = 0 } }, notas = {
            { tipo = "obra", texto = LN.T("Obra_Hecha", "Ana Perez", "Compostador"), fecha = "09/08" }, { tipo = "mision", texto = LN.T("Diario_mision", "Beto Perez, Caro Perez", "18"), fecha = "07/08" }, { tipo = "caida", texto = LN.T("Diario_caida", "Nora Paz", LN.T("Causa_infeccion")), fecha = "02/08" },
            { tipo = "peligro", texto = LN.T("Diario_peligro", LN.T("Refugio_Motivo_horda")), fecha = "01/08" }, { tipo = "llegada", texto = LN.T("Diario_llegada", "Caro Perez"), fecha = "28/07" } } } end
        p.abiertas.diario_Caidos = true p:irA("comunidad/diario")
    elseif vista == "mudanza" then
        local function paso(id, hecho, estado, a, b, opcional) return { id = id, hecho = hecho, estado = estado, a = a, b = b, opcional = opcional } end
        local viajes = { fase = "viajes", viajes = 3, enCamino = 1, entregas = 2, faltan = 0, quedan = 1, motivo = "sinCoche", muebles = 38, objetos = 1240, animales = 2, sinCorral = true, sinOficio = 3, peso = 610, esenciales = 14, bultos = 80, total = { bultos = 175, esenciales = 62 }, punto = { x = 1, y = 1, z = 0 }, carga = { coche = "Camioneta", van = 4, peso = 96, cabida = 180 } }
        local plan = { fase = "plan", viajes = 0, enCamino = 0, entregas = 0, faltan = 0, quedan = 1, muebles = 190, objetos = 2400, animales = 3, sinOficio = 3, peso = 2610, punto = { x = 1, y = 1, z = 0 }, pasos = {
            paso("contar", true, "contados", "190"), paso("base", true, "elegida"), paso("zombis", false, "zombis", "4"), paso("aparcar", true, "marcados", "2"), paso("cajas", false, "puestos", "41", "168"), paso("camas", true, "puestos", "6", "6"), paso("construido", false, "puestos", "1", "3"),
            paso("radioVieja", true, "radio"), paso("radioNueva", false, "apagada"), paso("corral", false, "sinCorral", "3", nil, true), paso("parcela", false, "pendiente", nil, nil, true) } }
        LN.Mudanza.ver = function() return arg[7] == "viajes" and viajes or arg[7] == "nada" and { viajes = 0, enCamino = 0, entregas = 0, faltan = 0, quedan = 0 } or plan end
        p.abiertas.mudanza = "cajas" p:irA("base/mudanza")
    elseif vista == "cocina" then J.platos.escena(p)
    elseif vista == "obras" then
        for tipo, nombre in pairs({ ["Base.Plank"] = "Tablón", ["Base.Tarp"] = "Lona", ["Base.Nails"] = "Clavos" }) do J.objetos[tipo] = { "tools", "Material", nombre } end
        LN.Obras.ver = function() return { delante = 2, cupo = { van = 4, caben = 30 }, muro = { activo = true, hecho = 12, total = 60, gente = 1 }, lista = {
            { n = 1, nombre = "Recolector de lluvia", id = "recolector", grupo = "agua", x = 9, y = 0, z = 0, estado = "sinMaterial", habilidad = "Carpintería", nivel = 3, materiales = { { tipo = "Base.Plank", n = 4, puesto = 4, hay = 0 }, { tipo = "Base.Nails", n = 4, puesto = 0, hay = 60 }, { tipo = "Base.Tarp", n = 1, puesto = 0, hay = 0 } } },
            { n = 2, nombre = "Casa pequeña", id = "basechica", grupo = "bases", x = 9, y = 2, z = 0, estado = "enMarcha", quien = "Ana Perez, Luis Gil", van = 34, son = 212, materiales = { { tipo = "Base.Plank", n = 310, puesto = 12, hay = 80 } } }, { n = 3, nombre = "Cama", id = "cama", grupo = "dormitorio", x = 9, y = 4, z = 0, estado = "sinSaber", habilidad = "Carpintería", nivel = 4, materiales = {} }, { n = 4, nombre = "Silla", id = "silla", grupo = "comedor", x = 1, y = 1, z = 0, estado = "fallo", fallo = "estorba", materiales = {} },
        } } end
        p:irA("base/obras")
    elseif vista == "construir" then
        for tipo, nombre in pairs({ ["Base.Plank"] = "Tablón", ["Base.Tarp"] = "Lona", ["Base.Nails"] = "Clavos", ["Base.Mattress"] = "Colchón" }) do J.objetos[tipo] = { "tools", "Material", nombre } end
        L.niveles = { RainCollector_Tarp = 3, Wood_Bed = 4 } p.abiertas.catalogogrupo, p.abiertas.catalogo = "ambientes", "dormitorio" p:irA("obras")
    elseif vista == "elegir" then p:irA("existencias")
    else return false end
    return true
end

return M
end
