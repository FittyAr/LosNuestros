-- Lo que hace falta de LOS para fabricar, y las pruebas de las funciones de comunidad.
return function(J)
local M = {}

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
    elseif vista == "elegir" then p:irA("existencias")
    else return false end
    return true
end

return M
end
