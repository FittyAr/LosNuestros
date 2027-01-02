-- Uso: lua5.1 prueba.lua <media/lua> <textos.lua> <tests> [carpeta de NeatUI]
local raiz, textos, aqui, neat = arg[1], arg[2], arg[3], arg[4]
local J = dofile(aqui .. "/juego.lua")
J.textos = dofile(textos)

-- El código del mod se carga y se ejecuta solo con lo que tiene el Lua del juego.
local PARTE, PARTE_LARGA = PARTE, (PARTE or 1) > 1
local io, os, dofile, next, alContar = io, os, dofile, next, debug.sethook
J.parte = PARTE
J.soloKahlua()

local cargados = {}
function require(m)
    if string.find(m, "^LosNuestrosCarros/") and not cargados[m] then
        cargados[m] = true
        for _, capa in ipairs({ "shared", "client" }) do
            local r = raiz .. "/../../../../LosNuestrosCarros/42.23/media/lua/" .. capa .. "/" .. m .. ".lua"
            local f = io.open(r)
            if f then f:close() return dofile(r) end
        end
        error("no existe " .. m)
    end
    if not string.find(m, "^LosNuestros/") then return end
    if cargados[m] then return end
    cargados[m] = true
    for _, capa in ipairs({ "shared", "client", "server" }) do
        local r = raiz .. "/" .. capa .. "/" .. m .. ".lua"
        local f = io.open(r)
        if f then f:close() return dofile(r) end
    end
    error("no existe " .. m)
end

local fallos, hechas = 0, 0
local function prueba(nombre, fn)
    if arg[5] then return end -- Al dibujar una captura no se repiten las pruebas.
    if PARTE_LARGA and not string.find(nombre, "^planos: caben") then return end -- run.py reparte la más larga entre varios procesos.
    hechas = hechas + 1
    local ok, e = pcall(fn)
    if not ok then fallos = fallos + 1 J.imprimir("FALLA  " .. nombre .. ": " .. tostring(e)) end
end
local function igual(a, b, que) if a ~= b then error((que or "") .. " esperaba " .. tostring(b) .. " y hay " .. tostring(a), 2) end end
local function llamadas(tipo)
    local t = {}
    for _, c in ipairs(J.llamadas) do if c[1] == tipo then t[#t + 1] = c end end
    return t
end

if neat and neat ~= "" then
    NIScrollBar = ISUIElement:derive("NIScrollBar")
    function NIScrollBar:new() return ISUIElement.new(self, 0, 0, 10, 10) end
    dofile(neat .. "/scrollview/nivirtualscrollview.lua")
    -- La lista real espera el orden de creación del juego: instancia crea la barra.
else
    J.listaSimple()
end

dofile(aqui .. "/almacen.lua")(J)
dofile(aqui .. "/mesa.lua")(J)
dofile(aqui .. "/radio.lua")(J)
J.horario = dofile(aqui .. "/horario.lua")(J)
J.marcador = dofile(aqui .. "/marcador.lua")(J)
J.plano = dofile(aqui .. "/plano.lua")(J)
J.asistente = dofile(aqui .. "/asistente.lua")(J)
J.fantasma = dofile(aqui .. "/fantasmas.lua")(J)
J.vista = dofile(aqui .. "/camara.lua")(J)
J.autonomia = dofile(aqui .. "/autonomia.lua")(J)
J.provisiones = dofile(aqui .. "/provisiones.lua")(J)
J.planos = dofile(aqui .. "/planos.lua")(J)
J.libres = dofile(aqui .. "/libres.lua")(J)
J.mezcla = dofile(aqui .. "/mezcla.lua")(J)
J.generador = dofile(aqui .. "/generador.lua")(J)
J.platos = dofile(aqui .. "/platos.lua")(J)
J.aprender = dofile(aqui .. "/aprender.lua")(J)
J.ocio = dofile(aqui .. "/ocio.lua")(J)
J.conductor = dofile(aqui .. "/conductor.lua")(J)
J.ruta = dofile(aqui .. "/ruta.lua")(J)
J.viajes = dofile(aqui .. "/viajes.lua")(J)
J.avisos = dofile(aqui .. "/avisos.lua")(J)
J.orden = dofile(aqui .. "/orden.lua")(J)
J.desguace = dofile(aqui .. "/desguace.lua")(J)
J.huerta = dofile(aqui .. "/huerta.lua")(J)
J.cargar = dofile J.turnos = dofile(aqui .. "/turnos.lua")(J)
J.mudanza, J.relevo = dofile(aqui .. "/mudanza.lua")(J), dofile(aqui .. "/relevo.lua")(J)
J.alcance = dofile(aqui .. "/alcance.lua")(J)
J.taller = dofile(aqui .. "/taller.lua")(J)
J.sacos = dofile(aqui .. "/sacos.lua")(J)
J.planes = dofile(aqui .. "/planes.lua")(J)
J.sitios = dofile(aqui .. "/sitios.lua")(J)
J.comunidad = dofile(aqui .. "/comunidad.lua")(J)
local L = J.mods()
dofile(aqui .. "/carros.lua")(J)
for _, m in ipairs({ "Nucleo", "Rodar", "Tecla" }) do require("LosNuestrosCarros/LNC_" .. m) end
-- Orden del juego: shared, client y, al entrar en la partida, server.
for _, m in ipairs({ "Nucleo", "Version", "Estado", "Config", "Canal", "Contrato", "Dependencias", "Catalogo", "Roles", "Conductas", "Tratos", "Entrada", "Arranque" }) do require("LosNuestros/LN_" .. m) end

local function grupo()
    L = J.mods()
    J.guardado, SandboxVars.LosNuestros = {}, { ReservasRecomendadas = false, AvisosSobre = 3, RepartoEquilibrado = false } -- Las recomendadas, los avisos y el reparto tienen su prueba.
    J.persona(1, "Ana", 3, { trade = "medic" })
    J.persona(2, "Beto", 8, { sangra = true })
    J.persona(3, "Caro", 200, { lejos = true })
    J.persona(4, "Dani", 300, {})
    L.radios[4] = true
end
-- Los integrantes, con manos para llevar un carro.
local function conCarros()
    grupo()
    L.Auto.isNearBase = function(x) return x < 0 end
    LN.Puente.revisarContrato() LN.Carros.empezar()
end
local function dar(orden, ids) J.llamadas = {} return LN.Canal.pedir("orden", { orden = orden, ids = ids }) end

prueba("versiones", function()
    local c = LN.Version.comparar
    igual(c("1.9.0", "1.13.0"), -1) igual(c("1.13", "1.13.0"), 0) igual(c("2", "1.99"), 1)
    igual(c("1.0-beta2", "1.0"), 0) igual(c("", "1.0"), nil) igual(c(nil, "1"), nil)
end)

prueba("dependencias correctas", function()
    grupo()
    local lista, grave = LN.Dependencias.revisar()
    igual(grave, false)
    for _, r in ipairs(lista) do igual(r.estado, (r.id == "KnoxDominion" or r.id == "RiotAftermath") and "ausente" or "ok", r.id) end
    igual(LN.Dependencias.juego().estado, "ok")
    J.version = "42.24.1 x" igual(LN.Dependencias.juego().estado, "nueva") J.version = nil
end)

prueba("dependencias con problemas", function()
    grupo()
    L.VERSION, L.Auto.VERSION = "1.4", "1.20.0"
    J.activos = { "LastOnesStanding1993", "LastOnesStandingEnhancedAddon", "Bandits2" }
    local e, lista, grave = {}, LN.Dependencias.revisar()
    for _, r in ipairs(lista) do e[r.id] = r.estado end
    igual(grave, true) igual(e.NeatUI_Framework, "falta") igual(e.LastOnesStanding1993, "antigua")
    igual(e.LastOnesStandingEnhancedAddon, "nueva") igual(e.Bandits2, "conflicto")
    local t = LN.Aviso.texto({ lista = lista, grave = grave, unJugador = true, rotas = {} })
    assert(string.find(t, "3508537032", 1, true) and string.find(t, "1.5", 1, true) and string.find(t, "Bandits", 1, true))
    igual(LN.Aviso.texto({ lista = {}, unJugador = true, rotas = {} }), nil)
end)

prueba("dependencias: Enhanced se apaga solo si LOS cambia", function()
    grupo()
    L.Auto.BASE_UPDATE_DISABLED = true
    local e, lista, grave = {}, LN.Dependencias.revisar()
    for _, r in ipairs(lista) do e[r.id] = r.estado end
    igual(grave, true) igual(e.LastOnesStandingEnhancedAddon, "apagado") igual(e.LastOnesStanding1993, "ok")
    assert(string.find(LN.Aviso.texto({ lista = lista, grave = grave, unJugador = true, rotas = { "equipo" } }), LN.T("Aviso_apagado", "Last Ones Standing: Enhanced"), 1, true))
    L.Auto.BASE_UPDATE_DISABLED = false igual(select(2, LN.Dependencias.revisar()), false)
end)

prueba("ajustes: partida, sandbox y defecto", function()
    grupo()
    igual(LN.Config.valor("Opacidad"), 90)
    SandboxVars.LosNuestros.Opacidad = 70 igual(LN.Config.valor("Opacidad"), 70)
    igual(LN.Config.fijar("Opacidad", 55), true) igual(LN.Config.valor("Opacidad"), 55)
    igual(LN.Config.fijar("Opacidad", 500), false) igual(LN.Config.fijar("NoExiste", 1), false) igual(LN.Config.fijar("UnaVoz", 1), false)
    igual(LN.Config.valor("Opacidad"), 55)
    LN.Config.restablecer() igual(LN.Config.valor("Opacidad"), 70)
    igual(LN.Config.horaRegreso(), nil) LN.Config.fijar("HoraRegreso", 2) igual(LN.Config.horaRegreso(), false)
    LN.Config.fijar("HoraRegreso", 5) igual(LN.Config.horaRegreso(), 20)
end)

prueba("canal: solo datos simples y siempre copias", function()
    local dentro = { a = { 1 } }
    LN.Canal.atender("eco", function(d) return dentro end)
    igual(LN.Canal.pedir("eco", { f = print }), nil)
    LN.Canal.pedir("eco").a[1] = 9 igual(dentro.a[1], 1)
    igual(LN.Canal.pedir("noexiste"), nil)
    LN.Canal.atender("rompe", function() error("x") end) igual(LN.Canal.pedir("rompe"), nil)
end)

prueba("integrantes", function()
    grupo()
    L.Brain.state[1] = { state = "cook" } L.Brain.state[2] = { state = "raro", asleep = true }
    L.fichas[3].health = { overall = 40, stats = { HUNGER = 0.6 } }
    local r = LN.Canal.pedir("panel", { ids = { 1 } })
    local a, b, c, d = r.integrantes[1], r.integrantes[2], r.integrantes[3], r.integrantes[4]
    igual(a.nombre, "Ana Perez") igual(a.oficio, "medic") igual(a.via, "voz") igual(a.actividad, "Cocina")
    igual(b.actividad, "Being odd [t]") igual(b.sangra, true) igual(b.heridas, 1) igual(b.duerme, true)
    igual(c.presente, false) igual(c.via, nil) igual(c.motivo, "sinRadio") igual(c.salud, 0.4) igual(c.hambre, 0.6) igual(c.actividad, "Te sigue")
    igual(d.via, "radio") igual(d.distancia, 300)
    assert(LN.Canal.esSimple(r))
end)

prueba("motivos de contacto", function()
    for texto, clave in pairs({ ["your radio isn't on (or has no power)"] = "miRadio", ["on another channel"] = "otroCanal",
        ["out of range (30 of 20 tiles)"] = "fueraAlcance", ["no answer"] = "sinRespuesta", ["cualquier cosa"] = "lejos" }) do
        igual(LN.Puente.motivo(texto), clave, texto)
    end
end)

prueba("orden de voz, radio y sin contacto", function()
    grupo()
    local r = dar("esperar", { 4, 3, 2, 1 })
    igual(r.enviados, 3) igual(r.pedidos, 4) igual(r.motivo, "sinRadio")
    local v = llamadas("give")
    igual(#v, 2) igual(v[1][2], 1, "contesta el mas cercano") igual(v[1][5], false) igual(v[2][5], true)
    igual(#llamadas("radio"), 1)
    LN.Config.fijar("UnaVoz", false)
    dar("esperar", { 1, 2 }) igual(llamadas("give")[2][5], false)
end)

prueba("sin exigir contacto", function()
    grupo()
    LN.Config.fijar("ExigirContacto", false)
    local r = dar("asignar", { 3 })
    igual(r.ok, true) igual(L.fichas[3].order.kind, "chores") igual(L.fichas[3].order.x, 50) igual(L.fichas[3].order.returnHome, true)
    igual(dar("explorar", { 3 }).ok, true) igual(L.fichas[3].order.kind, "scavenge")
    igual(dar("retirada", { 3 }).ok, false) igual(dar("informe", { 3 }).ok, false)
end)

prueba("requisitos de cada orden", function()
    grupo()
    L.base = false igual(dar("cocinar", { 1 }).motivo, "sinBase") igual(dar("volver", { 1 }).motivo, "sinBase")
    L.base, L.almacen = true, false igual(dar("agua", { 1 }).motivo, "sinAlmacen") igual(dar("fabricar", { 1 }).motivo, "sinAlmacen")
    igual(dar("registrar", { 1 }).motivo, "sinEdificio") L.edificio = {} igual(dar("registrar", { 1 }).ok, true)
    igual(dar("registrar", { 4 }).motivo, "alLado")
    igual(dar("zona", { 1, 2 }).motivo, "soloUno") igual(dar("zona", { 1 }).ok, true) L.mapa = false igual(dar("zona", { 1 }).motivo, "sinMapa")
    igual(dar("darradio", { 1 }).motivo, "sinRadioQueDar") L.sobra = {} igual(dar("darradio", { 1 }).ok, true)
    igual(dar("formar", { 1 }).motivo, "soloTodos") igual(dar("retirada", { 1, 2 }).motivo, "unoOTodos")
    igual(dar("retirada", { 1 }).ok, true) igual(llamadas("grito")[1][3], 1)
    igual(dar("retirada", { 1, 2, 3, 4 }).ok, true) igual(llamadas("grito")[1][3], nil)
    igual(dar("seguir", {}).motivo, "sinSeleccion") igual(dar("seguir", { 99 }).motivo, "sinSeleccion") igual(dar("inventada", { 1 }).ok, false)
    L.almacen = true L.fichas[1].menor = true igual(dar("cocinar", { 1 }).motivo, "menor") igual(dar("retirada", { 1 }).ok, true)
    L.fichas[2].lost = true igual(dar("seguir", { 2 }).motivo, "perdido")
    J.muerto = true igual(dar("seguir", { 1 }).motivo, "noPuedes") J.muerto = nil
end)

prueba("un rechazo se cuenta y se explica", function()
    grupo()
    L.niega = 1
    local r = dar("esperar", { 1 }) igual(r.ok, false) igual(r.texto, "No way. [t]")
    r = dar("esperar", { 1, 2 }) igual(r.enviados, 1) igual(r.motivo, "rechazada")
end)

prueba("hora de regreso y vuelta a la base", function()
    grupo()
    LN.Config.fijar("HoraRegreso", 4)
    dar("explorar", { 1, 4 }) igual(llamadas("give")[1][4], 19) igual(llamadas("radio")[1][4], 19)
    igual(dar("volver", { 1, 4 }).enviados, 2) igual(llamadas("base")[1][2], 2)
end)

prueba("todas las ordenes se pueden ejecutar", function()
    for _, o in ipairs(LN.Catalogo.ORDENES) do
        grupo()
        L.edificio, L.sobra = {}, {}
        L.grupo = { 1 }
        LN.Busqueda.poner("c:comida", 0)
        if o.via == "carro" then J.carro(5, 0) end
        if o.via == "regresar" then L.fichas[1].order = { kind = "scavenge" } end
        assert(LN.Ordenes.VIAS[o.via], o.id .. ": via desconocida")
        assert(not o.parte or LN.CONTRATO[o.parte], o.id .. ": parte desconocida")
        local r = dar(o.id, { 1 })
        igual(r.ok, true, o.id .. " (" .. tostring(r.motivo) .. ")")
        assert(#J.llamadas > 0 or (o.via == "conducta" and LN.Conducta.de(1) == o.kind) or o.via == "liberar" or (o.via == "carro" and LN.Carros.de(1) ~= nil) or (o.id == "rolayudante" and LN.Comunidad.rolDe(1) == "ayudante"), o.id .. " no llamo a LOS")
    end
end)

prueba("si falta una funcion solo cae su parte", function()
    grupo()
    L.Commands.give = nil
    LN.Puente.revisarContrato()
    igual(dar("retirada", { 1 }).motivo, "noDisponible") igual(dar("seguir", { 1 }).ok, true)
    igual(table.concat(LN.Puente.partesRotas(), " "), "combate")
    grupo() LN.Puente.revisarContrato() igual(#LN.Puente.partesRotas(), 0)
end)

prueba("ruedas de LOS", function()
    grupo()
    LN.Puente.ruedasListas = nil
    J.emitir("OnGameStart")
    igual(L.Keys.talkButton(), true) igual(L.Keys.commands(), 37)
    LN.Config.fijar("OcultarRuedas", true)
    igual(L.Keys.talkButton(), false) igual(L.Keys.commands(), -1)
end)

-- Roles ------------------------------------------------------------------------------

local function prioridad(id, cat) return (L.prioridades[tostring(id)] or {})[cat] end

prueba("rol segun oficio, habilidad y reparto", function()
    local e = LN.Roles.elegir
    igual(e({ oficio = "medic", habilidades = {} }, {}), "medico")
    igual(e({ oficio = "welder", habilidades = {} }, {}), "carpintero")
    igual(e({ militar = true, habilidades = {} }, {}), "guardia")
    igual(e({ habilidades = { Farming = 5 } }, {}), "granjero")
    igual(e({ habilidades = { Farming = 1 } }, {}), "ayudante")
    igual(e({ oficio = "medic", habilidades = { Cooking = 4 } }, { medico = 1 }), "cocinero", "si ya hay medico pesa lo otro")
    igual(e({ oficio = "medic", habilidades = {} }, { medico = 1 }), "medico")
    for _, r in ipairs(LN.Roles.LISTA) do assert(LN.TO("Orden_rol" .. r.id) and LN.Catalogo.porId["rol" .. r.id], r.id) end
end)

prueba("roles automaticos", function()
    grupo()
    LN.Comunidad.repasar()
    igual(LN.Comunidad.rolDe(1), "medico") igual(prioridad(1, "medical"), 1) igual(prioridad(1, "food"), 3) igual(prioridad(1, "crafts"), 4)
    igual(prioridad(1, "scavenge"), nil, "salir a saquear no se activa solo")
    igual(LN.Comunidad.rolDe(2), "ayudante") igual(prioridad(2, "food"), nil)
    igual(LN.Canal.pedir("panel", { ids = { 1 } }).integrantes[1].rol, "medico")
    J.llamadas = {} LN.Comunidad.repasar() igual(#J.llamadas, 0, "no se repite")
    table.remove(L.grupo, 1) LN.Comunidad.repasar() igual(LN.Comunidad.rolDe(1), nil)
    grupo() LN.Config.fijar("RolAutomatico", false) LN.Comunidad.repasar() igual(LN.Comunidad.rolDe(1), nil)
end)

prueba("rol: es una plantilla sobre la tabla de Enhanced", function()
    grupo()
    L.prioridades["1"] = { cleanup = false, food = 1 }
    LN.Comunidad.repasar()
    igual(prioridad(1, "cleanup"), false) igual(prioridad(1, "medical"), nil, "a quien ya tenia algo fijado no se le toca") igual(LN.Comunidad.rolDe(1), "propio")
    igual(dar("rolcarpintero", { 1, 3 }).enviados, 2, "sin contacto tambien")
    igual(prioridad(1, "woodwork"), 1) igual(prioridad(1, "cleanup"), 4, "el rol elegido sustituye lo anterior") igual(LN.Comunidad.rolDe(1), "carpintero")
    L.prioridades["1"].woodwork = 3 igual(LN.Comunidad.rolDe(1), "propio", "cambiado en la otra ventana")
    dar("rolayudante", { 1 }) igual(L.prioridades["1"], nil) igual(LN.Comunidad.rolDe(1), "ayudante")
    L.fichas[2].menor = true dar("rolguardia", { 2 }) igual(prioridad(2, "patrol"), nil) igual(prioridad(2, "defense"), 2) igual(LN.Comunidad.rolDe(2), "guardia")
end)

prueba("inventario: cerca se abre y lejos se lee", function()
    grupo()
    L.Bodies.byId[1]:getInventory():AddItem(J.objeto("Base.Nails")) L.Bodies.byId[1]:getInventory():AddItem(J.objeto("Base.Nails"))
    J.llamadas = {} igual(LN.Canal.pedir("inventario", { id = 1 }).abierto, true) igual(llamadas("inventario")[1][2], 1)
    local r = LN.Canal.pedir("inventario", { id = 1, leer = true }) igual(r.encima.cosas[1].n, 2) igual(r.peso, 2) igual(r.cerca, true) igual(r.manos.cosas[1].estado, 0.5)
    L.fichas[3].weapon, L.fichas[3].worn = { type = "Base.Axe" }, { { type = "Base.Bag", items = { { type = "Base.Nails" }, { type = "Base.Nails" } } } }
    r = LN.Canal.pedir("inventario", { id = 3 }) igual(r.abierto, nil) igual(r.presente, false) igual(r.manos.cosas[1].tipo, "Base.Axe") igual(r.puesto.cosas[1].tipo, "Base.Bag") igual(r.bolsas[1].cosas[1].n, 2)
    igual(LN.Canal.pedir("inventario", { id = 99 }), nil)
end)

prueba("sigueme: si hay prisa, corren", function()
    grupo() J.llamadas = {} dar("seguir", { 1 }) local antes = #llamadas("grito")
    igual(antes, 0) L.Brain.state[1] = { state = "idle", asleep = true } dar("seguir", { 1 }) igual(#llamadas("grito"), 1, "despierta a quien duerme")
end)

prueba("la pestana hereda el ajuste del boton anterior", function()
    grupo() J.guardado = { LosNuestros = { esquema = 2, ajustes = { AvisoEncuentro = false, Opacidad = 80 }, roles = {}, traiciones = {} } }
    igual(LN.Config.valor("Pestana"), false) igual(LN.Config.valor("Opacidad"), 80) igual(LN.Estado.datos().ajustes.AvisoEncuentro, nil)
end)

prueba("partidas de la version anterior", function()
    J.guardado = {}
    LN.Estado.datos().ajustes.Opacidad = 60
    local d = LN.Estado.datos()
    d.esquema, d.roles, d.traiciones = 1, nil, nil
    d = LN.Estado.datos()
    igual(d.esquema, LN.Estado.ESQUEMA) assert(d.roles and d.traiciones) igual(d.ajustes.Opacidad, 60)
end)

-- Encuentros --------------------------------------------------------------------------

local function avanzar(ms) for _ = 1, math.ceil(ms / 100) do J.reloj = J.reloj + 100 J.emitir("OnTick") end end
local function encuentro()
    if LN.Tregua then for _, k in ipairs({ "fbanda", "fgrupo", "s20" }) do LN.Tregua.terminar(k) end end
    grupo()
    J.azar, J.arma, J.apunta, J.ciego, J.zombis = 0, {}, nil, nil, nil
    J.ajeno(10, "Rita", 12, "banda") J.ajeno(11, "Saul", 14, "banda") L.grupos.banda.hostilePlayer = true
    J.ajeno(20, "Tito", 3, nil)
    LN.Config.fijar("BotonPantalla", false)
    LN.Puente.treguaLista = nil
    J.emitir("OnGameStart") J.emitir("OnTick")
    J.llamadas = {}
end
local function ver(c) return LN.Canal.pedir("encuentro", { contacto = c }) end
local function trato(a, c) return LN.Canal.pedir("trato", { accion = a, contacto = c }) end
local function accion(v, id) for _, a in ipairs(v.acciones) do if a.id == id then return a end end end
local function perdona(id, blanco) return J.pesos.spares(false, { id = id, target = blanco and L.Bodies.byId[blanco] or J.jugador }) end

prueba("contactos: enemigos primero y agrupados", function()
    encuentro()
    local v = ver()
    igual(#v.contactos, 3) igual(v.contactos[3].clave, "mios") igual(v.contactos[1].clave, "fbanda") igual(v.contactos[1].cuantos, 2) igual(v.contactos[1].situacion, "hostil")
    igual(v.elegido, "fbanda") igual(v.contactos[2].situacion, "calma") assert(accion(v, "alto").ok) igual(accion(v, "paz"), nil)
    v = ver("s20") igual(v.elegido, "s20") assert(accion(v, "unirse").ok) igual(accion(v, "unirse").posible, 55) igual(accion(v, "obligar"), nil)
    assert(LN.Canal.esSimple(v))
    local r = LN.Canal.pedir("resumen") igual(r.cuantos, 3) igual(r.situacion, "hostil")
    J.ciego = true J.reloj = J.reloj + 60000 v = ver() igual(#v.contactos, 3, "a un enemigo cercano se le puede gritar")
    L.grupos.banda.hostilePlayer = nil J.reloj = J.reloj + 60000 igual(#ver().contactos, 2)
end)

prueba("posibilidad con sentido comun", function()
    local function p(c, f, i)
        local d = { agresividad = 0.5, valor = 0.5, trato = 0.5, salud = 1, ellos = 2, nosotros = 2, muertos = 0, temor = 0, mando = 0, zombis = 0 }
        for k, v in pairs(c or {}) do d[k] = v end
        return LN.Tregua.posibilidad(d, f or 0, i or 0)
    end
    igual(p(), 50)
    assert(p({ agresividad = 0.9 }) < 50 and p({ trato = 0.9 }) > 50 and p({ salud = 0.2 }) > 50 and p({ zombis = 6 }) > 50)
    assert(p({ nosotros = 5 }) > 50 and p({ ellos = 6 }) < 50 and p({ muertos = 2 }) < 50 and p({ saqueadores = true }) < 50)
    assert(p(nil, 1) < 50 and p(nil, 0, 2) < 50)
    igual(p({ agresividad = 1, valor = 1, trato = 0, muertos = 9, saqueadores = true }, 5, 5), 5) igual(p({ agresividad = 0, valor = 0, trato = 1, zombis = 9, salud = 0.1, nosotros = 9 }), 90)
end)

prueba("alto el fuego aceptado", function()
    encuentro()
    igual(perdona(10), false)
    local r = trato("alto", "fbanda") igual(r.ok, true) igual(r.aviso, "alto") igual(llamadas("ruido")[1][2], 25)
    igual(perdona(1, 10), true, "los nuestros se contienen") igual(perdona(10), false, "ellos aun no")
    igual(ver().contactos[1].situacion, "pidiendo") igual(trato("alto", "fbanda").motivo, "cambio")
    avanzar(4000)
    igual(ver().contactos[1].situacion, "tregua") igual(perdona(10), true) igual(perdona(11, 1), true) igual(perdona(1, 11), true)
    igual(perdona(10, 20), false, "la tregua es con nosotros, no con terceros") igual(perdona(20, 10), false)
    igual(LN.Canal.pedir("resumen").riesgo, "atencion", "en tregua")
    avanzar(95000) igual(perdona(10), false, "vence") igual(ver().contactos[1].situacion, "hostil")
    igual(accion(ver(), "alto").motivo, "acabanDeDecirNo") igual(#LN.Estado.datos().traiciones, 0)
    avanzar(46000) igual(accion(ver(), "alto").ok, true)
end)

prueba("alto el fuego rechazado", function()
    encuentro() J.azar = 99
    trato("alto", "fbanda") avanzar(4000)
    igual(perdona(10), false) igual(perdona(1, 10), false, "los nuestros vuelven a defenderse") igual(accion(ver(), "alto").ok, false)
end)

prueba("apuntar o golpear rompe la tregua", function()
    encuentro()
    trato("alto", "fbanda") J.apunta = true avanzar(4500) igual(ver().contactos[1].situacion, "hostil", "apuntar mientras piensan es un no")
    igual(#llamadas("recuerda"), 0)
    encuentro() trato("alto", "fbanda") avanzar(4000)
    J.apunta = true avanzar(1000) igual(perdona(10), true, "primero avisan") J.apunta = nil avanzar(3000) igual(perdona(10), true)
    J.oyentes.hitByPlayer({ id = 11 }) igual(perdona(10), false) igual(#llamadas("recuerda"), 2) igual(llamadas("relacion")[1][3], -15)
    igual(LN.Tregua.faltas(), 1) J.hora = 400 igual(LN.Tregua.faltas(), 0) J.hora = nil
end)

prueba("la pausa no gasta la tregua y mentir es posible", function()
    encuentro()
    L.fichas[10].caracter = { aggression = 0.9, courage = 0.5, sociability = 0.5 }
    trato("alto", "fbanda") avanzar(4000) assert(ver().contactos[1].quedan > 60, "se ve el tiempo prometido")
    J.reloj = J.reloj + 600000 J.emitir("OnTick") igual(perdona(10), true)
    avanzar(9000) igual(perdona(10), false, "traicion")
    encuentro() LN.Config.fijar("Traiciones", false) L.fichas[10].caracter = { aggression = 0.9, courage = 0.5, sociability = 0.5 }
    trato("alto", "fbanda") avanzar(14000) igual(perdona(10), true)
end)

prueba("paz, marcharse y romper", function()
    encuentro()
    trato("alto", "fbanda") avanzar(4000)
    igual(trato("separarse", "fbanda").aviso, "separarseSi") assert(L.fichas[10].shooed.walking and L.fichas[11].shooed) igual(#llamadas("cancela"), 1)
    L.niegaPaz = "soon" igual(trato("paz", "fbanda").aviso, "pazNo") igual(perdona(10), true)
    L.niegaPaz = nil igual(trato("paz", "fbanda").aviso, "pazSi") igual(ver("fbanda").contactos[1].situacion, "calma") igual(perdona(10), false)
    encuentro() trato("alto", "fbanda") avanzar(4000) igual(trato("romper", "fbanda").aviso, "romper") igual(perdona(10), false) igual(LN.Tregua.faltas(), 1)
    -- Alguien sin grupo tambien puede hacer las paces.
    encuentro() L.fichas[20].hostilePlayer = true trato("alto", "s20") avanzar(4000)
    igual(trato("paz", "s20").aviso, "pazSi") igual(L.fichas[20].hostilePlayer, nil)
    -- Los saqueadores no firman, pero si paran un momento.
    encuentro() L.grupos.banda.hostile = true trato("alto", "fbanda") avanzar(4000) igual(accion(ver("fbanda"), "paz").motivo, "saqueadores")
end)

prueba("rendiciones", function()
    encuentro()
    J.arma, L.grupo = nil, {} igual(trato("manosarriba", "fbanda").motivo, "sinArma") J.arma = {}
    igual(trato("manosarriba", "fbanda").ok, true) igual(llamadas("exige")[1][3], 2)
    igual(accion(ver(), "dejarir"), nil) L.rendidos[10] = true igual(accion(ver(), "dejarir").ok, true)
    igual(trato("dejarir", "fbanda").ok, true) igual(perdona(10), true, "no ataca al irse") igual(perdona(11), false)
    LN.Tregua.terminar("l10")
    igual(trato("rendirme", "fbanda").aviso, "rendirme") igual(llamadas("emote")[1][2], "surrender")
    J.ciego = true igual(trato("rendirme", "fbanda").motivo, "nadieTeVe")
end)

prueba("la ventana rapida incluye a los nuestros", function()
    grupo()
    L.grupo = { 1 }
    local v = ver()
    igual(#v.contactos, 1) igual(v.elegido, "mios") igual(v.contactos[1].nombre, "Ana Perez") igual(v.contactos[1].distancia, 3)
    igual(LN.Canal.pedir("resumen").cuantos, 0, "el aviso es solo para ajenos")
    igual(trato("miosesperar", "mios").enviados, 1) igual(L.fichas[1].order.kind, "wait")
    L.grupo = { 1, 2, 3, 4 }
    v = ver() igual(v.contactos[1].nombre, nil) igual(v.contactos[1].cuantos, 4)
    local r = trato("miosseguir", "mios") igual(r.enviados, 3) igual(r.pedidos, 4) igual(r.motivo, "sinRadio")
    L.base = false igual(accion(ver(), "miosvolver").motivo, "sinBase")
    igual(trato("saludar", "mios").motivo, "cambio") igual(trato("miosseguir", "fbanda").motivo, "ausente")
    L.grupo = {} igual(#ver().contactos, 0)
end)

prueba("un aviso que falla no deja a nadie sin rol", function()
    grupo()
    local antes = HaloTextHelper.addGoodText
    HaloTextHelper.addGoodText = function() error("aviso de prueba") end
    LN.Comunidad.repasar()
    HaloTextHelper.addGoodText = antes
    for _, id in ipairs(L.grupo) do assert(LN.Comunidad.rolDe(id), id) end
end)

prueba("todos los tratos se pueden ejecutar", function()
    for _, a in ipairs(LN.Tratos.LISTA) do
        assert(a.en.mios or LN.CONTRATO[a.parte], a.id .. ": parte desconocida")
        encuentro()
        L.admite, L.obligable = true, true
        L.oyen = { { owner = { id = "lejos", known = true, hostilePlayer = true }, key = "fz", dist = 90 } }
        local c = "s20"
        if a.en.mios then c = "mios" elseif a.en.radio then c = "rfz" elseif a.en.hostil or a.en.tregua then c = "fbanda" end
        if a.id == "unirsetodos" then J.ajeno(30, "Uma", 2, "grupo") c = "fgrupo" end
        if a.id == "dejarir" then L.rendidos[10] = true end
        if a.en.tregua and not a.en.hostil then trato("alto", c) avanzar(4000) J.llamadas = {} end
        local r = (a.abre or a.hoja) and { ok = true } or trato(a.id, c)
        igual(r.ok, true, a.id .. " (" .. tostring(r.motivo) .. ")")
        assert(a.abre or a.hoja or #J.llamadas > 0 or (a.orden and LN.Conducta.de(L.grupo[1]) == LN.Catalogo.porId[a.orden].kind), a.id .. " no hizo nada")
    end
    igual(trato("inventado", "s20").ok, false) igual(trato("saludar", "nadie").motivo, "ausente") igual(trato("alto", "s20").motivo, "cambio")
    for _, s in ipairs({ "hostil", "tregua", "calma", "radio", "mios" }) do
        local n = 0
        for _, a in ipairs(LN.Tratos.LISTA) do if a.en[s] and not a.aparece and not a.de then n = n + 1 end end
        assert(n >= 3 and n <= LN.Tratos.MAXIMO, s .. ": " .. n)
    end
end)

prueba("Knox Dominion: fanaticos y guerra", function()
    encuentro()
    FactionWar = { isCult = function(f) return f == "culto" end, hostileToPlayer = function() return true end }
    L.fichas[10].fwFaction = "culto" igual(trato("alto", "fbanda").motivo, "fanaticos")
    L.fichas[10].fwFaction = "ejercito" trato("alto", "fbanda") avanzar(4000) igual(trato("paz", "fbanda").motivo, "enGuerra")
    FactionWar = nil
end)

-- Interfaz -------------------------------------------------------------------------

-- Conducta ante los zombis ----------------------------------------------------------

--- Zombi a d casillas de quien piensa y a aTi del jugador. victima: a quien persigue.
local function zombi(d, aTi, victima, aVictima)
    return { d = d, victima = victima, DistTo = function(_, q) return q == victima and aVictima or q == J.jugador and aTi or d end }
end
local function conConducta()
    grupo()
    LN.Comunidad.repasar() LN.Conducta.empezar()
end

prueba("conducta: por defecto defiende y no va a buscar problemas", function()
    conConducta()
    igual(LN.Conducta.de(1), "defender")
    igual(J.pensar(1, zombi(12, 14)), "contigo", "lejano y distraido")
    igual(J.pensar(1, zombi(5, 5)), "contigo", "cerca pero distraido")
    igual(J.pensar(1, zombi(12, 14, J.jugador, 14)), "contigo", "viene pero esta lejos")
    igual(J.pensar(1, zombi(5, 4, J.jugador, 4)), "golpea", "viene por ti y sin disparar")
    igual(J.pensar(1, zombi(9, 9, L.Bodies.byId[2], 1)), "golpea", "atrapa a un companero")
    igual(J.pensar(1, zombi(2, 5)), "golpea", "encima se defiende")
    local s = zombi(12, 14) s.senalado = true igual(J.pensar(1, s), "golpea", "el que tu senalas")
    igual(J.pensar(1, zombi(12, 14), { huye = true }), "huye", "huir va antes")
    igual(L.Brain.state[1].stayBack, nil, "no deja rastro en LOS")
    LN.Config.fijar("DistanciaDefensa", 15) igual(J.pensar(1, zombi(12, 14, J.jugador, 14)), "golpea")
    LN.Config.fijar("DefensaCallada", false) igual(J.pensar(1, zombi(5, 4, J.jugador, 4)), "ataca")
end)

prueba("conducta: nadie se queda mirando a un zombi caido", function()
    conConducta() local npc, br = L.Bodies.byId[1], {} L.Brain.state[1] = br dar("conductapasiva", { 1 })
    local function z(d, caido, victima) local t = zombi(d, d, victima, d) t.getX, t.getY = function() return npc:getX() + d end, function() return 0 end t.caido, t.isDead, t.getZ, t.getCurrentSquare = caido, function(yo) return yo.muerto == true end, function() return 0 end, function() return J.casilla(d, 0) end return t end
    local pistola = {} local function piensa(q, ms) J.reloj = J.reloj + (ms or 1000) J.llamadas = {} return J.pensar(1, q, { ranged = true, w = pistola }) end
    local caido = z(2, true) J.zombis = { caido }
    igual(piensa(caido), nil) igual(llamadas("camina")[1][4], "lnRematar", "se acerca") caido.d = 1.2 caido.DistTo = function() return 1.2 end
    piensa(caido) igual(#llamadas("pisa"), 1, "lo pisa") piensa(caido, 100) igual(#llamadas("pisa"), 0, "de uno en uno")
    npc.palo = "martillo" piensa(caido) igual(llamadas("empuna")[1][3], "martillo", "mejor con algo en la mano") igual(br.quietGun, pistola, "luego vuelve al arma") npc.palo = nil
    local otro = z(1.4) J.zombis = { caido, otro } igual(piensa(caido), "empuja", "primero el que esta de pie")
    -- Pase lo que pase, no dura para siempre: lo deja y te sigue. Al rato lo vuelve a intentar.
    J.zombis = { caido } for _ = 1, 14 do piensa(caido) end igual(#llamadas("pisa"), 0) igual(#llamadas("camina"), 0) igual(piensa(caido), nil, "lo deja") piensa(caido, 16000) igual(#llamadas("pisa"), 1)
    -- Dos que se alternan tampoco lo engañan, y matar a uno cuenta como avance.
    local a, b = z(2, true), z(2, true) J.zombis = { a, b } br.lnAtasco, br.lnDejados = nil, nil for i = 1, 13 do piensa(i % 2 == 0 and a or b) end igual(#llamadas("camina"), 0)
    br.lnAtasco, br.lnDejados = nil, nil for _ = 1, 8 do piensa(a) end a.muerto = true J.zombis = { b } for _ = 1, 8 do piensa(b) end igual(#llamadas("camina"), 1, "vuelve a contar")
    -- Si a él lo tienen agarrado y no puede con ello, dispara.
    local muerde = z(1, true, npc) J.zombis = { muerde } br.lnAtasco = nil piensa(muerde) igual(#llamadas("pisa"), 1, "primero sin disparar") piensa(muerde) piensa(muerde) igual(piensa(muerde), "golpea", "no espera a que lo muerdan")
    -- A quien acaba de llegar no se le deja en paz por el tiempo que llevara con otros.
    a, b = z(2, true), z(2, true) J.zombis = { a, b } br.lnAtasco, br.lnDejados = nil, nil for _ = 1, 12 do piensa(a) end piensa(b) igual(#llamadas("camina"), 1)
    -- Lo mismo con la orden de otro mod, aunque su conducta sea atacar.
    LN.Conducta.fijar(1, "libre") br.holdFire, br.lnCallado, br.lnAtasco, br.lnDejados = true, nil, nil, nil J.zombis = { b } b.d = 1 piensa(b) igual(#llamadas("pisa"), 1)
    br.holdFire = nil igual(piensa(b), "ataca", "sin esa orden no se toca nada") J.zombis = nil
end)

prueba("agotados: aviso y descanso de verdad", function()
    grupo() LN.Config.fijar("DormirSolos", false) local c = 0.85 for id = 1, 2 do L.Bodies.byId[id].getStats = function() return { get = function(_, k) return id == 1 and k == CharacterStat.FATIGUE and c or 0.1 end } end end
    local function avisa() J.llamadas = {} LN.Vigilancia.avisarAgotados(J.jugador) return #llamadas("halo") end
    igual(avisa(), 1) igual(avisa(), 0, "una vez") c = 0.7 avisa() c = 0.9 igual(avisa(), 0, "no se habia repuesto") c = 0.1 avisa() c = 0.9 igual(avisa(), 1)
    LN.Config.fijar("AvisarAgotado", false) c = 0.1 avisa() c = 0.9 igual(avisa(), 0)
    J.llamadas, J.sueno = {}, 0.9 dar("descansar", { 1 }) igual(#llamadas("acuesta"), 1) igual(#llamadas("break"), 0) J.sueno = nil dar("descansar", { 1 }) igual(#llamadas("break"), 1, "sin sueno, un rato libre") LN.Config.fijar("DormirSolos", true)
end)

prueba("conducta: pasiva, libre y a quien no se aplica", function()
    conConducta()
    igual(dar("conductapasiva", { 1, 2, 3, 4 }).enviados, 3, "Caro no te oye")
    igual(J.pensar(1, zombi(5, 4, J.jugador, 4)), "contigo") igual(J.pensar(1, zombi(3, 6, L.Bodies.byId[1], 3)), "golpea", "no le da la espalda al que viene") igual(J.pensar(1, zombi(9, 1, J.jugador, 1)), "golpea", "te atrapan")
    igual(J.pensar(1), nil, "no acude a ruidos ni a peleas ajenas")
    L.molotov = true igual(J.pensar(1, zombi(5, 4, J.jugador, 4)), "contigo", "sin molotov")
    local gente = zombi(20, 20) gente.persona = true igual(J.pensar(1, gente), "ataca", "sin molotov")
    L.molotov = nil igual(J.pensar(1, gente), "ataca", "frente a personas si dispara")
    L.fichas[1].holdFire = true J.pensar(1, zombi(1, 1)) igual(J.pensar(1, gente), "golpea", "respeta tu alto el fuego")
    L.fichas[1].holdFire, L.Brain.state[1].holdFire = nil, nil
    L.fichas[1].order.kind = "patrol" igual(J.pensar(1, zombi(12, 14)), "ataca", "quien trabaja actua por su cuenta")
    L.fichas[1].order.kind = "follow"
    dar("fuego", { 1 }) igual(LN.Conducta.de(1), "libre") igual(J.pensar(1, zombi(12, 14)), "ataca") igual(J.pensar(1), "ayuda")
    igual(LN.Conducta.de(2), "pasiva") igual(LN.Conducta.delGrupo(J.jugador), "mixta")
    igual(LN.Canal.pedir("conducta").conducta, "pasiva", "si no coinciden, la prudente")
    igual(LN.Canal.pedir("conducta").conducta, "defender") igual(LN.Canal.pedir("conducta").conducta, "libre")
    table.remove(L.grupo, 2) LN.Comunidad.repasar() igual(LN.Estado.datos().conductas["2"], nil, "olvida a quien se va")
end)

prueba("conducta: un fallo nuestro deja a LOS como siempre", function()
    conConducta()
    local original = LN.Conducta.de
    LN.Conducta.de = function() error("aviso de prueba") end
    igual(J.pensar(1, zombi(12, 14)), "ataca")
    LN.Conducta.de = original
end)

prueba("un fallo repetido se espacia y se recupera", function()
    local n, falla = 0, true
    local function f() n = n + 1 if falla then error("aviso de prueba") end return "bien" end
    for _ = 1, 600 do J.reloj = J.reloj + 16 LN.cada("espaciado", f) end
    assert(n >= 3 and n <= 5, "intentos en 10 s: " .. n)
    falla = false J.reloj = J.reloj + 60000
    local ok, r = LN.cada("espaciado", f) igual(ok, true) igual(r, "bien") n = 0
    LN.cada("espaciado", f) LN.cada("espaciado", f) igual(n, 2, "sin pausa cuando va bien")
    -- Lo que falla una de cada dos veces tambien se espacia.
    n = 0 local function g() n = n + 1 if n % 2 == 1 then error("aviso de prueba") end end
    for _ = 1, 600 do J.reloj = J.reloj + 100 LN.cada("a ratos", g) end assert(n <= 14, "intentos en un minuto: " .. n)
end)

-- Búsqueda ---------------------------------------------------------------------------

local function empezar() grupo() LN.Puente.revisarContrato() LN.Salidas.empezar() end
local function guias() for _ = 1, 40 do LN.Puente.pasoGuias(J.reloj) end end -- Las de otras pruebas van delante.
local function paso(ms) J.reloj = J.reloj + (ms or 2500) guias() LN.Salidas.paso(J.reloj) end
local function poner(clave, n) return LN.Canal.pedir("pedir", { clave = clave, cantidad = n }) end

prueba("lista de busqueda", function()
    empezar()
    igual(dar("buscarlista", { 1 }).motivo, "listaVacia")
    igual(poner("c:comida", 0), true) igual(poner("t:Base.Nails", 5), true) igual(poner("t:Base.NoExiste", 5), false) igual(poner("c:nada", 1), false)
    igual(poner("t:Base.Nails", 1.5), false) igual(poner("t:Base.Nails", -1), false) igual(poner(7, 1), false) igual(poner("t:Base.Nails", 8), true)
    local d = LN.Canal.pedir("busqueda") igual(#d.lista, 2) igual(d.lista[2].cantidad, 8)
    igual(poner("c:comida", nil), true) igual(#LN.Busqueda.lista(), 1) igual(LN.Canal.pedir("vaciarlista"), true) igual(#LN.Busqueda.lista(), 0)
end)

prueba("categorias", function()
    empezar()
    local C = LN.Categorias
    local function encaja(clave, tipo) return C.encaja(clave, LN.Puente.queEs(tipo)) end
    igual(encaja("c:comida", "Base.TinnedBeans"), true) igual(encaja("c:mochilas", "Base.Bag_Schoolbag"), true) igual(encaja("c:mochilas", "Base.Hammer"), false)
    igual(encaja("t:Base.Nails", "Base.Nails"), true) igual(encaja("t:Base.Nails", "Base.NailsBox"), false) igual(C.encaja("c:comida", { clase = "dryfood", inservible = true }), false)
    igual(C.sala(C.porId.comida, { "motelkitchen" }), true) igual(C.sala(C.porId.comida, { "garage" }), false)
end)

prueba("recoge solo lo pedido y no se pasa", function()
    empezar()
    poner("t:Base.Nails", 2) poner("c:medicina", 0)
    local S, npc = L.Scavenge, L.Bodies.byId[1]
    local caja = J.contenedor("Base.Nails", "Base.TinnedBeans", "Base.Nails", "Base.Nails", "Base.Bandage", "Base.Bandage")
    igual(#S.pick(npc, caja, nil, true), 6, "sin lista, como siempre")
    igual(dar("buscarlista", { 1 }).ok, true)
    igual(#S.pick(npc, caja, nil, true), 4) igual(#S.pick(npc, caja, nil, true), 4, "la cuenta es por contenedor")
    L.contenedor = caja igual(#S.find(npc, {}, true), 4, "find no envuelve dos veces")
    igual(#S.pick(L.Bodies.byId[2], caja, nil, true), 6, "los demas no cambian")
    LN.Config.fijar("SoloLista", false) igual(#S.pick(npc, caja, nil, true), 5, "y ademas la comida")
    S.remember(npc, "1,2,0:x", caja, { caja.t[1] })
    igual(L.datos.searched.player["1,2,0:x"].left["ln:materials"], 2) igual(L.datos.searched.player["1,2,0:x"].left["ln:medical"], 2)
end)

prueba("una salida compartida: cuenta, vuelve y retoma", function()
    empezar()
    poner("t:Base.Nails", 3)
    L.fichas[2].order = { kind = "cook" }
    local viejo = J.objeto("Base.Nails") L.Bodies.byId[1].carga = { viejo }
    igual(dar("buscarlista", { 1, 2 }).enviados, 2) igual(#LN.Salidas.abiertas(), 1)
    paso() local s = LN.Salidas.abiertas()[1]
    igual(s.lista[1].hechos, 0, "lo que ya llevaba no cuenta") igual(L.fichas[2].order.before.order.kind, "cook") igual(L.fichas[1].order.before.order.kind, "follow")
    igual(LN.Canal.pedir("panel", { ids = { 1, 2 } }).ordenes.buscarlista.actual, 2)
    L.Bodies.byId[1].carga = { viejo, J.objeto("Base.Nails"), J.objeto("Base.Hammer") } paso() paso() igual(s.lista[1].hechos, 1, "cada cosa una vez") igual(s.total, 2)
    igual(#llamadas("endRun"), 0) L.Bodies.byId[2].carga = { J.objeto("Base.Nails"), J.objeto("Base.Nails") } paso() paso()
    igual(#llamadas("endRun"), 2, "vuelven todos una vez") igual(LN.Canal.pedir("busqueda").salidas[1].gente[1].fase, "volviendo")
    L.fichas[1].order, L.fichas[2].order = { kind = "follow" }, { kind = "cook" } paso()
    igual(#LN.Salidas.abiertas(), 0) local i = LN.Canal.pedir("busqueda").informes[1] igual(i.completa, true) igual(#i.nombres, 2) igual(i.total, 4) igual(#llamadas("halo"), 1)
end)

prueba("lejos se calcula segun el edificio", function()
    empezar()
    poner("t:Base.Hammer", 2)
    dar("buscarlista", { 4 }) L.Bodies.byId[4] = nil paso()
    local r = L.fichas[4] local s = LN.Salidas.abiertas()[1]
    J.salas, J.azar = { "garage" }, 600
    r.order.searched, r.carried = 1, { { type = "Base.TinnedBeans", md = { LOS_Haul = true } }, { type = "Base.TinnedBeans", md = { LOS_Haul = true } }, { type = "Base.Bandage", md = {} } }
    paso() igual(s.lista[1].hechos, 2) igual(r.carried[1].type, "Base.Hammer") igual(r.carried[3].type, "Base.Bandage", "lo suyo no se toca")
    J.salas = { "kitchen" } s.lista[1].cantidad = 5 r.order.searched = 2 table.insert(r.carried, { type = "Base.TinnedBeans", md = { LOS_Haul = true } })
    paso() igual(s.lista[1].hechos, 2, "en una cocina es raro") igual(r.carried[4].type, "Base.TinnedBeans")
    L.fichas[4] = nil table.remove(L.grupo) paso() igual(LN.Salidas.informes()[1].perdidos[1], "Dani Perez")
    J.salas, J.azar = nil, nil
end)

prueba("quien se lo piensa sale con la misma lista", function()
    empezar()
    poner("c:comida", 0) L.niega = 1
    igual(dar("buscarlista", { 1 }).ok, false) paso() igual(#LN.Salidas.abiertas(), 0)
    L.fichas[1].order = { kind = "scavenge" } paso() igual(LN.Salidas.deQuien(1) ~= nil, true)
    L.niega = 2 dar("buscarlista", { 2 }) paso(130000) L.fichas[2].order = { kind = "scavenge" } paso() igual(LN.Salidas.deQuien(2), nil, "la espera caduca")
end)

prueba("sin almacen vuelve al llenarse", function()
    empezar()
    poner("c:comida", 0) L.almacen = false dar("buscarlista", { 1 })
    local t = {} for i = 1, 9 do t[i] = J.objeto("Base.TinnedBeans") end
    paso() igual(#llamadas("endRun"), 0) L.Bodies.byId[1].carga = t paso() igual(#llamadas("endRun"), 1)
end)

-- Base -------------------------------------------------------------------------------

local function base(...)
    grupo() LN.Puente.revisarContrato() LN.Salidas.empezar() LN.Base.empezar()
    J.hora = 106 -- Las diez de la mañana.
    L.guardado = J.contenedor(...)
    J.jugador.getX, J.jugador.getY = function() return 40 end, function() return 60 end
end
local function repasar() J.reloj = J.reloj + 11000 J.llamadas = {} LN.Base.repasar(J.jugador) end
local function fueraBase() J.hora = nil J.jugador.getX, J.jugador.getY = function() return 0 end, function() return 0 end end
local function motivo() J.reloj = J.reloj + 3001 return LN.Canal.pedir("base").motivo end
-- Lo que falta sin contar la comida, que tiene su propia prueba.
local function otrasFaltas() local t = {} for _, x in ipairs(LN.Canal.pedir("base").orden.faltas) do if x.id ~= "comida" then t[#t + 1] = x end end return t end

prueba("asignar a la base y turnos", function()
    base("Base.Hammer")
    local r = dar("asignar", { 1, 2, 3 }) igual(r.enviados, 2, "solo quien te oye") igual(LN.Base.asignada(2), true) igual(LN.Base.asignada(3), false)
    igual(dar("turnonoche", { 2, 3 }).enviados, 2, "el turno no pide contacto") igual(L.fichas[3].shift, "night")
    local p = LN.Canal.pedir("panel", { ids = { 2 } }) igual(p.ordenes.asignar.actual, 1) igual(p.ordenes.turnonoche.actual, 1) igual(p.integrantes[2].turno, "night")
    dar("liberar", { 2 }) igual(LN.Base.asignada(2), false)
    igual(LN.Canal.pedir("automatico", { valor = true }), true) igual(LN.Canal.pedir("base").automatico, true)
    L.base = false igual(dar("asignar", { 2 }).motivo, "sinBase") igual(LN.Canal.pedir("base").base, false)
    fueraBase()
end)

prueba("reservas: cuenta, elige y no repite", function()
    base("Base.TinnedBeans", "Base.TinnedBeans", "Base.Hammer", "Base.Oculto") LN.Config.fijar("Platos", false) -- Que no pidan una olla.
    for _, id in ipairs({ 1, 2, 4 }) do L.fichas[id].order = { kind = "chores" } LN.Base.asignar(id, true) end
    igual(LN.Canal.pedir("reserva", { id = "comida", cantidad = 10 }), true) igual(LN.Canal.pedir("reserva", { id = "herramientas", cantidad = 1 }), true)
    igual(LN.Canal.pedir("reserva", { id = "nada", cantidad = 1 }), false) igual(LN.Canal.pedir("reserva", { id = "comida", cantidad = -1 }), false)
    J.reloj = J.reloj + 11000 local d = LN.Canal.pedir("base") igual(d.reservas[1].hay, 2) igual(d.motivo, "saldran") assert(LN.Canal.esSimple(d))
    igual(#LN.Base.faltas(), 1) igual(LN.Base.faltas()[1].cantidad, 8)
    LN.Comunidad.asignar(4, "saqueador", true) repasar() igual(llamadas("explore")[1][2], 4, "mejor quien tiene el rol") igual(#llamadas("halo"), 1)
    igual(L.fichas[4].order.kind, "expedition") paso() igual(L.fichas[4].order.before.order.kind, "chores")
    repasar() igual(#llamadas("explore"), 0, "ya viene de camino") igual(motivo(), "completas")
    LN.Base.fijarReserva("medicina", 5) igual(motivo(), "fuera") LN.Config.fijar("SalidasMaximo", 2) repasar() igual(#llamadas("explore"), 1)
    L.Bodies.byId[4].carga = { J.objeto("Base.TinnedBeans") } paso() L.fichas[4].order = { kind = "chores" } L.guardado = nil paso()
    igual(LN.Estado.datos().base.existencias.comida, 3, "lo traido cuenta sin estar cerca") igual(LN.Estado.datos().base.descanso["4"], 112)
    fueraBase()
end)

prueba("reservas: motivos para no salir", function()
    base("Base.Hammer")
    LN.Base.fijarReserva("comida", 5)
    J.reloj = J.reloj + 11000 igual(motivo(), "sinAsignados")
    L.fichas[1].order = { kind = "chores" } LN.Base.asignar(1, true) igual(motivo(), "pocos") LN.Config.fijar("MinimoEnBase", 0) igual(motivo(), "saldran")
    J.hora = 100 igual(motivo(), "horario") J.hora = 106
    L.fichas[1].shift = "night" igual(motivo(), "nadieListo") L.fichas[1].shift = nil
    L.Bodies.byId[1].desanimo = "hurt" igual(motivo(), "nadieListo") L.Bodies.byId[1].desanimo = nil
    L.fichas[1].menor = true igual(motivo(), "nadieListo") L.fichas[1].menor = nil
    LN.Estado.datos().base.descanso["1"] = 110 igual(motivo(), "nadieListo") LN.Estado.datos().base.descanso["1"] = nil
    L.fichas[1].order = { kind = "cook" } igual(motivo(), "pocos", "no interrumpe una tarea que le diste") L.fichas[1].order = { kind = "chores" }
    L.sinEdificios = true repasar() igual(#LN.Salidas.abiertas(), 0) igual(motivo(), "sinEdificios") J.hora = 109 igual(motivo(), "saldran")
    LN.Config.fijar("ReservasAuto", false) igual(motivo(), "apagadas") repasar() igual(#llamadas("explore"), 0)
    LN.Config.fijar("ReservasAuto", true) LN.Estado.datos().base.existencias = nil J.jugador.getX = function() return 900 end J.reloj = J.reloj + 11000 igual(motivo(), "sinCuenta")
    table.remove(L.grupo, 1) repasar() igual(LN.Base.asignada(1), false, "se olvida a quien ya no esta")
    fueraBase()
end)

prueba("hambre: solo cuenta lo que se come y con poca comida salen aunque tengan hambre", function()
    base("Base.Hammer") local N, St = L.Needs, L.Storage
    L.Needs = setmetatable({ foodProblem = function(it) return it.mal end, trivial = function(it) return it.trivial == true end, vermin = function(it) return it.bicho == true end }, { __index = N })
    L.Storage = setmetatable({ isAnimalFeed = function(it) return it.pienso == true end }, { __index = St })
    local function come(tipo, d) d = d or {} d.es = "Food" local podrido = d.podrido d.isRotten = function() return podrido == true end return LN.Puente.alimenta(J.cosa(tipo, "food", 1, d)) end
    igual(come("Base.Apple"), true) igual(come("Base.TinnedBeans", { mal = "sealed" }), true) igual(come("Base.Steak", { mal = "needs cooking" }), true) igual(come("Base.Steak", { mal = "frozen" }), true)
    igual(come("Base.GrassTuft", { pienso = true }), false, "la hierba") igual(come("Base.Radish", { podrido = true, mal = "rotten" }), false, "lo podrido") igual(come("Base.Salt", { trivial = true }), false, "la sal") igual(come("Base.Cricket", { bicho = true }), false, "los bichos")
    igual(come("Base.EggCarton", { mal = "x" }), true, "la caja de huevos se abre") igual(come("Base.EggCarton", { podrido = true }), false)
    L.Needs, L.Storage = N, St
    -- Con la despensa vacia la comida va delante de todo lo demas y quien tiene hambre tambien sale.
    for _, id in ipairs({ 1, 2, 4 }) do L.fichas[id].order = { kind = "chores" } LN.Base.asignar(id, true) L.Bodies.byId[id].getStats = function() return { get = function(_, k) return k == CharacterStat.HUNGER and 0.7 or 0.1 end } end end
    LN.Base.fijarReserva("medicina", 50) LN.Base.fijarReserva("comida", 4) J.reloj = J.reloj + 11000 LN.Canal.pedir("base") igual(LN.Base.escasea("comida"), 0) igual(LN.Base.escasea("medicina"), nil)
    igual(LN.Categorias.de(LN.Base.faltas()[1].clave).id, "comida") igual(motivo(), "saldran") local va for _, x in ipairs(LN.Canal.pedir("base").orden.faltas) do if x.id == "comida" then va = x end end assert(va and va.puede) igual(#va.explica, 2)
    LN.Estado.datos().base.existencias.comida, LN.Estado.datos().base.existencias.bebida = 99, 99 igual(LN.Base.escasea("comida"), nil) J.jugador.getX = function() return 900 end igual(motivo(), "nadieListo", "con la despensa llena, con hambre no se sale") J.jugador.getX = function() return 40 end LN.Estado.datos().base.existencias.comida = 0
    igual(LN.Canal.pedir("resolver", { id = "comida" }).ok, true) igual(#LN.Salidas.abiertas(), 1)
    fueraBase()
end)

local function estado(id) for _, q in ipairs(LN.Canal.pedir("base").trabajo) do if q.id == id then return q.estado end end end

prueba("rol: quien esta en la base se pone a trabajar", function()
    base()
    local r = dar("rolcocinero", { 1 }) igual(r.ok, true) igual(r.nota, "aTrabajar") igual(L.fichas[1].order.kind, "chores") igual(estado(1), "trabaja")
    r = dar("rolmedico", { 4 }) igual(r.nota, "otraOrden", "lejos de la base solo se guarda") igual(L.fichas[4].order.kind, "follow")
    L.fichas[2].order = { kind = "patrol" } igual(dar("rolmedico", { 2 }).nota, "otraOrden") igual(L.fichas[2].order.kind, "patrol", "no interrumpe otra orden")
    LN.Config.fijar("RolAlTrabajo", false) L.fichas[1].order = { kind = "follow" } igual(dar("rolmedico", { 1 }).nota, "otraOrden") igual(L.fichas[1].order.kind, "follow")
    LN.Config.fijar("RolAlTrabajo", true) L.base = false igual(dar("rolmedico", { 1 }).nota, "sinBase")
    fueraBase()
end)

prueba("base: por que no trabaja cada uno", function()
    base() igual(estado(1), "contigo") L.fichas[1].order = { kind = "patrol" } igual(estado(1), "otra")
    L.fichas[1].order = { kind = "chores", auto = true } igual(estado(1), "trabaja")
    for texto, clave in pairs({ ["Needs food/water/rest first"] = "necesidades", ["Waiting on cooldown/materials (cook)"] = "sinMaterial", ["All chores caught up"] = "alDia",
        ["All task categories disabled"] = "sinTareas", ["No storage marked"] = "sinAlmacen", ["Sleeping (shift/rest)"] = "duerme", ["Algo nuevo"] = "trabaja" }) do
        L.ocio[1] = texto igual(estado(1), clave)
    end
    assert(LN.Canal.esSimple(LN.Canal.pedir("base")))
    fueraBase()
end)

prueba("base: la alarma", function()
    base() L.fichas[2].order = { kind = "chores", auto = true } J.alarma()
    igual(LN.Canal.pedir("base").alarma, true) igual(estado(2), "alarma") igual(LN.Canal.pedir("panel", { ids = { 2 } }).integrantes[2].actividad, LN.T("Haciendo_alarma"))
    igual(dar("rolcocinero", { 1 }).nota, "alarma") igual(L.fichas[1].order.kind, "guard", "el rol no la rompe")
    igual(dar("asignar", { 1 }).ok, true) igual(L.fichas[1].losAutoPreRally, nil) igual(L.fichas[1].order.kind, "chores")
    igual(LN.Canal.pedir("finalarma"), true) igual(L.fichas[1].order.kind, "chores", "conserva la orden nueva") igual(L.fichas[2].order.kind, "chores")
    igual(LN.Canal.pedir("finalarma"), false) igual(LN.Canal.pedir("base").alarma, false)
    J.alarma() for _, id in ipairs(L.grupo) do LN.Puente.dejarAlarma(id) end igual(LN.Canal.pedir("base").alarma, false, "sin nadie en ella se cierra")
    fueraBase()
end)

prueba("base: luces", function()
    base() igual(L.ajustes.autoRoomLights, false, "de serie no se tocan") igual(L.ajustes.autoLightsOff, false)
    igual(LN.Canal.pedir("ajuste", { id = "LucesBase", valor = 2 }), true) igual(L.ajustes.autoRoomLights, true) igual(L.ajustes.autoLightsOff, false)
    LN.Canal.pedir("ajuste", { id = "LucesBase", valor = 3 }) igual(L.ajustes.autoLightsOff, true)
    LN.Canal.pedir("restablecer") igual(L.ajustes.autoRoomLights, false)
    fueraBase()
end)

prueba("base: cocina y vehiculos", function()
    base() local function cocina() J.reloj = J.reloj + 31000 local r = LN.Canal.pedir("base") return r.cocina, r.fuego end
    igual(cocina(), nil, "sin cargar no se sabe")
    local luz, micro = false, false
    L.cocinas = { { es = "IsoStove", isMicrowave = function() return micro end, getContainer = function() return { isPowered = function() return luz end } end } }
    igual(cocina(), "sinFuego") luz = true igual(cocina(), "sinCruda") micro = true igual(select(2, cocina()), "microondas")
    LN.Config.fijar("Microondas", false) igual(cocina(), "microApagado") LN.Config.fijar("Microondas", true) micro = false
    local gas = false
    L.cocinas[2] = { es = "IsoBarbecue", isFireInteractionObject = function() return true end, isPropaneBBQ = function() return true end, hasFuel = function() return gas end, getContainer = function() return {} end }
    luz = false igual(cocina(), "sinGas") gas = true igual(select(2, cocina()), "gas") luz = true igual(select(2, cocina()), "electrica", "antes la cocina") L.cocinas[2] = nil
    local function no() return false end
    local hecha = false
    L.crudos = { { es = "Food", getFullType = function() return "Base.Carne" end, getOffAgeMax = function() return 1000000000 end, isCookable = function() return true end, isCooked = function() return hecha end, isBurnt = no, isRotten = no, isFrozen = no } }
    igual(cocina(), "lista") hecha = true igual(cocina(), "sinCruda")
    J.coche(7, 10).maletero = { 1, 2 } J.coche(8, 60)
    local c = LN.Canal.pedir("base").coches igual(#c, 1, "solo los de la base") igual(c[1].objetos, 2) igual(c[1].marcado, true, "todo lo aparcado en la base") igual(c[1].cerrado, false)
    local T = L.Auto.Trunk igual(L.ajustes.autoTrunkTransfer, true) igual(T.findDesignatedCar(nil, "store"), 0, "para guardar, solo los marcados") igual(T.findDesignatedCar(nil, "unload"), 1) igual(#L.Storage.cars(), 0, "LOS sigue viendo su lista")
    igual(LN.Canal.pedir("cochebase", { id = 7, si = false }), true) igual(LN.Canal.pedir("base").coches[1].marcado, false) igual(T.findDesignatedCar(nil, "unload"), 0) igual(LN.Canal.pedir("cochebase", { id = 99, si = true }), false)
    LN.Canal.pedir("cochebase", { id = 7, si = true }) igual(T.findDesignatedCar(nil, "unload"), 1)
    LN.Canal.pedir("ajuste", { id = "VaciarCoches", valor = false }) igual(T.findDesignatedCar(nil, "unload"), 0) LN.Canal.pedir("cochebase", { id = 7, si = true }) igual(L.marcados[7], true) igual(T.findDesignatedCar(nil, "unload"), 1)
    fueraBase()
end)

prueba("comercio: lo reservado siempre lleva un motivo", function()
    local arma, agua, libre = {}, {}, {}
    L.reservados = { [arma] = true, [agua] = "their last drink" }
    LN.Puente.arreglarComercio() LN.Puente.arreglarComercio()
    local r = L.Trade.kept({}) igual(r[arma], "theirs") igual(r[agua], "their last drink") igual(r[libre], nil)
    L.reservados = nil
end)

prueba("base: microondas", function()
    base() LN.Comunidad.repasar()
    local horno, dentro, puesto = nil, {}, {}
    local function crudo(metal) return { es = "Food", isCookable = function() return true end, isCooked = function() return false end, isBurnt = function() return false end, isRotten = function() return false end,
        isFrozen = function() return false end, getMetalValue = function() return metal and 1 or 0 end, hasTag = function() return false end } end
    horno = { es = "IsoStove", isMicrowave = function() return true end, getContainer = function() return { isPowered = function() return true end, getItems = function() return J.lista(dentro) end } end,
        Activated = function() return false end, isBroken = function() return false end, setMaxTemperature = function(_, v) puesto.t = v end, setTimer = function(_, v) puesto.s = v end }
    local micaja = horno.getContainer() horno.getContainer = function() return micaja end
    L.cocinas = { horno }
    local cosas = { crudo(), crudo(true), crudo() }
    L.Storage.containers = function() return { { c = { getItems = function() return J.lista(cosas) end, getFirstEvalRecurse = function(_, f) for _, it in ipairs(cosas) do if f(it) then return it end end end } } } end
    J.reloj = J.reloj + 31000 igual(LN.Puente.usarMicroondas(), nil, "nadie trabaja en la base")
    for id = 1, 2 do L.fichas[id].order = { kind = "chores" } L.Brain.state[id] = { cookIdleUntil = 9e9 } end
    LN.Puente.ponerPrioridad(2, "food", 1) J.reloj = J.reloj + 6000 igual(LN.Puente.usarMicroondas(), 2, "quien lo tiene como lo primero")
    local b = L.Brain.state[2] igual(#b.cookJob.items, 2, "nada de metal") igual(b.cookJob.stove, horno) igual(b.cookIdleUntil, nil) igual(puesto.t, 100) assert(puesto.s > 60)
    J.reloj = J.reloj + 6000 igual(LN.Puente.usarMicroondas(), nil, "de uno en uno") b.cookJob = nil
    dentro[1] = crudo(true) J.reloj = J.reloj + 6000 igual(LN.Puente.usarMicroondas(), nil, "con metal dentro no se enciende") dentro[1] = nil
    LN.Config.fijar("Microondas", false) J.reloj = J.reloj + 6000 igual(LN.Puente.usarMicroondas(), nil)
    fueraBase()
end)

prueba("cocina: nada se queda olvidado ni sin encontrar", function()
    base() LN.Comunidad.repasar()
    local function comida(hecha) return { es = "Food", hecha = hecha, getFullType = function() return "Base.Carne" end, getOffAgeMax = function() return 1000000000 end, isCookable = function() return true end, isCooked = function(yo) return yo.hecha end, isBurnt = function() return false end,
        isRotten = function() return false end, isFrozen = function() return false end } end
    local crudo, hecho = comida(false), comida(true)
    local dentro, nevera, hielo = J.bolsa("microwave", crudo, hecho), J.bolsa("fridge"), J.bolsa("freezer")
    local horno = { es = "IsoStove", isMicrowave = function() return true end, getContainer = function() return dentro end, getX = function() return 5 end }
    L.cocinas, L.sitios = { horno }, { { c = hielo, sq = J.casilla(3, 0) }, { c = nevera, sq = J.casilla(3, 0) } }
    L.Storage.containers = function() return { { c = hielo, sq = J.casilla(3, 0) }, { c = nevera, sq = J.casilla(3, 0) } } end
    local br = { cookJob = { stage = "watch", stove = horno, items = { crudo, hecho } } }
    L.Brain.state[2] = br J.reloj = J.reloj + 40000
    local function pasa(ms) J.reloj = J.reloj + ms LN.Puente.recogerOlvidado(J.jugador) end
    pasa(6000) assert(L.datos.cookLeft["5,6,0"], "queda apuntado mientras cocina") pasa(60000) igual(#dentro.t, 2, "con alguien al lado no se toca")
    br.asleep = true pasa(6000) pasa(6000) igual(#dentro.t, 2, "se le da un margen") J.llamadas = {} pasa(40000)
    igual(#dentro.t, 0) igual(#nevera.t, 2, "a la nevera") igual(#hielo.t, 0, "no al congelador") igual(br.cookJob, nil) igual(#llamadas("apaga"), 1) igual(L.datos.cookLeft["5,6,0"], nil)
    dentro:AddItem(comida(false)) pasa(6000) pasa(60000) igual(#dentro.t, 1, "lo que calientas no se toca")
    -- Sin sitio se queda donde está y se reintenta.
    L.Cook.noteLeft(J.casilla(5, 6), 2) nevera.llena, hielo.llena = true, true pasa(6000) pasa(40000) igual(#dentro.t, 1) assert(L.datos.cookLeft["5,6,0"]) nevera.llena, hielo.llena = nil, nil
    -- Lo cocinado: dónde está, aviso y destino.
    LN.Puente.arreglarServir() local _, c = L.Storage.targetFor("usefirst", 0, 0) igual(c, nevera) _, c = L.Storage.targetFor("tools", 0, 0) igual(c, hielo, "lo demas, como siempre")
    J.reloj = J.reloj + 5000 local v = LN.Puente.comidaHecha(J.jugador) igual(v.total, 1) igual(v.lugar.nombre, "fridge") igual(v.lugar.x, 3)
    local br2 = { cookJob = { stage = "serve", items = { hecho }, dest = nevera } } L.Brain.state[1] = br2 J.llamadas = {}
    local function sirve() J.reloj = J.reloj + 1100 LN.Puente.vigilarServir(LN.Base.servida) end
    sirve() igual(#llamadas("halo"), 0) br2.cookJob = nil sirve() igual(#llamadas("halo"), 1) assert(string.find(llamadas("halo")[1][2], "fridge", 1, true)) sirve() igual(#llamadas("halo"), 1, "una vez")
    LN.Canal.pedir("senalar", { x = 3, y = 0, z = 0 }) igual(#llamadas("flecha"), 1) LN.Puente.vigilarSenal(J.jugador) igual(#llamadas("quita flecha"), 0)
    J.reloj = J.reloj + 31000 LN.Puente.vigilarSenal(J.jugador) igual(#llamadas("quita flecha"), 1) igual(#llamadas("quita circulo"), 1)
    fueraBase()
end)

prueba("mesa: se sirve, comen de ella y se recoge", function()
    base() L.Storage.inBase = function() return true end LN.Puente.vigilarMesa(LN.Lugares.servir)
    local nevera = J.bolsa("fridge") L.sitios = { { c = nevera, sq = J.casilla(3, 0) } }
    local npc, br = L.Bodies.byId[2], { cookJob = { stage = "serve", stoveSquare = J.casilla(5, 5) } } L.Brain.state[2] = br
    npc:getInventory().hasRoomFor = function() return true end
    J.tapadas = function() return true end
    -- La mesa del cuarto antes que la mesada, aunque esté más lejos; con algo encima o un fregadero, no.
    J.muebles = { ["6,5"] = { { alto = 34, tipo = "counter" } }, ["8,5"] = { { alto = 30, tabla = true } }, ["5,6"] = { { alto = 30, tabla = true }, { encima = true, alto = 10 } }, ["4,5"] = { { alto = 34, tipo = "counter", agua = true } } }
    local function sirve() br.cookJob.lnMesa = nil L.Cook.step(2, npc, br) return br.cookJob.lnMesa and br.cookJob.stand:getX() or nil end
    igual(sirve(), 8) J.cuarto = function(x) return x < 7 and "cocina" or "sala" end igual(sirve(), 6, "la mesada del cuarto antes que otro cuarto")
    J.muebles["6,5"] = nil igual(sirve(), 8) L.falla = nil
    LN.Config.fijar("ServirEnMesa", false) igual(sirve(), nil) LN.Config.fijar("ServirEnMesa", true)
    -- Un lugar tuyo manda.
    J.muebles["15,5"] = { { alto = 30, tabla = true } } igual(LN.Canal.pedir("lugar", { cual = "servir", x = 11, y = 5, z = 0 }).motivo, "sinMesa") igual(LN.Canal.pedir("lugar", { cual = "servir", x = 14, y = 5, z = 0 }).ok, true, "la de al lado")
    igual(LN.Canal.pedir("lugar", { cual = "servir", x = 15, y = 5, z = 0 }).motivo, "mesaPuesta") local que = LN.Canal.pedir("menulugar", { x = 15, y = 5, z = 0 }) igual(que.servir, 1) igual(que.mesa, true) igual(LN.Canal.pedir("menulugar", { x = 11, y = 5, z = 0 }).mesa, false)
    igual(sirve(), 15)
    local guiso, pan = J.plato("Base.Guiso", { cocido = true }), J.plato("Base.Pan", { cocido = true })
    for _, it in ipairs({ guiso, pan }) do igual(br.cookJob.dest:hasRoomFor(npc, it), true) br.cookJob.dest:AddItem(it) end
    igual(guiso.z, 30 / 96) igual(guiso:getModData().LOS_Placed, "15,5,0", "nadie lo ordena") igual(br.cookJob.dest:contains(guiso), true) br.cookJob = nil
    J.reloj = J.reloj + 5000 local c = LN.Canal.pedir("base") igual(c.comida.total, 2) igual(c.comida.lugar.x, 15) igual(c.comida.lugar.nombre, "la mesa") igual(c.lugares.servir[1].platos, 2)
    -- Quien tiene hambre va a la mesa antes que a la nevera.
    local function come() J.reloj = J.reloj + 11000 J.llamadas = {} return L.Objectives.resupply(2, npc, br, L.fichas[2], "companion", nil, J.reloj, L.Brain.ctx) end
    igual(come(), false) igual(#llamadas("abastece"), 1, "sin hambre, como siempre") npc.hambriento = true
    local suya = L.fichas[2].order L.fichas[2].order = { kind = "keep", losAutoPostId = 1 } igual(come(), false) igual(#llamadas("va"), 0, "de guardia no deja el puesto") L.fichas[2].order = suya igual(come(), true) igual(llamadas("va")[1][2], 15) igual(come(), true) igual(#llamadas("come"), 1, "come alli mismo") igual(npc:getInventory():contains(guiso), true) igual(guiso:getModData().LOS_Placed, nil) igual(#J.enSuelo["15,5"], 1)
    igual(come(), false, "ya lleva comida") npc:getInventory():Remove(guiso) L.falla = true igual(come(), false) L.falla = nil igual(come(), false, "un rato sin insistir") npc.hambriento = nil
    -- Quien trabaja al lado se apunta aunque tenga poca hambre.
    local otra, br1 = L.Bodies.byId[1], {} L.Brain.state[1], L.fichas[1].order = br1, { kind = "chores" }
    local function acompana() J.llamadas = {} return L.Objectives.resupply(1, otra, br1, L.fichas[1], "companion", nil, J.reloj, L.Brain.ctx) end
    J.reloj = J.reloj + 31000 igual(acompana(), false, "ahora no come nadie") br.lnComerEn, npc.hambriento = nil, true igual(come(), true) npc.hambriento = nil br1.lnComerEn = nil igual(acompana(), true) br.lnComer, br1.lnComer = nil, nil
    -- Lo que sobra, a la nevera; lo podrido, al compostador.
    local k, montones = L.propias.carga, J.bolsa("composter") L.fichas[2].order = { kind = "chores" }
    local function recoge() J.reloj = J.reloj + 21000 local x = { id = 2, npc = npc, br = br, rec = L.fichas[2], role = "companion", now = J.reloj } local n = 0 while k.wants(x) and n < 9 do k.run(x) n = n + 1 end return n end
    igual(recoge(), 0, "aun es pronto") J.hora = J.hora + 7 assert(recoge() > 0) igual(nevera:contains(pan), true) igual(#J.enSuelo["15,5"], 0) igual(br.lnCarga, nil)
    local malo = J.plato("Base.Guiso", { podrido = true }) br.cookJob = { stage = "serve", stoveSquare = J.casilla(5, 5) } sirve() br.cookJob.dest:AddItem(malo) br.cookJob = nil L.montones = { { c = montones, x = 9 } } recoge() igual(montones:contains(malo), true)
    igual(LN.Puente.paraCompost(malo), true) LN.Config.fijar("UsarPodrida", false) igual(LN.Puente.paraCompost(malo), false) LN.Config.fijar("UsarPodrida", true)
    for _ = 1, 6 do montones:AddItem(J.plato("Worm", {})) end recoge() igual(#nevera.t, 7, "las lombrices se guardan") igual(#montones.t, 1)
    -- Si no llega, no se pierde nada.
    br.lnCargaEn = nil for _ = 1, 6 do montones:AddItem(J.plato("Worm", {})) end J.reloj = J.reloj + 21000 local x = { id = 2, npc = npc, br = br, rec = L.fichas[2], role = "companion", now = J.reloj } k.wants(x) k.run(x) k.run(x) L.falla = true k.run(x) igual(br.lnCarga, nil) igual(npc:getInventory().t[1]:getModData().LOS_Haul, true) L.falla = nil
    igual(LN.Canal.pedir("quitarlugar", { cual = "servir", n = 1 }), true) J.tapadas = nil fueraBase()
end)

prueba("pedidos: solo lo que falta y por su nombre", function()
    base() LN.Pedidos.empezar() L.pide[1] = { water = true, medical = true, ammo = true, weapon = true }
    local npc, br = L.Bodies.byId[1], {} L.Brain.state[1] = br
    local function pide() J.llamadas = {} J.reloj = J.reloj + 20000 L.Mind.step(1, npc, br, L.fichas[1], "companion", nil, J.reloj) local t = {} for _, l in ipairs(llamadas("pide")) do t[#t + 1] = l[3] end return table.concat(t, " ") end
    igual(pide(), "water ammo weapon", "medicina, a secas, no") L.Storage.resupplySource = function(_, q) return q.rounds and {} or nil end igual(pide(), "water weapon", "balas hay en la base")
    igual(L.Trade.shortOf(npc).medical, true, "al comerciar cuenta como siempre") LN.Config.fijar("PedirConcreto", false) igual(pide(), "water medical ammo weapon") LN.Config.fijar("PedirConcreto", true)
    -- Cada herida, con su cura; lo que lleva o hay en la base no se pide.
    npc.getBodyDamage = function() return { IsInfected = function() return false end, getBodyParts = function() return J.lista({ J.herida({ profunda = true, infectada = true }), J.herida({ rota = true, vendada = true }) }) end } end
    npc.getMoodles = function() return { getMoodleLevel = function() return 0 end } end
    for _, id in ipairs({ 2, 4 }) do L.Bodies.byId[id].getBodyDamage, L.Bodies.byId[id].getMoodles = function() return { IsInfected = function() return false end, getBodyParts = function() return J.lista({}) end } end, npc.getMoodles end
    local caja = J.bolsa("crate") L.Storage.containers = function() return { { c = caja, sq = J.casilla(3, 0) } } end L.kits[1] = { canSplint = true }
    local function dice() J.llamadas = {} J.reloj = J.reloj + 5000 LN.Pedidos.repasar(J.jugador) return llamadas("dice")[1] and llamadas("dice")[1][3] end
    igual(dice(), "Necesito aguja de sutura, desinfectante, antibióticos y en la base no queda.") igual(dice(), nil, "no lo repite")
    caja:AddItem(J.objeto("Base.Bandage")) caja:AddItem({ getFullType = function() return "Base.AlcoholWipes" end }) J.hora = J.hora + 7 igual(dice(), "Necesito aguja de sutura, antibióticos y en la base no queda.")
    local f = otrasFaltas() igual(f[1].id, "cura") igual(f[1].cual, "aguja") igual(f[1].dato, "aguja de sutura") igual(f[1].quienes, "Ana Perez")
    J.objetos["Base.SutureNeedle"] = { "medical", "FirstAid", "Aguja" } igual(LN.Canal.pedir("resolver", { id = "cura", cual = "aguja" }).ok, true) igual(LN.Busqueda.lista()[1].clave, "t:Base.SutureNeedle") igual(otrasFaltas()[1].id, "curapedida") J.objetos["Base.SutureNeedle"] = nil
    LN.Pedidos.empezar() igual(#LN.Pedidos.ver(), 0) fueraBase()
end)

prueba("despensa: donde esta cada cosa", function()
    base() L.objetos = nil
    local nevera, caja, hielo, bolsa = J.bolsa("fridge"), J.bolsa("crate"), J.bolsa("freezer"), J.bolsa("bag")
    local function cosa(tipo) return { getFullType = function() return tipo end } end
    local mochila = cosa("Base.Bag") mochila.es, mochila.getItemContainer = "InventoryContainer", function() return bolsa end
    bolsa:AddItem(cosa("Base.Nails")) caja:AddItem(mochila) caja:AddItem(cosa("Base.Nails")) nevera:AddItem(cosa("Base.Nails"))
    L.Storage.containers = function() return { { c = caja, sq = J.casilla(30, 60) }, { c = nevera, sq = J.casilla(10, 60) } } end
    L.frios, L.sitios = { { c = nevera, sq = J.casilla(10, 60) }, { c = hielo, sq = J.casilla(10, 60) } }, { { c = nevera, sq = J.casilla(10, 60) } }
    local function ver() J.reloj = J.reloj + 4000 return LN.Canal.pedir("guardados", { claves = { "t:Base.Nails", "t:Base.Nada", "c:comida" } }) end
    local g = ver() igual(g["t:Base.Nails"].n, 3, "tambien dentro de las mochilas y sin contar dos veces") igual(g["t:Base.Nails"].x, 30, "el mas cercano") igual(g["t:Base.Nada"], nil)
    -- Caducidad según el sitio: en la nevera dura cinco veces más.
    local vieja = J.comida("Base.Carne", { edad = 9 })
    igual(math.floor(LN.Puente.diasDeComida(vieja, caja) + 0.5), 1) igual(math.floor(LN.Puente.diasDeComida(vieja, nevera) + 0.5), 5) igual(LN.Puente.diasDeComida(J.comida("a", { congelado = true }), hielo), nil) igual(LN.Puente.diasDeComida(J.comida("a", { dura = 1000000000 }), caja), nil)
    caja:AddItem(vieja) nevera:AddItem(J.comida("Base.Carne", { edad = 9 })) nevera:AddItem(J.comida("Base.Carne", { podrido = true })) nevera:AddItem(J.comida("Base.Guiso", { cocido = true })) ver()
    local v = LN.Canal.pedir("base").comida igual(v.pronto.total, 1) igual(v.pronto.lugar.x, 30) igual(v.podrida.total, 1) igual(v.total, 1) igual(v.lugar.x, 10)
    repasar() igual(#llamadas("halo"), 1, "avisa") assert(string.find(llamadas("halo")[1][2], "crate", 1, true)) repasar() igual(#llamadas("halo"), 0, "una vez al dia") J.hora = J.hora + 25 repasar() igual(#llamadas("halo"), 1)
    LN.Config.fijar("CaducaDias", 0) ver() J.hora = J.hora + 25 repasar() igual(#llamadas("halo"), 0) igual(LN.Canal.pedir("base").comida.pronto, nil)
    fueraBase()
end)

prueba("despensa: elegir donde se deja la comida", function()
    base()
    local function mueble(...) local c = { ... } return { getContainerCount = function() return #c end, getContainerByIndex = function(_, i) return c[i + 1] end, getSquare = function() return J.casilla(4, 3) end } end
    local nevera, horno, suelo = mueble(J.bolsa("fridge"), J.bolsa("freezer")), mueble(J.bolsa("stove")), mueble()
    L.objetos = { ["4,3"] = { suelo, nevera, horno } }
    local d = LN.Canal.pedir("menulugar", { x = 4, y = 3, z = 0 }).despensas igual(#d, 1, "ni congelador ni cocina") igual(d[1].n, 1) igual(d[1].si, false)
    local function menu() local m = J.menu() J.emitir("OnFillWorldObjectContextMenu", 0, m, { suelo, nevera }, false) J.llamadas = {} m.opciones[1].sub.opciones[1].elegir() end
    menu() igual(llamadas("marca")[1][3], "usefirst") igual(nevera.marca.types.usefirst, true) igual(LN.Canal.pedir("menulugar", { x = 4, y = 3, z = 0 }).despensas[1].si, true)
    menu() igual(nevera.marca.types.usefirst, nil, "otra vez lo quita") nevera.privado = true igual(#LN.Canal.pedir("menulugar", { x = 4, y = 3, z = 0 }).despensas, 0, "lo tuyo es tuyo")
    igual(LN.Canal.pedir("despensa", { x = 4, y = 3, z = 0, n = 1, c = 0, si = true }), false) L.objetos = nil fueraBase()
end)

prueba("despensa: lo que sobra se congela", function()
    base() local nevera, hielo = J.bolsa("fridge"), J.bolsa("freezer")
    for i = 1, 13 do nevera:AddItem(J.comida("Base.Carne", { edad = i % 10 })) end nevera:AddItem(J.comida("Base.Guiso", { cocido = true })) nevera:AddItem(J.comida("Base.Lata", { nocongela = true }))
    L.Storage.containers = function() return { { c = nevera, sq = J.casilla(3, 0) } } end L.frios = { { c = nevera, sq = J.casilla(3, 0) }, { c = hielo, sq = J.casilla(3, 0) } }
    local function pasa() J.reloj = J.reloj + 61000 return LN.Puente.congelarSobrante() end
    L.Brain.state[2] = { cookIdleUntil = 9e9 } igual(pasa(), nil, "nadie trabaja en la base") L.fichas[2].order = { kind = "chores" }
    igual(pasa(), 2) local job = L.Brain.state[2].cookJob igual(#job.items, 3, "deja diez") igual(job.items[1]:getAge(), 9, "lo mas viejo primero") igual(job.thaw.c, hielo) igual(job.gets[1].c, nevera) igual(job.stage, "gather") igual(L.Brain.state[2].cookIdleUntil, nil)
    L.Brain.state[2].cookJob = nil nevera:Remove(nevera.t[1]) igual(pasa(), nil, "por dos no se mueve") LN.Config.fijar("CrudaFuera", 5) hielo.llena = true igual(pasa(), nil, "no cabe") hielo.llena = nil igual(pasa(), 2) igual(#L.Brain.state[2].cookJob.items, 4, "de cuatro en cuatro")
    L.Brain.state[2].cookJob = nil LN.Config.fijar("CrudaFuera", 0) igual(pasa(), nil) LN.Config.fijar("CrudaFuera", 5) L.frios = {} igual(pasa(), nil, "sin congelador") fueraBase()
end)

-- Almacén, basura, camas y agua.
local function revisa() local f = {} LN.Puente.revisor(f)() return f end
local function repasarAlmacen() J.hora = J.hora + 1.1 J.llamadas = {} LN.Almacen.repasar(J.jugador) while LN.Almacen.avanzar() do end end

prueba("almacen: lo que no cabe no acaba en la heladera", function()
    base()
    local ropa, balas, nevera, suelta = J.mueble("wardrobe", 3, 0, 5), J.mueble("crate", 4, 0), J.mueble("fridge", 5, 0), J.mueble("crate", 6, 0)
    ropa.marca, balas.marca, nevera.marca = { types = { clothing = true } }, { types = { ammo = true } }, { types = { freshfood = true } }
    for _ = 1, 5 do ropa.c:AddItem(J.cosa("Base.Camisa", "clothing")) end
    J.deposito(L, { nevera, balas, ropa, suelta })
    local camisa = J.cosa("Base.Camisa", "clothing")
    -- Así se reproduce el fallo de Enhanced.
    L.Auto.Trunk.step(camisa) igual(camisa.caja, nevera.c, "sin el arreglo va a la heladera") nevera.c:Remove(camisa)
    local G = L.Auto.GearBarricade or {} L.Auto.GearBarricade, G.applyOutfit = G, L.Auto.Trunk.step
    LN.Almacen.empezar() local otraCamisa = J.cosa("Base.Camisa", "clothing") igual(G.applyOutfit(otraCamisa), true) igual(otraCamisa.caja, suelta.c, "lo que se cambia, tampoco a la nevera") igual(L.Auto.Trunk.step(camisa), true) igual(camisa.caja, suelta.c, "a uno sin categoria") igual(#nevera.c.t, 0) igual(#balas.c.t, 0)
    suelta.privado = true igual(L.Auto.Trunk.step(J.cosa("Base.Camisa", "clothing")), false, "sin sitio no lo guarda") igual(#nevera.c.t, 0)
    igual(#L.Storage.markedNearest(), 3, "fuera de esas funciones LOS lo ve todo")
    LN.Config.fijar("AlmacenOrdenado", false) L.Auto.Trunk.step(camisa) igual(camisa.caja, nevera.c) LN.Config.fijar("AlmacenOrdenado", true) nevera.c:Remove(camisa)
    -- El cambio de equipo es una tarea local de Enhanced, que se registra al empezar.
    igual(LN.Puente.prepararEquipo(), true) igual(LN.Puente.prepararEquipo(), false, "una sola vez") J.empezarEnhanced() ropa.c.t[1].peso = 0
    L.tareas.gear_autoequip(camisa) igual(camisa.caja, ropa.c, "la ropa primero") fueraBase()
end)

prueba("almacen: dar sitio a lo que no cabe", function()
    base()
    local ropa, nevera, chica, grande = J.mueble("wardrobe", 3, 0, 5), J.mueble("fridge", 5, 0), J.mueble("crate", 6, 0, 20), J.mueble("shelves", 7, 0, 40)
    ropa.marca = { types = { clothing = true } } for _ = 1, 5 do ropa.c:AddItem(J.cosa("Base.Camisa", "clothing")) end
    for _ = 1, 3 do nevera.c:AddItem(J.cosa("Base.Balas", "ammo")) end nevera.c:AddItem(J.cosa("Base.Pantalon", "clothing")) nevera.c:AddItem(J.comida("Base.Carne"))
    J.deposito(L, { ropa, nevera, chica, grande }) LN.Almacen.empezar() L.Storage.typeOf = function(it) return it.clase or "freshfood" end
    local f = revisa() igual(f.fuera, 4) igual(f.sinSitio[1].tipo, "ammo", "primero lo que mas hay") igual(f.sinSitio[2].tipo, "clothing") igual(#f.sinSitio, 2)
    repasarAlmacen() igual(grande.marca.types.ammo, true) igual(grande.marca.types.clothing, true, "el mismo sirve para dos mientras quepa") igual(chica.marca, nil) igual(nevera.marca, nil) igual(#llamadas("ordenar"), 1)
    igual(#llamadas("halo"), 2) repasarAlmacen() igual(#llamadas("halo"), 0) igual(#llamadas("ordenar"), 0, "ya hay hueco")
    local v = LN.Canal.pedir("base").orden igual(#v.puestas, 1) igual(v.puestas[1].tipos, "[ammo], [clothing]") igual(v.faltas[#v.faltas].id, "fuera") igual(v.faltas[#v.faltas].dato, "4")
    LN.Canal.pedir("quitarsitio", { clave = v.puestas[1].clave }) igual(next(grande.marca.types), nil) repasarAlmacen() igual(next(grande.marca.types), nil, "lo que deshaces no se repite") igual(chica.marca.types.ammo, true)
    LN.Config.fijar("AmpliarAlmacen", false) chica.marca = nil LN.Estado.datos().almacen.puestas = {} J.hora = J.hora + 30 repasarAlmacen() igual(chica.marca, nil) igual(#llamadas("halo"), 1)
    igual(otrasFaltas()[1].id, "sitio") local r = LN.Canal.pedir("resolver", { id = "sitio" }) igual(r.ok, false) assert(string.find(r.texto, "vac", 1, true))
    igual(LN.Canal.pedir("reordenar").ok, false, "nadie trabaja") L.fichas[1].order = { kind = "chores" } J.llamadas = {} igual(LN.Canal.pedir("reordenar").ok, true) igual(#llamadas("ordenar"), 1)
    fueraBase() LN.Almacen.repasar(J.jugador)
end)

prueba("almacen: lo que cambia el jugador es suyo", function()
    base() local ropa, caja = J.mueble("wardrobe", 3, 0, 5), J.mueble("crate", 6, 0, 40) ropa.marca = { types = { clothing = true } } for _ = 1, 5 do ropa.c:AddItem(J.cosa("Base.Camisa", "clothing")) end
    J.deposito(L, { ropa, caja }) LN.Almacen.empezar() repasarAlmacen() igual(caja.marca.types.clothing, true) local clave = LN.Canal.pedir("base").orden.puestas[1].clave igual(clave, "6,0,0,0")
    -- Le pone lo suyo: no se le añade nada, ni se borra al pedir que se deshaga.
    caja.marca = { types = { farming = true } } igual(LN.Canal.pedir("quitarsitio", { clave = clave }), true) igual(caja.marca.types.farming, true, "deshacer no borra lo del jugador")
    local d = LN.Estado.datos().almacen caja.marca = nil J.hora = J.hora + 30 repasarAlmacen() igual(caja.marca.types.clothing, true) caja.marca.types.farming = true
    igual(#LN.Canal.pedir("base").orden.puestas, 0, "ya no figura") J.hora = J.hora + 30 repasarAlmacen() igual(caja.marca.types.clothing, true) igual(caja.marca.types.anything, nil) igual(#LN.Canal.pedir("base").orden.puestas, 0)
    d.puestas = { vieja = { clave = "vieja", tipos = { "Ropa" } } } LN.Estado.MIGRACIONES[16]({ almacen = d }) igual(next(d.puestas), nil) fueraBase()
end)

prueba("almacen: cada caja de una pila es distinta", function()
    base() local a, b = J.mueble("crate", 5, 5, 40), J.mueble("crate", 5, 5, 60) local ropa = J.mueble("wardrobe", 3, 0, 5) ropa.marca = { types = { clothing = true } } for _ = 1, 5 do ropa.c:AddItem(J.cosa("Base.Camisa", "clothing")) end
    J.deposito(L, { ropa, a, b }) local sq = J.casilla(5, 5) sq.getObjects = function() return J.lista({ a, b }) end for _, o in ipairs({ a, b }) do o.getSquare = function() return sq end end
    local de = getCell local celda = getCell() getCell = function() return setmetatable({ getGridSquare = function(_, x, y, z) if x == 5 and y == 5 then return sq end return celda:getGridSquare(x, y, z) end }, { __index = celda }) end
    a.marca = { types = { ammo = true } } LN.Almacen.empezar() L.Storage.boxOfMark = function(m) for _, o in ipairs({ ropa, a, b }) do if o.marca == m then return o, o.c, o == ropa and J.casilla(3, 0) or sq end end end
    for _, lista in ipairs({ "containers", "looseBoxes" }) do local f = L.Storage[lista] L.Storage[lista] = function(...) local t = f(...) for _, e in ipairs(t) do if e.obj ~= ropa then e.sq = sq end end return t end end
    local d = LN.Puente.ampliar("clothing", {}) igual(d.clave, "5,5,0,0:2") igual(b.marca.types.clothing, true) igual(LN.Puente.sigueNuestra(d), true) igual(LN.Puente.desmarcar(d), true) igual(a.marca.types.ammo, true, "la de abajo no se toca") getCell = de fueraBase()
end)

prueba("almacen: lo que sobra no va y viene", function()
    for vez = 1, 2 do
        base() local est, cubo = J.mueble("shelves", 3, 0, 99), J.mueble("bin", 9, 0, 99) cubo.marca = { types = { trash = true } } J.deposito(L, vez == 1 and { est, cubo } or { cubo, est }) LN.Almacen.empezar() L.Storage.typeOf = function(it) return L.Auto.isTrashItem(it) and "trash" or it.clase end
        for _ = 1, 13 do est.c:AddItem(J.cosa("Base.Machete", "melee", 0.1, { es = "HandWeapon", estado = 10 })) est.c:AddItem(J.cosa("Base.Screwdriver", "tools", 0.1, { es = "HandWeapon", estado = 10 })) est.c:AddItem(J.botella and J.botella() or J.cosa("Base.Nada", "misc")) end
        -- Como Enhanced: la basura al cubo, y lo que no lo es, fuera de él.
        local function mueve(de, a, si) local van = {} for _, it in ipairs(de.c.t) do if L.Auto.isTrashItem(it) == si then van[#van + 1] = it end end for _, it in ipairs(van) do de.c:Remove(it) a.c:AddItem(it) end return #van end
        local function hora() LN.Puente.contador(10, { ropa = 10, armas = 10, trapos = 0 })() return mueve(est, cubo, true), mueve(cubo, est, false) end
        local van, vuelven = hora() igual(van, 6, "tres machetes y tres botellas") igual(vuelven, 0) for _ = 1, 4 do van, vuelven = hora() igual(van + vuelven, 0, "se queda donde esta") end
        for _, it in ipairs(cubo.c.t) do assert(it:getFullType() ~= "Base.Screwdriver", "las herramientas no sobran") end est.c:Remove(est.c.t[1]) for i = #est.c.t, 1, -1 do if est.c.t[i]:getFullType() == "Base.Machete" then est.c:Remove(est.c.t[i]) break end end van, vuelven = hora() igual(van, 0) assert(vuelven >= 1, "si falta una, vuelve") fueraBase()
    end
end)

prueba("almacen: el repaso se reparte entre fotogramas", function()
    base() local muebles = {} for i = 1, 60 do muebles[i] = J.mueble("crate", i, 0, 99) muebles[i].marca = { types = { ammo = true } } for _ = 1, 10 do muebles[i].c:AddItem(J.cosa("Base.Tela", "materials", 1, { es = "InventoryItem" })) end end
    J.deposito(L, muebles) LN.Almacen.empezar() local de, miradas = L.Storage.typeOf, 0 L.Storage.typeOf = function(it) miradas = miradas + 1 if miradas % 10 == 0 then J.reloj = J.reloj + 1 end return it.clase end
    J.hora = J.hora + 1.1 LN.Almacen.repasar(J.jugador) igual(miradas, 0, "al llegar la hora no se hace nada de golpe") igual(LN.Almacen.ver().mirado, false)
    local cuadros, mas = 0, 0 repeat local antes = miradas local sigue = LN.Almacen.avanzar() cuadros, mas = cuadros + 1, math.max(mas, miradas - antes) until not sigue or cuadros > 500
    assert(cuadros > 10 and cuadros < 200, "fotogramas: " .. cuadros) assert(mas <= 60, "demasiado en uno: " .. mas) igual(LN.Almacen.ver().mirado, true) igual(LN.Almacen.faltas()[#LN.Almacen.faltas()].dato, "600") igual(LN.Almacen.avanzar(), false)
    -- A petición, de una vez.
    L.fichas[1].order = { kind = "chores" } J.llamadas = {} igual(LN.Canal.pedir("reordenar").ok, true) igual(LN.Almacen.avanzar(), false) L.Storage.typeOf = de fueraBase()
end)

prueba("almacen: un principal lleno pide otro para todo", function()
    base() local caja, otra = J.mueble("crate", 3, 0, 5), J.mueble("crate", 4, 0) for _ = 1, 5 do caja.c:AddItem(J.cosa("Base.X", "misc")) end
    J.deposito(L, { caja, otra }, { caja }) LN.Almacen.empezar() repasarAlmacen() igual(otra.marca.types.anything, true) igual(caja.marca, nil)
    caja.c:Remove(caja.c.t[1]) igual(#revisa().sinSitio, 0) fueraBase()
end)

prueba("basura: cubos, lista y botellas", function()
    base() local cubo, caja = J.mueble("bin", 3, 0, 4), J.mueble("crate", 4, 0)
    local function botella(llena) return J.cosa("Base.WaterBottle", "water", 1, { getFluidContainer = function() return { isEmpty = function() return not llena end } end }) end
    for i = 1, 13 do caja.c:AddItem(botella(i == 13)) end caja.c:AddItem(J.cosa("Base.TinCanEmpty", "household"))
    J.objetos["Base.CornBagSeed_Empty"] = { "misc", "Junk", "Bolsa" } J.deposito(L, { cubo, caja }, { caja }) LN.Almacen.empezar() repasarAlmacen()
    igual(cubo.marca.types.trash, true) igual(L.basura["Base.TinCanEmpty"], true) igual(L.basura["Base.CornBagSeed_Empty"], true) igual(L.basura["Base.WaterBottle"], nil)
    local n = 0 for _, it in ipairs(caja.c.t) do if L.Auto.isTrashItem(it) then n = n + 1 end end igual(n, 3, "la lata y dos botellas de mas") igual(L.Auto.isTrashItem(caja.c.t[13]), false, "la llena no")
    L.basura["Base.TinCanEmpty"], cubo.marca = nil, nil repasarAlmacen() igual(L.basura["Base.TinCanEmpty"], nil, "lo que quitas no vuelve") igual(cubo.marca, nil)
    igual(otrasFaltas()[1].id, "cubo") cubo.marca = { types = { trash = true } } for _ = 1, 4 do cubo.c:AddItem(J.cosa("a", "x")) end repasarAlmacen()
    local ids = {} for _, x in ipairs(LN.Canal.pedir("base").orden.faltas) do ids[x.id] = true end igual(ids.cubolleno, true) igual(ids.cubo, nil)
    J.objetos["Base.CornBagSeed_Empty"] = nil LN.Config.fijar("BasuraSola", false) repasarAlmacen() igual(L.Auto.isTrashItem(caja.c.t[12]), false) fueraBase()
end)

prueba("camas: se reparten solas y se avisa si faltan", function()
    base() J.deposito(L, {}) LN.Almacen.empezar()
    L.camas = { { key = "a", sleeps = 1, ids = {} }, { key = "b", sleeps = 1, ids = {}, mine = true }, { key = "c", sleeps = 1, ids = {}, sick = true } }
    repasarAlmacen() igual(L.camas[1].ids[1], 1) igual(#L.camas[2].ids, 0) igual(#L.camas[3].ids, 0) igual(#llamadas("halo"), 2) igual(LN.Puente.integrante(1, J.jugador).sinCama, false) igual(LN.Puente.integrante(2, J.jugador).sinCama, true)
    local v = otrasFaltas() igual(v[1].id, "camas") igual(v[1].dato, tostring(#L.grupo - 1))
    local function lleva(t, icono) for _, i in ipairs(t) do if i.icono == icono then return true end end return false end
    igual(lleva(LN.Canal.pedir("estados")["2"], "sincama"), true) igual(lleva(LN.Canal.pedir("estados")["1"], "sincama"), false)
    LN.Config.fijar("CamasSolas", false) L.camas[#L.camas + 1] = { key = "d", sleeps = 2, ids = {} } repasarAlmacen() igual(#L.camas[4].ids, 0, "solo cuenta") igual(otrasFaltas()[1].id, "camaslibres")
    LN.Canal.pedir("resolver", { id = "camaslibres" }) igual(#L.camas[4].ids, 2) LN.Config.fijar("AvisarCama", false) igual(LN.Puente.integrante(4, J.jugador).sinCama, false) fueraBase()
end)

prueba("agua corriente", function()
    base() J.deposito(L, {}) LN.Almacen.empezar() local A = LN.Almacen
    igual(A.agua(), nil, "sin dato no se dice nada") J.hora, SandboxVars.TimeSinceApo, SandboxVars.WaterShutModifier = 480, 1, 25
    igual(A.agua().estado, "bien") igual(A.agua().dias, 5) LN.Config.fijar("AguaCorte", 2) igual(A.agua(), nil) J.hora = 24 * 23 J.llamadas = {} A.repasar(J.jugador) igual(#llamadas("halo"), 1) igual(A.agua().dias, nil, "sin revelar la fecha")
    LN.Config.fijar("AguaCorte", 1) igual(otrasFaltas()[1].id, "agua") J.hora = 24 * 26 J.llamadas = {} A.repasar(J.jugador) assert(#llamadas("halo") >= 1) igual(A.agua().estado, "cortada")
    LN.Config.fijar("AguaCorte", 3) igual(A.agua(), nil) SandboxVars.WaterShutModifier, J.hora = nil, 100 fueraBase()
end)

prueba("guardias de noche", function()
    base() local G, orden = LN.Guardia, function(id) return L.fichas[id].order end G.empezar()
    local function poner(x) return LN.Canal.pedir("lugar", { cual = "guardia", x = x, y = 3, z = 0 }) end
    igual(poner(5).ok, true) igual(poner(6).motivo, "puestoCerca") igual(poner(12).ok, true) J.noche, J.luz = true, function() return 0 end igual(poner(18).motivo, "puestoOscuro") LN.Canal.pedir("quitarlugar", { cual = "guardia", n = 3 }) J.noche = nil
    for id = 1, 2 do L.Brain.state[id] = {} end
    local cansado = { 0.3, 0.4 } for id = 1, 2 do local n = L.Bodies.byId[id] n.getStats = function() return { get = function(_, k) return k == CharacterStat.FATIGUE and cansado[id] or 0.1 end } end end
    local function pasa() G.paso(J.jugador) end
    J.noche = true pasa() igual(orden(1).kind, "follow", "quien te sigue no hace guardia") J.noche = nil
    L.fichas[1].order = { kind = "chores", auto = true } L.fichas[2].order = { kind = "chores" } pasa() igual(orden(1).kind, "chores", "de dia no")
    J.noche = true pasa() igual(orden(1).kind, "keep") igual(orden(1).x, 5, "el mas descansado al primero") igual(orden(2).x, 12) igual(L.Sleep.wants({ getStats = L.Bodies.byId[1].getStats, sueno = true }, L.fichas[1], "companion"), false, "aguanta despierto")
    local v = LN.Canal.pedir("base") igual(v.lugares.guardia[1].quien, "Ana Perez") igual(v.trabajo[1].estado, "guardia")
    cansado[1] = 0.75 pasa() igual(orden(1).kind, "chores", "relevo") igual(orden(1).auto, true, "con lo de antes") pasa() igual(orden(1).kind, "chores", "no repite cansado") igual(LN.Canal.pedir("base").lugares.guardia[1].quien, nil)
    cansado[1] = 0.3 L.Brain.state[1].asleep = {} J.llamadas = {} pasa() igual(orden(1).kind, "keep") igual(#llamadas("despierta"), 1, "se despierta a quien ya descanso")
    dar("asignar", { 1 }) igual(orden(1).kind, "chores") pasa() igual(orden(1).kind, "chores", "tu orden manda toda la noche") L.fichas[2].order = { kind = "follow" } pasa() pasa() igual(orden(2).kind, "follow", "tambien si se la da otro mod")
    J.noche = nil pasa() L.fichas[2].order = { kind = "chores" } J.noche = true LN.Config.fijar("Guardias", 2) pasa() igual(orden(1).kind, "chores", "solo el turno de noche") L.fichas[2].shift = "night" pasa() igual(orden(2).kind, "keep")
    LN.Canal.pedir("refugio") igual(orden(2).lnRefugio, true) pasa() LN.Canal.pedir("finrefugio") igual(orden(2).kind, "keep", "tras el peligro vuelve al puesto")
    while LN.Canal.pedir("quitarlugar", { cual = "guardia", n = 1 }) do end pasa() igual(orden(2).kind, "chores", "sin puesto, a lo suyo")
    LN.Config.fijar("Guardias", 1) poner(5) pasa() igual(orden(2).kind, "chores") J.noche, J.luz = nil, nil fueraBase()
end)

prueba("zonas a oscuras de la base", function()
    base() L.eachSquare = function(_, f) for x = 0, 23 do for y = 0, 7 do f(J.casilla(x, y)) end end end
    local function ver() J.reloj = J.reloj + 31000 return LN.Canal.pedir("base").lugares.zonas end
    J.luz = function(x) return x < 8 and 1 or 0 end igual(ver(), nil, "de dia no se sabe") J.noche = true
    local z = ver() igual(z.total, 3) igual(z.oscuras, 2) igual(z.lugar.x, 20, "la mas cercana a ti") J.luz = function() return 1 end z = ver() igual(z.oscuras, 0) igual(z.lugar, nil)
    J.noche, J.luz = nil, nil fueraBase()
end)

prueba("noche: linternas", function()
    base() LN.Luz.empezar() J.noche = true
    local caja, npc = J.bolsa("crate", J.linterna(0), J.linterna(0.5)), L.Bodies.byId[1]
    L.Storage.containers = function() return { { obj = {}, c = caja, sq = J.casilla(4, 0) } } end
    local function pasa() J.reloj = J.reloj + 11000 LN.Luz.vigilar() end
    pasa() igual(LN.Puente.linterna(1), "sin") igual(LN.Puente.linterna(3), nil, "lejos no se sabe") igual(LN.Luz.ver().gente, 3) igual(LN.Luz.ver().guardadas, 1) igual(L.quieren.lnLinterna, true, "faltan tres y hay una")
    local pide = L.Storage.needs(npc) igual(pide.lnLuz, 1)
    local _, c, sq, t = L.Storage.resupplySource(npc, pide) igual(c, caja) igual(sq:getX(), 4) igual(#t, 1) igual(t[1].carga, 0.5, "con carga")
    igual(L.Storage.resupplySource(npc, pide, { [caja] = true }), nil, "donde no llega, no insiste") igual(#L.Storage.resupplyPicks(npc, caja, {}), 0)
    caja:Remove(t[1]) npc:getInventory():AddItem(t[1]) pasa() igual(LN.Puente.linterna(1), "lista") igual(L.Storage.needs(npc), nil) igual(L.Tidy.kitKind(t[1]), "lnLinterna", "no la guarda al vaciar la mochila")
    -- Se gasta y se cambia la pila.
    LN.Luz.gastar() igual(t[1].carga, 0.25) LN.Luz.gastar() pasa() igual(LN.Puente.linterna(1), "sinPila") igual(LN.Luz.ver().sinPila, 1)
    caja:AddItem(J.linterna(0.8, "Base.Battery")) igual(L.Storage.resupplyPicks(npc, caja, { lnLuz = 1 })[1]:getFullType(), "Base.Battery")
    npc:getInventory():AddItem(caja.t[2]) pasa() igual(t[1].carga, 0.8) igual(#npc:getInventory().t, 1, "la pila se consume")
    igual(LN.Categorias.buscar({ tipo = "Base.Battery", etiqueta = "Electronics", clase = "radios" }).id, "linternas")
    LN.Config.fijar("GastoPilas", false) LN.Luz.gastar() igual(t[1].carga, 0.8)
    LN.Config.fijar("Linternas", false) pasa() igual(L.quieren.lnLinterna, nil) igual(L.Storage.needs(L.Bodies.byId[2]), nil) igual(L.Tidy.kitKind(t[1]), nil) igual(LN.Luz.ver(), nil)
    J.noche = nil fueraBase()
end)

prueba("noche: a oscuras ni ven ni buscan pelea", function()
    base() LN.Luz.empezar()
    local ana, beto = L.Bodies.byId[1], L.Bodies.byId[2]
    beto:getInventory():AddItem(J.linterna(1))
    local z = { es = "IsoZombie", x = 13, isDead = function() return false end, getX = function(yo) return yo.x end, getY = function() return 0 end, getSquare = function(yo) return J.casilla(yo.x, 0) end }
    for _, n in ipairs({ ana, beto }) do n.getCurrentSquare = function() return J.casilla(n:getX(), 0) end end
    J.zombis, J.luz = { z }, function() return 0 end
    local function pasa() J.reloj = J.reloj + 11000 LN.Luz.vigilar() end
    pasa() igual(L.canSee(ana, z), true, "de dia, como siempre") igual(L.fichas[1].losAutoAvoid, nil)
    J.noche = true pasa() igual(L.canSee(ana, z), false) igual(L.canSee(J.jugador, z), true, "a ti no te afecta") igual(L.canSee(ana, beto), true)
    igual(L.fichas[1].losAutoAvoid, true, "sin linterna no va") igual(L.fichas[2].losAutoAvoid, nil, "con linterna si")
    z.victima = ana z.x = 9 igual(L.canSee(ana, z), true, "viene a por ella") pasa() igual(L.fichas[1].losAutoAvoid, nil, "se defiende") z.victima, z.x = nil, 13
    J.luz = function(x) return x >= 12 and 1 or 0 end pasa() igual(L.canSee(ana, z), true, "esta iluminado") igual(L.fichas[1].losAutoAvoid, nil)
    J.luz = function() return 0 end pasa() igual(L.fichas[1].losAutoAvoid, true) L.fichas[1].losAutoAvoid = true LN.Config.fijar("PrudenciaNoche", false) pasa() igual(L.fichas[1].losAutoAvoid, nil)
    LN.Config.fijar("PrudenciaNoche", true) L.fichas[1].losAutoAvoid = true pasa() J.noche = nil pasa() igual(L.fichas[1].losAutoAvoid, true, "lo que elegiste tu se respeta")
    J.noche = true LN.Config.fijar("VistaNocturna", false) pasa() igual(L.canSee(ana, z), true)
    -- Sin nada que hacer, a la luz.
    J.luz = function(x) return x >= 10 and 1 or 0 end
    local function piensa(extra) local c = { id = 1, npc = ana, br = {}, rec = L.fichas[1], role = "companion", now = J.reloj } for k, v in pairs(extra or {}) do c[k] = v end return c end
    igual(L.propia.wants(piensa()), nil, "quien te sigue, te sigue") L.fichas[1].order = { kind = "chores" }
    ana.getVehicle = function() end
    local c = piensa() local n = L.propia.wants(c) assert(n and n < 0.45, "menos que cualquier trabajo") J.llamadas = {} igual(L.propia.run(c), true) igual(llamadas("camina")[1][3], 10, "la mas cercana") igual(L.propia.wants(c), nil, "descansa antes de repetir")
    igual(L.propia.wants(piensa({ cur = { tag = "cook" } })), nil, "ocupado") LN.Config.fijar("BuscarLuz", false) pasa() igual(L.propia.wants(piensa()), nil)
    local iconos = LN.Vigilancia.de({}, { IconosArmas = true }, nil, nil, true) igual(iconos[1].icono, "linternasin")
    J.noche, J.luz, J.zombis = nil, nil, nil fueraBase()
end)

prueba("base: lo primero de cada uno", function()
    base() LN.Comunidad.repasar() L.fichas[1].order = { kind = "farm" }
    local r = dar("focoordenar", { 1 }) igual(r.ok, true) igual(r.nota, "aTrabajar") igual(L.fichas[1].order.kind, "chores", "deja de hacer una sola cosa") igual(prioridad(1, "logistics"), 1)
    local function activa(id, c) return LN.Canal.pedir("equipo", { celdas = { c } }).integrantes[id].niveles[c] % 10 == 1 or nil end
    igual(activa(1, "focoordenar"), true) igual(activa(2, "focoordenar"), nil)
    dar("focoordenar", { 1, 2 }) igual(prioridad(1, "logistics"), 1, "si falta alguno, se pone a todos") igual(prioridad(2, "logistics"), 1)
    dar("focoordenar", { 1, 2 }) assert(prioridad(1, "logistics") ~= 1) assert(activa(2, "focoordenar") == nil)
    dar("focotrampas", { 1 }) igual(prioridad(1, "outdoors"), 1)
    dar("rolcocinero", { 1 }) assert(prioridad(1, "outdoors") ~= 1, "un rol nuevo empieza de cero")
    igual(dar("focolimpiar", { 3 }).ok, true, "sin contacto tambien") L.fichas[1].menor = true igual(dar("focovigilar", { 1 }).ok, false)
    fueraBase()
end)

prueba("prioridades: una sola tabla con Enhanced", function()
    base() LN.Comunidad.repasar() L.matriz = { [1] = { food = 2 } } J.reloj = J.reloj + 5000
    local function ve(id, c) return LN.Canal.pedir("equipo", { celdas = { c } }).integrantes[id].niveles[c] end
    local function n(id, c) return ve(id, c) % 10 end
    local function mano(id, c) return ve(id, c) >= 10 end
    igual(n(1, "fococurar"), 1) igual(mano(1, "fococurar"), true)
    L.Auto.autoAssignAll() -- El boton de la ventana de Enhanced.
    igual(n(1, "focococinar"), 2, "se ven sus valores automaticos") igual(mano(1, "focococinar"), false) igual(LN.Comunidad.rolDe(1), "ayudante")
    LN.Comunidad.repasar() igual(prioridad(1, "medical"), nil, "no se vuelve a poner el rol")
    L.Auto.setPriority(2, "farming", 3) igual(n(2, "fococultivar"), 3)
    local function gira() return LN.Canal.pedir("nivelar", { orden = "focolena", ids = { 1, 2 } }).nivel end
    igual(gira(), 1) igual(prioridad(2, "woodwork"), 1) igual(gira(), 2) igual(gira(), 3) igual(gira(), 4) igual(gira(), 0) igual(prioridad(1, "woodwork"), false) igual(gira(), nil) igual(prioridad(1, "woodwork"), nil)
    L.fichas[1].menor = true igual(LN.Canal.pedir("equipo", { celdas = { "focovigilar" } }).integrantes[1].no.focovigilar, "menor") igual(LN.Canal.pedir("nivelar", { orden = "focovigilar", ids = { 1 } }).ok, false)
    L.Auto.setPriority(1, "food", 1) igual(LN.Canal.pedir("repartir"), true) igual(prioridad(1, "food"), nil)
    fueraBase()
end)

prueba("peligro: a cubierto y de vuelta", function()
    base() J.tapadas = function(x) return x >= 48 end
    local R = LN.Refugio
    local function zombis(n, x) J.zombis = {} for i = 1, n do J.zombis[i] = { isDead = function() return false end, getX = function() return x or 10 end, getY = function() return 0 end } end end
    local function orden(id) return L.fichas[id].order end
    LN.Conducta.empezar() L.fichas[1].order = { kind = "chores", auto = true } L.Brain.state[1] = { chore = {} }
    zombis(14) R.paso(J.jugador) igual(R.activo(), false, "con pocos se defiende")
    zombis(20, 200) R.paso(J.jugador) igual(R.activo(), false, "lejos de la base")
    zombis(20) R.paso(J.jugador) igual(R.activo(), true) igual(orden(1).kind, "wait") assert(orden(1).x >= 48, "bajo techo") igual(L.fichas[1].losAutoAvoid, true) igual(L.Brain.state[1].losAutoRallyRole, "shelter")
    igual(orden(2).kind, "follow", "quien te sigue sigue contigo") igual(L.fichas[2].losAutoAvoid, true) igual(L.fichas[4].losAutoAvoid, nil, "lejos no le afecta")
    igual(LN.Conducta.activa(1, { orden = "wait" }), "pasiva") igual(LN.Canal.pedir("equipo", { celdas = { "esperar" } }).integrantes[1].actividad, LN.T("Haciendo_refugio"))
    igual(dar("rolcocinero", { 1 }).nota, "alarma") igual(orden(1).kind, "wait", "el rol no lo saca")
    dar("asignar", { 1 }) igual(orden(1).kind, "chores", "una orden tuya si") igual(L.fichas[1].losAutoAvoid, nil) R.paso(J.jugador) igual(orden(1).kind, "chores", "y no se le vuelve a meter")
    zombis(8) R.paso(J.jugador) J.hora = J.hora + 2 R.paso(J.jugador) igual(R.activo(), true, "aun quedan bastantes")
    zombis(1) R.paso(J.jugador) igual(R.activo(), true, "espera un rato") J.hora = J.hora + 1 R.paso(J.jugador) igual(R.activo(), false) igual(L.fichas[2].losAutoAvoid, nil)
    L.fichas[1].order = { kind = "farm" } zombis(20) R.paso(J.jugador) igual(orden(1).kind, "wait") igual(LN.Canal.pedir("finrefugio"), true) igual(orden(1).kind, "farm", "retoma lo que hacia")
    R.paso(J.jugador) igual(R.activo(), false, "no insiste con la misma horda") zombis(0) R.paso(J.jugador) zombis(20) R.paso(J.jugador) igual(R.activo(), true, "otra horda") R.terminar()
    zombis(0) R.paso(J.jugador) J.helicoptero = true LN.Config.fijar("PlanHelicoptero", 2) R.paso(J.jugador) igual(orden(1).kind, "follow", "contigo") R.terminar() J.helicoptero = nil R.paso(J.jugador)
    LN.Config.fijar("PlanHorda", 3) zombis(40) R.paso(J.jugador) igual(R.activo(), false, "defender, como siempre")
    igual(LN.Canal.pedir("refugio"), true) igual(orden(1).kind, "wait") zombis(0) J.hora = J.hora + 9 R.paso(J.jugador) igual(R.activo(), true, "por orden tuya dura hasta que lo digas") R.terminar()
    LN.Canal.pedir("lugar", { cual = "refugio", x = 5, y = 5, z = 0 }) LN.Canal.pedir("refugio") igual(orden(1).x, 5, "donde elegiste") R.terminar()
    J.tapadas = function() return false end LN.Canal.pedir("quitarlugar", { cual = "refugio" }) LN.Canal.pedir("refugio") igual(orden(1).kind, "follow", "sin techo, contigo") R.terminar()
    J.zombis, J.tapadas = nil, nil fueraBase()
end)

prueba("puntos de quema", function()
    base() L.Corpses.setSpot(3, 3, 0) LN.Lugares.empezar() igual(#LN.Lugares.quema(), 1, "respeta el que ya habia")
    local function poner(x) return LN.Canal.pedir("lugar", { cual = "quema", x = x, y = 3, z = 0 }) end
    igual(poner(5).motivo, "puntoCerca") L.falloSuelo = "spread" igual(poner(30).motivo, "quemaspread") igual(#LN.Lugares.quema(), 2, "se pone y avisa") L.falloSuelo = nil
    local function cuerpo(x) return { getX = function() return x end, getY = function() return 3 end } end
    igual(L.Corpses.spot({}, cuerpo(28)).x, 30, "al mas cercano") igual(L.Corpses.spot({}, cuerpo(1)).x, 3)
    local a = cuerpo(30) J.muertos = { ["30,3"] = { a, cuerpo(30), cuerpo(30), cuerpo(30) } }
    local br = {} L.Corpses.step(1, L.Bodies.byId[1], br, L.fichas[1], "companion", nil, J.reloj) igual(L.datos.bodySpot.x, 30, "se quema la pila lista") assert(br.corpseSkip[a] > J.reloj, "no los mueve de una pila a otra")
    local v = LN.Canal.pedir("base").lugares igual(v.quema[2].cuerpos, 4) igual(v.para.gasolina, false)
    igual(LN.Canal.pedir("menulugar", { x = 31, y = 3, z = 0 }).quema, 2) for _, c in ipairs({ { 33, 3, 0 }, { 35, 3, 0 }, { 30, 7, 0 } }) do local q = LN.Canal.pedir("menulugar", { x = c[1], y = c[2], z = c[3] }) igual(q.quema, nil, "a varias casillas no se ofrece quitarlo") igual(q.quemaCerca, 2) end igual(LN.Canal.pedir("menulugar", { x = 30, y = 3, z = 1 }).quema, nil, "ni en otra planta") igual(LN.Canal.pedir("menulugar", { x = 15, y = 3, z = 0 }).quema, nil)
    local suelo = { { getSquare = function() return { getX = function() return 15 end, getY = function() return 3 end, getZ = function() return 0 end } end } }
    local m = J.menu() J.emitir("OnFillWorldObjectContextMenu", 0, m, suelo, false) igual(#m.opciones, 1) m.opciones[1].sub.opciones[1].elegir() igual(#LN.Lugares.quema(), 3)
    m = J.menu() J.emitir("OnFillWorldObjectContextMenu", 0, m, suelo, false) m.opciones[1].sub.opciones[1].elegir() igual(#LN.Lugares.quema(), 2, "el mismo sitio lo quita")
    m = J.menu() J.emitir("OnFillWorldObjectContextMenu", 0, m, suelo, true) igual(#m.opciones, 0)
    local cerca = { { getSquare = function() return { getX = function() return 34 end, getY = function() return 3 end, getZ = function() return 0 end } end } }
    m = J.menu() J.emitir("OnFillWorldObjectContextMenu", 0, m, cerca, false) igual(m.opciones[1].sub.opciones[1].nombre, LN.T("Lugar_Mover_quema")) m.opciones[1].sub.opciones[1].elegir() igual(#LN.Lugares.quema(), 2) igual(LN.Lugares.quema()[2].x, 34)
    for _ = 1, 2 do LN.Canal.pedir("quitarlugar", { cual = "quema", n = 1 }) end igual(L.datos.bodySpot, nil, "sin puntos elige LOS") igual(LN.Canal.pedir("quitarlugar", { cual = "quema", n = 1 }), false)
    J.muertos = nil fueraBase()
end)

-- Misiones -----------------------------------------------------------------------------

local ZONA = { x1 = 500, y1 = 500, x2 = 560, y2 = 540 }
local function mision(ids)
    empezar() LN.Misiones.empezar()
    local r = dar("mision", ids)
    if r.ok then L.capa.rect = ZONA J.llamadas = {} end
    return r
end

prueba("mision: se marca en el mapa y sale el grupo", function()
    local r = mision({ 1, 2, 3, 4 }) igual(r.enviados, 3) igual(r.motivo, "sinRadio") igual(#LN.Salidas.abiertas(), 0, "nadie sale hasta marcar")
    igual(L.capa.who, "el grupo") igual(L.capa.whoFull, "Ana Perez, Beto Perez, Dani Perez") igual(L.capa.hour, 19)
    L.radios[4] = nil L.capa:onSend() igual(L.capa.cerrado, true) igual(#llamadas("send"), 2, "quien perdio el contacto no va") igual(llamadas("send")[1][4], 19)
    local s = LN.Salidas.abiertas()[1] igual(s.origen, "mision") igual(#s.lista, 0) paso()
    local d = LN.Canal.pedir("misiones") igual(d.salidas[1].gente[1].fase, "yendo") igual(d.salidas[1].hora, 19) assert(LN.Canal.esSimple(d))
    igual(LN.Canal.pedir("zonas")[1].zona.x2, 560) igual(LN.Canal.pedir("panel", { ids = { 1 } }).ordenes.mision.actual, 1)
    L.fichas[1].order.phase = "search" igual(LN.Canal.pedir("misiones").salidas[1].gente[1].fase, "buscando")
    igual(L.fichas[1].order.before.order.kind, "follow", "al volver retoma lo suyo")
    igual(mision({ 1 }).ok, true) igual(L.capa.who, "Ana Perez") L.niega = 1 L.capa:onSend() igual(#LN.Salidas.abiertas(), 0)
    L.fichas[1].order = { kind = "expedition" } paso() igual(LN.Salidas.deQuien(1).origen, "mision", "se lo penso y fue")
    L.mapa = false igual(mision({ 1 }).ok, true) L.mapa = false igual(dar("mision", { 1 }).motivo, "sinMapa")
end)

prueba("mision: volver ya", function()
    mision({ 1, 2 }) L.capa:onSend()
    igual(dar("regresar", { 4 }).motivo, "noEstaFuera")
    igual(dar("regresar", { 1 }).ok, true) L.fichas[2].order.hunker = {} paso() igual(#llamadas("endRun"), 1, "a quien esta a cubierto no se le saca") igual(llamadas("endRun")[1][3], "found", "no sale otra vez al dia siguiente")
    L.fichas[2].order.hunker = nil paso() igual(#llamadas("endRun"), 2, "y vuelve cuando puede")
    L.fichas[4].order = { kind = "scavenge" } igual(dar("regresar", { 4 }).ok, true, "sirve para cualquier salida") igual(dar("regresar", { 4 }).ok, true, "y no falla si ya volvia")
    L.fichas[1].order, L.fichas[2].order = { kind = "follow" }, { kind = "follow" } paso() igual(LN.Canal.pedir("misiones").informes[1].origen, "mision")
end)

prueba("mision: conducta ante el peligro", function()
    local function con(opcion)
        mision({ 1, 2 }) LN.Config.fijar("PeligroMision", opcion) L.capa:onSend() J.llamadas = {}
        L.hp = function(npc) return npc.id == 1 and 0.4 or 0.9 end
        paso() paso() return llamadas("endRun")
    end
    igual(#con(1), 2, "vuelven todos") local e = con(2) igual(#e, 1, "vuelve el herido") igual(e[1][2], 1) igual(#con(3), 0)
    mision({ 1, 2 }) LN.Config.fijar("PeligroMision", 1) L.capa:onSend() J.llamadas = {} table.remove(L.grupo, 1) L.fichas[1] = nil paso() paso() igual(#llamadas("endRun"), 1, "una baja tambien cuenta")
end)

prueba("mision: vuelve quien no puede seguir, aunque Enhanced lo retenga", function()
    local function con(opcion, preparar)
        mision({ 1, 2 }) LN.Config.fijar("PeligroMision", opcion) L.capa:onSend() J.llamadas = {}
        for id = 1, 2 do L.fichas[id].order.kind = "scavenge" end
        preparar(L.Bodies.byId[1]) paso() paso() return llamadas("endRun")
    end
    local function mordido(n) n.mordida = true end
    igual(#con(1, mordido), 2, "vuelven todos") local e = con(2, mordido) igual(#e, 1, "solo el mordido") igual(e[1][2], 1) igual(#con(3, mordido), 0, "aguantar es aguantar")
    igual(#con(2, function(n) mordido(n) L.fichas[1].order.kind = "expedition" end), 0, "de camino decide LOS")
    local function seco(n) L.armas[1] = { es = "HandWeapon", isRanged = function() return true end, carga = "dry", getFullType = function() return "Base.Pistol" end, getCondition = function() return 5 end, getConditionMax = function() return 10 end } end
    local antes = L.Loadout.backupMelee
    L.Loadout.backupMelee = function() return nil end igual(#con(2, function(n) L.Loadout.backupMelee = function() return nil end seco(n) end), 1, "sin balas ni con que golpear")
    igual(#con(2, function(n) L.Loadout.backupMelee = function() return {} end seco(n) end), 0, "con un arma de mano sigue")
    L.Loadout.backupMelee = antes
end)

-- Coches ------------------------------------------------------------------------------

local function enCoche(ids, datos)
    empezar() LN.Misiones.empezar() L.mapa, L.sinCamino = true, true
    local v = J.coche(7, 10, datos)
    igual(LN.Canal.pedir("coche", { sentido = 1 }), true)
    dar("mision", ids) L.capa.rect = ZONA J.llamadas = {} L.capa:onSend()
    return v, LN.Salidas.abiertas()[1]
end

prueba("coche: elegir y repartir", function()
    empezar() LN.Misiones.empezar()
    J.coche(7, 10, { plazas = 2 }) J.coche(8, 25, { roto = true }) J.coche(9, 28, { litros = 0 }) J.coche(10, 45)
    local function ver(ids) return LN.Canal.pedir("misiones", { ids = ids }).coche end
    igual(ver({ 1 }).hay, 1, "solo el que funciona y esta cerca") igual(ver({ 1 }).nombre, nil)
    LN.Canal.pedir("coche", { sentido = 1 }) local c = ver({ 1, 2, 3 }) igual(c.conduce, "Ana Perez") igual(c.suben, 2) igual(c.gasolina, 0.5)
    igual(ver({ 3 }).motivo, "cocheLejos") LN.Canal.pedir("coche", { sentido = 1 }) igual(ver({ 1 }).nombre, nil, "vuelta a pie")
    L.fichas[1].menor = true LN.Canal.pedir("coche", { sentido = -1 }) igual(ver({ 1, 2 }).conduce, "Beto Perez") igual(ver({ 1 }).motivo, "sinLlave")
end)

prueba("coche: la llave", function()
    empezar() LN.Misiones.empezar() local v = J.coche(7, 10, { sinLlave = true }) LN.Canal.pedir("coche", { sentido = 1 })
    igual(LN.Canal.pedir("misiones", { ids = { 1 } }).coche.motivo, "sinLlave")
    local llave = { llave = v:getKeyId() } llave.getContainer = function() return { Remove = function() J.misCosas.t[1] = nil end } end J.misCosas:AddItem(llave)
    igual(LN.Canal.pedir("misiones", { ids = { 1 } }).coche.conduce, "Ana Perez")
    dar("mision", { 1 }) L.capa.rect = ZONA L.capa:onSend() igual(#J.misCosas.t, 0) igual(L.Bodies.byId[1]:getInventory().t[1], llave)
end)

prueba("coche: sin gasolina no sale nadie", function()
    local _, s = enCoche({ 1, 2 }, { litros = 1 }) igual(s, nil) igual(#llamadas("send"), 0) igual(#llamadas("halo"), 1)
end)

prueba("coche: ida y vuelta lejos de ti", function()
    local v, s = enCoche({ 1, 2 }, { litros = 20 })
    paso() igual(s.viaje.fase, "subiendo") igual(L.fichas[2].order.kind, "follow") igual(L.Convoy.rideFor(2), v) igual(#llamadas("volante"), 1) igual(#llamadas("conduce"), 0, "espera a que suban")
    igual(LN.Canal.pedir("misiones").salidas[1].gente[1].fase, "encoche") igual(LN.Canal.pedir("misiones").salidas[1].coche, "Van")
    J.sentar(1, v, 0) paso() igual(#llamadas("conduce"), 0) J.sentar(2, v, 1) paso() igual(#llamadas("conduce"), 1) igual(llamadas("conduce")[1][3], 530)
    J.alejar(1, 70) J.alejar(2, 70) J.finTrayecto(1, false, "the driver is gone")
    igual(#J.coches, 0, "se guarda") igual(L.fichas[1].order.kind, "expedition") igual(L.fichas[2].convoyCar, 1) igual(L.fichas[1].convoyAway, s.viaje.datos)
    assert(s.viaje.datos.fuel < 19.2 and s.viaje.datos.fuel > 18, "gasta la ida") s.viaje.datos.modelo = nil
    for i = 1, 2 do L.fichas[i].order.phase = "search" L.fichas[i].order.found = 3 end
    L.fichas[1].carried = { { type = "Base.Nails", md = { LOS_Haul = true } }, { type = "Base.Hammer" } }
    paso() igual(L.fichas[2].convoyCar, nil, "buscando no viajan") igual(#L.fichas[1].carried, 1, "lo suyo no va al maletero") igual(#s.viaje.datos.parts[2].items, 2, "los clavos y la llave del contacto") igual(L.fichas[1].order.found, 2) igual(s.total, 1)
    assert(LN.Canal.esSimple(LN.Canal.pedir("misiones")))
    local litros = s.viaje.datos.fuel s.viaje.datos.modelo = v
    s.volver = true paso() paso() igual(L.fichas[2].convoyCar, 1) assert(s.viaje.datos.fuel < litros, "gasta la vuelta") litros = s.viaje.datos.fuel paso() igual(s.viaje.datos.fuel, litros, "una sola vez")
    L.fichas[1].order, L.fichas[2].order = { kind = "chores" }, { kind = "chores" } J.aLaVista = true paso()
    igual(#LN.Salidas.abiertas(), 0) local i = LN.Salidas.informes()[1] igual(i.coche, "Van") igual(i.maletero, 1) igual(#J.coches, 0, "no aparece ante tus ojos")
    J.aLaVista = nil paso() igual(#J.coches, 1) igual(J.coches[1].x, 10, "en su sitio") igual(L.fichas[1].convoyAway, nil)
    paso() igual(#J.coches, 1)
end)

prueba("coche: el conductor muere y otro lo trae", function()
    local v, s = enCoche({ 1, 2 }) paso() J.sentar(1, v, 0) J.sentar(2, v, 1) paso() J.alejar(1, 70) J.alejar(2, 70) J.finTrayecto(1, false, "the driver is gone")
    table.remove(L.grupo, 1) L.fichas[1] = nil paso() paso() igual(s.viaje.conductor, 2) igual(L.fichas[2].convoyAway, s.viaje.datos)
    table.remove(L.grupo, 1) L.fichas[2] = nil paso() igual(#LN.Salidas.abiertas(), 0) igual(#LN.Estado.datos().coches, 1, "queda donde cayeron") igual(LN.Estado.datos().coches[1].x, 530)
end)

prueba("coche: si no hay manera, a pie", function()
    local v, s = enCoche({ 1, 2 }) paso() J.sentar(1, v, 0) paso() for _ = 1, 3 do paso(20000) end igual(#llamadas("conduce"), 1, "no espera mas") igual(L.fichas[2].order.kind, "expedition") igual(L.Convoy.rideFor(2), nil)
    LN.Config.fijar("SalirSinConducir", false) J.finTrayecto(1, false, "gave up") paso() igual(s.viaje.fase, "apie") igual(L.fichas[1].order.kind, "expedition") paso() paso() igual(#llamadas("volante"), 1)
    igual(#J.coches, 1)
    v, s = enCoche({ 1 }) L.niega = nil paso() L.volantes[1] = nil paso() paso() igual(s.viaje.fase, "subiendo", "tras cargar la partida vuelve a subir")
end)

prueba("coche: llegar y volver a la vista", function()
    local v, s = enCoche({ 1, 2 }) paso() J.sentar(1, v, 0) J.sentar(2, v, 1) paso() v.x = 530 v.asientos = {} J.finTrayecto(1, true, "there")
    igual(s.viaje.fase, "fuera") igual(L.fichas[1].order.kind, "expedition") for i = 1, 2 do L.fichas[i].order = { kind = "scavenge" } L.Bodies.byId[i].coche = nil L.Bodies.byId[i].getX = function() return 525 end end
    paso() igual(#llamadas("volante"), 1) dar("regresar", { 1 }) paso() paso() igual(s.viaje.meta, "casa") igual(L.fichas[2].order.kind, "follow")
    J.sentar(1, v, 0) J.sentar(2, v, 1) paso() igual(llamadas("conduce")[1][3], 10) v.x = 12 J.finTrayecto(1, true, "there") igual(L.fichas[2].order.endWhy, "found", "sigue de vuelta a guardar")
end)

-- De quién es cada vehículo y volver en él --------------------------------------------

local function lejos()
    empezar() LN.Misiones.empezar() L.base, J.apuntado, L.sinCamino = true, nil, true
    L.Auto.baseAnchor = function() return { x = 1000, y = 0, z = 0 } end
    L.Auto.isNearBase = function(x) return x > 980 end
end
local function regreso(ms) J.reloj = J.reloj + (ms or 2500) guias() LN.Regresos.paso(J.reloj) LN.Viajes.reponer() end
local function marca(id, uso, ids) return LN.Canal.pedir("marcarvehiculo", { clave = LN.Puente.cochePorId(id).clave, uso = uso, ids = ids }) end
local function de(id) for _, v in ipairs(LN.Canal.pedir("misiones").vehiculos) do if v.clave == "100" .. id .. ":Base.Van" then return v end end end

prueba("vehiculos: marcar de quien son", function()
    lejos() local v = J.coche(7, 10) J.coche(8, 20) igual(de(7).uso, nil) igual(de(7).cerca, true)
    igual(marca(7, "grupo"), true) igual(de(7).uso, "grupo") igual(LN.Vehiculos.puede(de(7).clave, 1, true), true) igual(LN.Vehiculos.puede(de(8).clave, 1, true), false, "sin marcar no lo eligen solos")
    igual(LN.Vehiculos.puede(de(8).clave, 1), true, "pero tu si puedes elegirlo") LN.Config.fijar("UsarSinMarcar", true) igual(LN.Vehiculos.puede(de(8).clave, 1, true), true)
    igual(marca(7, "gente", { 2, 99 }), true) igual(de(7).gente, "Beto Perez") igual(LN.Vehiculos.puede(de(7).clave, 1), false) igual(LN.Vehiculos.puede(de(7).clave, 2), true)
    igual(marca(7, "otro"), false) igual(LN.Canal.pedir("marcarvehiculo", { clave = "1:nada", uso = "mio" }), false)
    marca(7, "mio") igual(LN.Vehiculos.puede(de(7).clave, 1), false) igual(LN.Estado.datos().intocables["507"], true, "no lo vacian")
    LN.Canal.pedir("coche", { sentido = 1 }) igual(LN.Canal.pedir("misiones", { ids = { 1 } }).coche.hay, 1, "ni sale en las misiones")
    v:permanentlyRemove() igual(de(7).cerca, false, "se recuerda donde esta") igual(de(7).x, 10) marca(8, "gente", {}) igual(de(8).uso, nil)
    LN.Canal.pedir("marcarvehiculo", { clave = "1007:Base.Van" }) igual(de(7), nil)
end)

prueba("vehiculos: nadie te sigue en el que no debe", function()
    lejos() local v = J.coche(7, 10) local function sirve(id) L.Drive.isDriver(id) return L.seatDoorSpot(v, 0) ~= nil end
    igual(sirve(1), true) marca(7, "mio") igual(sirve(1), false) igual(L.seatDoorSpot(v, 1), 10, "de pasajero si") marca(7, "gente", { 2 }) igual(sirve(1), false) igual(sirve(2), true)
    v.asientos[0] = L.Bodies.byId[1] igual(sirve(1), true, "quien ya conduce sigue") v.asientos[0] = nil L.volantes[1] = { v = v } igual(sirve(1), true)
end)

prueba("volver en vehiculo: lejos de ti y hasta la base", function()
    lejos() local v = J.coche(7, 10) igual(dar("volver", { 1, 2 }).nota, "piesinPermiso") igual(#llamadas("volante"), 0) igual(L.fichas[1].order.kind, "chores")
    marca(7, "grupo") igual(dar("volver", { 1, 2 }).nota, "enVehiculo") igual(#llamadas("volante"), 1, "sube ya") igual(L.fichas[1].order.kind, "follow") igual(de(7).lleva, "Ana Perez")
    local otro = J.coche(8, 12) L.Drive.isDriver(2) igual(L.seatDoorSpot(otro, 0), nil, "tiene sitio en el primero") L.Drive.isDriver(3) igual(L.seatDoorSpot(otro, 0), 12) otro:permanentlyRemove()
    J.sentar(1, v, 0) J.sentar(2, v, 1) regreso() igual(llamadas("conduce")[1][3], 1000)
    J.alejar(1, 70) J.alejar(2, 70) J.finTrayecto(1, false, "the driver is gone") igual(#J.coches, 0) igual(L.fichas[1].order.kind, "chores", "asi los lleva Enhanced") igual(L.fichas[1].order.auto, true)
    igual(L.fichas[2].convoyCar, 1) J.llamadas = {} regreso() igual(#LN.Regresos.abiertos(), 1)
    L.fichas[1].x = 998 regreso() igual(#llamadas("halo"), 1) igual(L.fichas[2].convoyAway ~= nil, true) L.fichas[2].x = 998 J.aLaVista = true regreso() igual(#llamadas("halo"), 1)
    igual(#LN.Regresos.abiertos(), 0) igual(L.fichas[2].convoyAway, nil) igual(#LN.Estado.datos().coches, 1) igual(de(7).x, 1000, "esta en la base")
    J.aLaVista = nil regreso() igual(#J.coches, 0, "espera a que se cargue la base")
    local mundo = getCell getCell = function() return { getGridSquare = function(_, x, y) return J.casilla(x, y) end } end
    regreso() igual(#J.coches, 1) igual(J.coches[1].x, 1000) getCell = mundo regreso() igual(#J.coches, 1, "uno solo") assert(LN.Canal.esSimple(LN.Canal.pedir("misiones")))
end)

prueba("volver en vehiculo: otra orden por el camino", function()
    lejos() local v = J.coche(7, 10) marca(7, "grupo") dar("volver", { 1, 2 }) J.sentar(1, v, 0) J.sentar(2, v, 1) regreso()
    dar("seguir", { 2 }) igual(L.fichas[2].order.lnViaje, nil) regreso() igual(#LN.Regresos.abiertos(), 1) igual(L.volantes[1] ~= nil, true) igual(L.Convoy.rideFor(2), nil)
    L.fichas[1].order = { kind = "wait" } regreso() igual(#LN.Regresos.abiertos(), 0, "aunque se la des desde Last Ones Standing") igual(L.volantes[1], nil) igual(L.fichas[1].order.kind, "wait") igual(#J.coches, 1)
    v.asientos = {} dar("volver", { 1 }) J.sentar(1, v, 0) regreso() J.alejar(1, 400) J.finTrayecto(1, false, "the driver is gone") regreso()
    L.radios[1] = true dar("esperar", { 1 }) igual(#LN.Regresos.abiertos(), 0) igual(LN.Estado.datos().coches[1].x, 400, "el coche queda donde iba, no en la base")
end)

prueba("volver en vehiculo: cual y por que no", function()
    lejos() J.coche(7, 10, { plazas = 1 }) J.coche(8, 20, { plazas = 1 }) marca(7, "grupo") igual(dar("volver", { 1, 2 }).nota, "parteEnVehiculo") igual(#llamadas("volante"), 1)
    lejos() J.coche(7, 10, { plazas = 1 }) J.coche(8, 20, { plazas = 1 }) marca(7, "grupo") marca(8, "gente", { 2 }) igual(dar("volver", { 1, 2 }).nota, "enVehiculo") igual(#llamadas("volante"), 2, "cada uno en el suyo")
    lejos() J.coche(7, 10, { litros = 1.5 }) marca(7, "grupo") igual(dar("volver", { 1 }).nota, "piesinGasolinaIda")
    lejos() J.coche(7, 10, { sinLlave = true }) marca(7, "grupo") igual(dar("volver", { 1 }).nota, "piesinLlave") igual(dar("asignar", { 1 }).ok, true)
    lejos() igual(dar("volver", { 1 }).nota, "piesinCocheCerca") LN.Config.fijar("VolverEnCoche", false) igual(dar("volver", { 1 }).nota, nil)
    lejos() J.coche(7, 10) marca(7, "grupo") igual(dar("asignar", { 1 }).nota, "enVehiculo") igual(LN.Base.asignada(1), true)
    lejos() L.Auto.isNearBase = function(x) return x < 20 end L.Auto.baseAnchor = function() return { x = 5, y = 0, z = 0 } end J.coche(7, 10) marca(7, "grupo") igual(dar("volver", { 1 }).nota, nil, "ya esta en casa")
end)

prueba("volver en vehiculo: el elegido no sirve", function()
    for _, c in ipairs({ { { remolcado = {} }, "remolcado" }, { { roto = true }, "noArranca" }, { { carga = 0 }, "ocupado" }, { { litros = 1.5 }, "sinGasolinaIda" }, { { sinLlave = true }, "sinLlave" } }) do
        lejos() J.apuntado = J.coche(7, 10, c[1]) L.fichas[1].order = { kind = "follow" }
        local r = LN.Canal.pedir("volveren", { coche = 7, ids = { 1 } }) igual(r.ok, false) igual(r.motivo, c[2]) igual(L.fichas[1].order.kind, "follow", "no se va andando")
        local o = J.submenu(J.menuCoche(), LN.T("Vehiculo_Vuelta"))
        igual(o[1].nombre, "Ana Perez") igual(o[1].motivo, LN.T("Motivo_" .. c[2])) igual(#o, 2)
        marca(7, "grupo") r = dar("volver", { 1 }) igual(r.nota, "pie" .. c[2]) assert(LN.TO("RolNota_" .. r.nota), r.nota)
        J.coche(8, 20) marca(8, "grupo") igual(dar("volver", { 1 }).nota, "enVehiculo", "usa el otro")
    end
    lejos() J.coche(7, 10, { roto = true }) igual(dar("volver", { 1 }).nota, "piesinCocheCerca", "no pide marcar uno que no sirve")
    lejos() J.coche(7, 10, { plazas = 2, carga = 1 }) marca(7, "grupo") igual(dar("volver", { 1, 2 }).nota, "parteEnVehiculo", "la carga del acompanante solo quita una plaza")
    igual(LN.Canal.pedir("volveren", { coche = 99, ids = { 1 } }).motivo, "sinCoche")
end)

prueba("volver en vehiculo: con otro enganchado", function()
    local function par(detras) lejos() local b = J.coche(8, 5, detras) local a = J.coche(7, 10, { remolca = b }) b.datos.remolcado = a marca(7, "grupo") return a, b end
    local function sentar(a) J.sentar(1, a, 0) regreso() end
    local a, b = par({ llave = { tipo = "Base.CarKey", llave = 1008 } }) marca(8, "grupo") igual(dar("volver", { 1 }).nota, "enVehiculo") igual(#J.coches, 2, "sigue ahi hasta que arrancan")
    sentar(a) igual(#J.coches, 1) igual(#llamadas("conduce"), 1) igual(de(8).lleva, "Ana Perez") local r = LN.Regresos.abiertos()[1].viaje.remolque igual(r.datos.keyId, 1008)
    igual(r.datos.parts[2].items[1].keyId, 1008, "la llave del contacto va con el") r.datos.modelo = nil assert(LN.Canal.esSimple(r)) r.datos.modelo = b
    J.alejar(1, 70) J.finTrayecto(1, false, "the driver is gone") igual(#J.coches, 0) L.fichas[1].x = 998 J.aLaVista = true regreso()
    igual(#LN.Regresos.abiertos(), 0) igual(#LN.Estado.datos().coches, 2, "los dos esperan") igual(de(8).x, 1000) igual(de(7).x, 1000)
    J.aLaVista = nil local mundo = getCell getCell = function() return { getGridSquare = function(_, x, y) return J.casilla(x, y) end } end
    regreso() getCell = mundo igual(#J.coches, 2) igual(J.coches[1].x, 1000) igual(J.coches[2].x, 1000) regreso() igual(#J.coches, 2, "ninguno repetido") igual(#LN.Estado.datos().coches, 0)
    a = par() LN.Config.fijar("SalirSinConducir", false) dar("volver", { 1 }) sentar(a) a.x = 60 J.finTrayecto(1, false, "gave up") regreso() igual(#J.coches, 2, "si se atascan, queda junto al coche") igual(J.coches[2].x, 60)
    a = par() dar("volver", { 1 }) sentar(a) a.x = 40 dar("seguir", { 1 }) regreso() igual(#J.coches, 2, "con otra orden, tambien") igual(J.coches[2].x, 40)
    a = par() dar("volver", { 1 }) igual(#J.coches, 2) dar("seguir", { 1 }) regreso() igual(#J.coches, 2) igual(a:getVehicleTowing() ~= nil, true, "si no llegan a salir, sigue enganchado")
    par({ animales = { {} } }) igual(dar("volver", { 1 }).nota, "pieanimales")
    a, b = par() b.asientos[1] = {} igual(dar("volver", { 1 }).nota, "pieocupado")
    par() LN.Config.fijar("LlevarRemolque", false) igual(dar("volver", { 1 }).nota, "pieremolca")
    par() marca(8, "mio") igual(dar("volver", { 1 }).nota, "pieremolca", "el de atras es solo tuyo") igual(LN.Canal.pedir("volveren", { coche = 7, ids = { 1 } }).nota, "enVehiculo", "salvo que se lo pidas")
end)

local function enMundo(fn) local antes = getCell getCell = function() return { getGridSquare = function(_, x, y) return J.casilla(x, y) end } end local ok, e = pcall(fn) getCell, J.calle, J.aLaVista = antes, nil, nil assert(ok, e) end

prueba("volver en vehiculo: salir sin esperar", function()
    local function sale(vias) lejos() local v = J.coche(7, 10) marca(7, "grupo") J.vias = vias dar("volver", { 1, 2 }) J.sentar(1, v, 0) J.sentar(2, v, 1) regreso() J.vias = nil return v, LN.Regresos.abiertos()[1] end
    local v, s = sale({ { 100, -10, 8, 60 }, { 400, 0, 8, 8 } }) igual(#llamadas("conduce"), 1) igual(llamadas("conduce")[1][3], 106, "a la carretera cercana, no a 1000 casillas") igual(llamadas("conduce")[1][4], 0)
    regreso() igual(#llamadas("conduce"), 1) v.x = 60 regreso() igual(#llamadas("conduce"), 2, "antes de acabar, el tramo siguiente") igual(llamadas("conduce")[2][3], 1000, "sin carretera cerca, hasta el final")
    v.x = 70 for i = 1, 2 do L.Bodies.byId[i].getX = function() return 70 end end J.finTrayecto(1, true, "there") regreso() igual(s.viaje.fase, "subiendo", "si el tramo se acaba, siguen")
    v, s = sale() for _ = 1, 10 do regreso() end igual(#J.coches, 1) regreso() igual(#J.coches, 0, "no se mueven: salen sin conducir") igual(L.Bodies.byId[1], nil) igual(L.fichas[1].x, 80, "donde ya no se les ve") igual(L.fichas[2].convoyCar, 1)
    igual(#llamadas("halo"), 1) igual(L.fichas[1].order.kind, "chores") assert(LN.Canal.esSimple(LN.Canal.pedir("misiones"))) igual(de(7).minutos, 1)
    v, s = sale() J.aLaVista = true for _ = 1, 25 do regreso() end igual(#J.coches, 1, "si los ves, esperan mas") for _ = 1, 7 do regreso() end igual(#J.coches, 0)
    J.aLaVista = nil v, s = sale() v.x = 50 J.finTrayecto(1, false, "gave up") igual(#J.coches, 1) regreso() igual(#J.coches, 0, "atascados, tambien") igual(s.viaje.fase, "fuera")
    v, s = sale() v.datos.roto = true J.finTrayecto(1, false, "gave up") regreso() regreso() igual(#LN.Regresos.abiertos(), 0) igual(#J.coches, 1, "roto se queda") igual(#llamadas("halo"), 1, "y se avisa")
end)

prueba("volver en vehiculo: la zona se descarga antes", function()
    lejos() local v = J.coche(7, 10) marca(7, "grupo") dar("volver", { 1 }) J.sentar(1, v, 0) regreso()
    J.coches = {} J.alejar(1, 70) J.finTrayecto(1, false, "the car is gone") igual(LN.Regresos.abiertos()[1].viaje.fase, "fuera") igual(L.fichas[1].convoyCar, 1, "sigue en el vehiculo")
end)

prueba("volver en vehiculo: la velocidad", function()
    lejos() local v = J.coche(7, 10) marca(7, "grupo") dar("volver", { 1 }) J.sentar(1, v, 0) regreso() J.alejar(1, 200) J.finTrayecto(1, false, "the driver is gone")
    regreso(2000) L.fichas[1].x = 200 regreso(2000) igual(L.fichas[1].x, 216, "80 km/h menos los 50 de LOS, dos segundos") regreso(600000) igual(L.fichas[1].x, 257, "una pausa no cuenta")
    LN.Config.fijar("VelocidadViaje", 50) regreso(2000) igual(L.fichas[1].x, 257) L.fichas[1].x = 30 LN.Config.fijar("VelocidadViaje", 120) regreso(2000) igual(L.fichas[1].x, 30, "cerca de ti los lleva LOS")
end)

prueba("aparcar: el hueco entero", function()
    enMundo(function()
        lejos() local v = J.coche(7, 10) local function poner(veces, x, y) local d = {} L.Cars.capture(d, v) v:permanentlyRemove() for i = 1, veces do J.reloj = J.reloj + 2500 if LN.Puente.ponerCoche(d, x or 1000, y or 0) then return i end end end
        J.calle = function(x) return x >= 1010 and x <= 1016 end igual(poner(1), 1) assert(v.x >= 1011 and v.x <= 1015, v.x) assert(v.x < 1013 or v.x > 1013, "junto al borde")
        J.calle = function() return false end igual(poner(30), 11, "sin calle, espera y usa cualquier hueco") igual(v.x, 1000) LN.Config.fijar("AparcarEn", 2) igual(poner(1), 1) igual(v.x, 1000)
        local antes = J.casilla J.casilla = function(x, y) local q = antes(x, y) q.isFree = function() return not (x == 1001 and y == 1) end return q end igual(poner(1), 1) assert(v.x ~= 1000 or v.y ~= 0, "lo que hay en la punta tambien cuenta") J.casilla = antes
        LN.Config.fijar("AparcarEn", 1) J.calle = nil L.Auto.baseParts = nil local puesto = LN.Lugares.aparcar() puesto[1] = { x = 990, y = 5, z = 0 } igual(poner(1), 1) igual(v.x, 990) igual(v.y, 5)
        J.aLaVista = true igual(poner(30), nil, "nunca ante tus ojos") J.aLaVista = nil
        v.datos.techo = 0 igual(poner(1), 1) LN.Puente.enderezarRecientes(J.reloj + 5000) igual(v.datos.techo, 1, "si cae mal, se endereza")
        v.datos.techo = 0 igual(LN.Canal.pedir("vehiculo", { id = 7 }).volcado, true) igual(LN.Canal.pedir("enderezar", { id = 7 }), true) igual(LN.Canal.pedir("enderezar", { id = 7 }), false)
    end)
end)

prueba("aparcar: marcar el sitio", function()
    lejos() L.Auto.isNearBase = function(x) return x < 40 end local m = J.menu() local sq = J.casilla(5, 5)
    igual(LN.Canal.pedir("lugar", { cual = "aparcar", x = 5, y = 5, z = 0 }).ok, true) igual(LN.Canal.pedir("lugar", { cual = "aparcar", x = 6, y = 5, z = 0 }).motivo, "aparcamientoCerca")
    igual(LN.Canal.pedir("menulugar", { x = 5, y = 5, z = 0 }).aparcar, 1) igual(LN.Canal.pedir("base").lugares.aparcar[1].x, 5) igual(LN.Canal.pedir("quitarlugar", { cual = "aparcar", n = 1 }), true) igual(#LN.Lugares.aparcar(), 0)
end)

prueba("vehiculos: cerrados con la llave dentro", function()
    lejos() local v = J.coche(7, 10, { sinLlave = true, cerrada = true }) marca(7, "grupo") igual(v.puerta.cerrada, true, "la llave no esta") v.datos.enGuantera = {} LN.Vehiculos.abrir() igual(v.puerta.cerrada, false)
    local b, c = J.coche(8, 990, { cerrada = true, enGuantera = {} }), J.coche(9, 500, { cerrada = true, enGuantera = {} }) LN.Vehiculos.abrir() igual(b.puerta.cerrada, false, "en la base, sin marcar") igual(c.puerta.cerrada, true, "uno cualquiera, no")
    v.puerta.cerrada, v.puerta.rota = true, true local d = {} L.Cars.capture(d, v) v.puerta.rota = false d.modelo = v L.Cars.makeCar(d, J.casilla(20, 0), 20, 0, true) igual(v.puerta.cerrada, false, "vuelve abierto") igual(v.puerta.rota, true)
end)

prueba("vehiculos: lo que se conserva al guardarlos", function()
    lejos() local v = J.coche(7, 10, { sinLlave = true }) v.isHotwired = function() return true end v:getPartById("Battery").pieza.uso = 0.3
    local d = {} L.Cars.capture(d, v) igual(#(d.parts[2].items or {}), 0, "sin llave puesta no aparece ninguna") v:getPartById("Battery").pieza.uso = 0.9 v:getPartById("Engine").pieza = nil v:getPartById("GasTank").pieza.tipo = "Base.Otro"
    local antes = instanceItem instanceItem = function(t) return { tipo = t } end L.Cars.makeCar(d, J.casilla(20, 0), 20, 0, true) instanceItem = antes
    igual(v:getPartById("Battery").pieza.uso, 0.3) igual(v:getPartById("Engine").pieza.tipo, "Base.Engine") igual(v:getPartById("GasTank").pieza.tipo, "Base.GasTank") igual(v.motor[1], 50) igual(v.puente, true)
    for _, r in ipairs({ 0, 4, 10, 14, 37, 51, 100 }) do igual(math.floor(math.ceil(r * 2.7 + 0.01) * 0.37037), r, "mismo ruido") end igual(v.motor[2], 28)
    d = { key = "f1" } L.Cars.capture(d, v) igual(d.ln, nil, "los de otros grupos, como estaban")
    d = {} v = J.coche(8, 10) L.Cars.capture(d, v) igual(d.parts[2].items[1].keyId, 1008) igual(d.parts[2].items[1].type, "Base.CarKey")
    lejos() J.coche(7, 10, { sinLlave = true, enGuantera = {} }) marca(7, "grupo") igual(dar("volver", { 1 }).nota, "enVehiculo", "sabe buscar la llave dentro")
end)

prueba("menu del vehiculo", function()
    lejos() J.apuntado = J.coche(7, 10)
    local function menu() return J.submenu(J.menuCoche(), "De quién es") end
    local o, titulo = menu() igual(titulo, "De quién es: sin marcar") igual(o[1].marcada, false) o[1].elegir() o, titulo = menu() igual(o[1].marcada, true) igual(titulo, "De quién es: del grupo")
    o[4].elegir() o = menu() igual(o[4].marcada, true) igual(o[1].marcada, false) o[5].elegir() igual(de(7).gente, "Ana Perez, Beto Perez") menu()[4].elegir() menu()[5].elegir() igual(de(7).uso, nil)
    igual(#menu(), 3 + 4) o = J.submenu(J.menuCoche(), LN.T("Vehiculo_Vuelta")) igual(#o, 3) J.llamadas = {} o[2].elegir() igual(#llamadas("volante"), 1, "sin marcar, pero lo elegiste tu") igual(L.fichas[1].order.kind, "follow") igual(L.fichas[2].order.kind, "follow", "su orden de antes") igual(L.fichas[2].order.lnViaje, nil)
    J.apuntado = nil local m = J.menu() J.emitir("OnFillWorldObjectContextMenu", 0, m, {}, false) igual(#m.opciones, 0, "nada en el clic derecho")
end)

prueba("rueda del vehiculo: se abre con V, entra en lo nuestro y vuelve", function()
    lejos() J.apuntado = J.coche(7, 10) LN.UI.RuedaCoche.empezar() LN.UI.RuedaCoche.empezar() local r, yo = J.laRueda, J.jugador r:clear() r.visible = false
    yo.getPlayerNum = yo.getPlayerNum or function() return 0 end
    local function toca(texto) for _, s in ipairs(r.slices) do if string.find(string.gsub(s.texto, "\n", " "), texto, 1, true) then assert(s.icono, "sin icono: " .. s.texto) s.pulsar() return s end end error("no está: " .. texto) end
    ISVehicleMenu.showRadialMenu(yo) igual(r.visible, true) igual(#r.slices, 2, "una sola porción nuestra") ISVehicleMenu.showRadialMenu(yo) igual(r.visible, false, "al soltar se cierra")
    ISVehicleMenu.showRadialMenu(yo) toca("Los Nuestros") igual(r.visible, true) toca("De quién es") igual(#r.slices, 3 + 4 + 1) toca("Atrás") toca("De quién es") toca("Del grupo") igual(de(7).uso, "grupo") igual(r.visible, false)
    -- Más de las que caben: el resto, en otra, y se puede regresar hasta el principio.
    local muchas, hechas, origen = {}, 0, {} for i = 1, 23 do LN.UI.Rueda.opcion(muchas, "llave", "Cosa " .. i, i, function(d) hechas = d end) end LN.UI.Rueda.sub(origen, "llave", "Entrar").hijas = nil origen[1].hijas = muchas
    LN.UI.Rueda.abrir(origen) toca("Entrar") igual(#r.slices, 10) toca("Más") igual(#r.slices, 10) toca("Más") toca("Cosa 23") igual(hechas, 23) LN.UI.Rueda.abrir(origen) toca("Entrar") toca("Más") toca("Atrás") toca("Atrás") igual(#r.slices, 1)
    -- Lo que no se puede se ve con su motivo, y pulsarlo no hace nada.
    local no = {} hechas = 0 LN.UI.Rueda.opcion(no, "llave", "Cosa", 1, function(d) hechas = d end, "sinSoplete") LN.UI.Rueda.abrir(no) assert(string.find(r.slices[1].texto, "soplete", 1, true)) toca("Cosa") igual(hechas, 0) J.apuntado = nil r:clear()
end)

-- Basura de Aftermath --------------------------------------------------------------------

--- sucias: { "x,y" = trozos }.
local function conBasura(sucias)
    grupo() L.base = true
    RiotAftermath = { Tidy = {
        trash = function(sq) local t = {} for x = sq:getX() - 1, sq:getX() + 1 do for y = sq:getY() - 1, sq:getY() + 1 do for _ = 1, sucias[x .. "," .. y] or 0 do t[#t + 1] = { J.casilla(x, y), {} } end end end return t end,
        cleanUp = function(sq) for x = sq:getX() - 1, sq:getX() + 1 do for y = sq:getY() - 1, sq:getY() + 1 do sucias[x .. "," .. y] = nil end end end,
    } }
    RiotAftermathCleanUp = { new = function(_, _, sq) return { complete = function() RiotAftermath.Tidy.cleanUp(sq) end } end }
    L.eachSquare = function(_, f) for x = 0, 20 do for y = 0, 4 do f(J.casilla(x, y)) end end end
    LN.Puente.vigilarSuciedad()
    local ahora = 100000
    return function() for _ = 1, 12 do LN.Puente.buscarSuciedad(ahora) end ahora = ahora + 61000 J.reloj = math.max(J.reloj, ahora) end
end
local function limpia(id, br) return L.Auto.Jobs.step(id, L.Bodies.byId[id], br, L.fichas[id], "companion", nil, J.reloj, { setState = function() end }) end

prueba("basura de Aftermath: encontrarla y limpiarla", function()
    local sucias = { ["3,2"] = 4, ["4,2"] = 1, ["15,1"] = 2 } local buscar = conBasura(sucias)
    igual(LN.Puente.suciedad(), 0) LN.Puente.buscarSuciedad(100000) igual(LN.Puente.suciedad(), 0, "de a pocas casillas") buscar() igual(LN.Puente.suciedad(), 2, "lo que esta junto es un sitio")
    for id = 1, 2 do L.Bodies.byId[id].getZ, L.Bodies.byId[id].faceLocation = function() return 0 end, function() end end L.Bodies.equip = function(_, it) L.enMano = it end
    local br = {} L.deseos.bleach = { n = 1 } J.llamadas = {} limpia(1, br) igual(sucias["3,2"], nil, "sin lejia tambien") igual(L.deseos.bleach.n, 1, "sigue en la lista") igual(#llamadas("sangre"), 0) igual(LN.Puente.suciedad(), 1)
    L.deseos.bleach, L.hayLejia, L.manchas = nil, true, 3 limpia(1, br) igual(sucias["15,1"], 2, "la sangre va primero") igual(#llamadas("sangre"), 1) L.hayLejia, L.manchas = nil, nil
    L.crudos = { { hasTag = function(_, e) return e == ItemTag.CLEAR_ASHES end, isBroken = function() return false end, getModData = function(it) it.md = it.md or {} return it.md end, getContainer = function(it) return it.caja end } }
    local caja = J.bolsa("crate", L.crudos[1]) L.Storage.containers = function() return { { obj = {}, sq = J.casilla(3, 0), c = caja } } end
    igual(limpia(2, br), true, "antes, la escoba") igual(#caja.t, 0) limpia(2, br) igual(sucias["15,1"], nil) igual(L.enMano, L.crudos[1]) igual(L.crudos[1].md.LOS_Haul, true) igual(LN.Puente.suciedad(), 0)
    igual(limpia(1, br), false) L.crudos = nil
end)

prueba("basura de Aftermath: cuando no", function()
    local sucias = { ["3,2"] = 4 } local buscar = conBasura(sucias) buscar() igual(LN.Puente.suciedad(), 1)
    for id = 1, 2 do L.Bodies.byId[id].getZ, L.Bodies.byId[id].faceLocation = function() return 0 end, function() end end
    L.falla = true limpia(1, {}) igual(LN.Puente.suciedad(), 0, "si no se llega, se deja un rato") L.falla = nil J.reloj = J.reloj + 500000 igual(LN.Puente.suciedad(), 1)
    J.reloj = J.reloj + 11000 igual(LN.Canal.pedir("vistazo").pendiente.basura, 1) LN.Config.fijar("LimpiarSuciedad", false) igual(LN.Puente.suciedad(), nil) limpia(1, {}) igual(sucias["3,2"], 4)
    LN.Config.fijar("LimpiarSuciedad", true) RiotAftermath.Tidy.trash = nil igual(LN.Puente.suciedad(), nil, "si cambia, se desactiva") RiotAftermath, RiotAftermathCleanUp = nil, nil igual(LN.Puente.hayAftermath(), false)
    grupo() local antes = L.Clean.need LN.Puente.vigilarSuciedad() igual(L.Clean.need, antes, "sin el mod no se toca nada")
end)

-- Rendimiento ---------------------------------------------------------------------------

-- Instrucciones de Lua de fn(), en cientos. No depende del equipo, así que sirve de límite.
local function coste(fn)
    local n = 0
    alContar(function() n = n + 1 end, "", 100)
    fn()
    alContar()
    return n
end

-- Una vuelta tranquila del cerebro: si le toca ir por el carro, da el paso.
local function piensa(id, datos)
    J.reloj = J.reloj + 1000
    local br = L.Brain.state[id] or {} L.Brain.state[id] = br
    local c = { id = id, npc = L.Bodies.byId[id], br = br, rec = L.fichas[id], role = "companion", now = J.reloj }
    for k, v in pairs(datos or {}) do c[k] = v end
    local b = L.propias.carro
    return b.wants(c) and b.run(c) or false
end
local function poner(id, x) L.Bodies.byId[id].getX = function() return x end end

prueba("carros: ir por uno, llenarlo y soltarlo para pelear", function()
    conCarros() local o, it = J.carro(12, 0) J.carro(20, 0) J.carro(4, 0, "UC.Camilla") J.carro(5, 0, "UC.Mini") local n = L.Bodies.byId[1] local pistola = { es = "HandWeapon" } n.mano = pistola
    igual(piensa(1), false, "sin orden, nada") igual(dar("carro", { 1 }).ok, true) igual(it:getModData().lnCarro, 1, "el mas cercano que sirve para cargar") igual(L.fichas[1].order.kind, "follow", "sigue con lo suyo")
    J.llamadas = {} igual(piensa(1), true) igual(llamadas("camina")[1][4], "lnCarro") igual(llamadas("camina")[1][3], 12)
    poner(1, 11.5) igual(piensa(1), true) igual(LNC.enManos(n), it) igual(it.modo, "push", "delante de el") igual(n.guardada, pistola, "el arma, guardada") igual(#J.suelo, 3)
    igual(#L.Scavenge.bags(n), 1) igual(L.Scavenge.bags(n)[1], it.dentro, "para LOS es un bolso") igual(L.Scavenge.haulLoad(n), 10 + 30) igual(#L.Scavenge.bags(L.Bodies.byId[2]), 0)
    local lata = J.objeto("Base.TinnedBeans") lata.getContainer = function() return lata.caja end n:getInventory():AddItem(lata) n.carga = { lata }
    J.reloj = J.reloj + 4000 piensa(1) igual(lata.caja, it.dentro, "lo que recoge va al carro") igual(it.dibujado, 2, "se dibuja como este de lleno")
    igual(LN.Canal.pedir("panel", { ids = { 1 } }).ordenes.carro.actual, 1) igual(LN.Canal.pedir("equipo", { celdas = { "carro" } }).integrantes[1].activas.carro, true)
    poner(1, 15) local zombi = { d = 2 } J.pensar(1, zombi) igual(LNC.enManos(n), nil, "ante el peligro lo suelta") igual(#J.suelo, 4) igual(LN.Carros.de(1).x, 15, "y recuerda donde")
    L.Brain.state[1].peligro = true igual(piensa(1), false, "con zombis cerca no vuelve") L.Brain.state[1].peligro = nil J.reloj = J.reloj + 1000 igual(piensa(1), true) igual(LNC.enManos(n), it, "pasado el peligro, si")
    L.Bodies.equip(n, pistola) igual(LNC.enManos(n), nil, "si saca el arma, tambien lo suelta") igual(it.caja == n:getInventory() and n:getInventory():contains(it), false)
    igual(L.Movers.claimed(it), true, "nadie lo guarda en un armario") igual(L.Storage.typeOf(it), nil) igual(L.Movers.claimed(lata), false) igual(L.Storage.typeOf(lata), "dryfood")
end)

prueba("carros: dejarlo, perderlo y en la base", function()
    conCarros() local o, it = J.carro(3, 0) local n = L.Bodies.byId[1] dar("carro", { 1 }) piensa(1) igual(LNC.enManos(n), it)
    igual(dar("carro", { 1 }).ok, true) igual(LNC.enManos(n), nil, "otra vez la orden: lo deja") igual(LN.Carros.de(1), nil) igual(it:getModData().lnCarro, nil) igual(piensa(1), false)
    dar("carro", { 1 }) igual(dar("carro", { 2 }).texto, LN.T("Motivo_sinCarro"), "el de otro no se toca") J.suelo = {} J.llamadas = {} J.reloj = J.reloj + 1000 igual(piensa(1), false) igual(LN.Carros.de(1), nil) igual(#llamadas("dice"), 1, "si ya no esta, lo dice")
    o, it = J.carro(3, 0) dar("carro", { 1 }) piensa(1) igual(LNC.enManos(n), it) J.reloj = J.reloj + 4000 L.fichas[1].order = { kind = "chores" } L.Auto.isNearBase = function() return true end
    n.carga = { {} } piensa(1) igual(LNC.enManos(n), it, "en casa, primero lo vacia") n.carga = nil J.reloj = J.reloj + 4000 piensa(1) igual(LNC.enManos(n), nil) igual(LN.Carros.de(1) ~= nil, true, "sigue siendo suyo") igual(piensa(1), false, "alli no lo necesita")
    L.fichas[1].order = { kind = "guard" } J.reloj = J.reloj + 4000 igual(piensa(1), false, "de guardia no lo lleva") L.fichas[1].order = { kind = "scavenge" } J.reloj = J.reloj + 1000 igual(piensa(1), true)
    J.reloj = J.reloj + 4000 n.coche = {} piensa(1) igual(LNC.enManos(n), it, "en un vehiculo va con el") n.coche, n.mano, n.otra = nil, nil, nil J.reloj = J.reloj + 1000 piensa(1) igual(n:getInventory():contains(it), false, "encima pero no en las manos: al suelo")
    L.fichas[1].role = "survivor" LN.Carros.repasar() igual(LN.Carros.de(1), nil, "quien se va lo deja libre")
end)

prueba("carros: paredes, caidas y salidas", function()
    conCarros() local o, it = J.carro(3, 0) local n = L.Bodies.byId[1] dar("carro", { 1 }) J.edificio = function(x) return x < 3 and "casa" or nil end poner(1, 1) igual(piensa(1), false, "desde dentro no sale por el") J.edificio = nil
    J.reloj = J.reloj + 1000 poner(1, 2.2) J.pared = true for _ = 1, 3 do igual(piensa(1), true) end igual(piensa(1), false, "si no llega, lo intenta mas tarde") J.reloj = J.reloj + 61000 J.pared = nil igual(piensa(1), true) igual(LNC.enManos(n), it)
    for _ = 1, 5 do n.mano = nil J.reloj = J.reloj + 1000 piensa(1) J.reloj = J.reloj + 1000 piensa(1) end igual(LNC.enManos(n), nil, "se le cae sin parar: descansa de el") igual(piensa(1), false) J.reloj = J.reloj + 301000 igual(piensa(1), true)
    conCarros() J.carro(3, 0) L.Auto.isNearBase = function() return true end LN.Busqueda.poner("c:comida", 5) dar("buscarlista", { 1 }) igual(LN.Carros.de(1), nil, "por defecto no lo toman solos")
    LN.Config.fijar("CarroAlSalir", true) dar("esperar", { 1 }) dar("buscarlista", { 1 }) igual(LN.Carros.de(1).auto, true) n = L.Bodies.byId[1] igual(piensa(1), true, "lo toma al salir")
    J.reloj = J.reloj + 4000 L.fichas[1].order = { kind = "chores" } piensa(1) igual(LNC.enManos(n), nil) igual(LN.Carros.de(1), nil, "al volver queda para el siguiente")
    igual(dar("carro", { 3 }).ok, false, "lejos no hay carro que ver")
end)

prueba("carros: la tecla, el freno y el ruido", function()
    grupo() J.conManos(J.jugador) local j = J.jugador local bolsa = J.misCosas j.isClimbing, j.isSneaking, j.hasTimedActions = function() return false end, function() return j.agachado == true end, function() return j.ocupado == true end
    getPlayer, isGamePaused = function() return j end, function() return false end getCore().isKey = function(_, n, t) return n == "Interact" and t == 18 end
    local function mantener(ms, t) J.llamadas = {} J.emitir("OnKeyStartPressed", t or 18) for _ = 1, ms / 100 do J.reloj = J.reloj + 100 J.emitir("OnKeyKeepPressed", t or 18) end end
    local o, it = J.carro(1, 0) mantener(200) igual(#llamadas("toma"), 0, "un toque es del juego") mantener(1000, 30) igual(#llamadas("toma"), 0, "otra tecla") mantener(1000) igual(#llamadas("toma"), 1, "una vez aunque siga pulsada") igual(llamadas("toma")[1][2], "push") igual(LNC.enManos(j), it)
    mantener(1000) igual(#llamadas("deja"), 1) igual(LNC.enManos(j), nil) j.ocupado = true mantener(1000) igual(#llamadas("toma"), 0, "a mitad de otra cosa no") j.ocupado = nil
    J.pared = true mantener(1000) igual(#llamadas("toma"), 0) J.pared = nil SandboxVars.LosNuestrosCarros = { TeclaInteractuar = false } mantener(1000) igual(#llamadas("toma"), 0) SandboxVars.LosNuestrosCarros = nil J.suelo = {} mantener(1000) igual(#llamadas("toma"), 0)
    -- El freno se suma al de Unified Carts: p = (1 - m) * (2 + lleno).
    LNC.Rodar.instalar() local function freno() return (1 - UnifiedCarts.Speed.modifierFor(it, j)) * 2 end igual(math.floor(freno() * 100 + 0.5), 20) J.tierra = true igual(math.floor(freno() * 100 + 0.5), 50) J.freno = 0.65 igual(math.floor(freno() * 100 + 0.5), 80, "con un tope") J.tierra, J.freno = nil, nil
    local R = LNC.Rodar igual(R.alcance("andar", 0.5, false, false), 3) igual(R.alcance("correr", 0.5, false, false), 20) igual(R.alcance("esprintar", 1, false, false), 38) igual(R.alcance("correr", 0, true, true), 5)
    local x = 0 j.getX = function() return x end j.mano, j.otra = it, it local function anda(paso) J.llamadas = {} for _ = 1, 3 do J.reloj = J.reloj + 600 x = x + paso J.emitir("OnPlayerUpdate", j) R.alMover(j) end return llamadas("ruido") end
    anda(0) igual(#anda(0), 0, "quieto no suena") local r = anda(0.8) igual(#r, 3) igual(r[1][2], 2) igual(llamadas("suena")[1][2], "LNC_Rodar") r = anda(2) igual(r[2][2], 15, "corriendo, por la velocidad") igual(llamadas("suena")[1][2], "LNC_Traquetear") j.mano = nil igual(#anda(2), 0)
    j.otra, j.getX, j.getPrimaryHandItem = nil, function() return 0 end, function() return J.arma end
end)

prueba("carros: los ligeros, con una mano el jugador y con las dos los demás", function()
    grupo() J.conManos(J.jugador) local j, npc = J.jugador, J.conManos(LastOnesStanding.Bodies.byId[1]) j.isSneaking = function() return false end
    local o, it = J.carro(1, 0, "UC.Bolsa") UnifiedCarts.Client.worldTake(j, o) igual(j:getPrimaryHandItem(), nil, "la derecha queda libre") igual(LNC.enManos(j), it)
    -- En una mano el juego cuenta la mitad: p = (1 - m) * (2 + lleno) / 2.
    LNC.Rodar.instalar() J.tierra, J.freno = true, 0.9 igual(math.floor((1 - UnifiedCarts.Speed.modifierFor(it, j)) * 100 + 0.5), 40) J.tierra, J.freno = nil, nil
    LNC.Tecla.usar(j) igual(LNC.enManos(j), nil, "la tecla lo suelta") o = J.suelo[#J.suelo]
    igual(LNC.tomar(npc, o), it) igual(npc:getPrimaryHandItem(), it, "con las dos") igual(LNC.soltar(npc), true) igual(UnifiedCarts.bothHands[npc], nil)
end)

prueba("coste con doce personas", function()
    grupo() LN.Config.fijar("ReservasRecomendadas", true) for id = 5, 12 do J.persona(id, "P" .. id, id * 2, { sangra = true }) end
    LN.Misiones.empezar()
    LN.Marcas.vigilar(LN.Canal.pedir("ajustes")) LN.Marcas.dibujar()
    local todos, panel = {}, LN.Panel:new() for id = 1, 12 do todos[id] = id end
    -- Límites con holgura: al superarlos, algo que se repite sin parar se ha encarecido.
    local function limite(que, maximo, fn)
        fn()
        local n = coste(fn) if os.getenv('COSTE') then J.imprimir('COSTE ' .. que .. ' ' .. n .. ' de ' .. maximo) end
        if n > maximo then error(que .. ": " .. n .. " cientos de instrucciones, el limite es " .. maximo) end
    end
    -- Enhanced lo pide en cada paso de cada persona; se calcula cada dos segundos.
    LN.Config.fijar("RepartoEquilibrado", true) LN.Puente.equilibrarReparto() limite("reparto de tareas", 330, function() J.reloj = J.reloj + 3000 L.Auto.computeAutoMatrix() end) limite("reparto ya hecho", 2, function() L.Auto.computeAutoMatrix() end) LN.Config.fijar("RepartoEquilibrado", false)
    local function pide(nombre, maximo, d) limite(nombre, maximo, function() LN.Canal.pedir(nombre, d) end) end
    limite("iconos, en cada fotograma", 120, LN.Marcas.dibujar) limite("conducta, en cada pensamiento", 3, function() LN.Conducta.activa(1, { orden = "follow", distancia = 3 }) end)
    -- Notas y convoy: lo que se hace en cada instante casi nunca pasa de mirar el reloj.
    J.zombis = {} for i = 1, 300 do J.zombis[i] = { isDead = function() return false end, getX = function() return i % 60 end, getY = function() return i % 45 end, getSquare = function() return { isCanSee = function() return true end } end } end
    L.canSee, L.notOneOfTheDead = L.canSee or function() return true end, L.notOneOfTheDead or function() return false end
    LN.Notas.paso(J.jugador, J.reloj) limite("notas, en cada instante", 1, function() LN.Notas.paso(J.jugador, J.reloj) end) limite("notas, una vuelta con 300 zombis", 900, function() for _ = 1, 4 do J.reloj = J.reloj + 800 LN.Notas.paso(J.jugador, J.reloj) end end)
    -- Una red de 20 por 20 calles: lo que cuesta cruzarla entera, que en el juego se reparte entre muchos instantes.
    J.vias = {} for i = 0, 19 do J.vias[#J.vias + 1] = { i * 300, 0, 8, 5708 } J.vias[#J.vias + 1] = { 0, i * 300, 5708, 8 } end
    local function cruza() local b = LN.Red.plan(4, 4, 5704, 5704) while not LN.Red.paso(b, 1000) do end assert(b.puntos) end limite("camino por la red, entero", 550, cruza) J.vias = nil
    LN.Puente.vigilarConvoy(J.reloj) limite("convoy, en cada instante", 1, function() LN.Puente.vigilarConvoy(J.reloj) end) limite("convoy, dos veces por segundo", 15, function() J.reloj = J.reloj + 600 LN.Puente.vigilarConvoy(J.reloj) end) J.zombis = nil LN.Estado.datos().mapa.notas = {}
    -- "ajustes" crece con la lista: lo que se vigila es el coste de cada uno.
    pide("estados", 190) pide("resumen", 45) pide("ajustes", math.ceil(#LN.Config.LISTA * 0.7)) pide("panel", 445, { ids = todos, secciones = { mover = true } })
    pide("equipo", 400, { celdas = LN.UI.FilasEquipo.CELDAS }) pide("misiones", 25, { ids = todos }) pide("busqueda", 10)
    for parte, maximo in pairs({ estado = 25, gente = 115, reservas = 60, lugares = 25, obras = 25, peligro = 15, radio = 70 }) do pide("base", maximo, { parte = parte }) end
end)

prueba("almacen: pensar no rehace la lista de cajas en cada pregunta", function()
    base() local cajas = {} for i = 1, 30 do cajas[i] = J.mueble("crate", i, 0, 50) end J.deposito(L, cajas) LN.Puente.acelerarMarcas() local St, veces, n = L.Storage, 0, 0
    local de, tick, count, puesto = St.containers, L.Brain.tick, L.Supply.count, L.lnPensar St.containers = function() veces = veces + 1 return de() end
    L.lnPensar = nil L.Brain.tick = function(ahora, falla) for _ = 1, 40 do n = n + #St.containers() local t = St.looseBoxes() table.remove(t, 1) end igual(#St.looseBoxes(), 30, "cada uno tiene su lista") if falla then error("fallo de prueba", 0) end
        St.mark(cajas[1], 0, "ammo", true) igual(#St.containers(), 1, "una marca nueva se ve ya") return 7 end L.Supply.count = function() return #St.containers() + #St.containers() end
    local mia = St.containers LN.Puente.acelerarPensar() LN.Puente.acelerarPensar() igual(L.Brain.tick(1), 7) igual(veces, 2) igual(St.containers, mia, "fuera del fotograma, la de LOS")
    igual(pcall(L.Brain.tick, 1, true), false) igual(St.containers, mia, "tambien si falla") veces = 0 igual(L.Supply.count(), 2) igual(veces, 1)
    St.containers, L.Brain.tick, L.Supply.count, L.lnPensar = de, tick, count, puesto fueraBase()
end)

prueba("almacen: muchas cajas no frenan el juego", function()
    base() local cajas = {} for i = 1, 100 do cajas[i] = J.mueble("crate", i, 0, i <= 40 and 3 or 50) if i <= 40 then cajas[i].marca = { types = { clothing = true } } for _ = 1, 3 do cajas[i].c:AddItem(J.cosa("Base.Camisa", "clothing")) end end end
    J.deposito(L, cajas) local St, T, veces = L.Storage, L.Auto.Trunk, {}
    local function cuenta(nombre) local de = St[nombre] veces[nombre] = 0 St[nombre] = function(...) veces[nombre] = veces[nombre] + 1 return de(...) end end
    for _, n in ipairs({ "markOf", "looseBoxes", "boxOfMark" }) do cuenta(n) end
    local marcas = {} for i = 1, 40 do marcas[i] = { x = i, y = 0, z = 0 } end St.marks = function() return marcas end
    -- Como Enhanced: cada objeto busca sitio, y mira la marca de cada caja suelta.
    local pasos = 0 T.step = function() pasos = pasos + 1 for _ = 1, 50 do St.markedNearest(0, 0) for _, e in ipairs(St.looseBoxes()) do St.markOf(e.obj, 0) end end return true end
    LN.Almacen.empezar() for n in pairs(veces) do veces[n] = 0 end local br, rec = { trunkJob = {} }, { order = { kind = "chores" } } local function paso(cur) return T.step(1, L.Bodies.byId[1], br, rec, "companion", cur, J.reloj) end
    igual(paso(), true) igual(veces.looseBoxes, 1, "la lista, una vez por paso") igual(veces.markOf, 0, "donde no hay marcas no se busca") igual(St.markOf(cajas[1], 0), cajas[1].marca) igual(veces.markOf, 1)
    for _ = 1, 3 do J.reloj = J.reloj + 300 igual(paso({ tag = "chores" }), true) end igual(pasos, 1, "de camino no se recalcula") paso({ tag = "otra" }) igual(pasos, 2) paso() igual(pasos, 3, "al llegar, enseguida")
    J.reloj = J.reloj + 1600 paso({ tag = "chores" }) igual(pasos, 4) igual(St.markOf(cajas[90], 0), nil) marcas[41] = { x = 90, y = 0, z = 0 } St.mark(cajas[90], 0, "ammo", true) igual(St.markOf(cajas[90], 0).types.ammo, true, "lo recien marcado se ve ya")
    LN.Config.fijar("AlmacenOrdenado", false) veces.looseBoxes = 0 paso() igual(veces.looseBoxes, 1, "tambien sin ordenar") LN.Config.fijar("AlmacenOrdenado", true) fueraBase()
end)

prueba("almacen: la primera de una pila donde hubo otro mueble", function()
    base() local St = L.Storage local a, b, armario = J.mueble("crate", 5, 5), J.mueble("crate", 5, 5), J.mueble("wardrobe", 5, 5) J.deposito(L, {})
    local sq, enCasilla = J.casilla(5, 5), {} sq.getObjects = function() return J.lista(enCasilla) end for _, o in ipairs({ a, b, armario }) do o.getSquare = function() return sq end end
    -- Como LOS: por casilla y puesto, y solo vale si es del mismo tipo de mueble.
    local marcas = {} local function clave(o) for i, x in ipairs(enCasilla) do if x == o then return i == 1 and "5,5,0,0" or "5,5,0,0:" .. i end end end
    St.marks = function() return marcas end St.markOf = function(o) local m = marcas[clave(o)] return m and m.ctype == o.c:getType() and m or nil end
    St.boxOfMark = function(m) for _, o in ipairs(enCasilla) do if o.c:getType() == m.ctype then return o, o.c, sq end end end
    St.mark = function(o, _, tipo, si) local k = clave(o) marcas[k] = marcas[k] or { types = {}, x = 5, y = 5, z = 0, index = 0, ctype = o.c:getType() } marcas[k].types[tipo] = si or nil end
    local function vieja() marcas = { ["5,5,0,0"] = { types = { clothing = true }, x = 5, y = 5, z = 0, index = 0, ctype = "wardrobe", slot = 1 } } end
    enCasilla = { a, b } vieja() St.mark(a, 0, "ammo", true) igual(St.markOf(a, 0), nil, "asi falla LOS") vieja() LN.Almacen.empezar()
    St.mark(a, 0, "ammo", true) igual(St.markOf(a, 0).types.ammo, true) igual(St.markOf(a, 0).types.clothing, nil, "sin lo del mueble viejo") St.mark(b, 0, "tools", true) St.mark(a, 0, "ammo", false) igual(St.markOf(a, 0).types.ammo, nil) igual(St.markOf(b, 0).types.tools, true)
    enCasilla = { a, b, armario } vieja() St.mark(a, 0, "ammo", true) igual(St.markOf(a, 0).types.ammo, true) igual(St.markOf(armario, 0).types.clothing, true, "si el viejo sigue ahi conserva la suya") fueraBase()
end)

prueba("almacen: si un contenedor no se deja marcar usa otro", function()
    base() local llena, terca, otra = J.mueble("wardrobe", 1, 0, 3), J.mueble("crate", 2, 0, 90), J.mueble("crate", 3, 0, 50) llena.marca = { types = { clothing = true } } for _ = 1, 3 do llena.c:AddItem(J.cosa("Base.Camisa", "clothing")) end
    J.deposito(L, { llena, terca, otra }) local de = L.Storage.mark L.Storage.mark = function(o, ...) if o ~= terca then de(o, ...) end end LN.Almacen.empezar()
    local p = {} igual(LN.Puente.ampliar("clothing", p).x, 3) igual(terca.marca, nil) igual(otra.marca.types.clothing, true) fueraBase()
end)

prueba("solo se evaluan las secciones abiertas", function()
    grupo() local r = LN.Canal.pedir("panel", { ids = { 1 }, secciones = { mover = true } })
    igual(r.ordenes.seguir.ok, true) igual(r.ordenes.rolmedico.ok, false) igual(LN.Canal.pedir("panel", { ids = { 1 } }).ordenes.rolmedico.ok, true)
end)

prueba("rareza", function()
    grupo() ProceduralDistributions = { list = { a = { rolls = 4, items = { "NailsBox", 50, "Katana", 0.5, "Base.Hammer", 100, "Mod.Cosa", 40 }, junk = { rolls = 1, items = { "Katana", 1 } } }, b = { items = { "Hammer", 300 } }, vacia = {} } }
    for i = 1, 6 do ProceduralDistributions.list["n" .. i] = { rolls = 1, items = { "NailsBox", 50 } } end
    local P = LN.Puente P.medirRareza() igual(P.frecuencia("Base.Nails"), 1, "por su caja") igual(P.frecuencia("Base.Katana"), 0.02) igual(P.frecuencia("Base.NoSale"), 0.02)
    igual(P.frecuencia("Base.Hammer"), 100 / 300, "con tope por lista") igual(P.frecuencia("Mod.Cosa"), 50 / 300)
    J.objetos["Base.Katana"] = J.objetos["Base.Hammer"] LN.Busqueda.vaciar() LN.Busqueda.poner("t:Base.Katana", 1) LN.Busqueda.poner("t:Base.Nails", 1) LN.Busqueda.poner("c:comida", 1)
    local l = LN.Busqueda.ver().lista igual(l[1].rareza, "rarisimo") igual(l[2].rareza, nil) igual(l[3].rareza, nil) igual(LN.Busqueda.lista()[1].rareza, nil, "no se guarda")
    J.objetos["Base.Katana"], ProceduralDistributions = nil, nil P.medirRareza() igual(P.frecuencia("Base.Katana"), 1, "sin tablas no se inventa")
end)

prueba("guia", function()
    grupo() local g = LN.Canal.pedir("guia") igual(g.gente, true) igual(g.radio, false) igual(g.asignados, false)
    LN.Base.asignar(1, true) igual(LN.Canal.pedir("guia").asignados, true)
    local F, subs = LN.UI.FilasGuia, {} for _, s in ipairs(F.SUBS) do subs[s.id] = true end
    for _, m in ipairs(F.TEMAS) do
        igual(subs[m.sub], true, m.id) local _, texto = F.crear(m.sub, m.id, function() end) igual(#texto, m.frases + 1)
        assert(LN.TO("Guia_" .. m.id), m.id) assert(not LN.TO("Guia_" .. m.id .. "_" .. (m.frases + 1)), "sobra una frase en " .. m.id)
        for n = 1, m.frases do assert(LN.TO("Guia_" .. m.id .. "_" .. n), m.id .. n) end
    end
    for _, p in ipairs(F.PASOS) do assert(LN.TO("GuiaPaso_" .. p.id), p.id) assert(g[p.id] ~= nil, p.id) end
    local abierto, ido local t, texto = F.crear("panel", nil, function(m) abierto = m end, function(p) ido = p end)
    t[6].pulsar() igual(ido, "base/gente") t[8].pulsar() igual(abierto, "panel")
    assert(string.find(texto[2].nombre, "F7", 1, true), "sin elegir, el primero, y nombra la tecla") assert(string.find(t[2].nombre, "Bloq", 1, true))
end)

-- Knox Dominion -------------------------------------------------------------------------

local function knox(sin)
    local estado = { owners = { ["1"] = "player", ["2"] = "convicts" }, desks = { ["1"] = { stationed = { 2 }, x = 300, y = 0 } } }
    FactionWar = {
        PLAYER = "player", on = function() return J.sinComienzo ~= true end, state = function() return estado end, zoneAt = function(x) return x < 100 and 1 or x < 1000 and 2 or 3 end,
        zone = function(z) return { name = "Region" .. z } end, zoneName = function(n) return n end, ownerOf = function(z) return estado.owners[tostring(z)] end,
        ownerName = function(o) return o == "player" and "Los mios" or "The Convicts" end, isRebel = function() return false end, hostileToPlayer = function(o) return o == "convicts" end,
        unread = function() return J.mensajes or 0 end, openRadio = function(_, tab, _, lejos) table.insert(J.llamadas, { "mando", tab, lejos }) end,
        placeGenerator = function(_, d) table.insert(J.llamadas, { "knoxpone", d.x }) return {} end,
        releasePerson = function(id, rec) table.insert(J.llamadas, { "releva", id }) rec.fwLeaderOf = nil end,
    }
    if sin then FactionWar[sin] = nil end
end

prueba("knox: puestos", function()
    empezar() knox() L.fichas[1].fwLeaderOf = 1 L.fichas[4].fwTravel = { to = 1 }
    local r = LN.Canal.pedir("panel", { ids = { 1 } }) igual(r.integrantes[1].puesto, "lider") igual(r.integrantes[1].actividad, "Lidera Region1") igual(r.integrantes[2].puesto, "guardia")
    igual(dar("esperar", { 1 }).motivo, "enPuesto") igual(dar("esperar", { 4 }).motivo, "deEncargo") igual(dar("rolmedico", { 1 }).ok, true, "el rol si")
    LN.Config.fijar("RespetarPuestos", false) igual(dar("esperar", { 1 }).ok, true) igual(#llamadas("releva"), 1) igual(dar("esperar", { 4 }).motivo, "deEncargo", "de viaje no")
    L.fichas[1].order = { kind = "follow" } J.sinComienzo = true LN.Config.fijar("RespetarPuestos", true) igual(dar("esperar", { 2 }).ok, true, "partida sin su comienzo") J.sinComienzo = nil
    knox("zoneName") igual(dar("esperar", { 2 }).ok, true, "version distinta") igual(LN.Puente.regionEn(1, 1), nil) FactionWar = nil
end)

prueba("knox: regiones", function()
    empezar() LN.Misiones.empezar() igual(LN.Canal.pedir("misiones").region, nil) knox()
    local r = LN.Canal.pedir("misiones").region igual(r.nombre, "Region1") igual(r.trato, "tuya") igual(LN.Puente.regionEn(2000, 0).trato, "libre")
    L.oyen = { { key = "f9", dist = 3, owner = { id = 9 }, speaker = { fwFaction = "convicts" } } } igual(LN.Puente.contactosRadio(J.jugador)[1].nombre, "The Convicts") L.oyen = {}
    dar("mision", { 1 }) L.capa.rect = ZONA L.capa:recount() assert(string.find(L.capa.warn, "The Convicts")) L.capa.rect = { x1 = 1, x2 = 9, y1 = 1, y2 = 9 } L.capa.warn = nil L.capa:recount() igual(L.capa.warn, nil)
    FactionWar = nil
end)

prueba("radio: que le falta a cada uno y como se arregla", function()
    grupo() J.conRadio(nil) LN.Radio.empezar()
    local function ver() local v = LN.Canal.pedir("vistazo").radio local t = {} for _, p in ipairs(v.gente) do t[p.id] = p end return v, t end
    local function lleva(id) return L.Bodies.byId[id]:getInventory() end
    local v, g = ver() igual(v.mia.falta, "sin") igual(g[1].estado, "sin") igual(g[1].arreglo, "dar") igual(g[3].arreglo, nil, "lejos no se le puede dar") igual(v.total, 4)
    local mia = J.walkie({ canal = 90000, pila = 1 }) J.conRadio(mia)
    lleva(1):AddItem(J.walkie({ canal = 90000, pila = 0.8 })) lleva(2):AddItem(J.walkie({ canal = 95000, pila = 0.8 })) L.fichas[3].kit = { { radio = { twoWay = true, on = true, ch = 90000, range = 100, batteryPowered = true, battery = true, power = 1 } } }
    v, g = ver() igual(g[1], nil) igual(v.oyen, 1) igual(g[2].estado, "otroCanal") igual(g[2].arreglo, "canal") igual(g[3].estado, "fuera")
    igual(LN.Canal.pedir("radio", { que = "canal" }).ok, true) igual(L.canal, 90000)
    -- Pila: la suya, la tuya o ninguna. La gastada no se pierde.
    local w = J.walkie({ canal = 90000, pila = 0 }) lleva(2).t[1] = w v, g = ver() igual(g[2].estado, "sinPila") igual(LN.Canal.pedir("radio", { que = "pila", id = 2 }).ok, false)
    J.jugador:getInventory():AddItem(J.pila(0.9)) igual(LN.Canal.pedir("radio", { que = "pila", id = 2 }).ok, true) igual(w.d.pila, 0.9) igual(#lleva(2).t, 2, "guarda la gastada") igual(LN.Canal.pedir("radio", { que = "pila", id = 3 }).texto, "Acércate más")
    w.d.apagado = true v, g = ver() igual(g[2].arreglo, "encender") LN.Radio.repasar(J.jugador) igual(w.d.apagado, false, "la enciende por su cuenta") w.d.pila = 0.05 v, g = ver() igual(g[2].pila, 5) lleva(2):AddItem(J.pila(1)) LN.Radio.repasar(J.jugador) igual(w.d.pila, 1)
    -- Con linterna y la radio sin pila, del almacén toma la pila y no otra linterna.
    LN.Luz.empezar() lleva(2):AddItem(J.linterna(1)) w.d.pila = 0 local caja, nueva = J.bolsa("crate"), J.pila(1) caja:AddItem(J.linterna(1)) caja:AddItem(nueva)
    igual(L.Storage.needs(L.Bodies.byId[2]).lnLuz, 1) local toma = L.Storage.resupplyPicks(L.Bodies.byId[2], caja, { lnLuz = 1 }) igual(#toma, 1) igual(toma[1], nueva) w.d.pila = 1 igual(L.Storage.needs(L.Bodies.byId[2]), nil)
    LN.Config.fijar("RadioSola", false) w.d.apagado = true LN.Radio.repasar(J.jugador) igual(w.d.apagado, true) LN.Config.fijar("RadioSola", true)
    J.conRadio(nil) L.canal = nil
end)

prueba("radio: la emisora de la base y la mesa de Knox", function()
    base() LN.Radio.empezar() local mia = J.walkie({ canal = 90000, pila = 1, alcance = 5000 }) J.conRadio(mia)
    local aparato = J.emisora({ enchufe = true, luz = true, apagado = true, canal = 70000, alcance = 7500 }) L.objetos = { ["6,6"] = { J.emisora({ unaVia = true }), aparato } }
    L.eachSquare = function(_, f) for x = 0, 10 do for y = 0, 10 do if f(J.casilla(x, y)) then return end end end end
    local function e() LN.Puente.volverAMirar("emisora") LN.Radio.repasar(J.jugador) return LN.Canal.pedir("vistazo").radio.emisora end
    local v = e() igual(v.hay, true) igual(v.lista, false) igual(v.corriente, true) igual(L.Radio.companionRadio(1), nil)
    aparato.d.apagado = false igual(e().lista, true) local r = L.Radio.companionRadio(1) igual(r.channel, 90000, "en tu canal") igual(r.range, 7500) igual(L.Radio.companionRadio(3), nil, "fuera de la base no")
    L.canal = 80000 igual(L.Radio.companionRadio(1).channel, 80000, "o en el del grupo") L.canal = nil L.fichas[1].role = "survivor" igual(L.Radio.companionRadio(1), nil, "los ajenos no") L.fichas[1].role = "companion"
    -- Repite la señal: con walkies en el mismo canal, la distancia no cuenta.
    local lejos = J.walkie({ canal = 90000, pila = 1, alcance = 100 }) local n = J.cuerpo and nil local suya = L.Radio.companionRadio L.fichas[3].x = 9000 L.Radio.companionRadio = function(id) if id == 3 then return { channel = lejos:getDeviceData():getChannel(), range = 100 } end return suya(id) end
    igual((L.Radio.inContact(J.jugador, 3)), true, "por la emisora") igual(LN.Canal.pedir("vistazo").radio.emisora.nexo, true) lejos.d.canal = 1 igual((L.Radio.inContact(J.jugador, 3)), false, "otro canal") lejos.d.canal = 90000
    LN.Config.fijar("EmisoraNexo", false) igual((L.Radio.inContact(J.jugador, 3)), false) LN.Config.fijar("EmisoraNexo", true) L.Radio.companionRadio = suya
    -- Con corriente no usa pila; al irse la luz o retirarla, vuelve a ella.
    aparato.d.enchufe, aparato.d.pila, J.luz = false, nil, true igual(e().lista, true, "sin pila, con corriente") igual(aparato.d.enchufe, true) J.luz = nil aparato.d.pila = 0 igual(e().lista, false) igual(aparato.d.enchufe, false, "vuelve a la pila")
    J.luz = true e() J.emitir("OnObjectAboutToBeRemoved", aparato) igual(aparato.d.enchufe, false, "al retirarla también") LN.Config.fijar("EmisoraEnchufada", false) e() igual(aparato.d.enchufe, false) LN.Config.fijar("EmisoraEnchufada", true) J.luz, aparato.d.enchufe = nil, true
    aparato.d.apagado = true e() igual(LN.Canal.pedir("radio", { que = "emisora" }).ok, true) igual(e().lista, true, "se enciende con su botón")
    aparato.d.luz = false igual(e().lista, false) igual(L.Radio.companionRadio(1), nil) L.objetos = nil igual(e().hay, false)
    igual(LN.Canal.pedir("vistazo").radio.mando, nil) knox() J.mensajes = 3 local m = LN.Canal.pedir("vistazo").radio.mando igual(m.mensajes, 3) igual(m.puede, true) igual(L.Radio.companionRadio(4).range, 7500, "junto a la mesa")
    J.llamadas = {} igual(LN.Canal.pedir("radio", { que = "mando" }).ok, true) igual(llamadas("mando")[1][3], true) J.conRadio(nil) igual(LN.Canal.pedir("radio", { que = "mando" }).ok, false) FactionWar, J.mensajes = nil, nil
    fueraBase()
end)

prueba("radio: el canal de la base en el desplegable de cualquier radio", function()
    base() LN.Radio.empezar() LN.Estado.datos().radio.emisora = nil local function sintonizan() local t = {} for _, x in ipairs(J.llamadas) do if x[1] == "SetChannel" or x[1] == "canal" then t[#t + 1] = x[2] end end return t end
    -- Sin canal elegido lo dice en lugar de callarse; con él, se sintoniza sin saber el número.
    L.canal = nil local p = J.panelCanal({}, 90000) igual(p.comboBox.options[1], "Mi base: aún sin canal") J.llamadas = {} p:doTuneInButton() igual(#sintonizan(), 0)
    L.canal = 91200 p = J.panelCanal({ { "Policía", 90000 }, { "Otra", 95000 } }, 90000) igual(#p.comboBox.options, 3) igual(p.comboBox.options[3], "Mi base - 91.2 MHz") igual(p.comboBox.selected, 1, "la que suena sigue elegida")
    J.llamadas = {} p:doTuneInButton() igual(sintonizan()[1], 90000, "los del juego, como siempre") p:update() igual(p.editPresetButton.si, true)
    p.comboBox.selected = 3 p:update() igual(p.editPresetButton.si, false) igual(p.deletePresetButton.si, false) L.canal = 93400 J.llamadas = {} p:doTuneInButton() igual(sintonizan()[1], 93400, "el de ahora, aunque cambiara con la ventana abierta") igual(#p.presets, 2, "no se guarda nada en la radio")
    p.cerca = false J.llamadas = {} p:doTuneInButton() igual(#sintonizan(), 0, "si no llega, no")
    igual(J.panelCanal({ { "Otra", 95000 } }, 88000).comboBox.selected, 2, "en un canal sin guardar, ya queda elegida")
    L.canal = 120400 p = J.panelCanal({}, 90000, 88000, 108000) igual(p.comboBox.options[1], "Mi base: esta radio no llega a 120.4 MHz") J.llamadas = {} p:doTuneInButton() igual(#sintonizan(), 0)
    -- Sin canal del grupo vale el de la emisora, y el nombre es el que se le puso en Knox Dominion.
    L.canal = nil LN.Estado.datos().radio.emisora = { canal = 98600 } igual(LN.Canal.pedir("canalbase").canal, 98600) LN.Estado.datos().radio.emisora = nil
    FactionWar = { PLAYER = "player" } for _, r in ipairs(LN.CONTRATO_KNOX) do FactionWar[string.gsub(r, "FactionWar.", "")] = function() return true end end local e = {} FactionWar.state = function() return e end
    igual(LN.Canal.pedir("canalbase").nombre, "Mi base") e.playerName = "Los Halcones" igual(LN.Canal.pedir("canalbase").nombre, "Mi base, Los Halcones") FactionWar = nil
    fueraBase() L.base = nil igual(LN.Canal.pedir("canalbase"), nil) igual(#J.panelCanal({}, 90000).comboBox.options, 0, "sin base, la ventana del juego tal cual")
end)

prueba("ordenes: en toda la base sin acercarse ni radio", function()
    base() LN.Radio.empezar() J.conRadio(nil) L.radios = {} J.jugador.getX = function() return 1 end local function va(x) L.fichas[2].x = x L.Bodies.byId[2].getX = function() return x end end va(18) igual(LN.Puente.contacto(2, J.jugador), "voz") igual(dar("esperar", { 2 }).ok, true)
    igual(dar("intercambiar", { 2 }).motivo, "alLado", "para dar algo hay que ir") va(60) igual((LN.Puente.contacto(2, J.jugador)), nil, "fuera, no") va(18)
    LN.Config.fijar("OrdenesEnBase", false) igual((LN.Puente.contacto(2, J.jugador)), nil) LN.Config.fijar("OrdenesEnBase", true) L.fichas[2].lost = true igual((LN.Puente.contacto(2, J.jugador)), nil) L.fichas[2].lost = nil fueraBase()
end)

prueba("avisos: sin repetir y con historial", function()
    grupo() J.hora = 100 J.llamadas = {} for _ = 1, 3 do LN.Puente.anunciar("base", "hola") end igual(#llamadas("halo"), 1)
    LN.Puente.anunciar("base", "peligro", true) LN.Puente.anunciar("base", "peligro", true) igual(#llamadas("halo"), 3) local a = LN.Avisos.ver() igual(a[1].texto, "peligro") igual(a[1].n, 2) igual(a[2].n, 3)
    J.hora = 104 LN.Puente.anunciar("base", "hola") igual(#llamadas("halo"), 4, "pasadas las horas, si") LN.Config.fijar("AvisosRepetir", 0) LN.Puente.anunciar("base", "hola") igual(#llamadas("halo"), 5)
    for i = 1, 30 do LN.Puente.anunciar("base", "n" .. i) end igual(#LN.Avisos.ver(), 6) igual(#LN.Estado.datos().avisos, 30) LN.Config.fijar("AvisosRepetir", 3) J.hora = nil
end)

prueba("camas: por turnos y en pareja", function()
    base() L.fichas[1].shift, L.camas = "night", { { key = "a", sleeps = 1, ids = { 2 } } }
    igual(LN.Puente.repartirCamas(true), 1) igual(#L.camas[1].ids, 2, "el de noche usa la del de dia") igual(#LN.Puente.sinCama(), #L.grupo - 2, "nadie mas cabe")
    L.fichas[1].shift = nil LN.Puente.repartirCamas(true) igual(#L.camas[1].ids, 1, "si cambia el turno se separan")
    LN.Config.fijar("CamasCompartidas", false) L.camas[1].ids, L.fichas[1].shift = { 2 }, "night" igual(LN.Puente.repartirCamas(true), 0) LN.Config.fijar("CamasCompartidas", true) L.fichas[1].shift = nil
    L.fichas[1].partner, L.fichas[2].partner, L.camas = 2, 1, { { key = "a", sleeps = 1, ids = { 1 } }, { key = "b", sleeps = 2, ids = { 2 } } } LN.Puente.repartirCamas(true) igual(L.Beds.bedOf(1), "b") igual(L.Beds.bedOf(2), "b")
    L.camas = { { key = "a", sleeps = 1, ids = { 1 } }, { key = "c", sleeps = 1, ids = { 2 } }, { key = "d", sleeps = 2, ids = {} } } LN.Puente.repartirCamas(true) igual(L.Beds.bedOf(1), "d") igual(L.Beds.bedOf(2), "d") fueraBase()
end)

prueba("almacen: se desecha lo roto y lo que pasa del tope", function()
    base() local ropa = J.mueble("wardrobe", 3, 0, 99) for i = 1, 12 do ropa.c:AddItem(J.cosa("Base.Camisa", "clothing", 0.1, { es = "Clothing", estado = i })) end
    local rota, buena, suya = J.cosa("Base.Axe", "weapon", 0.1, { es = "HandWeapon", estado = 0 }), J.cosa("Base.Axe", "weapon", 0.1, { es = "HandWeapon" }), J.cosa("Base.Axe", "weapon", 0.1, { es = "HandWeapon", estado = 0, favorito = true })
    for _, it in ipairs({ rota, buena, suya }) do ropa.c:AddItem(it) end J.deposito(L, { ropa }) LN.Almacen.empezar() L.basura = L.basura or {}
    local function mira() LN.Puente.contador(10, LN.Config.valor("DesecharResto") and { ropa = LN.Config.valor("TopeRopa"), armas = LN.Config.valor("TopeArmas") } or nil)() local n = 0 for _, it in ipairs(ropa.c.t) do if L.Auto.isTrashItem(it) then n = n + 1 end end return n end
    igual(mira(), 3) igual(L.Auto.isTrashItem(ropa.c.t[1]), true, "la peor") igual(L.Auto.isTrashItem(ropa.c.t[12]), false) igual(L.Auto.isTrashItem(rota), true) igual(L.Auto.isTrashItem(suya), false, "la favorita se queda") igual(L.Auto.isTrashItem(buena), false)
    LN.Config.fijar("TopeRopa", 0) igual(mira(), 1) LN.Config.fijar("DesecharResto", false) igual(mira(), 0) LN.Config.fijar("DesecharResto", true) LN.Config.fijar("TopeRopa", 10) fueraBase()
end)

prueba("trapos: la ropa de tela que sobra se rasga", function()
    base() local function camisa(n, extra) local e = { es = "Clothing", estado = n, etiqueta = "tela" } for k, v in pairs(extra or {}) do e[k] = v end return J.cosa("Base.Camisa", "clothing", 0.1, e) end
    local ropa, cubo = J.mueble("wardrobe", 3, 0, 99), J.mueble("bin", 9, 0, 99) J.deposito(L, { ropa, cubo }) LN.Almacen.empezar() L.basura = L.basura or {} L.Auto.isNearBase = function() return true end
    for i = 1, 12 do ropa.c:AddItem(camisa(i)) end local rota, suya, cuero = camisa(0), camisa(0, { favorito = true }), J.cosa("Base.Chaqueta", "clothing", 0.1, { es = "Clothing", estado = 0 })
    for _, it in ipairs({ rota, suya, cuero }) do ropa.c:AddItem(it) end
    local function mira(n) LN.Puente.contador(10, { ropa = 10, armas = 10, trapos = n })() return #LN.Puente.paraTrapos() end
    igual(mira(0), 0) igual(L.Auto.isTrashItem(rota), true, "sin trapos que hacer, a la basura") igual(mira(40), 3, "la rota y las dos peores") igual(L.Auto.isTrashItem(rota), false) igual(L.Auto.isTrashItem(cuero), true, "el cuero no se rasga") igual(L.Auto.isTrashItem(suya), false) igual(mira(2), 2) mira(40)
    local npc, br, k = L.Bodies.byId[2], {}, L.propias.trapos L.Brain.state[2], L.fichas[2].order = br, { kind = "chores" } npc.getWornItems = function() return { contains = function() return false end } end
    local inv = npc:getInventory() local function hace() J.reloj = J.reloj + 31000 J.llamadas = {} local x = { id = 2, npc = npc, br = br, rec = L.fichas[2], role = "companion", now = J.reloj } local n = 0 while k.wants(x) and n < 20 do k.run(x) n = n + 1 end return #llamadas("rasga") end
    -- Con otra prenda suya encima no se arriesga: la receta podría rasgarla.
    local otra = camisa(5) inv:AddItem(otra) igual(hace(), 0) inv:Remove(otra)
    igual(hace(), 3) igual(#inv.t, 3) igual(inv.t[1]:getFullType(), "Base.RippedSheets") igual(inv.t[1]:getModData().LOS_Haul, true, "LOS los guarda") igual(#ropa.c.t, 12) igual(br.lnTrapos, nil) igual(hace(), 0, "no queda ninguna")
    -- Interrumpido una y otra vez, lo deja y la prenda vuelve al almacén. Si no llega, no la toma.
    for _, it in ipairs({ inv.t[3], inv.t[2], inv.t[1] }) do inv:Remove(it) end ropa.c:AddItem(camisa(0)) mira(40) L.corta = true hace() L.corta = nil igual(br.lnTrapos, nil) igual(inv.t[1]:getModData().LOS_Haul, true) inv:Remove(inv.t[1])
    ropa.c:AddItem(camisa(0)) mira(40) L.falla = true hace() L.falla = nil igual(#inv.t, 0) igual(br.lnTrapos, nil) igual(hace(), 0, "un rato sin insistir")
    -- Los trapos guardados cuentan.
    for _ = 1, 5 do ropa.c:AddItem(J.cosa("Base.RippedSheets", "medical", 0.1)) end igual(mira(5), 0) igual(mira(6), 1) fueraBase()
end)

prueba("basura: con el cubo lleno la queman", function()
    base() L.Auto.isNearBase = function() return true end J.fuego, J.hora = nil, (J.hora or 0) + 30
    local cubo, armario = J.mueble("bin", 9, 0, 10), J.mueble("crate", 3, 0, 99) J.deposito(L, { cubo, armario }) L.Storage.mark(cubo, 0, "trash", true) L.Storage.mark(armario, 0, "tools", true)
    LN.Estado.datos().quema = {} LN.Lugares.empezar() LN.Almacen.empezar() L.basura = { ["Base.Lata"] = true }
    local function lata(extra) return J.cosa("Base.Lata", "misc", 1, extra) end for _ = 1, 8 do cubo.c:AddItem(lata()) end
    local mia, tesoro, bolsa = lata({ favorito = true }), J.cosa("Base.Reloj", "misc", 0.5), lata({ es = "InventoryContainer", getInventory = function() return J.bolsa("x", {}) end }) for _, it in ipairs({ mia, tesoro, bolsa }) do cubo.c:AddItem(it) end
    local function manda() return LN.Puente.encargarQuema() end
    igual(manda(), "punto") LN.Canal.pedir("lugar", { cual = "quema", x = 30, y = 3, z = 0 }) igual(manda(), "material") L.falloSuelo = "spread" igual(manda(), "sitio") L.falloSuelo = nil
    local litros = 5 local gas, luz = J.cosa("Base.PetrolCan", "tools", 1, { getFluidContainer = function() return { contains = function(_, f) return f == Fluid.Petrol end, getAmount = function() return litros end, adjustAmount = function(_, n) litros = n end } end }), J.cosa("Base.Lighter", "tools", 0.1, { mechero = true })
    armario.c:AddItem(gas) igual(manda(), "material", "falta el mechero") armario.c:AddItem(luz) igual(manda(), "pronto")
    local npc, br, k = L.Bodies.byId[2], {}, L.propias.quemar L.Brain.state[2], L.fichas[2].order = br, { kind = "chores" } local inv = npc:getInventory()
    local function hace() J.reloj = J.reloj + 31000 J.llamadas = {} local x = { id = 2, npc = npc, br = br, rec = L.fichas[2], role = "companion", now = J.reloj } local n = 0 while k.wants(x) and n < 60 do k.run(x) J.reloj, x.now, n = J.reloj + 3000, J.reloj + 3000, n + 1 end return #llamadas("LNPrenderBasura") end
    J.noche = true igual(hace(), 0, "de noche no") J.noche = nil LN.Config.fijar("QuemarBasura", false) igual(hace(), 0) LN.Config.fijar("QuemarBasura", true)
    -- Caben 5 por viaje: con uno el cubo baja de la mitad.
    L.caben = 5 igual(hace(), 1) igual(J.fuego["30,3"], true) igual(#cubo.c.t, 6) igual(litros, 4.8) igual(luz.usos, 1) igual(br.lnQuemar, nil) igual(gas:getModData().LOS_Haul, true, "la gasolina vuelve al almacén") igual(#llamadas("dice"), 1)
    for _, it in ipairs({ mia, tesoro, bolsa }) do igual(cubo.c:contains(it), true, "no es basura") end igual(hace(), 0, "ya hay sitio")
    -- Varios viajes con la misma gasolina, esperando a que se apague el fuego.
    for _ = 1, 5 do cubo.c:AddItem(lata()) end for _, it in ipairs({ gas, luz }) do inv:Remove(it) armario.c:AddItem(it) end igual(manda(), "pronto") igual(hace(), 0, "aún arde") J.fuego = nil L.caben = 2 br.lnQuemarEn = nil
    local prende = IsoFireManager.StartFire IsoFireManager.StartFire = function() J.llamadas[#J.llamadas + 1] = { "fuego" } end igual(hace(), 3) IsoFireManager.StartFire = prende igual(#cubo.c.t, 5)
    -- Si lo interrumpen o hay gente al lado, no se pierde nada: la basura se devuelve.
    for _, corta in ipairs({ "corta", "estorba" }) do for _, it in ipairs({ gas, luz }) do inv:Remove(it) armario.c:Remove(it) armario.c:AddItem(it) end for _ = 1, 5 do cubo.c:AddItem(lata()) end L.caben, br.lnQuemarEn = 5, nil manda() J[corta] = true hace() J[corta] = nil igual(br.lnQuemar, nil) local n = 0 for _, it in ipairs(inv.t) do if it.tipo == "Base.Lata" then n = n + 1 igual(it:getModData().LOS_Haul, true) end end igual(n, 5) for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end end
    -- Lleno de cosas que no son basura.
    for i = #cubo.c.t, 1, -1 do if cubo.c.t[i].tipo == "Base.Lata" and cubo.c.t[i] ~= mia then cubo.c:Remove(cubo.c.t[i]) end end for _ = 1, 9 do cubo.c:AddItem(J.cosa("Base.Reloj", "misc", 1)) end igual(manda(), "ajeno")
    LN.Canal.pedir("reordenar") local f for _, x in ipairs(LN.Canal.pedir("base").orden.faltas) do if x.id == "cubolleno" then f = x end end igual(f.causa, "ajeno") igual(LN.Canal.pedir("resolver", { id = "cubolleno" }).texto, "Los cubos están llenos de cosas que no son basura. Sácalas o coloca otro cubo.")
    LN.Canal.pedir("quitarlugar", { cual = "quema", n = 1 }) L.caben, J.fuego = nil, nil fueraBase()
end)

prueba("accesos: a que no llegan y por que", function()
    base() L.Storage.inBase = function() return true end local armario = J.mueble("wardrobe", 3, 0, 99) armario.c.titulo = "Armario" J.deposito(L, { armario }) LN.Almacen.empezar()
    local npc, br, sq = L.Bodies.byId[2], {}, J.casilla(3, 0) L.Brain.state[2] = br
    local function falla() J.llamadas = {} L.Steps.noReach(npc, br, sq, 0, "x") return llamadas("dice")[1] and llamadas("dice")[1][3] end
    local function faltas() local t = {} for _, f in ipairs(LN.Canal.pedir("base").orden.faltas) do if f.id == "acceso" then t[#t + 1] = f end end return t end
    -- Sin causa a la vista, hace falta que pase dos veces.
    igual(falla(), nil) igual(br.apartado, sq, "LOS sigue apuntándolo") igual(#faltas(), 0) igual(falla(), "No llego a esto: Armario. Está sin camino.") igual(faltas()[1].causa, "camino") J.hora = (J.hora or 0) + 7 LN.Accesos.repasar() igual(#faltas(), 0, "se olvida")
    -- Un cuarto de 3 por 3 con una puerta.
    local puerta = { IsOpen = function(p) return p.abierta end, isBarricaded = function(p) return p.tablas end, isLocked = function(p) return p.llave end, isLockedByKey = function() return false end, llave = true }
    local function dentro(x, y) return x >= 2 and x <= 4 and y >= -1 and y <= 1 end J.tapadas = dentro
    J.pared = function(a, b, c, d) return dentro(a, b) ~= dentro(c, d) end local hueco = true J.puerta = function(a, b, c, d) return hueco and (a == 4 and b == 1 and c == 5 and d == 1) and puerta or nil end
    igual(falla(), "No llego a esto: Armario. Está cerrado con llave.") igual(falla(), nil, "no lo repite") local f = faltas()[1] igual(f.causa, "llave") igual(f.lugar.x, 4, "se señala la puerta") igual(f.lugar.y, 1) igual(f.dato, "Armario")
    puerta.tablas = true LN.Accesos.repasar() igual(faltas()[1].causa, "tapiada") hueco = false LN.Accesos.repasar() igual(faltas()[1].causa, "muebles") hueco, puerta.abierta = true, true LN.Accesos.repasar() igual(#faltas(), 0, "abierta, se quita")
    -- Lo que nadie puede abrir se ve sin que lo intenten.
    local de = L.Scavenge.standingSquare L.Scavenge.standingSquare = function() return nil end LN.Accesos.mirador()() igual(faltas()[1].causa, "tapado") L.Scavenge.standingSquare = de J.pared, J.puerta, J.tapadas = nil, nil, nil LN.Accesos.repasar() igual(#faltas(), 0)
    -- Al ir por comida: solo cuenta si no llegó, no si ya no estaba.
    J.hora = J.hora + 7 local job = { container = armario.c, object = armario } local function va(r) br.resupplyJob, br.resupplyAvoid = job, {} job.refused = r L.alAbastecer = function() br.resupplyJob = nil br.resupplyAvoid[job.container] = 1 end L.Objectives.resupply(2, npc, br, L.fichas[2], "companion", nil, 0, L.Brain.ctx) L.alAbastecer = nil end
    va("none") va("none") igual(#faltas(), 0) va() va() igual(#faltas(), 1)
    LN.Config.fijar("AvisarAcceso", false) LN.Accesos.repasar() igual(#faltas(), 0) va() va() igual(#faltas(), 0) LN.Config.fijar("AvisarAcceso", true) L.alAbastecer = nil fueraBase()
end)

prueba("grupos guardados", function()
    empezar()
    igual(LN.Canal.pedir("agrupar", { nombre = "Alpha", ids = { 1, 2 } }), true) igual(#LN.Canal.pedir("misiones").grupos[1].ids, 2)
    LN.Canal.pedir("agrupar", { nombre = "Alpha", ids = { 1 } }) igual(#LN.Canal.pedir("misiones").grupos[1].ids, 1, "si ya estaba, sale")
    igual(LN.Canal.pedir("agrupar", { nombre = "Alpha", ids = {} }), false)
    LN.Canal.pedir("nuevogrupo", { ids = { 3, 4 } }) LN.Canal.pedir("nuevogrupo", { ids = {} }) local g = LN.Canal.pedir("misiones").grupos
    igual(g[3].nombre, "Grupo 1") igual(#g[3].ids, 2) igual(g[4].nombre, "Grupo 2")
end)

prueba("zona en el mapa del juego", function()
    mision({ 1 }) L.capa:onSend() LN.Mapa.empezar() LN.Mapa.empezar()
    local lineas = 0
    local m = ISWorldMap:new(0, 0, 800, 600)
    m.mapAPI = { worldToUIX = function(_, x) return x end, worldToUIY = function(_, _, y) return y end }
    m.javaObject = { DrawLine = function() lineas = lineas + 1 end }
    J.reloj = J.reloj + 2000 m:render() igual(lineas, 4)
    LN.Config.fijar("MisionesEnMapa", false) J.reloj = J.reloj + 2000 m:render() igual(lineas, 4)
end)

prueba("riesgo de la pestana", function()
    encuentro()
    local function r() return LN.Canal.pedir("resumen") end
    igual(r().riesgo, "critico", "armados y cerca, o mas que nosotros") igual(r().causa, "gente")
    L.Bodies.byId = {}
    igual(r().riesgo, "nadie") igual(r().cuantos, 0)
    J.persiguen = 2 igual(r().riesgo, "atencion") J.persiguen = 6 igual(r().riesgo, "peligro") J.encima = 4 igual(r().riesgo, "critico") igual(r().causa, "zombis")
    LN.Config.fijar("PestanaZombis", false) igual(r().riesgo, "nadie") J.persiguen, J.encima = nil, nil
    local g = { presentes = { 1, 2 }, rendidos = 0, armados = 0, distancia = 25 }
    igual(LN.Encuentros.riesgoGente(g, "hostil", 3), 4) igual(LN.Encuentros.riesgoGente(g, "hostil", 1), 5) igual(LN.Encuentros.riesgoGente(g, "tregua", 1), 3)
    g.rendidos = 2 igual(LN.Encuentros.riesgoGente(g, "hostil", 1), 3)
    igual(LN.Encuentros.riesgoGente(g, "calma", 1), 2) g.nivel = "wary" igual(LN.Encuentros.riesgoGente(g, "calma", 1), 3)
end)

prueba("iconos de estado", function()
    grupo()
    J.persona(5, "Eva", 6, { mordida = true, habla = true })
    L.armas[5] = { isRanged = function() return true end, carga = "dry" }
    local function de(id) local s = {} for _, e in ipairs(LN.Canal.pedir("estados")[tostring(id)] or {}) do s[#s + 1] = e.icono end return table.concat(s, " ") end
    igual(de(1), "conductadefender") igual(de(2), "sangra conductadefender") igual(de(3), "") igual(de(5), "mordida sinmunicion conductadefender")
    LN.Config.fijar("IconosUmbral", 20) igual(de(1), "hambre conductadefender", "el cansancio espera a 60")
    LN.Config.fijar("IconosHeridas", false) LN.Config.fijar("IconosArmas", false) LN.Config.fijar("IconosConducta", false) igual(de(5), "hambre")
    igual(#LN.Canal.pedir("posiciones"), 3, "solo los cercanos")
    LN.Marcas.vigilar({ Iconos = true, IconosTamano = 150 })
    local n = 0 J.trazo = function(t) if t == "imagen" then n = n + 1 end end
    J.reloj = J.reloj + 2000 LN.Marcas.dibujar() J.trazo = nil igual(n, 3)
    LN.Config.fijar("Iconos", false) J.reloj = J.reloj + 2000 J.pintado = {} LN.Marcas.dibujar() igual(next(LN.Canal.pedir("estados")), nil)
end)

local function filaCon(lista, texto)
    local p = LN.Panel.instancia
    for _, l in ipairs({ lista, lista == p.listaOrdenes and p.columna.visible and p.columna or nil }) do
        for _, f in ipairs(l.itemPool) do
            if f.visible and f.dato and (f.dato.nombre == texto or (f.dato.persona and f.dato.persona.nombre == texto)) then return f end
        end
    end
    error("no hay fila " .. texto, 2)
end
local function clic(f, x) f:onMouseDown(x or f.width / 2, 5) f:onMouseUp(x or f.width / 2, 5) end

local function boton(p, id) for _, b in ipairs(p.botones) do if b.pagina.id == id then return b end end end

prueba("panel: abrir, elegir y ordenar", function()
    grupo()
    J.emitir("OnGameStart") J.emitir("OnTick")
    J.emitir("OnKeyPressed", 65)
    local p = LN.Panel.instancia
    assert(p and p.visible, "la tecla abre el panel")
    J.pintar(p) igual(J.recortes, 0, "recortes sin cerrar")
    igual(p.pagina.id, "equipo") local F = filaCon(p.tabla, "Ana Perez")
    local function celda(f, n) local g = p.tabla.width - LN.Tema.barra igual(f.width, g) for x = 1, g do J.mx, J.my = f:getAbsoluteX() + x, f:getAbsoluteY() + 5 f:render() if f.dato.globo == n then return x + 3 end end error("no hay celda " .. n) end
    J.llamadas = {} clic(F, celda(F, "Espera aquí")) igual(#llamadas("give"), 1) igual(L.fichas[1].order.kind, "wait") igual(F.dato.activas.esperar, true)
    F = filaCon(p.tabla, "Todos") J.llamadas = {} clic(F, celda(F, "Sígueme")) igual(#llamadas("give") + #llamadas("radio"), 3, "la fila de todos")
    clic(F, celda(F, "Busca lo de la lista")) igual(p.pagina.id, "busqueda", "sin lista, lleva a elegirla") p:irA("equipo") J.pintar(p) igual(J.recortes, 0)
    clic(filaCon(p.tabla, "Beto Perez"), 5) igual(p.pagina.id, "ordenes", "el nombre abre sus ordenes") igual(p:idsElegidos()[1], 2) igual(boton(p, "equipo").activo, true) J.mx, J.my = 0, 0
    LN.Puente.repartirSolo() p:irA("equipo") F = filaCon(p.tabla, "Ana Perez") J.pintar(p)
    local function nombre(f, trozo) for x = 1, f.width do J.mx, J.my = f:getAbsoluteX() + x, f:getAbsoluteY() + 5 f:render() if string.find(f.dato.globo or "", trozo, 1, true) then return x + 3 end end error("no hay celda " .. trozo) end
    F:onRightMouseUp(nombre(F, "Cocina y agua")) igual(prioridad(1, "food"), 1) F = filaCon(p.tabla, "Ana Perez") F:onRightMouseUp(nombre(F, "Cocina y agua")) igual(prioridad(1, "food"), 2)
    F = filaCon(p.tabla, "Ana Perez") clic(F, nombre(F, "Ante los zombis")) igual(LN.Conducta.de(1), "libre")
    F = filaCon(p.tabla, "Caro Perez") igual(F.dato.detalle, "Lejos y sin radio que funcione", "dice por que no responde") assert(string.find(F.dato.explica, "Dale una radio", 1, true))
    clic(F, nombre(F, "Inventario")) igual(p.pagina.id, "inventario") J.pintar(p) clic(filaCon(p.listaOrdenes, "Volver al equipo")) igual(p.pagina.id, "equipo")
    clic(filaCon(p.tabla, "Repartir el trabajo solo")) igual(prioridad(1, "food"), nil) p:irA("ordenes") J.mx, J.my = 0, 0
    p:elegirTodos() J.pintar(p)
    igual(#p:idsElegidos(), 4) igual(p:cabeceraOrdenes(), "Órdenes para todos (4)")
    clic(filaCon(p.lista, "Beto Perez")) igual(#p:idsElegidos(), 1) igual(p:idsElegidos()[1], 2)
    clic(filaCon(p.lista, "Ana Perez"), 5) igual(#p:idsElegidos(), 2, "la casilla suma")
    J.llamadas = {} clic(filaCon(p.listaOrdenes, "Espera aquí")) igual(#llamadas("give"), 2)
    assert(string.find(p.mensaje, "orden recibida", 1, true), p.mensaje)
    clic(filaCon(p.lista, "Caro Perez"))
    J.llamadas = {} clic(filaCon(p.listaOrdenes, "Sígueme")) igual(#J.llamadas, 0) assert(string.find(p.mensaje, "sin radio", 1, true), p.mensaje)
    J.pintar(p)
end)

prueba("panel: secciones, ajustes y tamano", function()
    local p = LN.Panel.instancia
    local function pestana(id) for _, b in ipairs(p.pestanas) do if b.visible and b.sub.id == id then return b end end error("no hay subpestana " .. id, 2) end
    clic(pestana("rol")) igual(p:sub(), "rol") igual(pestana("rol").activo, true) igual(#p.listaOrdenes.dataSource > 2, true) p:irA("equipo") igual(#p.pestanas > 20, true) p:irA("ordenes") igual(p:sub(), "rol", "recuerda la ultima")
    clic(boton(p, "ajustes")) igual(p.pagina.id, "ajustes") igual(p.lista.visible, false) igual(p.columna.visible, true) p:setHeight(900) J.pintar(p)
    -- Lo que no cabe en una columna sigue en la otra, y no se pierde ni se repite nada.
    for _, s in ipairs(LN.UI.FilasAjustes.SUBS) do
        clic(pestana(s.id)) local todo = LN.UI.FilasAjustes.crear(s.id, function() end) local n, partido = #p.listaOrdenes.dataSource + #p.columna.dataSource, false for _, d in ipairs(todo) do local a = p.columna.dataSource[1] if a and a.dibujar == LN.UI.Filas.titulo and a.nombre == d.nombre and #p.listaOrdenes.dataSource > 0 then for _, x in ipairs(p.listaOrdenes.dataSource) do if x.nombre == a.nombre then partido = true end end end end igual(n, #todo + (partido and 1 or 0), s.id)
    end
    local de = {} for _, s in ipairs(LN.UI.FilasAjustes.SUBS) do for _, g in ipairs(s.grupos) do igual(de[g], nil, g) de[g] = true end end for _, d in ipairs(LN.Config.LISTA) do assert(de[d.grupo], "sin subpestana: " .. d.grupo) end
    clic(pestana("panel"))
    local f = filaCon(p.listaOrdenes, "Opacidad del panel")
    clic(f, f.width - 10) igual(LN.Config.valor("Opacidad"), 95) J.pintar(p)
    p:irA("ajustes/gente") clic(filaCon(p.listaOrdenes, "Que conteste solo uno")) igual(LN.Config.valor("UnaVoz"), false)
    p:setWidth(700) p:setHeight(1000) J.pintar(p) igual(p.anchoVisto, 700)
    p:irA("ordenes") p:setWidth(p.minimumWidth) p:setHeight(p.minimumHeight) J.pintar(p)
    p:onMouseDoubleClick(50, 5) igual(p.isCollapsed, true, "doble clic en el titulo") igual(p.altoMaximo, p:titleBarHeight()) J.pintar(p)
    p:onMouseDoubleClick(50, 5) igual(p.isCollapsed, false) igual(p.altoMaximo, nil) p:onMouseDoubleClick(50, 200) igual(p.isCollapsed, false)
    igual(p.keepOnScreen, false) p:setX(-5000) igual(p.x < 0 and p.x + p.width > 50, true, "queda un trozo a mano") p:setX(5000) igual(p.x < 1920 and p.x + p.width > 1920, true) p:setY(-50) igual(p.y, 0) p:setX(100)
    for _, t in ipairs(J.lista and { true } or {}) do J.reloj = J.reloj + 5000 J.pintar(p) end
    for _, s in ipairs(LN.Catalogo.SECCIONES) do p:irA("ordenes/" .. s.id) J.pintar(p) end p:irA("ordenes/mover")
    p:setHeight(3000) p:actualizar() J.pintar(p)
    igual(J.recortes, 0)
    LN.Panel.alternar() igual(p.visible, false) LN.Panel.alternar() igual(p.visible, true)
end)

prueba("panel: pagina de busqueda", function()
    grupo()
    local p = LN.Panel.instancia
    p.elegidos = nil p:setHeight(3000) clic(boton(p, "busqueda")) p:irA("busqueda/lista") J.pintar(p) clic(filaCon(p.listaOrdenes, "Añadir algo a la lista")) igual(p:sub(), "anadir")
    clic(filaCon(p.listaOrdenes, "Comida")) igual(LN.Busqueda.lista()[1].clave, "c:comida")
    local f = filaCon(p.columna, "Comida") clic(f, f.width - 10) igual(LN.Busqueda.lista()[1].cantidad, 1)
    p.buscador.escrito = "CAÑA" J.pintar(p) igual(#p.listaOrdenes.dataSource, 1)
    clic(filaCon(p.listaOrdenes, "Caña de pescar")) igual(LN.Busqueda.lista()[2].clave, "t:Base.Cana")
    igual(#LN.UI.Buscador.buscar("clavos"), 2, "los ocultos no salen") igual(LN.UI.Buscador.buscar("clavos")[1].tipo, "Base.Nails")
    p.buscador.escrito = "zzz" J.pintar(p) p.buscador.escrito = "" J.pintar(p)
    clic(filaCon(p.listaOrdenes, "Comida"), 5) igual(#LN.Busqueda.lista(), 1)
    clic(filaCon(p.columna, "Elegir quién va")) igual(p:sub(), "lista") igual(p.lista.visible, true) clic(filaCon(p.listaOrdenes, "Busca lo de la lista")) igual(LN.Salidas.deQuien(1) ~= nil, true) J.pintar(p) p:irA("busqueda/fuera") assert(#p.listaOrdenes.dataSource > 1) p:irA("busqueda/anadir") p.buscador.foco = true
    p:setWidth(p.minimumWidth) J.pintar(p) p:irA("ordenes") igual(p.buscador.foco, false) igual(p.buscador.visible, false)
    igual(J.recortes, 0) local pasos = LN.UI.FilasBusqueda.paso igual(pasos(0, -1), 0) igual(pasos(8, 1), 10) igual(pasos(500, 1), 500)
end)

prueba("panel: pagina de la base", function()
    base("Base.TinnedBeans")
    local p = LN.Panel.instancia
    p.elegidos, p.cerradas = nil, {} J.reloj = J.reloj + 11000 p:setHeight(3000) p:actualizar()
    local sitios = {} for _, b in ipairs(p.botones) do if b.pagina.subs then for _, s in ipairs(b.pagina.subs) do sitios[#sitios + 1] = { pagina = b.pagina, a = b.pagina.id .. "/" .. s.id } end else sitios[#sitios + 1] = { pagina = b.pagina, a = b.pagina.id } end end
    for _, b in ipairs(sitios) do p:irA(b.a) J.pintar(p) local l = b.pagina.tabla and p.tabla or p.listaOrdenes assert(#l.dataSource > 0, "vacia: " .. b.a) igual(l.itemPool[1].dato, l.dataSource[1], "al cambiar de pagina se ve la nueva")
        local dentro, U = false, LN.UI.Filas
        for _, d in ipairs(l.dataSource) do
            if d.dibujar == U.seccion or d.dibujar == U.titulo then dentro = true igual(d.nivel, 0) else igual(d.nivel > 0, dentro, "lo que va tras una cabecera se sangra: " .. b.pagina.id) end
        end
    end
    clic(boton(p, "base")) p:irA("ordenes/asignacion") J.pintar(p)
    clic(filaCon(p.listaOrdenes, "Asignar a la base")) igual(LN.Base.asignada(1), true)
    p:irA("base/reservas") clic(filaCon(p.listaOrdenes, "Tipos sin mínimo")) local f = filaCon(p.listaOrdenes, "Comida") clic(f, f.width - 10) igual(LN.Estado.datos().base.reservas.comida, 1)
    p:irA("base/gente") clic(filaCon(p.listaOrdenes, "Trabajo automático")) igual(L.automatico, true)
    p:irA("equipo") f = filaCon(p.tabla, "Radio") clic(f, f.width - 10) igual(p.pagina.id, "base") igual(p:sub(), "radio") clic(filaCon(p.listaOrdenes, "Tu radio")) p:irA("base/lugares")
    J.coche(7, 10) J.alarma() p:actualizar() J.pintar(p) clic(filaCon(p.listaOrdenes, "Van: 0 objetos")) igual(LN.Canal.pedir("base").coches[1].marcado, false) p:irA("base/gente")
    clic(filaCon(p.listaOrdenes, "Terminar la alarma de la base")) igual(L.datos.losAutoRally, nil)
    L.fichas[2].order = { kind = "follow" } p:actualizar() clic(filaCon(p.listaOrdenes, "Beto Perez")) igual(L.fichas[2].order.kind, "chores", "con un clic se pone a trabajar")
    p:irA("base/peligro") f = filaCon(p.listaOrdenes, "Si llega una horda") clic(f, f.width - 10) igual(LN.Config.valor("PlanHorda"), 2)
    p:irA("base/lugares") clic(filaCon(p.listaOrdenes, "Puntos de quema")) igual(p.visible, false, "se aparta para marcar") J.raton(6, 0) J.raton(6, 0, true) J.raton(6, 0) igual(#LN.Lugares.quema(), 1) LN.UI.Marcador.terminar() igual(p.visible, true) J.llamadas = {} clic(filaCon(p.listaOrdenes, "Punto 1"), 60) igual(#LN.Lugares.quema(), 1, "la fila lo senala") igual(#llamadas("halo"), 1) f = filaCon(p.listaOrdenes, "Punto 1") clic(f, f.width - 10) igual(#LN.Lugares.quema(), 0)
    p:irA("base/peligro") clic(filaCon(p.listaOrdenes, "Todos a cubierto")) igual(LN.Refugio.activo(), true) p:irA("equipo") clic(filaCon(p.tabla, "Pasó el peligro")) igual(LN.Refugio.activo(), false) 
    p:irA("equipo") clic(p.botonAvanzado) igual(p.visible, false) igual(llamadas("plan")[1][2], "priorities") local w = L.StoragePlan.instance w:setX(33) w.children[1].pulsarlo() igual(w.cerrada, true) igual(p.visible, true) igual(p.x, 33)
    L.base, L.almacen = false, false p:actualizar() J.pintar(p) clic(p.botonAvanzado) igual(p.visible, true, "sin base no hay a donde ir") p:irA("base") J.pintar(p) igual(J.recortes, 0) p:irA("ordenes")
    fueraBase()
end)

prueba("panel: pagina de misiones", function()
    empezar() LN.Misiones.empezar()
    local p = LN.Panel.instancia
    p.elegidos = nil p:setHeight(3000) clic(boton(p, "misiones")) p:irA("misiones/preparar") J.pintar(p)
    p:elegirA({ 1, 2 })
    local f = filaCon(p.listaOrdenes, "Alpha") clic(f, f.width - 10) igual(#LN.Puente.grupos()[1].ids, 2)
    p:elegirA({ 4 }) clic(filaCon(p.listaOrdenes, "Nuevo grupo con los elegidos")) clic(filaCon(p.listaOrdenes, "Alpha"), 60) igual(#p:idsElegidos(), 2) igual(p:idsElegidos()[1], 1)
    f = filaCon(p.listaOrdenes, "Ante el peligro") clic(f, f.width - 10) igual(LN.Config.valor("PeligroMision"), 3) clic(filaCon(p.listaOrdenes, "Ante el peligro"), f.width - 10) igual(LN.Config.valor("PeligroMision"), 1)
    clic(filaCon(p.listaOrdenes, "Misión: marcar zona en el mapa")) L.capa.rect = ZONA L.capa:onSend() p:elegirA({ 4 }) J.pintar(p)
    p:irA("misiones/curso") clic(filaCon(p.listaOrdenes, "Que vuelvan ya")) igual(LN.Salidas.abiertas()[1].volver, true, "va a la mision, no a los elegidos")
    p:irA("misiones/preparar") J.coche(7, 10) p:actualizar() f = filaCon(p.listaOrdenes, "Vehículo") clic(f, f.width - 10) assert(filaCon(p.listaOrdenes, "Depósito"))
    p:irA("misiones/vehiculos") p:elegirA({ 2 }) f = filaCon(p.listaOrdenes, "Van") clic(f, f.width - 10) igual(LN.Vehiculos.uso("1007:Base.Van"), "grupo") for _ = 1, 3 do f = filaCon(p.listaOrdenes, "Van") clic(f, f.width - 10) end igual(LN.Vehiculos.uso("1007:Base.Van"), "gente")
    J.llamadas = {} clic(filaCon(p.listaOrdenes, "Van"), 60) igual(#llamadas("halo"), 1, "senala donde esta")
    p:irA("misiones/preparar") clic(filaCon(p.listaOrdenes, "Qué buscan")) igual(p.pagina.id, "busqueda") p:irA("ordenes") igual(J.recortes, 0)
end)

prueba("panel sin nadie y boton en pantalla", function()
    grupo()
    L.grupo = {}
    local p = LN.Panel.instancia
    p:actualizar() J.pintar(p) igual(#p.integrantes, 0)
    J.reloj = J.reloj + 2000 J.emitir("OnTick")
    local b
    for _, v in ipairs(J.ventanas) do if v.Type == "LN_Flotante" then b = v end end
    assert(b, "aparece el boton") LN.Config.fijar("BotonPantalla", false) J.reloj = J.reloj + 2000 J.emitir("OnTick") igual(b.visible, false)
end)

prueba("ventana de trato: teclas, raton y boton", function()
    encuentro()
    avanzar(600) avanzar(600) -- En calma, la pestana pregunta una vez por segundo.
    local b = LN.Pestana.instancia
    assert(b and b.visible) igual(b.r.riesgo, "critico") igual(b.x + b.width, 1920, "pegada a la derecha") J.pintar(b)
    J.emitir("OnKeyPressed", 58)
    local v = LN.VentanaTrato.instancia
    assert(v.visible and v.quiereTeclas) J.pintar(v) igual(v.x + v.width, b.x, "se abre junto a la pestana")
    igual(v:isKeyConsumed(2), true) igual(v:isKeyConsumed(30), false, "moverse sigue funcionando")
    v:onKeyRelease(2) igual(ver().contactos[1].situacion, "pidiendo") J.pintar(v)
    v:onKeyRelease(15) igual(v.elegido, "s20") J.pintar(v)
    local n for i, a in ipairs(v.datos.acciones) do if a.id == "unirse" then n = i end end
    J.mx, J.my = v.x + 40, v.y + v.filasY + (n - 0.5) * LN.Tema.filaOrden J.pintar(v)
    v:onMouseDown(40, J.my - v.y) v:onMouseUp(40, J.my - v.y) igual(llamadas("unirse")[1][2], 20)
    v:onMouseDown(5, 5) v:onMouseUp(5, 5) igual(v.elegido, "fbanda", "flecha")
    v:onKeyRelease(1) igual(v.visible, false) igual(v:isKeyConsumed(2), false)
    L.Bodies.byId, L.grupo = {}, {} avanzar(600) igual(b.r.riesgo, "nadie") LN.VentanaTrato.alternar() J.pintar(v) igual(#v.datos.acciones, 0) igual(v:isKeyConsumed(2), false)
    LN.VentanaTrato.alternar()
    grupo() LN.VentanaTrato.alternar() J.pintar(v) igual(v.elegido, "mios")
    v:onKeyRelease(3) assert(string.find(v.mensaje, "3 de 4", 1, true), v.mensaje)
    if LN.Panel.instancia then LN.Panel.instancia:setVisible(false) end
    igual(#v.datos.acciones, 8) v:onKeyRelease(9) igual(v.datos.acciones[1].id, "miosvigilar", "la segunda hoja") J.pintar(v)
    v:onKeyRelease(8) igual(v.datos.acciones[1].id, "miosseguir") v:onKeyRelease(9) v:onKeyRelease(7) igual(v.visible, false) igual(LN.Panel.instancia.visible, true, "abre el panel")
    J.mx, J.my = 0, 0
end)

prueba("pestana: arrastrar, bordes, conducta y ajustes", function()
    encuentro() J.persona(1, "Ana", 3, {}) avanzar(1200)
    local b = LN.Pestana.instancia
    local function lleva(x, y)
        J.mx, J.my = b.x + 5, b.y + 5 b:onMouseDown(5, 5) J.mx, J.my = x, y b:onMouseMove() b:onMouseUp()
        J.mx, J.my = 0, 0 J.pintar(b)
    end
    lleva(20, 600) igual(b.lado, "izquierda") igual(b.x, 0) assert(b.height > b.width)
    lleva(900, 1060) igual(b.lado, "abajo") igual(b.y + b.height, 1080) assert(b.width > b.height)
    lleva(900, 10) igual(b.lado, "arriba") igual(b.y, 0)
    local x, y = b:junto(300, 200) igual(y, b.height) igual(x, b.x)
    local d = {} b:SaveLayout("", d) lleva(1900, 500) igual(b.lado, "derecha")
    J.mx, J.my = b.x + 10, b.y + b.zona + 8 J.pintar(b) b:onMouseDown(10, b.zona + 8) b:onMouseUp()
    igual(LN.Conducta.de(1), "libre", "clic en el icono de la conducta") assert(string.find(b.aviso, "Atacar", 1, true), b.aviso) J.pintar(b)
    J.emitir("OnKeyPressed", 67) igual(LN.Conducta.de(1), "pasiva", "tecla")
    b:RestoreLayout("", d) igual(b.lado, "arriba")
    L.fichas[1].x = 300 L.Bodies.byId[1].getX = function() return 300 end J.emitir("OnKeyPressed", 67) igual(LN.Conducta.de(1), "pasiva", "no te oye") J.pintar(b)
    LN.Config.fijar("Pestana", false) avanzar(600) igual(b.visible, false) J.emitir("OnKeyPressed", 67)
    J.mx, J.my = 0, 0
end)

prueba("accesos: tras varios fallos se deja descansar", function()
    base() L.Storage.inBase = function() return true end local armario, otro = J.mueble("wardrobe", 3, 0, 99), J.mueble("crate", 8, 0, 99) armario.marca, otro.marca = { types = { clothing = true } }, { types = { tools = true } } J.deposito(L, { armario, otro }) LN.Almacen.empezar()
    local npc, br, sq = L.Bodies.byId[2], {}, J.casilla(3, 0) L.Brain.state[2] = br local function falla(id) L.Steps.noReach(L.Bodies.byId[id], br, sq, 0, "x") end local function abastece() L.Objectives.resupply(2, npc, br, L.fichas[2], "companion", nil, 0, L.Brain.ctx) end
    falla(1) falla(2) igual(L.Steps.resting({}, sq, 0), false) igual(L.Auto.BaseSort.step(), 2) falla(1) igual(L.Steps.resting({}, sq, 0), true, "para todos") igual(L.Steps.resting({}, J.casilla(8, 0), 0), false) igual(L.Auto.BaseSort.step(), 1) igual(L.Storage.isPrivate(armario, 0), false, "no queda como privado")
    abastece() assert(br.resupplyAvoid[armario.c] > J.reloj) igual(br.resupplyAvoid[otro.c], nil) local f for _, x in ipairs(LN.Canal.pedir("base").orden.faltas) do if x.id == "acceso" then f = x end end igual(f.espera, 4)
    J.hora = J.hora + 3 LN.Accesos.repasar() igual(L.Steps.resting({}, sq, 0), true) J.hora = J.hora + 1.1 LN.Accesos.repasar() igual(L.Steps.resting({}, sq, 0), false, "vuelven a probar") falla(2) igual(L.Steps.resting({}, sq, 0), true, "y si falla, otra vez")
    LN.Canal.pedir("reordenar") igual(L.Steps.resting({}, sq, 0), false) J.hora = J.hora + 7 LN.Accesos.repasar() LN.Config.fijar("DescansoAcceso", 0) for _ = 1, 5 do falla(1) end igual(L.Steps.resting({}, sq, 0), false) LN.Config.fijar("DescansoAcceso", 4)
    LN.Config.fijar("AvisarAcceso", false) falla(1) igual(L.Steps.resting({}, sq, 0), true, "tambien sin avisos") LN.Config.fijar("AvisarAcceso", true) LN.Accesos.empezar() igual(L.Steps.resting({}, sq, 0), false) fueraBase()
end)

prueba("depuracion: apagada no mide ni escribe", function()
    grupo() igual(LN.detalla, false) igual(LN.mide, false) local tick, n, reloj = L.Brain.tick, #J.registro, 0 LN.info("nada") LN.aviso("nada") igual(#J.registro, n) igual(LN.Canal.pedir("medidor"), nil)
    local de = getTimestampMs getTimestampMs = function() reloj = reloj + 1 return de() end for _ = 1, 50 do LN.cada("cosa", function() end) LN.intentar("cosa", function() end) end igual(reloj, 0, "ni mira el reloj") getTimestampMs = de
    L.Brain.tick = function() J.reloj = J.reloj + 10 LN.cada("dentro", function() J.reloj = J.reloj + 5 end) return 7 end local original, cuantos = L.Brain.tick, #J.eventos.OnTick
    local tarea = LN.Puente.medirTarea("vigila", function() J.reloj = J.reloj + 5 end)
    LN.Config.fijar("Medidor", true) igual(#J.eventos.OnTick, cuantos + 1) igual(LN.Canal.pedir("medidor").vacio, true) assert(L.Brain.tick ~= original)
    local cuadro = J.eventos.OnTick[cuantos + 1] cuadro() for _ = 1, 700 do igual(L.Brain.tick(), 7) tarea() J.reloj = J.reloj + 80 cuadro() end
    local m = LN.Canal.pedir("medidor") igual(m.fps, 10) igual(m.partes.los, 10) igual(m.partes.nuestro, 5, "lo nuestro dentro de LOS cuenta como nuestro") igual(m.partes.enhanced, 5) igual(m.partes.resto, 80) igual(m.lentos, 600) assert(string.find(J.registro[#J.registro], "Medidor: 10 FPS", 1, true))
    LN.Config.fijar("Medidor", false) igual(L.Brain.tick, original) igual(#J.eventos.OnTick, cuantos) igual(LN.Canal.pedir("medidor"), nil) L.Brain.tick = tick
    n = #J.registro LN.Config.fijar("RegistroDetallado", true) LN.info("si") igual(#J.registro, n + 2) LN.Config.restablecer() igual(LN.detalla, false)
end)

prueba("multijugador", function()
    J.mp = true igual(LN.Puente.listo(), false) J.mp = nil
end)

J.comunidad.pruebas({ prueba = prueba, igual = igual, L = function() return L end, dar = dar, llamadas = llamadas, base = base, fueraBase = fueraBase, grupo = grupo, coste = coste })

prueba("no faltan textos ni hubo errores ocultos", function()
    for clave in pairs(J.faltan) do error("falta el texto " .. clave) end
    for _, l in ipairs(J.registro) do
        if string.find(l, "ERROR", 1, true) and not string.find(l, "Pedido rompe", 1, true) and not string.find(l, "no son simples", 1, true)
            and not string.find(l, "Parte 'combate'", 1, true) and not string.find(l, "aviso de prueba", 1, true) then error(l) end
    end
end)

if fallos > 0 then for _, l in ipairs(J.registro) do if string.find(l, "ERROR", 1, true) then J.imprimir(l) end end end
-- Escena para tools/captura.py: escribe cada trazo del panel en una línea.
if arg[5] then
    local f = assert(io.open(arg[5], "w"))
    grupo() J.emitir("OnGameStart") J.emitir("OnTick") grupo()
    L.fichas[1].order.kind = "cook" L.Brain.state[2] = { state = "medic", asleep = true } L.almacen = false
    L.fichas[3].health = { overall = 40, stats = { HUNGER = 0.6, THIRST = 0.8 } }
    LN.Comunidad.repasar()
    LN.Puente.ponerPrioridad(1, "food", 1) LN.Puente.ponerPrioridad(2, "logistics", 1) LN.Puente.ponerPrioridad(2, "crafts", false) LN.Puente.ponerPrioridad(4, "woodwork", 1)
    L.manchas, L.desorden, J.reloj = 12, true, J.reloj + 11000
    LN.Generador.ver = function() return { toda = true, litros = 48.1, lista = { { parte = 82, encendido = true, conectado = true }, { parte = 0, conectado = true } } } end
    LN.Panel.instancia = nil
    LN.Panel.alternar()
    local p = LN.Panel.instancia
    p.abiertas = { mover = true, buscar = true, base = true }
    p:elegir(1) p:elegir(2, true) p:elegir(3, true)
    p:ordenar("esperar", { ok = true })
    if not arg[6] then L.fichas[1].order = { kind = "chores" } L.Brain.state[1] = { state = "cook" } p.elegidos = nil p.mensaje = nil p:actualizar() end
    J.trazo = function(...)
        local t = { ... }
        for i = 1, 10 do t[i] = tostring(t[i] or "") end
        f:write(table.concat(t, "\t"), "\n")
    end
    if arg[6] == "pestana" then
        local P = LN.Pestana
        local casos = {
            { riesgo = "nadie", cuantos = 0, zombis = 0, grupo = 2, conducta = "defender" },
            { riesgo = "calma", causa = "gente", situacion = "calma", cuantos = 1, distancia = 9, zombis = 0, grupo = 2, conducta = "pasiva" },
            { riesgo = "atencion", causa = "gente", situacion = "tregua", cuantos = 3, distancia = 15, zombis = 0, grupo = 2, conducta = "mixta" },
            { riesgo = "peligro", causa = "zombis", cuantos = 0, zombis = 7, grupo = 2, conducta = "libre" },
            { riesgo = "critico", causa = "gente", situacion = "hostil", cuantos = 4, distancia = 8, zombis = 2, grupo = 2, conducta = "defender" },
        }
        J.trazo("nueve", 0, 0, 760, 420, 0.29, 0.32, 0.26, 1)
        for i, r in ipairs(casos) do
            local b = P:new() b:initialise() b.r, b.latido, b.lado = r, true, i % 2 == 1 and "derecha" or "izquierda" b:componer()
            b:setX(20 + (i - 1) * 60) b:setY(20) J.reloj = 400 b:render()
        end
        local b = P:new() b:initialise() b.r, b.lado, b.latido = casos[5], "arriba", true b:componer() b:setX(360) b:setY(20) b:render()
        b = P:new() b:initialise() b.r, b.lado, b.opacidad = casos[3], "abajo", 0.3 b:componer() b:setX(560) b:setY(20) b:render()
        b = P:new() b:initialise() b.r, b.pulsada = casos[4], true b:componer() b:setX(700) b:setY(110) J.mx, J.my = 710, 120 b:render()
        LN.Tema.medir() L.armas[2] = { isRanged = function() return true end, carga = "dry" }
        J.persona(1, "Ana", -9, {}) J.persona(2, "Beto", -7, { sangra = true, mordida = true })
        LN.Marcas.vigilar({ Iconos = true, IconosTamano = 100 }) J.reloj = 1e7
        isoToScreenY = function(_, _, _, z) return 340 - z * 96 end
        isoToScreenX = function(_, px) return (px + 9) * 120 + 120 end
        LN.Marcas.dibujar()
        f:close() os.exit(0)
    end
    if arg[6] == "camara" then J.vista.escena() f:close() os.exit(0) end
    if arg[6] == "fantasmas" then J.fantasma.escena(L) f:close() os.exit(0) end
    if arg[6] == "ajustes" then
        if arg[7] == "medidor" then
            LN.Config.fijar("Medidor", true) LN.Canal.atender("medidor", function() return { fps = 47, peor = 184, lentos = 3, partes = { nuestro = 0.6, los = 13.8, enhanced = 1.2, resto = 84.4 } } end, true)
        end
        p:irA("ajustes")
        if arg[7] then p:irA("ajustes/" .. (arg[7] == "medidor" and "sistema" or arg[7])) end
    end
    if arg[6] == "inventario" then
        local suyo = L.Bodies.byId[1]:getInventory() for _, k in ipairs({ "Base.Nails", "Base.Nails", "Base.TinnedBeans", "Base.Bandage" }) do suyo:AddItem(J.objeto(k)) end
        p.persona = 1 p:irA("inventario")
    end
    if arg[6] == "base" then
        L.almacen, L.automatico, J.hora = true, true, 106
        L.guardado = J.contenedor("Base.TinnedBeans", "Base.TinnedBeans", "Base.TinnedBeans", "Base.Bandage", "Base.Hammer", "Base.Hammer")
        J.jugador.getX = function() return 40 end J.jugador.getY = function() return 60 end J.reloj = J.reloj + 11000
        for _, id in ipairs({ 1, 2 }) do L.fichas[id].order = { kind = "chores" } LN.Base.asignar(id, true) end
        L.fichas[2].shift = "night" LN.Base.fijarReserva("comida", 20) LN.Base.fijarReserva("medicina", 2) LN.Base.fijarReserva("herramientas", 2)
        J.coche(7, 10).maletero = { 1, 2, 3 } L.ocio[2] = "Needs food/water/rest first" L.fichas[2].order.auto = true J.reloj = J.reloj + 31000
        L.cocinas = { { es = "IsoStove", isMicrowave = function() return false end, getContainer = function() return { isPowered = function() return true end } end } }
        local nevera = J.bolsa("fridge") nevera.titulo = "Nevera"
        for _ = 1, 3 do nevera:AddItem(J.comida("Base.Guiso", { cocido = true, edad = _ == 1 and 9.8 or 1 })) end
        L.Storage.containers = function() return { { c = nevera, sq = J.casilla(35, 60) } } end
        J.reloj = J.reloj + 31000 L.Bodies.byId[1]:getInventory():AddItem(J.linterna(1)) LN.Luz.empezar() LN.Luz.vigilar()
        for _, x in ipairs({ 32, 44 }) do LN.Puente.ponerPuesto({ x = x, y = 60, z = 0 }, "Puesto " .. x) end
        J.noche, J.luz = true, function(x) return x < 40 and 1 or 0 end
        L.fichas[1].order = { kind = "chores" }
        L.Bodies.byId[1].getStats = function() return { get = function() return 0.2 end } end LN.Guardia.paso(J.jugador)
        L.eachSquare = function(_, f) for x = 30, 60 do for y = 50, 66 do f(J.casilla(x, y)) end end end
        local ropa, nevera2, caja = J.mueble("wardrobe", 35, 60, 2), J.mueble("fridge", 36, 60), J.mueble("crate", 37, 60)
        ropa.marca = { types = { clothing = true } } for _ = 1, 2 do ropa.c:AddItem(J.cosa("Base.Camisa", "clothing")) end for _ = 1, 9 do nevera2.c:AddItem(J.cosa("Base.Balas", "ammo")) end
        J.deposito(L, { ropa, nevera2, caja }) L.Storage.typeLabel = function(k) return ({ ammo = "Munición", clothing = "Ropa y armadura" })[k] or k end
        L.camas, SandboxVars.WaterShutModifier = { { key = "a", sleeps = 1, ids = { 1 } } }, 9
        L.Auto.isNearBase = function() return true end LN.Almacen.empezar() LN.Almacen.repasar(J.jugador)
        if arg[7] == "comida" then
            LN.Accesos.ver = function() return { { nombre = "Armario", causa = "llave", lugar = { x = 4, y = 1, z = 0, nombre = "Armario" } }, { nombre = "Caja", causa = "tapado", lugar = { x = 4, y = 1, z = 0, nombre = "Caja" } } } end
            J.muebles["44,62"], L.camas = { { alto = 30, tabla = true } }, {} for i = 1, 4 do L.camas[i] = { key = "c" .. i, sleeps = 1, ids = { i } } end
            LN.Lugares.servir()[1] = { x = 44, y = 62, z = 0 } LN.Estado.datos().despensa.mesas["44,62,0"] = { x = 44, y = 62, z = 0 }
            for _ = 1, 3 do local it = J.plato("Base.Guiso", { cocido = true }) it:getModData().lnServido = J.hora J.casilla(44, 62):AddWorldInventoryItem(it, 0, 0, 0) end
            local heridas = { J.herida({ profunda = true }), J.herida({ infectada = true }) }
            for id, n in pairs(L.Bodies.byId) do
                n.getBodyDamage = function() return { IsInfected = function() return false end, getBodyParts = function() return J.lista(id < 3 and heridas or {}) end } end
                n.getMoodles = function() return { getMoodleLevel = function() return 0 end } end
            end
            J.objetos["Base.SutureNeedle"] = { "medical", "FirstAid", "Aguja" }
            LN.Pedidos.repasar(J.jugador) LN.Pedidos.buscar("aguja") LN.Almacen.repasar(J.jugador)
        end
        if arg[7] == "radio" then
            J.hora = 100 J.conRadio(J.walkie({ canal = 98600, pila = 0.8 })) L.canal = 91200
            LN.Puente.anunciar("base", "Beto trae 6 cosas") LN.Puente.anunciar("base", "Ana cocinó 4 raciones: están en la mesa") LN.Puente.anunciar("base", "Ana cocinó 4 raciones: están en la mesa") J.hora = 102 LN.Puente.anunciar("base", "Faltan camas para 2 personas")
            L.Bodies.byId[1]:getInventory():AddItem(J.walkie({ canal = 98600, pila = 0.6 })) L.Bodies.byId[2]:getInventory():AddItem(J.walkie({ canal = 98600, pila = 0 }))
            LN.Estado.datos().radio.emisora = { lista = false, corriente = true, x = 1, y = 1, z = 0, canal = 98600, alcance = 7500 } LN.Radio.empezar()
            knox() J.mensajes = 3 p.mensaje = nil
        end
        p:irA("base/" .. (arg[7] == "comida" and "estado" or arg[7] or "estado"))
        if arg[7] == "plano" then J.plano.escena(p, L) end
    end
    if arg[6] == "asistente" then J.asistente.escena(p, L, arg[7]) end
    if arg[6] == "ayuda" then p:irA("ayuda") end
    if arg[6] == "misiones" then
        LN.Busqueda.poner("c:medicina", 10) LN.Busqueda.poner("t:Base.Nails", 50)
        LN.Misiones.agrupar("Alpha", { 1, 2 }) LN.Misiones.agrupar("Base", { 3 })
        J.coche(7, 10) LN.Misiones.empezar() LN.Canal.pedir("coche", { sentido = 1 })
        if not arg[7] then
            LN.Misiones.salir({ 2, 4 }, { x1 = 500, y1 = 500, x2 = 560, y2 = 540 }, 18)
            L.fichas[2].order.phase = "search" LN.Salidas.abiertas()[1].lista[1].hechos = 6
        end
        J.coche(8, 12) J.coche(9, 22) LN.Vehiculos.marcar("1008:Base.Van", "grupo") LN.Vehiculos.marcar("1009:Base.Van", "mio") if arg[7] then J.coche(6, 28) LN.Vehiculos.marcar("1006:Base.Van", "gente", { 2 }) end
        LN.Canal.pedir("coche", { sentido = 1 }) p:elegirA({ 1 }) p:irA("misiones/" .. (arg[7] and "vehiculos" or "preparar"))
    end
    if arg[6] == "busqueda" or arg[6] == "buscador" then
        LN.Busqueda.poner("c:comida", 10) LN.Busqueda.poner("t:Base.Nails", 50) LN.Busqueda.poner("c:mochilas", 0)
        dar("buscarlista", { 1, 4 }) LN.Salidas.abiertas()[1].lista[1].hechos = 4
        local caja = J.bolsa("crate") caja.titulo = "Caja del garaje"
        for _ = 1, 12 do caja:AddItem({ getFullType = function() return "Base.Nails" end }) end
        L.Storage.containers = function() return { { c = caja, sq = J.casilla(5, 0) } } end
        LN.Puente.revisarContrato() L.base = true J.reloj = J.reloj + 4000
        p:irA("busqueda") if arg[7] then p:irA("busqueda/" .. arg[7]) end
        if arg[6] == "buscador" then p:irA("busqueda/anadir") p.buscador.escrito = "cla" end
        p:actualizar()
    end
    if arg[6] == "ordenes" then p:irA("ordenes") end
    J.comunidad.escena(p, arg[6], L)
    if arg[6] == "rol" then p:irA("ordenes/rol") end
    if arg[6] == "relevo" then p = J.relevo.escena() end
    if arg[6] == "avisos" then p = J.avisos.escena(arg[7]) end
    if arg[6] == "marcar" then p = J.marcador.escena(arg[7]) end
    if arg[6] == "hostil" or arg[6] == "tregua" or arg[6] == "calma" or arg[6] == "radio" or arg[6] == "mios" then
        encuentro()
        L.oyen = { { owner = { id = "Los del puente", known = true }, key = "fz", dist = 90 } }
        LN.VentanaTrato.alternar()
        p = LN.VentanaTrato.instancia
        if arg[6] == "tregua" then p:hacer(1) avanzar(4000) p.mensaje = nil end
        if arg[6] == "calma" then p.elegido = "s20" elseif arg[6] == "radio" then p.elegido = "rfz" elseif arg[6] == "mios" then p.elegido = "mios" end
        p:actualizar()
    end
    if arg[6] ~= "avisos" then J.mx, J.my = p.x + p.width * 0.7, p.y + (p.filasY and p.filasY + 10 or 190) end
    J.pintar(p) J.pintar(p) if arg[6] == "avisos" then J.pintar(p.barra) J.pintar(p.boton) end
    f:close()
    for _, l in ipairs(J.registro) do if string.find(l, "ERROR", 1, true) then J.imprimir(l) end end
end

J.imprimir(string.format("%d pruebas de Lua, %d fallos", hechas, fallos))
os.exit(fallos == 0 and 0 or 1)
