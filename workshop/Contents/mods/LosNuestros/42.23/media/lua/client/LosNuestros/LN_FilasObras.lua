-- Obras: lo pendiente en la página de la base y la página para elegir qué construir.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Buscador"
require "LosNuestros/LN_FilasComunidad"

local C = LN.Tema.COLOR
local Comun, Buscador = LN.UI.Filas, LN.UI.Buscador
local Filas = {}
LN.UI.FilasObras = Filas

local COLOR = { enMarcha = C.radio, espera = C.bien, sinMaterial = C.regular, sinSaber = C.mal, fallo = C.mal, apagadas = C.tenue }
local GRUPO = { agua = "agua", huerto = "cultivar", almacen = "almacen", dormitorio = "cama", comedor = "servir", mando = "radio", estructura = "tablas", ambientes = "puerta", bases = "base", corrales = "animales" }

-- { tipo, nombre }: un objeto, o "una radio cualquiera".
local function material(m)
    local que, textura = Buscador.objeto(m.tipo)
    return m.nombre and LN.T("Vale_" .. m.nombre) or que, textura
end

local function motivo(clave) return LN.UI.FilasComunidad.motivo(clave) end

local function muro(t, m, h)
    if not m then return end
    local hecho = m.activo and LN.T("Obra_Muro_Va", tostring(m.hecho), tostring(m.total)) or LN.T(m.propio and "Obra_Muro_Trazado" or "Obra_Muro_No")
    local que = not m.activo and "empezar" or m.parado and "seguir" or "parar"
    t[#t + 1] = { dibujar = Comun.titulo, icono = "tapiar", nombre = LN.T("Obra_Muro") }
    t[#t + 1] = {
        dibujar = Comun.detalle, icono = "tapiar", color = m.activo and not m.parado and C.radio or C.tenue, parte = 0.4, nombre = LN.T("Obra_Muro_Estado"),
        detalle = m.parado and LN.T("Obra_Muro_Parado", hecho) or hecho, boton = m.trazado and LN.T("Obra_Muro_" .. que) or nil, ayuda = LN.T("Obra_Muro_ayuda"),
        pulsar = m.trazado and function()
            LN.Canal.pedir("muro", { que = que })
            h.actualizar()
        end or nil,
    }
    local function marcar(cual, icono) t[#t + 1] = { dibujar = Comun.accion, icono = icono, nombre = LN.T("Marcar_" .. cual), ayuda = LN.T("Marcar_" .. cual .. "_ayuda"), pulsar = function() LN.UI.Marcador.empezar({ cual = cual }) end } end
    marcar("muro", "tapiar")
    if m.propio then marcar("ampliar", "mas") end
    if m.trazado then marcar("puerta", "puerta") end
    t[#t + 1] = { dibujar = Comun.detalle, icono = "ajustes", nombre = LN.T("Obra_Muro_Mas"), detalle = "", ayuda = LN.T("Obra_Muro_Mas_ayuda"), pulsar = function() h.avanzado("muro") end }
end

local function obra(t, o, h)
    local nombre, clave = LN.T("Obra_" .. o.id), "obra" .. o.n
    local abierta = h.cerradas[clave] == false
    t[#t + 1] = {
        dibujar = Comun.padre, icono = "obras", nombre = nombre, abierta = abierta, colorDetalle = COLOR[o.estado],
        detalle = o.estado == "fallo" and motivo(o.fallo) or LN.T("Obra_Estado_" .. o.estado, o.quien or "", o.habilidad or "", tostring(o.nivel or 0)), ayuda = LN.T("Obra_Estado_" .. o.estado .. "_ayuda"),
        pulsar = function()
            h.cerradas[clave] = abierta or false
            h.actualizar()
        end,
    }
    if not abierta then return end
    if o.son then t[#t + 1] = { dibujar = Comun.detalle, hondo = true, icono = "obras", nombre = LN.T("Plano_Avance"), detalle = LN.T("Plano_Avance_Van", tostring(o.van), tostring(o.son)), ayuda = LN.T("Plano_Avance_ayuda") } end
    for _, m in ipairs(o.materiales) do
        local que, textura = material(m)
        local listo = m.puesto >= m.n
        t[#t + 1] = {
            dibujar = Comun.detalle, hondo = true, icono = "objeto", textura = textura, nombre = que, color = listo and C.bien or m.hay >= m.n - m.puesto and C.texto or C.regular,
            detalle = listo and LN.T("Obra_Listo", tostring(m.n)) or LN.T("Obra_Material", tostring(m.puesto), tostring(m.n), tostring(m.hay)), ayuda = LN.T("Obra_Material_ayuda"),
        }
    end
    local function accion(id, icono, fn)
        t[#t + 1] = { dibujar = Comun.accion, hondo = true, icono = icono, nombre = LN.T("Obra_" .. id), ayuda = LN.T("Obra_" .. id .. "_ayuda"), pulsar = fn }
    end
    accion("Senalar", "senal", function() Comun.senalar({ x = o.x, y = o.y, z = o.z, nombre = nombre }) end)
    if o.estado == "fallo" then accion("Insistir", "refresco", function() LN.Canal.pedir("insistirobra", { n = o.n }) h.actualizar() end) end
    -- Un plano empezado ya no se gira.
    if not o.son or o.van == 0 then
        accion("Girar", "rueda", function()
            local ok = LN.Canal.pedir("girarobra", { n = o.n }) == true
            h.decir(LN.T(ok and "Obra_Girada" or "Plano_NoGira", nombre), ok and C.bien or C.mal)
            h.actualizar()
        end)
    end
    accion("Quitar", "quitar", function()
        local ok = LN.Canal.pedir("quitarobra", { n = o.n }) == true
        h.decir(LN.T(ok and "Obra_Quitada" or "Obra_NoQuitada", nombre), ok and C.bien or C.mal)
        h.actualizar()
    end)
end

function Filas.seccion(t, datos, h)
    if not datos then return end
    if #datos.lista == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Obra_Ninguna") } end
    for _, o in ipairs(datos.lista) do obra(t, o, h) end
    t[#t + 1] = { dibujar = Comun.accion, icono = "mas", nombre = LN.T("Obra_Anadir"), ayuda = LN.T("Obra_Anadir_ayuda"), pulsar = function() h.irA("obras") end }
    muro(t, datos.muro, h)
end

--- o: { id, que, plano, giros }, como en "obras".
function Filas.marcar(o) return LN.UI.Marcador.empezar({ cual = "obra", id = o.id, que = o.que, plano = o.plano, giros = o.giros, nombre = LN.T("Obra_" .. o.id) }) end

--- La lista de "obras" por grupos, en su orden: { { id, icono, nombre, lista } }.
function Filas.grupos(lista)
    local t, por = {}, {}
    for _, o in ipairs(lista) do
        local g = por[o.grupo]
        if not g then
            g = { id = o.grupo, icono = GRUPO[o.grupo], nombre = LN.T("ObraGrupo_" .. o.grupo), lista = {} }
            por[o.grupo], t[#t + 1] = g, g
        end
        g.lista[#g.lista + 1] = o
    end
    return t
end

local function opcion(o)
    local piezas = {}
    for _, m in ipairs(o.materiales) do if not (o.plano and m.tipo == "Base.Hammer") then piezas[#piezas + 1] = LN.T("Obra_Pieza", tostring(m.n), (material(m))) end end
    local pide = o.nivel > 0 and LN.T("Obra_Pide", o.habilidad, tostring(o.nivel)) or ""
    return {
        dibujar = Comun.detalle, hondo = true, icono = "obras", color = o.sabe and C.bien or C.regular, parte = 0.5, nombre = LN.T("Obra_" .. o.id), boton = LN.T("Marcar_Boton"),
        detalle = o.plano and LN.T(o.nivel > 0 and "Plano_Medida" or "Plano_Tamano", tostring(o.ancho), tostring(o.alto), pide) or pide,
        ayuda = LN.T(o.plano and "Plano_Pieza_ayuda" or "Obra_Pieza_ayuda", table.concat(piezas, ", "), o.sabe or LN.T("Formacion_Nadie")),
        pulsar = function() Filas.marcar(o) end,
    }
end

--- Página para elegir. h: { volver, cerradas, actualizar }.
function Filas.elegir(lista, h)
    local t = { { dibujar = Comun.accion, icono = "base", nombre = LN.T("Existencia_Volver"), ayuda = LN.T("Obra_Volver_ayuda"), pulsar = h.volver }, { dibujar = Comun.nota, nombre = LN.T("Obra_Donde") } }
    for _, g in ipairs(Filas.grupos(lista)) do
        local clave = "catalogo_" .. g.id
        local abierta = h.cerradas[clave] == false
        t[#t + 1] = {
            dibujar = Comun.padre, icono = g.icono, nombre = g.nombre, abierta = abierta, detalle = tostring(#g.lista), ayuda = LN.T("ObraGrupo_" .. g.id .. "_ayuda"),
            pulsar = function()
                h.cerradas[clave] = abierta or false
                h.actualizar()
            end,
        }
        if abierta then for _, o in ipairs(g.lista) do t[#t + 1] = opcion(o) end end
    end
    if #lista == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } end
    return t
end

return Filas
