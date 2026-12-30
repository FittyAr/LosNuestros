-- Montar una base en cinco pasos: lo que pone LOS y sus pruebas.
return function(J)
local M = {}

function M.mods(L)
    local S = L.Storage
    S.MAX_MAIN = 2
    S.addArea = function(x1, y1, x2, y2) L.partes = L.partes or {} if #L.partes >= 3 then return false end table.insert(L.partes, { x1 = x1, y1 = y1, x2 = x2, y2 = y2 }) return true end
    S.list = function() return L.principales or {} end
    S.set = function(o, n) L.principales = L.principales or {} table.insert(L.principales, { x = o.x, y = o.y, z = 0, index = n, obj = o }) L.almacen = true return true end
end

-- Sin base, con una casa entre 0 y 9, una cocina, un cubo y dos armarios.
local function monta(L)
    local St, de = L.Storage, { base = L.Storage.base, fijar = L.Storage.setBase, dentro = L.Storage.inBase, main = L.Storage.mainOf, edificio = J.edificio, objetos = L.objetos, sinCama = LN.Puente.sinCama }
    L.base, L.almacen, L.partes, L.principales, L.automatico = false, false, nil, nil, false
    St.setBase = function(x1, y1, x2, y2) L.base, L.partes = true, { { x1 = x1, y1 = y1, x2 = x2, y2 = y2 } } end
    St.inBase = function(x, y) for _, p in ipairs(L.partes or {}) do if x >= p.x1 and x <= p.x2 and y >= p.y1 and y <= p.y2 then return true end end return false end
    St.mainOf = function(o, n) for i, s in ipairs(St.list()) do if s.obj == o and s.index == n then return i end end end
    J.edificio = function(x) return x >= 0 and x <= 9 and { getDef = function() return { getX = function() return 0 end, getY = function() return 0 end, getW = function() return 10 end, getH = function() return 8 end } end } or nil end
    local hay = {} for tipo, x in pairs({ stove = 2, bin = 3, wardrobe = 4, crate = 5, shelves = 6 }) do
        local o = { x = x, y = 4 } local c = J.bolsa(tipo) c.getCapacity = function() return x * 10 end o.getContainerCount, o.getContainerByIndex, o.getProperties, o.hasWater, o.getContainer, o.getObjectName, o.getSprite = function() return 1 end, function() return c end, function() end, function() end, function() return c end, function() return "" end, function() end
        hay[x .. ",4"] = { o }
    end
    L.objetos = hay
    return function() St.base, St.setBase, St.inBase, St.mainOf, J.edificio, L.objetos, LN.Puente.sinCama = de.base, de.fijar, de.dentro, de.main, de.edificio, de.objetos, de.sinCama L.partes, L.principales, L.base = nil, nil, true LN.Estado.datos().lugares.refugio, L.datos.puestos, LN.Estado.datos().base.ofrecida = nil, nil, nil end
end

function M.pruebas(P)
    local prueba, igual, llamadas, L = P.prueba, P.igual, P.llamadas, nil

    prueba("asistente: de no tener nada a una base en marcha", function()
        P.base() L = P.L() local desmonta = monta(L) local d = LN.Estado.datos() local sin = { 1, 2 } LN.Puente.sinCama = function() return L.base and sin or {} end
        local function ver() return LN.Canal.pedir("asistente") end local function paso(cual) local _, otra = LN.UI.FilasAsistente.crear(ver(), cual, { valores = { Asistente = true }, elegir = function() end }) return otra end
        local function abierto() return paso(nil)[1].nombre end local function clic(x, y) J.raton(x, y) J.raton(x, y, true) J.raton(x, y) end local function marca(cual) assert(LN.UI.Marcador.empezar({ cual = cual })) end
        igual(ver().base, false) igual(abierto(), LN.T("Asistente_casa")) igual(paso("defensa")[4].nombre, LN.T("Asistente_Antes"), "sin casa, lo demas espera") igual(LN.Canal.pedir("ponalmacen", { x = 4, y = 4, z = 0 }).motivo, "fueraBase")
        marca("casa") J.raton(30, 4) igual(LN.UI.Marcador.comprobar(J.cursor, J.casilla(30, 4)).motivo, "noEdificio") J.raton(4, 4) igual(L.base, false, "mirar no la pone") igual(LN.UI.Marcador.cursor.puede.zona.x2, 10) clic(4, 4) igual(L.base, true) igual(L.partes[1].x1, -1) igual(L.partes[1].y2, 8) igual(J.cursor, nil)
        igual(LN.Canal.pedir("fundar", { x = 4, y = 4, z = 0 }).motivo, "mismaBase") igual(abierto(), LN.T("Asistente_almacen"))
        marca("zona") J.raton(11, 0) J.raton(11, 0, true) J.raton(18, 8, true) J.raton(18, 8) igual(#L.partes, 2, "el patio se suma") igual(L.partes[2].x2, 18) igual(LN.Canal.pedir("fundar", { x = 0, y = 0, z = 0, x2 = 90, y2 = 5 }).motivo, "zonaGrande")
        local function pon(x, probar) return LN.Canal.pedir("ponalmacen", { x = x, y = 4, z = 0, probar = probar }) end igual(pon(2).motivo, "sinContenedor", "en la cocina no") igual(pon(3).motivo, "sinContenedor", "ni en el cubo") igual(pon(7).motivo, "sinContenedor") igual(pon(4, true).ok, true) igual(L.principales, nil)
        marca("almacen") clic(4, 4) igual(#L.principales, 1) igual(#LN.Canal.pedir("marcas", { cual = "almacen" }).puntos, 1) igual(pon(4).motivo, "yaAlmacen") LN.UI.Marcador.terminar() igual(pon(5).ok, true) igual(pon(6).motivo, "muchosAlmacenes")
        igual(abierto(), LN.T("Asistente_camas")) local reparte = LN.Puente.repartirCamas LN.Puente.repartirCamas = function() sin = { 2 } return 1, 0 end local r = LN.Canal.pedir("darcamas") igual(r.ok, true) igual(r.texto, LN.T("Asistente_CamasFaltan", "1", "1")) LN.Puente.repartirCamas = function() sin = {} return 1, 0 end igual(LN.Canal.pedir("darcamas").texto, LN.T("Asistente_CamasBien")) LN.Puente.repartirCamas = reparte
        igual(abierto(), LN.T("Asistente_defensa")) L.Auto.isNearBase = function() return true end marca("guardia") clic(8, 5) LN.UI.Marcador.terminar() igual(abierto(), LN.T("Asistente_defensa"), "falta el refugio") marca("refugio") clic(6, 6) igual(abierto(), LN.T("Asistente_gente"))
        r = LN.Canal.pedir("trabajar") igual(r.ok, true) igual(L.automatico, true, "tambien arranca el reparto") for _, id in ipairs(LN.Puente.miembros()) do L.fichas[id].order = { kind = "chores", auto = true } end igual(ver().trabajan, #LN.Puente.miembros()) igual(abierto(), LN.T("Asistente_Listo"))
        desmonta() P.fueraBase()
    end)

    prueba("asistente: se ofrece una vez y se puede callar", function()
        P.base() L = P.L() local desmonta = monta(L) local d = LN.Estado.datos() d.avisos = {} local function avisos() return #(LN.Canal.pedir("avisos") or {}) end
        LN.Config.fijar("Asistente", false) LN.Asistente.repasar() igual(avisos(), 0) LN.Config.fijar("Asistente", true) LN.Asistente.repasar() LN.Asistente.repasar() igual(avisos(), 1) igual(d.avisos[1].accion.pagina, "asistente")
        LN.Panel.abrir() local p = LN.Panel.instancia p:actualizar() local boton for _, b in ipairs(p.botones) do if b.pagina.id == "base" then boton = b end end boton.alPulsar() igual(p.pagina.id, "asistente") J.pintar(p) p:irA("base/estado") igual(p.pagina.id, "base", "las pestañas siguen a mano") igual(p.listaOrdenes.dataSource[1].boton, LN.T("Asistente_Boton"))
        LN.Config.fijar("Asistente", false) p:actualizar() boton.alPulsar() igual(p.pagina.id, "base") LN.Config.fijar("Asistente", true) p:actualizar() L.base, L.almacen = true, true boton.alPulsar() igual(p.pagina.id, "base", "con base no hace falta")
        for _, q in ipairs(LN.UI.FilasAsistente.PASOS) do for _, k in ipairs({ "", "_1", "_2" }) do assert(LN.TO("Asistente_" .. q.id .. k), q.id .. k) end for _, c in ipairs(q.marca or {}) do assert(LN.TO("Asistente_Marcar_" .. c) and LN.TO("Asistente_Marcar_" .. c .. "_ayuda"), c) end end
        d.avisos = {} p:setVisible(false) desmonta() P.fueraBase()
    end)
end

--- Para la captura: asistente [paso].
function M.escena(p, L, cual)
    monta(L) L.Auto.isNearBase = function() return true end
    if cual then LN.Canal.pedir("fundar", { x = 4, y = 4, z = 0 }) end
    LN.Puente.sinCama = function() return { 1, 2 } end
    p.paso = cual p:irA("asistente")
end

return M
end
