-- Mudanza: contar la base, elegir la nueva y seguir los viajes.

require "LosNuestros/LN_Filas"

local C = LN.Tema.COLOR
local Comun = LN.UI.Filas
local Filas = {}
local CONFIRMA = 4000 -- Milisegundos para pulsar otra vez.
local pedido = 0
LN.UI.FilasMudanza = Filas

--- h: { decir, actualizar }.
function Filas.seccion(t, m, h)
    if not m then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } return end
    local function accion(id, que, icono, dicho, seguro)
        t[#t + 1] = {
            dibujar = Comun.accion, mal = icono == "quitar", principal = que == "preparar", icono = icono, nombre = LN.T("Mudanza_" .. id), ayuda = LN.T("Mudanza_" .. id .. "_ayuda"),
            pulsar = function()
                if seguro and getTimestampMs() - pedido > CONFIRMA then
                    pedido = getTimestampMs()
                    return h.decir(LN.T(seguro), C.regular)
                end
                pedido = 0
                local r = LN.Canal.pedir("mudanza", { que = que }) or { motivo = "noDisponible" }
                if not r.ok then h.decir(LN.T("Motivo_" .. (r.motivo or "noDisponible")), C.mal)
                elseif dicho then h.decir(LN.T(dicho), C.bien) end
                h.actualizar()
            end,
        }
    end
    local function marcar(id, cual, icono) t[#t + 1] = { dibujar = Comun.accion, icono = icono, nombre = LN.T("Mudanza_" .. id), ayuda = LN.T("Mudanza_" .. id .. "_ayuda"), pulsar = function() LN.UI.Marcador.empezar({ cual = cual }) end } end
    local function dato(id, icono, detalle, color, ayuda)
        t[#t + 1] = { dibujar = Comun.detalle, parte = 0.4, icono = icono, nombre = LN.T("Mudanza_" .. id), detalle = detalle, colorDetalle = color, ayuda = ayuda or LN.T("Mudanza_" .. id .. "_ayuda") }
    end
    if not m.fase then
        t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Mudanza_Explica") }
        if m.entregas > 0 then dato("Descarga", "maletero", tostring(m.entregas), C.regular) end
        return accion("Preparar", "preparar", "mudanza", "Mudanza_Contando")
    end
    if m.contando then dato("Cuenta", "refresco", LN.T("Mudanza_Contando"), C.regular)
    else dato("Queda", "mudanza", LN.T("Mudanza_Total", tostring(m.muebles), tostring(m.objetos), tostring(m.peso)), C.bien) end
    if m.faltan > 0 then dato("SinVer", "aviso", tostring(m.faltan), C.regular) end
    if m.quedan > 0 then dato("SeQueda", "aviso", tostring(m.quedan), C.tenue) end
    if m.fase ~= "activa" then
        marcar("Aqui", "base", "base")
        accion("Mapa", "mapa", "zona")
        return accion("Cancelar", "cancelar", "quitar")
    end
    dato("Viajes", "maletero", LN.T("Mudanza_ViajesDe", tostring(m.viajes), tostring(m.enCamino)), C.radio)
    if m.motivo then dato("Espera", "relajarse", LN.TO("Mudanza_no_" .. m.motivo) or LN.T("Motivo_" .. m.motivo), C.regular) end
    if m.entregas > 0 then dato("Descarga", "maletero", tostring(m.entregas), C.regular) end
    t[#t + 1] = {
        dibujar = Comun.detalle, parte = 0.4, icono = "senal", nombre = LN.T("Mudanza_Punto"), boton = LN.T("Boton_Senalar"), ayuda = LN.T("Mudanza_Punto_ayuda"),
        pulsar = function(fila, x, ancho) if Comun.enBoton(fila, x, ancho) then Comun.senalar({ x = m.punto.x, y = m.punto.y, z = m.punto.z, nombre = LN.T("Mudanza_Punto") }) end end,
    }
    marcar("DescargarAqui", "descarga", "senal")
    accion(m.pausa and "Seguir" or "Pausar", "pausa", m.pausa and "refresco" or "relajarse")
    accion("Terminar", "terminar", "quitar", nil, "Mudanza_Seguro")
end

return Filas
