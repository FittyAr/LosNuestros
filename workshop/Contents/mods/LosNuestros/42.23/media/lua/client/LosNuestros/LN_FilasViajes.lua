-- Página de misiones: los últimos viajes en vehículo y las notas del mapa.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Mapa"

local C = LN.Tema.COLOR
local Comun = LN.UI.Filas
local Filas = {}
LN.UI.FilasViajes = Filas

local COLOR = { llego = C.bien, siguio = C.bien, corto = C.regular, perdido = C.mal, lejos = C.tenue }

local function sinMapa(h) h.decir(LN.T("Motivo_sinMapa"), C.regular) end

local function nota(texto) return { dibujar = Comun.nota, nombre = texto } end

--- h: { abiertas, actualizar, decir }.
function Filas.viajes(h)
    local d, t = LN.Canal.pedir("viajes", { abierto = h.abiertas.viaje }), {}
    if not d then return { nota(LN.T("Motivo_noDisponible")) } end
    if d.apagado then t[1] = nota(LN.T("Viajes_Apagado")) end
    if #d.lista == 0 then
        t[#t + 1] = nota(LN.T("Viajes_Ninguno"))
        return t
    end
    for _, v in ipairs(d.lista) do
        local abierto = v.n == h.abiertas.viaje
        local como = v.como or "marcha"
        t[#t + 1] = {
            dibujar = Comun.padre, icono = "volante", nombre = LN.T("Viajes_De", v.nombre, v.coche), abierta = abierto, colorDetalle = COLOR[como] or C.radio,
            detalle = LN.T("Viajes_Como_" .. como), ayuda = LN.T("Viajes_Resumen", v.fecha, tostring(v.casillas), tostring(v.minutos)),
            pulsar = function()
                h.abiertas.viaje = not abierto and v.n or nil
                h.actualizar()
            end,
        }
        if abierto then
            t[#t + 1] = { dibujar = Comun.detalle, hondo = true, icono = "hora", nombre = v.fecha, detalle = LN.T("Viajes_Distancia", tostring(v.casillas), tostring(v.minutos)) }
            t[#t + 1] = {
                dibujar = Comun.detalle, hondo = true, icono = "cultivar", nombre = LN.T("Viajes_Campo"), detalle = LN.T("Viajes_Casillas", tostring(v.campo)), ayuda = LN.T("Viajes_Campo_ayuda"),
                colorDetalle = v.campo > v.casillas * 0.1 and C.regular or C.bien,
            }
            if v.porque then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Conductor_Fin", LN.T("Conductor_Fin_" .. v.porque)) } end
            for _, s in ipairs(v.sucesos or {}) do
                local q = LN.Mapa.SUCESO[s.que]
                t[#t + 1] = {
                    dibujar = Comun.detalle, hondo = true, icono = q.icono, color = q.color, nombre = LN.T("Viajes_Suceso_" .. s.que), detalle = s.x .. ", " .. s.y, boton = LN.T("Boton_Senalar"), ayuda = LN.T("Viajes_Suceso_ayuda"),
                    pulsar = function(fila, x, ancho) if Comun.enBoton(fila, x, ancho) then Comun.senalar({ x = s.x, y = s.y, z = 0, nombre = LN.T("Viajes_Suceso_" .. s.que) }) end end,
                }
            end
            t[#t + 1] = {
                dibujar = Comun.accion, hondo = true, icono = "viajes", nombre = LN.T("Viajes_Ver"), ayuda = LN.T("Viajes_Ver_ayuda"),
                pulsar = function() if not LN.Mapa.verRuta({ puntos = v.puntos, sucesos = v.sucesos, nombre = v.nombre }) then sinMapa(h) end end,
            }
        end
    end
    t[#t + 1] = {
        dibujar = Comun.accion, mal = true, icono = "quitar", nombre = LN.T("Viajes_Vaciar"), ayuda = LN.T("Viajes_Vaciar_ayuda"),
        pulsar = function()
            LN.Canal.pedir("vaciarviajes")
            h.actualizar()
        end,
    }
    return t
end

function Filas.notas(h)
    local lista = LN.Canal.pedir("notas")
    if not lista then return { nota(LN.T("Motivo_noDisponible")) } end
    if not h.valores.NotasMapa then return { nota(LN.T("Nota_Apagadas")) } end
    if #lista == 0 then return { nota(LN.T("Nota_Ninguna")) } end
    local t = { nota(LN.T("Nota_Explica")) }
    for _, e in ipairs(lista) do
        local q = LN.Mapa.NOTA[e.tipo]
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.62, icono = q.icono, color = q.color, nombre = e.titulo, detalle = LN.T("Nota_A", tostring(e.distancia)), boton = LN.T("Nota_Ver"), ayuda = LN.T("Nota_Fila_ayuda", e.titulo, LN.Mapa.cuando(e)),
            pulsar = function(fila, x, ancho)
                if not Comun.enBoton(fila, x, ancho) then Comun.senalar({ x = e.x, y = e.y, z = 0, nombre = e.titulo })
                elseif not LN.Mapa.abrir(e.x, e.y) then sinMapa(h) end
            end,
            pulsarDerecho = function()
                LN.Canal.pedir("borrarnota", { n = e.n })
                h.actualizar()
            end,
        }
    end
    return t
end

return Filas
