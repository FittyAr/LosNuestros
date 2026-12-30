-- Diario: lo último que pasó, los que siguen y los que cayeron.

require "LosNuestros/LN_Filas"

local C = LN.Tema.COLOR
local Comun = LN.UI.Filas
local Filas = {}
LN.UI.FilasDiario = Filas

local ULTIMAS = 8
local ICONO = { llegada = "integrantes", marcha = "integrantes", caida = "caidos", perdido = "falta", vuelta = "integrantes", mision = "mision", obra = "obras", vecino = "vecinos", peligro = "aviso", mudanza = "mudanza", relevo = "relevo" }
local COLOR = { llegada = C.bien, vuelta = C.bien, marcha = C.regular, perdido = C.regular, caida = C.mal, peligro = C.regular }

local function hazanas(p)
    local t = LN.T("Diario_Zombis", tostring(p.zombis))
    if p.personas > 0 then t = t .. ", " .. LN.T("Diario_Personas", tostring(p.personas)) end
    if p.arma then t = t .. ". " .. LN.T("Diario_Arma", p.arma) end
    return t
end

local function padre(t, h, id, icono, n, color)
    local abierta = h.abiertas["diario_" .. id]
    t[#t + 1] = {
        dibujar = Comun.padre, icono = icono, nombre = LN.T("Diario_" .. id), abierta = abierta, detalle = tostring(n), colorDetalle = color or C.tenue, ayuda = LN.T("Diario_" .. id .. "_ayuda"),
        pulsar = function()
            h.abiertas["diario_" .. id] = not abierta or nil
            h.actualizar()
        end,
    }
    return abierta
end

local function nota(t, n, hondo)
    t[#t + 1] = { dibujar = Comun.detalle, hondo = hondo, parte = 0.82, icono = ICONO[n.tipo] or "diario", color = COLOR[n.tipo] or C.texto, nombre = n.texto, detalle = n.fecha, ayuda = n.texto }
end

--- h: { abiertas, actualizar }.
function Filas.seccion(t, d, h)
    if not d then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } return end
    t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T(d.apagado and "Diario_Apagado" or "Diario_Resumen", tostring(d.dias), tostring(d.zombis)) }
    if padre(t, h, "Gente", "integrantes", #d.gente) then
        for _, p in ipairs(d.gente) do
            t[#t + 1] = { dibujar = Comun.detalle, hondo = true, parte = 0.45, icono = "integrantes", nombre = p.nombre, detalle = LN.T("Diario_DiasZombis", tostring(p.dias), tostring(p.zombis)), ayuda = hazanas(p) }
        end
    end
    if #d.caidos > 0 and padre(t, h, "Caidos", "caidos", #d.caidos, C.regular) then
        for _, p in ipairs(d.caidos) do
            t[#t + 1] = {
                dibujar = Comun.detalle, hondo = true, parte = 0.4, icono = "caidos", color = C.tenue, nombre = p.nombre, detalle = LN.T("Diario_Caido", p.fecha, tostring(p.dias)), boton = p.x and LN.T("Boton_Senalar"),
                ayuda = LN.T("Diario_Caido_ayuda", LN.T("Causa_" .. p.causa), hazanas(p)),
                pulsar = p.x and function(fila, x, ancho) if Comun.enBoton(fila, x, ancho) then Comun.senalar(p) end end or nil,
            }
        end
    end
    for i = 1, math.min(ULTIMAS, #d.notas) do nota(t, d.notas[i]) end
    if #d.notas > ULTIMAS and padre(t, h, "Antes", "diario", #d.notas - ULTIMAS) then
        for i = ULTIMAS + 1, #d.notas do nota(t, d.notas[i], true) end
    end
end

return Filas
