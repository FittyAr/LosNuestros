-- Registro de viajes, notas del mapa, destino elegido en el mapa, convoy, carencias del grupo y porqué del reparto.
-- Registro de viajes, notas del mapa, destino elegido en el mapa, convoy, carencias del grupo y porqué del reparto.
return function(J)
local M = {}

function M.pruebas(P)
    local prueba, igual, llamadas = P.prueba, P.igual, P.llamadas
    local L, v, zombis

    local function mapa() return LN.Estado.datos().mapa end
    local function notas(tipo) local t = {} for _, e in ipairs(LN.Canal.pedir("notas") or {}) do if not tipo or e.tipo == tipo then t[#t + 1] = e end end return t end
    --- Una vuelta completa de las notas: zombis, gente, caminos y contarlo.
    local function vuelta() for _ = 1, 4 do J.reloj = J.reloj + 800 LN.Notas.paso(J.jugador, J.reloj) end end
    local function horda(x, y, n, tapados)
        for i = 1, n do
            local z = { es = "IsoZombie", isDead = function() return false end, getX = function() return x + i % 5 end, getY = function() return y + i % 3 end }
            z.getSquare = function() return { isCanSee = function() return not tapados end } end
            zombis[#zombis + 1] = z
        end
    end
    local antes
    local function empieza()
        P.base() P.fueraBase() L, zombis = P.L(), {} J.zombis, J.coches, J.llamadas = zombis, {}, {}
        LN.Config.restablecer() LN.Config.fijar("ReservasRecomendadas", false)
        antes = { cerca = L.Auto.isNearBase, ve = L.canSee, muerto = L.notOneOfTheDead, celda = getCell }
        L.Auto.isNearBase, L.canSee, L.notOneOfTheDead = function(x) return x < -500 end, function() return false end, function(z) return z.amigo == true end
        local d = LN.Estado.datos() d.mapa, d.bitacora = { numero = 0, notas = {}, ocultas = {} }, { numero = 0, lista = {} }
        L.trayectos = {} LN.Notas.empezar() LN.Bitacora.empezar() LN.Puente.revisarContrato()
    end
    local function fin()
        L.Auto.isNearBase, L.canSee, L.notOneOfTheDead, getCell = antes.cerca, antes.ve, antes.muerto, antes.celda J.zombis, J.vias, L.trayectos, J.coches = nil, nil, nil, {} LN.Config.restablecer() P.fueraBase()
    end

    prueba("notas: hordas a la vista, y se borran al verlo despejado", function()
        empieza() horda(30, 0, 30) vuelta() igual(#notas(), 1) local e = notas()[1] igual(e.tipo, "horda") igual(e.quien, nil) assert(LN.Canal.esSimple(e)) igual(math.abs(e.x - 32) <= 2, true)
        vuelta() igual(#notas(), 1, "la misma no se repite") igual(#llamadas("halo"), 0, "lo que ves tu no se avisa")
        for i = #zombis, 13, -1 do zombis[i] = nil end vuelta() igual(notas()[1].tipo, "zombis", "quedan menos")
        for i = #zombis, 1, -1 do zombis[i] = nil end vuelta() igual(#notas(), 1, "desde lejos no se sabe") local yo = J.jugador.getX J.jugador.getX = function() return 30 end vuelta() igual(#notas(), 0) J.jugador.getX = yo
        horda(30, 0, 30, true) vuelta() igual(#notas(), 0, "lo que no se ve no se apunta") for i = #zombis, 1, -1 do zombis[i] = nil end
        horda(20, 0, 12) for _, z in ipairs(zombis) do z.amigo = true end vuelta() igual(#notas(), 0, "la gente no es zombi") for i = #zombis, 1, -1 do zombis[i] = nil end
        horda(-600, 0, 30) vuelta() igual(#notas(), 0, "en la base se ve sola") for i = #zombis, 1, -1 do zombis[i] = nil end
        horda(30, 0, 30) LN.Config.fijar("NotasMapa", false) vuelta() igual(#notas(), 0) igual(#mapa().notas, 0) fin()
    end)

    prueba("notas: lo que ven los tuyos, y quien no puede contarlo", function()
        empieza() horda(20, 0, 30, true) L.canSee = function(a) return a == L.Bodies.byId[1] end for _ = 1, 4 do vuelta() end igual(notas()[1].quien, LN.Puente.nombre(1)) igual(#llamadas("halo") >= 1, true, "se avisa")
        mapa().notas = {} local contacto = L.Auto.canContact L.Auto.canContact = function() return false, nil, "far" end for _ = 1, 4 do vuelta() end igual(#notas(), 0, "aun no lo sabes") igual(#mapa().notas, 1) igual(LN.Notas.enZona({ x1 = 0, y1 = -9, x2 = 40, y2 = 9 }), nil)
        L.Auto.canContact = contacto for _ = 1, 4 do vuelta() end igual(#notas(), 1) igual(#mapa().notas, 1, "se junta con lo que ya habia") fin()
        empieza() local miraron = {} horda(20, 0, 30, true) L.canSee = function(a) for id, n in pairs(L.Bodies.byId) do if n == a then miraron[id] = true end end return false end for _ = 1, 6 do vuelta() end
        igual(miraron[1] and miraron[2], true, "miran por turnos") fin()
        empieza() horda(20, 0, 30, true) L.canSee = function() return true end LN.Config.fijar("NotasGente", false) for _ = 1, 4 do vuelta() end igual(#notas(), 0) fin()
    end)

    prueba("notas: gente hostil y bases ajenas", function()
        empieza() L.canSee = function() return true end local r = J.ajeno(21, "Gael", 25, "Cuervos", { hostilePlayer = true }) r.dueno.home, r.dueno.hostilePlayer = { x = 28, y = 2 }, true
        vuelta() igual(#notas("hostiles"), 1) igual(#notas("base"), 1) assert(string.find(notas("base")[1].titulo, "Cuervos", 1, true)) igual(notas("base")[1].amenaza, true)
        L.Bodies.byId[21] = nil vuelta() igual(#notas("base"), 1) igual(LN.Canal.pedir("borrarnota", { n = notas("base")[1].n }), true) LN.Notas.anotar({ tipo = "base", clave = "fCuervos", x = 28, y = 2, nombre = "x", nivel = "hostile" }) igual(#notas("base"), 0, "la que borras no vuelve")
        mapa().ocultas = {} LN.Notas.anotar({ tipo = "base", clave = "fCuervos", x = 28, y = 2, nombre = "Cuervos", nivel = "hostile" }) r.dueno.hostilePlayer = nil local nivel = L.Standing.level L.Standing.level = function() return "friendly" end LN.Notas.repasar(J.jugador) igual(#notas("base"), 0, "a los amigos los pone Enhanced")
        L.Standing.level = nivel fin()
    end)

    prueba("notas: camino cortado de lado a lado", function()
        empieza() J.vias = { { -60, -4, 120, 8 } } local lleno = true
        getCell = function() return { getZombieList = function() return J.lista({}) end, getGridSquare = function(_, x, y)
            return { getX = function() return x end, getY = function() return y end, isFree = function() return true end, isSeen = function() return true end, isVehicleIntersecting = function() return lleno and x >= 10 and x <= 13 and y >= -4 and y < 4 end, getFloor = function() end }
        end } end
        J.calle = function() return false end vuelta() igual(#notas(), 0, "puede ser uno que pasa") J.reloj = J.reloj + 8000 vuelta() igual(#notas("corte"), 1) igual(math.abs(notas("corte")[1].x - 11) <= 3, true)
        lleno = false vuelta() igual(#notas(), 0, "ya se pasa") J.calle = nil fin()
    end)

    prueba("notas: caducan, y las rutas las rodean", function()
        empieza() LN.Notas.anotar({ tipo = "horda", x = 100, y = 100, cuantos = 40 }) LN.Notas.anotar({ tipo = "caido", x = 200, y = 200, nombre = "Eva" }) LN.Notas.atasco(1, 300, 300) LN.Notas.atasco(1, 303, 300)
        igual(#notas("atasco"), 1) local c = LN.Notas.celdas() igual(c[33 * 100000 + 33], 45) igual(c[100 * 100000 + 100], 25) igual(c[66 * 100000 + 66], nil, "un caido no estorba") igual(LN.Notas.celdas(), c, "no se calcula dos veces")
        LN.Puente.preferirCarretera() local r = L.Roads.plan(0, 0, 300, 300, { own = {} }) igual(r.costs[33 * 100000 + 33], 47, "aunque no se haya visto") igual(r.costs[10 * 100000 + 10], nil) r.cells[33 * 100000 + 34] = 1 igual(r.costs[33 * 100000 + 34], 47, "tambien la calle")
        LN.Config.fijar("NotasEvitar", false) igual(L.Roads.plan(0, 0, 300, 300, { own = {} }).costs[33 * 100000 + 33], nil) LN.Config.fijar("NotasEvitar", true)
        assert(LN.Notas.enRuta({ { x = 0, y = 90 }, { x = 200, y = 90 } })) igual(LN.Notas.enRuta({ { x = 0, y = 0 }, { x = 200, y = 0 } }), nil)
        local h = J.hora or 100 J.hora = h + 24 * 6 LN.Notas.repasar(J.jugador) igual(#notas("horda"), 0) igual(#notas("atasco"), 1) J.hora = h + 24 * 21 LN.Notas.repasar(J.jugador) igual(#notas(), 1, "los caidos se quedan") J.hora = h
        for i = 1, 210 do LN.Notas.anotar({ tipo = "corte", x = i * 40, y = 5000 }) end igual(#mapa().notas, 200) fin()
    end)

    prueba("notas: la mision avisa, y su boton llama a lo nuestro", function()
        empieza() LN.Notas.anotar({ tipo = "horda", x = 500, y = 500, cuantos = 40 }) L.salidas = nil
        local ido LN.Puente.marcarZona({ id = 1, corto = "Ana", nombres = "Ana", hora = 18, alMarcar = function(z) ido = z end }) local c = L.capa c:createChildren() c.rect = { x1 = 480, y1 = 480, x2 = 520, y2 = 520 } c:recount()
        assert(string.find(c.warn, "40", 1, true)) J.llamadas = {} c.bSend.onclick(c) igual(ido.x1, 480) igual(#llamadas("envioDeLOS"), 0) c.rect, c.warn = { x1 = 0, y1 = 0, x2 = 9, y2 = 9 }, nil c:recount() igual(c.warn, nil) fin()
    end)

    prueba("notas: en el mapa y en el minimapa", function()
        empieza() LN.Notas.anotar({ tipo = "horda", x = 300, y = 200, cuantos = 40 }) LN.Notas.anotar({ tipo = "corte", x = 304, y = 202 }) LN.Mapa.empezar()
        local m = ISWorldMap:new(0, 0, 800, 600) m.mapAPI = { worldToUIX = function(_, x) return x end, worldToUIY = function(_, _, y) return y end } local lineas = 0 m.javaObject = { DrawLine = function() lineas = lineas + 1 end }
        J.sobreMapa, J.pintado = { 700, 500 }, {} J.reloj = J.reloj + 2000 m:render() igual(#J.pintado, 0) igual(m:onRightMouseUp(700, 500), false) J.sobreMapa = { 302, 201 } m:render() assert(#J.pintado >= 3, "las dos, aunque una tape a la otra") igual(m:onRightMouseUp(302, 201), true) igual(#J.menuMapa.opciones, 4) J.menuMapa.opciones[2].elegir() igual(#notas(), 1)
        igual(LN.Mapa.verRuta({ puntos = { 0, 0, 100, 0, 100, 400 }, sucesos = { { que = "atasco", x = 50, y = 0 } }, nombre = "Ana" }), true) igual(J.mapaEn[1], 50) igual(J.mapaEn[2], 200) m:render() igual(lineas, 2) m:close() lineas = 0 m:render() igual(lineas, 0)
        J.sinMapa = true igual(LN.Mapa.verRuta({ puntos = { 0, 0 }, sucesos = {} }), false) J.sinMapa = nil
        local mini, puestas = ISMiniMapOuter:new(0, 0, 200, 200), 0 mini.inner = { mapAPI = m.mapAPI, isVisible = function() return true end, getX = function() return 0 end, getY = function() return 0 end, getWidth = function() return 400 end, getHeight = function() return 400 end }
        J.trazo = function(que) if que == "imagen" then puestas = puestas + 1 end end mini:render() igual(puestas, 1) LN.Config.fijar("NotasMinimapa", false) mini:render() igual(puestas, 1) J.trazo, J.sobreMapa = nil, nil fin()
    end)

    local function conduce(id, x, y, extra)
        local d = L.trayectos[id] or { phase = "drive", car = v, x = 400, y = 0 } v.x, v.getY, L.trayectos[id] = x, function() return y or 0 end, d
        for k, q in pairs(extra or {}) do d[k] = q end J.reloj = J.reloj + 1000 LN.Bitacora.paso(J.reloj) return d
    end

    prueba("viajes: ruta, atascos, paradas y como acabo", function()
        empieza() v = J.coche(7, 0) for x = 0, 200, 10 do conduce(1, x) end for y = 10, 200, 10 do conduce(1, 200, y) end
        conduce(1, 200, 200, { unstuck = { 5 } }) conduce(1, 200, 200) igual(#notas("atasco"), 1, "tambien queda en el mapa") for _ = 1, 12 do conduce(1, 200, 200) end
        local en = LN.Canal.pedir("viajes", {}).lista[1] igual(en.como, nil) igual(en.atascos, 1) igual(en.paradas, 1) for x = 210, 390, 10 do conduce(1, x, 200) end conduce(1, 395, 10)
        L.trayectos[1] = nil J.reloj = J.reloj + 10000 LN.Bitacora.paso(J.reloj) igual(LN.Canal.pedir("viajes", {}).lista[1].como, nil, "entre dos tramos es el mismo") J.reloj = J.reloj + 15000 LN.Bitacora.paso(J.reloj)
        local d = LN.Canal.pedir("viajes", { abierto = 1 }) assert(LN.Canal.esSimple(d)) local e = d.lista[1] igual(e.como, "llego") igual(#e.sucesos, 2) igual(#e.puntos <= 16, true, "la recta no guarda cada paso") igual(e.puntos[1], 0) igual(#d.lista, 1)
        local t = LN.UI.FilasViajes.viajes({ abiertas = { viaje = 1 }, actualizar = function() end, decir = function() end }) assert(#t >= 6) t[#t - 1].pulsar() assert(LN.Mapa.ruta) LN.Mapa.ruta = nil t[#t].pulsar() igual(#LN.Canal.pedir("viajes", {}).lista, 0)
        LN.Config.fijar("RegistroViajes", false) for x = 0, 100, 10 do conduce(1, x) end L.trayectos[1] = nil J.reloj = J.reloj + 30000 LN.Bitacora.paso(J.reloj) igual(#LN.Estado.datos().bitacora.lista, 0) igual(LN.Canal.pedir("viajes", {}).apagado, true) fin()
    end)

    prueba("convoy: cada uno en su puesto y con hueco para frenar", function()
        empieza() local kmh = 60 local lead = { getCurrentSpeedKmHour = function() return kmh end } local function sigue(id, along) L.trayectos[id] = { phase = "drive", follow = { car = lead, along = along, kmh = 0 } } return L.trayectos[id].follow end
        local a, b = sigue(1, 30), sigue(2, 40) local function pasa() J.reloj = J.reloj + 600 LN.Puente.vigilarConvoy(J.reloj) end pasa() igual(a.puesto, 1) igual(b.puesto, 2)
        a.kmh = 87 igual(a.kmh, 63.75, "casi en su sitio: apenas acelera") b.kmh = 102 igual(b.kmh < 60, true, "el segundo deja mas sitio") a.along = 60 a.kmh = 90 igual(a.kmh, 90, "nunca mas de lo que pide LOS") b.kmh = 0 igual(b.kmh, 0)
        kmh = 0 a.along, b.along = 8, 14 pasa() a.kmh, b.kmh = 5, 9 igual(a.kmh, 0) igual(b.kmh, 0, "no se pega al de delante") igual(LN.Puente.huecoConvoy(4, 4, 100) <= 56, true, "la fila no se sale de lo cargado")
        J.llamadas = {} a.along = 120 pasa() pasa() igual(#llamadas("halo"), 1) b.lost = true pasa() pasa() igual(#llamadas("halo"), 2) local nuevo = { car = lead, kmh = 3 } L.trayectos[1].follow = nuevo LN.Config.fijar("ConvoyConDistancia", false) pasa() igual(getmetatable(nuevo), nil) fin()
    end)

    prueba("convoy: desde el menu del vehiculo", function()
        empieza() v = J.coche(7, 0) local yo = J.jugador.getVehicle igual(LN.Canal.pedir("convoy", { id = 7 }), nil) J.jugador.getVehicle = function() return v end for _, r in pairs(L.fichas) do r.order = { kind = "stay" } end
        igual(LN.Canal.pedir("convoy", { id = 7 }).pueden, 0) L.fichas[1].order = { kind = "follow" } local c = LN.Canal.pedir("convoy", { id = 7 }) igual(c.pueden, 1) igual(c.van, false) igual(LN.Canal.pedir("convoy", { id = 7, que = "venir" }), true) L.detras = true
        J.apuntado = v local m = J.menu() J.emitir("OnFillWorldObjectContextMenu", 0, m, {}, false) for _, o in ipairs(m.opciones) do if o.nombre == LN.T("Convoy_parar") then o.elegir() end end igual(#llamadas("paran"), 1) J.jugador.getVehicle, J.apuntado = yo, nil fin()
    end)

    prueba("formacion: lo que le falta al grupo", function()
        empieza() L.niveles = {} local nivelDe, metas, habs, fijar = LN.Puente.nivelDe, LN.Puente.metasDe, LN.Puente.habilidades, LN.Puente.fijarMeta local sabe, meta = { [1] = { Doctor = 6 }, [2] = { Cooking = 1 } }, {}
        LN.Puente.nivelDe = function(id, h) return sabe[id] and sabe[id][h] or 0 end LN.Puente.metasDe = function(id) return meta[id] or {} end LN.Puente.habilidades = function() return { { id = "Doctor", nombre = "Medicina" }, { id = "Cooking", nombre = "Cocina" } } end
        LN.Puente.fijarMeta = function(id, h, n) meta[id] = { [h] = n } return true end LN.Estado.datos().formacion = { clases = {} }
        local c = LN.Formacion.carencias() igual(#c, 2) igual(c[1].que, "uno") igual(c[1].propone ~= 1, true) igual(c[2].que, "nadie") igual(c[2].propone, 2) J.llamadas = {} LN.Formacion.avisarCarencias() LN.Formacion.avisarCarencias() igual(#llamadas("halo"), 1)
        -- La pagina: a la izquierda lo que falta; al abrir una, cada persona con su nombre, su escala y su boton.
        local dicho local h = { abiertas = {}, actualizar = function() end, decir = function(s) dicho = s end } local function pinta() local t = {} return t, LN.UI.FilasFormacion.seccion(t, LN.Canal.pedir("formacion", { abierta = h.abiertas.formacion }), h) end
        local function de(t, nombre) for i, d in ipairs(t) do if d.nombre == nombre then return d, i end end end local function pulsa(d, x) d.pulsar(d, x, 1000) end local uno, dos = LN.Puente.nombre(1), LN.Puente.nombre(2)
        local t, otra = pinta() igual(t[1].elegida, true) igual(t[2].nombre, LN.T("Formacion_Grupo_falta")) igual(#otra, 2, "nadie aprende nada") de(t, "Cocina").pulsar() igual(h.abiertas.formacion, "Cooking") t, otra = pinta() igual(de(t, "Cocina").elegida, true)
        local d = de(otra, dos) igual(d, otra[3], "la recomendada, arriba") igual(d.estado, LN.T("Formacion_Recomendada")) assert(string.find(d.ayudaDe("boton"), dos, 1, true), "dice quien") pulsa(d, 500) igual(meta[2], nil, "fuera del boton no hace nada") pulsa(d, 990) igual(meta[2].Cooking, 4) igual(dicho, LN.T("Formacion_Hecho", dos, "Cocina", "4"))
        igual(LN.Formacion.carencias()[2].aprende, true) t, otra = pinta() d = de(otra, dos) igual(d.boton, LN.T("Formacion_Quitar")) LN.UI.Filas.agrupar(otra) igual(d.sabe, 1, "la sangria no toca la escala") local x = 0 while LN.UI.Filas.parteEscala(d, x, 1000) ~= 7 do x = x + 1 end pulsa(d, x) igual(meta[2].Cooking, 7, "el cuadro es la meta") while LN.UI.Filas.parteEscala(d, x, 1000) ~= 1 do x = x - 1 end pulsa(d, x) igual(meta[2].Cooking, 7, "lo que ya sabe no cambia nada")
        h.abiertas.formacion = nil t, otra = pinta() igual(t[1].detalle, "1") d = otra[2] igual(d.nombre, dos) igual(d.estado, "Cocina") pulsa(d, 100) igual(h.abiertas.formacion, "Cooking", "el nombre lleva a los demas") pulsa(d, 990) igual(meta[2].Cooking, nil, "y se quita") igual(dicho, LN.T("Formacion_Quitado", dos, "Cocina"))
        meta[2] = { Doctor = 3 } t, otra = pinta() igual(de(otra, dos).estado, LN.T("Formacion_Otra", "Medicina")) meta = { [1] = { Cooking = 4 }, [2] = { Doctor = 3 }, [3] = { Doctor = 3 }, [4] = { Doctor = 3 } } h.abiertas.formacion = "Doctor" t, otra = pinta() igual(de(otra, uno).boton, LN.T("Formacion_Aprender")) for _, f in ipairs(otra) do if f.ayudaDe then f.ayudaDe() end end
        meta = {} sabe[2].Cooking, sabe[3], sabe[1].Cooking = 4, { Doctor = 3 }, 3 igual(#LN.Formacion.carencias(), 0)
        LN.Puente.nivelDe, LN.Puente.metasDe, LN.Puente.habilidades, LN.Puente.fijarMeta = nivelDe, metas, habs, fijar fin()
    end)

    prueba("reparto: por que lleva cada numero", function()
        local T = { { id = "curar", esencial = true }, { id = "cocinar", esencial = true }, { id = "obras", varios = true } }
        local function alguien(id, sabe, fijas) local h = {} for _, t in ipairs(T) do local n = sabe[t.id] or 0 h[t.id] = { nivel = n, afin = n, fija = (fijas or {})[t.id] } end return { id = id, esta = true, hace = h } end
        local _, c, lleva = LN.Reparto.hacer({ alguien(1, { curar = 6 }), alguien(2, {}, { obras = 1 }) }, T) igual(c[1].curar, "sabe") igual(c[2].curar, "ayuda") igual(c[2].obras, "tuya") igual(c[1].obras, "apoyo") igual(lleva.curar, 1) igual(c[lleva.cocinar].cocinar, "nadie")
        empieza() LN.Config.fijar("RepartoEquilibrado", true) L.matriz = {} LN.Puente.equilibrarReparto() for _, r in pairs(L.fichas) do r.order = { kind = "chores" } end J.reloj = J.reloj + 5000
        local r = LN.Canal.pedir("porque", { id = 1, orden = "fococurar" }) igual(r.causa, "sabe") igual(r.oficio, true) for _, k in ipairs({ "mano", "tuya", "sabe", "nadie", "apoyo", "ayuda", "ultimo" }) do assert(LN.TO("Porque_" .. k), k) end
        L.Auto.setPriority(1, "medical", 2) igual(LN.Canal.pedir("porque", { id = 1, orden = "fococurar" }).causa, "mano") igual(LN.Canal.pedir("porque", { id = 1, orden = "seguir" }), nil) LN.Config.fijar("RepartoEquilibrado", false) igual(LN.Canal.pedir("porque", { id = 1, orden = "fococurar" }), nil) fin()
    end)
end

--- Escenas para tools/captura.py.
function M.escena(p, vista)
    if vista ~= "viajes" and vista ~= "notas" then return false end
    LN.Bitacora.ver = function(abierto) return { lista = {
        { n = 3, nombre = "Tú", coche = "Dash Bulldriver", fecha = "09/08, 13 h", minutos = 42, casillas = 1840, campo = 35, como = "llego", atascos = 1, paradas = 1, sucesos = abierto == 3 and { { que = "atasco", x = 10820, y = 9310 }, { que = "parada", x = 10850, y = 9320 } } or nil, puntos = { 0, 0, 9, 9 } },
        { n = 2, nombre = "Ana Perez", coche = "Franklin Valuline", fecha = "08/08, 9 h", minutos = 20, casillas = 620, campo = 210, como = "corto", atascos = 3, paradas = 0 }, { n = 1, nombre = "Beto Perez", coche = "Chevalier D6", fecha = "07/08, 17 h", minutos = 12, casillas = 400, campo = 4, como = "perdido", atascos = 0, paradas = 1 },
    } } end
    LN.Notas.ver = function() return {
        { n = 1, tipo = "horda", x = 1, y = 1, titulo = "Horda (unos 38)", quien = "Ana Perez", hace = 2, distancia = 210, vieja = 0 }, { n = 2, tipo = "corte", x = 1, y = 1, titulo = "Camino cortado", hace = 30, distancia = 480, vieja = 0.2 },
        { n = 3, tipo = "base", x = 1, y = 1, titulo = "Base de Los Cuervos", quien = "Beto Perez", hace = 90, distancia = 900, vieja = 0 }, { n = 4, tipo = "caido", x = 1, y = 1, titulo = "Aquí cayó Nora Paz", hace = 300, distancia = 1300, vieja = 0 },
    } end
    p.abiertas.viaje = 3 p:irA("misiones/" .. vista)
    return true
end

return M
end
