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

--- datos: respuesta de "base". ordenes: estado de las órdenes para la selección.
function Filas.crear(datos, ordenes, alCambiar, alOrdenar)
    local t = {}
    if not datos.base or not datos.almacen then
        t[1] = { dibujar = Comun.nota, nombre = LN.T(datos.base and "Base_SinAlmacen" or "Base_SinBase") }
    end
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
