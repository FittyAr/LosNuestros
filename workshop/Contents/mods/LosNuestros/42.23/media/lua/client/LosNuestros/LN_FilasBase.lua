-- Página de la base: quién se queda, turnos, trabajo automático y reservas mínimas.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_FilasBusqueda"
require "LosNuestros/LN_FilasComunidad"

local C = LN.Tema.COLOR
local Comun, Busqueda, Comunidad = LN.UI.Filas, LN.UI.FilasBusqueda, LN.UI.FilasComunidad
local Filas = {}
LN.UI.FilasBase = Filas

local function reserva(r, contado, alCambiar)
    local c = LN.Categorias.porId[r.id]
    local hay = contado and tostring(r.hay) or "?"
    local color = r.minimo == 0 and C.tenue or not contado and C.regular or r.hay >= r.minimo and C.bien or r.hay * 2 >= r.minimo and C.regular or C.mal
    return {
        dibujar = Comun.numero, icono = c.icono, nombre = LN.T("Categoria_" .. r.id), colorValor = color, ayuda = LN.T("Reserva_Ayuda"),
        textoValor = r.minimo == 0 and hay or LN.T("Salida_Progreso", hay, tostring(r.minimo)),
        pulsar = function(d, x, ancho)
            local sentido = Comun.parteNumero(d, x, ancho)
            if not sentido then return end
            LN.Canal.pedir("reserva", { id = r.id, cantidad = Busqueda.paso(r.minimo, sentido) })
            alCambiar()
        end,
    }
end

-- Estado de cada uno -> icono y color. Con clic, quien no trabaja queda asignado a la base.
local ESTADO = {
    trabaja = { "marcada", C.bien }, alDia = { "marcada", C.bien }, defiende = { "marcada", C.bien }, duerme = { "duerme", C.radio },
    necesidades = { "hambre", C.regular }, sinMaterial = { "aviso", C.regular }, sinAlmacen = { "aviso", C.mal }, sinTareas = { "aviso", C.mal },
    alarma = { "alerta", C.mal }, contigo = { "sinmarcar", C.regular }, otra = { "sinmarcar", C.tenue },
}
local PENDIENTE = { alarma = true, contigo = true, otra = true }

local function trabajo(t, datos, integrantes, alCambiar, alOrdenar)
    local de = {}
    for _, p in ipairs(integrantes) do de[p.id] = p end
    if datos.alarma then
        t[#t + 1] = {
            dibujar = Comun.accion, icono = "alerta", nombre = LN.T("Trabajo_FinAlarma"), ayuda = LN.T("Trabajo_FinAlarma_ayuda"),
            pulsar = function()
                LN.Canal.pedir("finalarma")
                alCambiar()
            end,
        }
    end
    t[#t + 1] = { dibujar = Comun.titulo, icono = "integrantes", nombre = LN.T("Trabajo_Titulo") }
    for _, q in ipairs(datos.trabajo) do
        local p, e = de[q.id], ESTADO[q.estado]
        if p then
            local propio = q.estado ~= "trabaja" and q.estado ~= "otra" and LN.T("Trabajo_" .. q.estado)
            t[#t + 1] = {
                dibujar = Comun.detalle, parte = 0.45, icono = e[1], color = e[2], nombre = p.nombre, detalle = propio or p.actividad,
                ayuda = LN.T(PENDIENTE[q.estado] and "Trabajo_Asignar" or "Trabajo_" .. q.estado .. "_ayuda"),
                pulsar = PENDIENTE[q.estado] and function() alOrdenar("asignar", { ok = true }, { q.id }) end or nil,
            }
        end
    end
    if datos.cocina then
        local lista = datos.cocina == "lista"
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.3, icono = "cocinar", color = lista and C.bien or C.regular, nombre = LN.T("Cocina"),
            detalle = LN.T("Cocina_" .. datos.cocina), ayuda = LN.T("Cocina_" .. datos.cocina .. "_ayuda"),
        }
    end
    t[#t + 1] = { dibujar = Comun.titulo, icono = "maletero", nombre = LN.T("CocheBase_Titulo") }
    t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T(#datos.coches > 0 and "CocheBase_Nota" or "CocheBase_Ninguno") }
    local marcados = 0
    for _, v in ipairs(datos.coches) do if v.marcado then marcados = marcados + 1 end end
    for _, v in ipairs(datos.coches) do
        t[#t + 1] = {
            dibujar = Comun.casilla, icono = "coche", valor = v.marcado, nombre = LN.T(v.cerrado and "CocheBase_Cerrado" or "CocheBase_Objetos", v.nombre, tostring(v.objetos)),
            ayuda = LN.T(marcados >= 2 and not v.marcado and "CocheBase_Tope" or "CocheBase_ayuda"),
            pulsar = function()
                LN.Canal.pedir("cochebase", { id = v.id, si = not v.marcado })
                alCambiar()
            end,
        }
    end
end

--- datos: respuesta de "base". r: respuesta de "panel" para la selección. alOrdenar(orden, estado, ids).
function Filas.crear(datos, r, alCambiar, alOrdenar)
    local t, ordenes = {}, r.ordenes
    if not datos.base or not datos.almacen then
        t[1] = { dibujar = Comun.nota, nombre = LN.T(datos.base and "Base_SinAlmacen" or "Base_SinBase") }
    end
    if datos.base then trabajo(t, datos, r.integrantes, alCambiar, alOrdenar) end
    t[#t + 1] = { dibujar = Comun.titulo, icono = "asignar", nombre = LN.T("Seccion_asignacion") }
    for _, o in ipairs(LN.Catalogo.ORDENES) do
        if o.seccion == "asignacion" then t[#t + 1] = Comunidad.orden(o, ordenes[o.id], alOrdenar) end
    end
    t[#t + 1] = {
        dibujar = Comun.casilla, icono = "automatico", nombre = LN.T("Base_Automatico"), valor = datos.automatico, ayuda = LN.T("Base_Automatico_ayuda"),
        pulsar = function()
            LN.Canal.pedir("automatico", { valor = not datos.automatico })
            alCambiar()
        end,
    }
    t[#t + 1] = { dibujar = Comun.titulo, icono = "reserva", nombre = LN.T("Reserva_Titulo") }
    t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Reserva_" .. datos.motivo) }
    for _, r in ipairs(datos.reservas) do t[#t + 1] = reserva(r, datos.contado, alCambiar) end
    t[#t + 1] = { dibujar = Comun.titulo, icono = "explorar", nombre = LN.T("Salida_Fuera") }
    local antes = #t
    Busqueda.salidas(t, datos.salidas, "reserva")
    if #t == antes then t[#t] = nil end
    Busqueda.informe(t, datos.informes, "reserva")
    return t
end

return Filas
