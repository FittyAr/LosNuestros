-- Uso: lua5.1 prueba.lua <media/lua> <textos.lua> <tests> [carpeta de NeatUI]
local raiz, textos, aqui, neat = arg[1], arg[2], arg[3], arg[4]
local J = dofile(aqui .. "/juego.lua")
J.textos = dofile(textos)

local cargados, original = {}, require
function require(m)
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

local L = J.mods()
-- Orden del juego: shared, client y, al entrar en la partida, server.
for _, m in ipairs({ "Nucleo", "Version", "Estado", "Config", "Canal", "Contrato", "Dependencias", "Catalogo", "Entrada", "Arranque" }) do require("LosNuestros/LN_" .. m) end

local function grupo()
    L = J.mods()
    J.guardado, SandboxVars.LosNuestros = {}, {}
    J.persona(1, "Ana", 3, { trade = "medic" })
    J.persona(2, "Beto", 8, { sangra = true })
    J.persona(3, "Caro", 200, { lejos = true })
    J.persona(4, "Dani", 300, {})
    L.radios[4] = true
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
    for _, r in ipairs(lista) do igual(r.estado, r.id == "KnoxDominion" and "ausente" or "ok", r.id) end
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
    local r = dar("tareas", { 3 })
    igual(r.ok, true) igual(L.fichas[3].order.kind, "chores") igual(L.fichas[3].order.x, 50) igual(L.fichas[3].order.returnHome, true)
    igual(dar("explorar", { 3 }).ok, true) igual(L.fichas[3].order.kind, "scavenge")
    igual(dar("retirada", { 3 }).ok, false) igual(dar("informe", { 3 }).ok, false)
end)

prueba("requisitos de cada orden", function()
    grupo()
    L.base = false igual(dar("cocinar", { 1 }).motivo, "sinBase") igual(dar("volver", { 1 }).motivo, "sinBase")
    L.base, L.almacen = true, false igual(dar("agua", { 1 }).motivo, "sinAlmacen") igual(dar("fabricar", { 1 }).motivo, "sinAlmacen")
    igual(dar("registrar", { 1 }).motivo, "sinEdificio") L.edificio = {} igual(dar("registrar", { 1 }).ok, true)
    igual(dar("registrar", { 4 }).motivo, "lejos")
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
        assert(LN.Ordenes.VIAS[o.via], o.id .. ": via desconocida")
        assert(not o.parte or LN.CONTRATO[o.parte], o.id .. ": parte desconocida")
        local r = dar(o.id, { 1 })
        igual(r.ok, true, o.id .. " (" .. tostring(r.motivo) .. ")")
        assert(#J.llamadas > 0, o.id .. " no llamo a LOS")
    end
end)

prueba("si falta una funcion solo cae su parte", function()
    grupo()
    L.Commands.give = nil
    LN.Puente.revisarContrato()
    igual(dar("retirada", { 1 }).motivo, "noDisponible") igual(dar("seguir", { 1 }).ok, true)
    igual(LN.Puente.partesRotas()[1], "combate")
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

-- Interfaz -------------------------------------------------------------------------

local function filaCon(lista, texto)
    for _, f in ipairs(lista.itemPool) do
        if f.visible and f.dato and (f.dato.nombre == texto or (f.dato.persona and f.dato.persona.nombre == texto)) then return f end
    end
    error("no hay fila " .. texto, 2)
end
local function clic(f, x) f:onMouseDown(x or f.width / 2, 5) f:onMouseUp(x or f.width / 2, 5) end

prueba("panel: abrir, elegir y ordenar", function()
    grupo()
    J.emitir("OnGameStart") J.emitir("OnTick")
    J.emitir("OnKeyPressed", 65)
    local p = LN.Panel.instancia
    assert(p and p.visible, "la tecla abre el panel")
    J.pintar(p) igual(J.recortes, 0, "recortes sin cerrar")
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
    local antes = #p.listaOrdenes.dataSource
    clic(filaCon(p.listaOrdenes, "Moverse y descansar")) assert(#p.listaOrdenes.dataSource < antes)
    clic(p.botonAjustes) igual(p.pagina, "ajustes") igual(p.lista.visible, false) J.pintar(p)
    local f = filaCon(p.listaAjustes, "Opacidad del panel")
    clic(f, f.width - 10) igual(LN.Config.valor("Opacidad"), 95) J.pintar(p)
    clic(filaCon(p.listaAjustes, "Que conteste solo uno")) igual(LN.Config.valor("UnaVoz"), false)
    p:setWidth(700) p:setHeight(1000) J.pintar(p) igual(p.anchoVisto, 700)
    clic(p.botonComunidad) p:setWidth(p.minimumWidth) p:setHeight(p.minimumHeight) J.pintar(p)
    p.isCollapsed = true J.pintar(p) p.isCollapsed = nil
    for _, t in ipairs(J.lista and { true } or {}) do J.reloj = J.reloj + 5000 J.pintar(p) end
    for _, s in ipairs(LN.Catalogo.SECCIONES) do p.abiertas[s.id] = true end
    p:setHeight(3000) p:actualizar() J.pintar(p)
    igual(J.recortes, 0)
    LN.Panel.alternar() igual(p.visible, false) LN.Panel.alternar() igual(p.visible, true)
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

prueba("multijugador", function()
    J.mp = true igual(LN.Puente.listo(), false) J.mp = nil
end)

prueba("no faltan textos ni hubo errores ocultos", function()
    for clave in pairs(J.faltan) do error("falta el texto " .. clave) end
    for _, l in ipairs(J.registro) do
        if string.find(l, "ERROR", 1, true) and not string.find(l, "Pedido rompe", 1, true) and not string.find(l, "no son simples", 1, true)
            and not string.find(l, "Parte 'combate'", 1, true) then error(l) end
    end
end)

if fallos > 0 then for _, l in ipairs(J.registro) do if string.find(l, "ERROR", 1, true) then J.imprimir(l) end end end
-- Escena para tools/captura.py: escribe cada trazo del panel en una línea.
if arg[5] then
    local f = assert(io.open(arg[5], "w"))
    grupo()
    L.fichas[1].order.kind = "cook" L.Brain.state[2] = { state = "medic", asleep = true } L.almacen = false
    L.fichas[3].health = { overall = 40, stats = { HUNGER = 0.6, THIRST = 0.8 } }
    LN.Panel.instancia = nil
    LN.Panel.alternar()
    local p = LN.Panel.instancia
    p.abiertas = { mover = true, buscar = true, base = true }
    p:elegir(1) p:elegir(2, true) p:elegir(3, true)
    p:ordenar("esperar", { ok = true })
    J.trazo = function(...)
        local t = { ... }
        for i = 1, 10 do t[i] = tostring(t[i] or "") end
        f:write(table.concat(t, "\t"), "\n")
    end
    if arg[6] == "ajustes" then p:irA("ajustes") end
    J.mx, J.my = p.x + p.width * 0.7, p.y + 190
    J.pintar(p) J.pintar(p)
    f:close()
end

J.imprimir(string.format("%d pruebas de Lua, %d fallos", hechas, fallos))
os.exit(fallos == 0 and 0 or 1)
