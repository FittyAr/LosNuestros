-- Lo que hace falta de LOS para fabricar, y las pruebas de las funciones de comunidad.
return function(J)
local M = {}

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
    getmetatable("").__index.getName = function(x) return x end
    getmetatable("").__index.getXpForLevel = function(_, n) return n * 100 end
    CharacterTrait, SkillBook = { ILLITERATE = "noLee" }, { Carpentry = { perk = "Woodwork" }, FirstAid = { perk = "Doctor" } }
    J.leidas = {}
    L.Skills = {
        PERKS = { "Woodwork", "Doctor", "Aiming", "Strength" }, level = function(npc, h) return npc:getPerkLevel(h) end, nameOf = function(perk) return perk end,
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
    local mira
    L.Craft = {
        recipes = lista, able = function(npc, r) local s = L.recetas[r.nombre].sabe return s == nil or s[npc.id] == true end,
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
        local x, cuantas = ver() igual(cuantas, 3, "la fuerza no se estudia") igual(x.quien, "Ana Perez") igual(x.nivel, 5) igual(x.como, "bien") igual(#x.gente, 4) assert(LN.Canal.esSimple(x))
        igual(LN.Canal.pedir("meta", { id = 2, habilidad = "Strength", nivel = 3 }), false) igual(LN.Canal.pedir("meta", { id = 99, habilidad = "Woodwork", nivel = 3 }), false)
        igual(LN.Canal.pedir("meta", { id = 2, habilidad = "Woodwork", nivel = 4 }), true) igual(l.fichas[2].studyFor.Woodwork, 4, "la meta es la de LOS")
        local p = ver().gente[2] igual(p.estado, "sinLibro") igual(p.libro, "Base.BookCarpentry1") igual(p.maestro, "Ana Perez") igual(LN.Formacion.faltan()[1].clave, "t:Base.BookCarpentry1") LN.Canal.pedir("base") igual(LN.Base.faltas()[1].clave, "t:Base.BookCarpentry1")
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

    prueba("animo: comer todos juntos", function()
        P.base() J.hora = 200 local antes = LN.Puente.servidos igual(LN.Canal.pedir("animo").cena, "sinPlatos") igual(LN.Canal.pedir("cenar"), false)
        LN.Puente.servidos = function() return { total = 3 } end igual(LN.Canal.pedir("cenar"), true) igual(LN.Canal.pedir("animo").cena, "yaComen") local gente = LN.Puente.comensales() igual(#gente, 0)
        local original = LN.Puente.comensales LN.Puente.comensales = function() return { 1, 2 }, false end J.llamadas = {} LN.Animo.repasar(J.jugador) LN.Puente.comensales = original
        igual(#llamadas("anima"), 2) igual(#llamadas("vinculo"), 2) igual(LN.Puente.comensales(), nil) igual(LN.Canal.pedir("animo").cena, "hacePoco") LN.Puente.servidos = antes P.fueraBase()
    end)
end

--- Escenas para tools/captura.py. Devuelve si la vista era suya.
function M.escena(p, vista, L, cerrar)
    if vista == "existencias" then
        for tipo, nombre in pairs({ ["Base.RippedSheets"] = "Tiras de tela", ["Base.Plank"] = "Tablón", ["Base.Rope"] = "Cuerda", ["Base.Battery"] = "Pila", ["Base.SpearCrafted"] = "Lanza" }) do J.objetos[tipo] = { "materials", "Material", nombre } end
        LN.Existencias.ver = function() return {
            { tipo = "Base.Bandage", minimo = 20, hay = 12, estado = "haciendo", quien = "Ana Perez" }, { tipo = "Base.Nails", minimo = 100, hay = 140, estado = "bien" },
            { tipo = "Base.Battery", minimo = 5, hay = 1, estado = "buscando" }, { tipo = "Base.SpearCrafted", minimo = 5, hay = 0, estado = "sinMaterial" },
        } end
        p:irA("base") cerrar(p, { existencias = false })
    elseif vista == "comunidad" or vista == "formacion" then
        LN.Formacion.ver = function() return {
            { id = "Woodwork", nombre = "Carpintería", nivel = 5, quien = "Ana Perez", como = "bien", aprenden = 2, gente = {
                { id = 1, nombre = "Ana Perez", nivel = 5 }, { id = 2, nombre = "Beto Perez", nivel = 1, meta = 4, estado = "sinLibro", libro = "Base.Nails", maestro = "Ana Perez" },
                { id = 3, nombre = "Caro Perez", nivel = 2, meta = 6, estado = "practica", maestro = "Ana Perez" }, { id = 4, nombre = "Dani Perez", nivel = 0 } } },
            { id = "Doctor", nombre = "Primeros auxilios", nivel = 3, quien = "Dani Perez", como = "regular", aprenden = 0 }, { id = "Mechanics", nombre = "Mecánica", nivel = 0, como = "mal", aprenden = 0 },
            { id = "Tailoring", nombre = "Sastrería", nivel = 1, quien = "Beto Perez", como = "mal", aprenden = 1 },
        } end
        LN.Animo.ver = function() return { cena = "sinPlatos", gente = {
            { id = 1, nombre = "Ana Perez", valor = 72, nivel = "bien", presente = true }, { id = 3, nombre = "Caro Perez", valor = 34, nivel = "mal", causa = "tired", remedio = "libre", libre = 5, presente = true },
            { id = 2, nombre = "Beto Perez", valor = 21, nivel = "critico", causa = "grief", porQuien = "Eva", remedio = "amigo", quedan = 14, amigo = "Ana Perez", vinculo = "close", puedePrometer = true, presente = true },
        } } end
        p.cerradas.formacion, p.abiertas.animo = vista == "comunidad", "a2" if vista == "formacion" then p.cerradas.animo = true end
        p:irA("comunidad")
    elseif vista == "elegir" then p:irA("existencias")
    else return false end
    return true
end

return M
end
