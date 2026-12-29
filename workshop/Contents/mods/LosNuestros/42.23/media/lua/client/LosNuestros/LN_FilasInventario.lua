-- Página con lo que lleva una persona. Solo se mira: para dar o pedir algo se abre el intercambio.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Buscador"

local C = LN.Tema.COLOR
local Comun, Buscador = LN.UI.Filas, LN.UI.Buscador
local Filas = {}
LN.UI.FilasInventario = Filas

local function grupo(t, icono, nombre, cosas)
    if #cosas == 0 then return end
    t[#t + 1] = { dibujar = Comun.titulo, icono = icono, nombre = nombre }
    for _, x in ipairs(cosas) do
        local n, textura = Buscador.objeto(x.tipo)
        local partes = {}
        if x.n > 1 then partes[1] = LN.T("Inventario_Veces", tostring(x.n)) end
        if x.estado then partes[#partes + 1] = LN.T("Inventario_Estado", tostring(math.floor(x.estado * 100 + 0.5))) end
        t[#t + 1] = {
            dibujar = Comun.detalle, icono = "objeto", textura = textura, nombre = n, detalle = table.concat(partes, ", "),
            colorDetalle = x.estado and LN.Tema.colorNivel(x.estado) or C.tenue, ayuda = n,
        }
    end
end

--- r: respuesta de "inventario". h: { abrir(), ficha(), volver() }.
function Filas.crear(r, h)
    local t = { { dibujar = Comun.accion, icono = "anterior", nombre = LN.T("Inventario_Volver"), ayuda = LN.T("Inventario_Volver"), pulsar = h.volver } }
    if not r then
        t[2] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") }
        return t
    end
    local peso = string.format("%.1f", r.peso or 0)
    t[#t + 1] = {
        dibujar = Comun.detalle, icono = "inventario", color = C.acento, nombre = LN.T("Inventario_De", r.nombre), ayuda = LN.T(r.presente and "Inventario_Ahora" or "Inventario_Antes"),
        detalle = r.maximo and LN.T("Inventario_PesoDe", peso, tostring(math.floor(r.maximo + 0.5))) or LN.T("Inventario_Peso", peso),
        colorDetalle = r.maximo and r.peso > r.maximo and C.mal or C.tenue,
    }
    t[#t + 1] = {
        dibujar = Comun.accion, icono = "intercambiar", nombre = LN.T("Orden_intercambiar"), apagada = not r.cerca, detalle = not r.cerca and LN.T("Motivo_acercate") or nil,
        ayuda = LN.T("Ayuda_intercambiar"), pulsar = r.cerca and h.abrir or nil,
    }
    t[#t + 1] = { dibujar = Comun.accion, icono = "ficha", nombre = LN.T("Orden_ficha"), ayuda = LN.T("Ayuda_ficha"), pulsar = h.ficha }
    local antes = #t
    grupo(t, "combate", LN.T("Inventario_Manos"), r.manos.cosas)
    grupo(t, "coser", LN.T("Inventario_Puesto"), r.puesto.cosas)
    grupo(t, "integrantes", LN.T("Inventario_Encima"), r.encima.cosas)
    for _, b in ipairs(r.bolsas) do grupo(t, "catmochilas", LN.T("Inventario_Dentro", (Buscador.objeto(b.tipo))), b.cosas) end
    if #t == antes then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Inventario_Nada") } end
    return t
end

return Filas
