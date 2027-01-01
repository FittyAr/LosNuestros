-- Pruebas del orden de las obras con el muro dentro, de lo guardado en bolsas y cajas, y de cerrar las ventanas con Esc.
return function(J)
local M = {}

function M.pruebas(P)
    local prueba, igual, L = P.prueba, P.igual, P.L

    prueba("orden: mover las obras y el muro", function()
        P.base() local l = L() l.Auto.isNearBase, l.niveles = function() return true end, {} l.elMuro = nil J.deposito(l, { J.mueble("crate", 3, 0, 99) }) local o = LN.Estado.datos().obras o.lista, o.muro = {}, nil
        for i = 1, 3 do igual(LN.Canal.pedir("obra", { id = "silla", x = i * 2, y = 9, z = 0 }).ok, true) end local a, b, c = o.lista[1].n, o.lista[2].n, o.lista[3].n
        local function cola() local d = LN.Canal.pedir("base", { parte = "obras" }).obras local t = {} for i, x in ipairs(d.lista) do if d.delante == i - 1 then t[#t + 1] = "M" end t[#t + 1] = x.n == a and "a" or x.n == b and "b" or "c" end if d.delante == #d.lista then t[#t + 1] = "M" end return table.concat(t) end
        local function mueve(n, antes) return LN.Canal.pedir("moverobra", { n = n, antes = antes }) end
        igual(cola(), "abcM", "el muro, lo ultimo") igual(mueve("muro", b), true) igual(cola(), "aMbc") igual(mueve(c, a), true) igual(cola(), "caMb") igual(mueve(c), true) igual(cola(), "aMbc") igual(mueve(a, "muro"), true) igual(cola(), "aMbc", "ya estaba")
        igual(mueve(a, c), true) igual(cola(), "Mbac") igual(mueve(99), false) igual(mueve(a, 99), false) igual(mueve(a, a), false) igual(cola(), "Mbac", "un pedido raro no la toca")
        -- Lo nuevo va al final y quitar lo de delante no mueve el muro de sitio.
        igual(mueve("muro", c), true) igual(cola(), "baMc") igual(LN.Canal.pedir("quitarobra", { n = b }), true) igual(cola(), "aMc") igual(mueve("muro"), true) igual(o.muro, nil) igual(cola(), "acM")
        -- Las flechas y el arrastre de la página.
        local h = { abiertas = {}, actualizar = function() end, decir = function() end } local function filas() local t = {} LN.UI.FilasObras.seccion(t, LN.Canal.pedir("base", { parte = "obras" }), h) return t end
        local lado = LN.Tema.iconoMini + LN.Tema.margen * 2 local function pulsa(i, n) local t = filas() t[i].pulsar(t[i], 400 - LN.Tema.margen - lado * (4 - n) + 4, 400) end
        igual(#filas(), 7) igual(filas()[5].arrastra, "muro") pulsa(5, 1) igual(cola(), "aMc", "subir") pulsa(3, 1) igual(cola(), "aMc", "la primera no sube") pulsa(3, 2) igual(cola(), "Mac", "bajar") pulsa(5, 2) igual(cola(), "Mac", "la ultima no baja") pulsa(4, 3) igual(cola(), "Mac") igual(h.abiertas.obras, a, "el agarre la elige")
        local f = filas() f[3].soltar("muro", c, true) igual(cola(), "acM") f = filas() f[5].soltar("muro", a, false) igual(cola(), "Mac") f = filas() f[3].soltar(a, c, true) igual(cola(), "Mca")
        o.lista, o.muro = {}, nil P.fueraBase()
    end)

    prueba("orden: arrastrar una fila de la lista", function()
        local dicho, pulsada, caja = nil, 0, ISPanel:new(0, 0, 300, 300) caja:initialise() local lista = LN.UI.Lista.crear(caja, 20) local function fila(k) return { dibujar = LN.UI.Filas.detalle, icono = "obras", nombre = k, arrastra = k, orden = { subir = true, ayudas = {} }, soltar = function(...) dicho = { ... } end, pulsar = function() pulsada = pulsada + 1 end } end
        LN.UI.Lista.colocar(lista, 0, 0, 300, 300) lista:setDataSource({ fila("a"), fila("b"), fila("c") }, true) local f, antes = {}, { J.mx, J.my } for _, x in ipairs(lista.itemPool) do if x.dato and x:getIsVisible() then f[x.dato.nombre] = x end end
        local function en(x, parte) J.mx, J.my = 20, x:getAbsoluteY() + x.height * parte end
        en(f.a, 0.5) f.a:onMouseDown(20, 5) J.my = J.my + 2 f.a:onMouseMove(0, 2) igual(lista.arrastre, nil, "un temblor no arrastra") f.a:onMouseUp(20, 5) igual(pulsada, 1)
        en(f.a, 0.5) f.a:onMouseDown(20, 5) en(f.c, 0.9) f.a:onMouseMoveOutside(0, 30) igual(lista.arrastre.sobre, "c") igual(lista.arrastre.detras, true) J.pintar(f.c) J.pintar(f.a)
        -- Los datos se renuevan con la fila en la mano.
        lista:setDataSource({ fila("a"), fila("b"), fila("c") }, true) f.a:onMouseUpOutside(0, 0) igual(dicho[1], "a") igual(dicho[2], "c") igual(dicho[3], true) igual(lista.arrastre, nil) igual(pulsada, 1, "soltar no es pulsar")
        dicho = nil en(f.b, 0.5) f.b:onMouseDown(20, 5) J.my = 5000 f.b:onMouseMoveOutside(0, 900) f.b:onMouseUpOutside(0, 0) igual(dicho, nil, "fuera de la lista se queda como estaba") J.mx, J.my = antes[1], antes[2]
    end)

    prueba("orden: al muro no va quien tiene una obra antes", function()
        P.base() local l = L() l.Auto.isNearBase, l.niveles = function() return true end, {} local caja = J.mueble("crate", 3, 0, 99) J.deposito(l, { caja }) l.Storage.mark(caja, 0, "tools", true) local o = LN.Estado.datos().obras o.lista, o.muro = {}, nil
        l.elMuro = { on = true, gates = {}, own = { { x1 = 1, y1 = 1, x2 = 4, y2 = 4 } } } LN.Obras.empezar() local br = {} l.Brain.state[2], l.fichas[2].order = br, { kind = "chores" } for _, n in pairs(l.Bodies.byId) do n.getPerkLevel = function() return 10 end end
        local hora = getGameTime local function ve() J.reloj = J.reloj + 9000 return l.Walls.mayWork(2) end igual(ve(), true, "sin obras")
        igual(LN.Canal.pedir("obra", { id = "silla", x = 5, y = 9, z = 0 }).ok, true) igual(ve(), true, "sin materiales no puede con ella") for _ = 1, 9 do caja.c:AddItem(J.cosa("Base.Plank", "tools", 1)) caja.c:AddItem(J.cosa("Base.Nails", "tools", 0.1)) end J.reloj = J.reloj + 40000
        igual(ve(), false, "la obra va antes") br.wallJob = {} igual(ve(), true, "el tramo empezado se termina") br.wallJob = nil br.lnObraEn = J.reloj + 400000 igual(ve(), true, "no pudo con ella") br.lnObraEn = nil J.noche = true igual(ve(), true) J.noche = nil l.fichas[2].order = { kind = "follow" } igual(ve(), true) l.fichas[2].order = { kind = "chores" } igual(ve(), false)
        -- Con el muro delante, la obra espera mientras haya tramos por hacer.
        igual(LN.Obras.siguiente(2) ~= nil, true) igual(LN.Canal.pedir("moverobra", { n = "muro", antes = o.lista[1].n }), true) getGameTime = function() local t = hora() return setmetatable({ getHour = function() return 12 end }, { __index = t }) end igual(ve(), true) igual(LN.Obras.siguiente(2), nil)
        l.elMuro.paused = true assert(LN.Obras.siguiente(2), "en pausa no estorba") l.elMuro.paused = nil br.wallIdleUntil = J.reloj + 5000 assert(LN.Obras.siguiente(2), "sin tramos a mano") br.wallIdleUntil = nil getGameTime = function() local t = hora() return setmetatable({ getHour = function() return 22 end }, { __index = t }) end assert(LN.Obras.siguiente(2), "de noche no hay muro")
        getGameTime = hora o.lista, o.muro, l.elMuro = {}, nil, nil l.Brain.state[2] = nil P.fueraBase()
    end)

    -- Una bolsa con cosas dentro. extra: { canBeEquipped }.
    local function bolsa(extra, ...)
        local c = J.bolsa("bolsa") for _, it in ipairs({ ... }) do c:AddItem(it) end local b = J.cosa("Base.Plasticbag", "misc", 1, extra) b.es, b.getItemContainer, b.canBeEquipped = "InventoryContainer", function() return c end, b.canBeEquipped or function() return "" end return b, c
    end

    local function puesto()
        P.base() local l = L() l.Auto.isNearBase, J.hora = function() return true end, 300 local npc, br = l.Bodies.byId[2], {} l.Brain.state[2], l.fichas[2].order = br, { kind = "chores" } local inv = npc:getInventory() for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end npc.getVehicle = function() end
        local caja = J.mueble("crate", 3, 0, 999) J.deposito(l, { caja }) l.Storage.mark(caja, 0, "tools", true) l.Scavenge.weightRoom = function() return 20 end
        for tipo, d in pairs({ ["Base.Nails"] = { "tools", "Material", "Clavos" }, ["Base.NailsBox"] = { "tools", "Material", "Caja de clavos" }, ["Base.Camisa"] = { "clothing", "Clothing", "Camisa" } }) do J.objetos[tipo] = J.objetos[tipo] or d end
        local function hace() local k, n = l.propias.lnPaquete, 0 J.reloj = J.reloj + 700000 for _ = 1, 40 do LN.Puente.mirarPaquetes(J.reloj) end for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end
            local x = { id = 2, npc = npc, br = br, rec = l.fichas[2], role = "companion", now = J.reloj } while k.wants(x) and n < 30 do k.run(x) J.reloj, x.now, n = J.reloj + 3000, J.reloj + 3000, n + 1 end return #inv.t, inv.t end
        LN.Puente.vigilarPaquetes() return l, caja, hace
    end
    local function clavos(n) local t = {} for i = 1, n do t[i] = J.cosa("Base.Nails", "tools", 0.1) end return unpack(t) end

    prueba("paquetes: sacan de las bolsas lo que no queda suelto", function()
        local l, caja, hace = puesto() local b, dentro = bolsa(nil, clavos(20)) dentro:AddItem(J.cosa("Base.Camisa", "clothing", 1)) caja.c:AddItem(b)
        local n, t = hace() igual(n, 15, "un puñado") igual(t[1]:getModData().LOS_Haul, true, "LOS lo guarda") igual(#dentro.t, 6, "la ropa se queda")
        caja.c:AddItem(J.cosa("Base.Nails", "tools", 0.1)) igual(hace(), 0, "con uno suelto no hace falta") caja.c:Remove(caja.c.t[#caja.c.t]) b.favorito = true igual(hace(), 0, "una bolsa favorita no se toca") b.favorito = nil
        LN.Config.fijar("SacarDeBolsas", false) igual(hace(), 0) LN.Config.fijar("SacarDeBolsas", true) igual(hace(), 5)
        -- En el suelo, solo las que no se llevan puestas.
        caja.c:Remove(b) local suelta, suya = bolsa(nil, clavos(2)), bolsa({ canBeEquipped = function() return "Back" end }, clavos(2)) local cosas = { suya } J.objetosEn = function(x, y) if x ~= 3 or y ~= 0 then return {} end local s = {} for i, it in ipairs(cosas) do s[i] = { es = "IsoWorldInventoryObject", getItem = function() return it end } end return s end
        igual(hace(), 0, "una mochila suelta es de alguien") cosas = { suelta } igual(hace(), 2) J.objetosEn = nil P.fueraBase()
    end)

    prueba("paquetes: abren la caja de clavos y se cuenta cerrada", function()
        local l, caja, hace = puesto() local viejo, cola = l.handcraft, ISTimedActionQueue.add l.handcraft = function(npc, receta) return { receta = receta, hacer = function() local inv = npc:getInventory() for _, it in ipairs(inv.t) do if it.tipo == "Base.NailsBox" then inv:Remove(it) break end end for _ = 1, 100 do inv:AddItem(J.cosa("Base.Nails", "tools", 0.1)) end end } end
        local receta ISTimedActionQueue.add = function(a) receta = a.receta a.hacer() end caja.c:AddItem(J.cosa("Base.NailsBox", "tools", 1)) caja.c:AddItem(J.cosa("Base.NailsBox", "tools", 1))
        J.reloj = J.reloj + 31000 local g for _ = 1, 20 do g = LN.Puente.guardados({ "t:Base.Nails" }, J.jugador) if g and g["t:Base.Nails"] then break end J.reloj = J.reloj + 31000 end if g and g["t:Base.Nails"] then igual(g["t:Base.Nails"].n, 200, "cuenta lo cerrado") igual(g["t:Base.Nails"].sueltos or 0, 0) else error("no cuenta las cajas") end
        local n, t = hace() igual(receta, "OpenBox100") igual(n, 100) igual(t[1]:getModData().LOS_Haul, true) igual(#caja.c.t, 1, "abre una, no todas") l.handcraft, ISTimedActionQueue.add = viejo, cola P.fueraBase()
    end)

    prueba("esc: cierra las ventanas y deja lo fijo", function()
        P.base() local p = LN.Panel.instancia p:setVisible(true) J.cursor = nil igual(p.quiereTeclas, true) igual(p:isKeyConsumed(Keyboard.KEY_ESCAPE), true) igual(p:isKeyConsumed(Keyboard.KEY_1), false, "lo demas es del juego")
        J.cursor = {} igual(p:isKeyConsumed(Keyboard.KEY_ESCAPE), false, "primero suelta lo que lleva") J.cursor = nil
        -- Con el buscador activo, al pulsar lo suelta y al levantar el dedo cierra.
        p.buscador.onOtherKey(p.buscador, Keyboard.KEY_ESCAPE) igual(p:getIsVisible(), true) p:onKeyRelease(Keyboard.KEY_ESCAPE) igual(p:getIsVisible(), false) igual(p:isKeyConsumed(Keyboard.KEY_ESCAPE), false, "cerrado, Esc abre el menu del juego")
        igual(LN.Pestana.instancia and LN.Pestana.instancia.quiereTeclas or nil, nil, "la pestaña se queda") p:setVisible(true) P.fueraBase()
    end)
end

return M
end
