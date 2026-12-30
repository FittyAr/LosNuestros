-- Obras: lo pendiente en la página de la base y la página para elegir qué construir.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Buscador"
require "LosNuestros/LN_FilasComunidad"

local C = LN.Tema.COLOR
local Comun, Buscador = LN.UI.Filas, LN.UI.Buscador
local Filas = {}
LN.UI.FilasObras = Filas

local COLOR = { enMarcha = C.radio, espera = C.bien, sinMaterial = C.regular, sinSaber = C.mal, fallo = C.mal, apagadas = C.tenue }
local GRUPO = { agua = "agua", huerto = "cultivar", almacen = "almacen", dormitorio = "cama", comedor = "servir" }

local function motivo(clave) return LN.UI.FilasComunidad.motivo(clave) end

--- Pide una obra y dice cómo ha ido. d: { id, x, y, z }.
function Filas.pedir(d)
    local r = LN.Canal.pedir("obra", d) or { ok = false, motivo = "noDisponible" }
    return r.ok, r.ok and LN.T("Obra_Pedida", LN.T("Obra_" .. d.id)) or LN.T("Obra_No", LN.T("Obra_" .. d.id), motivo(r.motivo))
end

local function muro(t, m, h)
    if not m then return end
    local hecho = m.activo and LN.T("Obra_Muro_Va", tostring(m.hecho), tostring(m.total)) or LN.T("Obra_Muro_No")
    t[#t + 1] = {
        dibujar = Comun.detalle, icono = "tapiar", color = m.activo and not m.parado and C.radio or C.tenue, parte = 0.4, nombre = LN.T("Obra_Muro"),
        detalle = m.parado and LN.T("Obra_Muro_Parado", hecho) or hecho, boton = LN.T(m.activo and (m.parado and "Obra_Muro_Seguir" or "Obra_Muro_Parar") or "Obra_Muro_Trazar"), ayuda = LN.T("Obra_Muro_ayuda"),
        pulsar = function(d, x, ancho)
            if m.activo and Comun.enBoton(d, x, ancho) then LN.Canal.pedir("muro", { parar = not m.parado }) h.actualizar() else h.avanzado("muro") end
        end,
    }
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
    for _, m in ipairs(o.materiales) do
        local que, textura = Buscador.objeto(m.tipo)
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
    accion("Girar", "rueda", function()
        if LN.Canal.pedir("girarobra", { n = o.n }) then h.decir(LN.T("Obra_Girada", nombre), C.bien) end
        h.actualizar()
    end)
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
    muro(t, datos.muro, h)
    t[#t + 1] = { dibujar = Comun.accion, icono = "mas", nombre = LN.T("Obra_Anadir"), ayuda = LN.T("Obra_Anadir_ayuda"), pulsar = function() h.irA("obras") end }
end

--- Página para elegir. h: { volver, decir }.
function Filas.elegir(lista, h)
    local t, grupo = { { dibujar = Comun.accion, icono = "base", nombre = LN.T("Existencia_Volver"), ayuda = LN.T("Obra_Volver_ayuda"), pulsar = h.volver }, { dibujar = Comun.nota, nombre = LN.T("Obra_Donde") } }, nil
    for _, o in ipairs(lista) do
        if o.grupo ~= grupo then
            grupo = o.grupo
            t[#t + 1] = { dibujar = Comun.titulo, icono = GRUPO[grupo], nombre = LN.T("ObraGrupo_" .. grupo) }
        end
        local piezas = {}
        for _, m in ipairs(o.materiales) do piezas[#piezas + 1] = LN.T("Obra_Pieza", tostring(m.n), (Buscador.objeto(m.tipo))) end
        t[#t + 1] = {
            dibujar = Comun.detalle, icono = "obras", color = o.sabe and C.bien or C.regular, parte = 0.5, nombre = LN.T("Obra_" .. o.id), boton = LN.T("Obra_Aqui"),
            detalle = o.nivel > 0 and LN.T("Obra_Pide", o.habilidad, tostring(o.nivel)) or "", ayuda = LN.T("Obra_Pieza_ayuda", table.concat(piezas, ", "), o.sabe or LN.T("Formacion_Nadie")),
            pulsar = function()
                local ok, texto = Filas.pedir({ id = o.id })
                h.decir(texto, ok and C.bien or C.mal)
            end,
        }
    end
    if #lista == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } end
    return t
end

return Filas
