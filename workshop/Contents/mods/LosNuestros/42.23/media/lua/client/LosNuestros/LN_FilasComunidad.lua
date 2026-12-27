-- Convierte la respuesta de "panel" en filas: integrantes, secciones y órdenes.

require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Catalogo"
require "LosNuestros/LN_Pestana"

local Tema = LN.Tema
local C = Tema.COLOR
local Filas = {}
LN.UI = LN.UI or {}
LN.UI.FilasComunidad = Filas

function Filas.motivo(clave)
    return LN.TO("Motivo_" .. tostring(clave)) or LN.T("Motivo_noDisponible")
end

-- Integrante --------------------------------------------------------------------

local function dibujarPersona(f, d, encima)
    local p, m, FH = d.persona, Tema.margen, Tema.FH
    Tema.panel(f, Tema.TEX.tarjeta, 0, 0, f.width, f.height, d.elegida and C.elegida or (encima and C.encima or C.tarjeta), 0.95)
    -- Casilla: suma o quita a esta persona sin perder el resto de la selección.
    Tema.dibujarIcono(f, d.elegida and "marcada" or "sinmarcar", m, (f.height - Tema.icono) / 2, Tema.icono, d.elegida and C.acento or C.apagado)
    local x, ancho = m * 2 + Tema.icono, f.width - Tema.icono - m * 3
    local lado = Tema.iconoMini
    -- Contacto, a la derecha del nombre.
    local cx = f.width - m - lado
    if p.perdido then Tema.dibujarIcono(f, "perdido", cx, m, lado, C.mal)
    elseif p.via == "voz" then Tema.dibujarIcono(f, "voz", cx, m, lado, C.bien)
    elseif p.via == "radio" then Tema.dibujarIcono(f, "radio", cx, m, lado, C.radio)
    else Tema.dibujarIcono(f, "sincontacto", cx, m, lado, C.apagado) end
    if p.duerme then
        cx = cx - lado - 3
        Tema.dibujarIcono(f, "duerme", cx, m, lado, C.radio)
    end
    if (p.heridas or 0) > 0 then
        cx = cx - lado - 3
        Tema.dibujarIcono(f, p.sangra and "sangra" or "herida", cx, m, lado, p.sangra and C.mal or C.regular)
    end
    if p.turno == "day" or p.turno == "night" then
        cx = cx - lado - 3
        Tema.dibujarIcono(f, p.turno == "day" and "turnodia" or "turnonoche", cx, m, lado, C.tenue)
    end
    if p.puesto then
        cx = cx - lado - 3
        Tema.dibujarIcono(f, "region", cx, m, lado, C.radio)
    end
    if p.asignada then
        cx = cx - lado - 3
        Tema.dibujarIcono(f, "base", cx, m, lado, C.acento)
    end
    if p.conducta and p.presente then
        cx = cx - lado - 3
        local icono, color = LN.Pestana.aspecto(p.conducta)
        Tema.dibujarIcono(f, icono, cx, m, lado, color)
    end
    if p.distancia then
        cx = cx - 4
        cx = cx - Tema.textoDerecha(f, LN.T("Panel_Distancia", tostring(p.distancia)), cx, m, ancho / 3, C.apagado) - 6
    end
    local w = Tema.texto(f, p.nombre, x, m, (cx - x) * 0.65, C.texto)
    local rol = p.rol and LN.T("Orden_rol" .. p.rol) or LN.TO("Oficio_" .. tostring(p.oficio)) or LN.T("Oficio_ninguno")
    Tema.texto(f, rol, x + w + 8, m, cx - x - w - 8, C.acento)
    Tema.texto(f, p.actividad, x, m + FH + 1, ancho, p.perdido and C.mal or C.tenue)
    local y, cuarto = m * 2 + FH * 2, math.floor(ancho / 4)
    Tema.medidor(f, "salud", x, y, cuarto - 8, p.salud)
    Tema.medidor(f, "hambre", x + cuarto, y, cuarto - 8, 1 - p.hambre)
    Tema.medidor(f, "sed", x + cuarto * 2, y, cuarto - 8, 1 - p.sed)
    Tema.medidor(f, "cansancio", x + cuarto * 3, y, cuarto - 8, 1 - p.cansancio)
end

--- alElegir(id, sumar): sumar es verdadero al pulsar la casilla o con Ctrl.
function Filas.personas(integrantes, elegidos, alElegir)
    local t = {}
    for _, p in ipairs(integrantes) do
        t[#t + 1] = {
            dibujar = dibujarPersona, persona = p, elegida = elegidos[p.id] == true,
            ayuda = p.via and LN.T("Contacto_" .. p.via) or Filas.motivo(p.perdido and "perdido" or p.motivo),
            pulsar = function(d, x) alElegir(d.persona.id, x < Tema.icono + Tema.margen * 2 or isCtrlKeyDown()) end,
        }
    end
    return t
end

-- Órdenes -----------------------------------------------------------------------

local function dibujarSeccion(f, d, encima)
    local m, y = Tema.margen, (f.height - Tema.FH) / 2
    Tema.panel(f, Tema.TEX.tarjeta, 0, 0, f.width, f.height, encima and C.encima or C.tarjeta, 1)
    Tema.dibujarIcono(f, d.icono, m, (f.height - Tema.icono) / 2, Tema.icono, C.acento)
    local lado = Tema.iconoMini
    Tema.dibujarIcono(f, d.abierta and "abierta" or "cerrada", f.width - m - lado, (f.height - lado) / 2, lado, C.tenue)
    Tema.texto(f, d.nombre, m * 2 + Tema.icono, y, f.width - Tema.icono - lado - m * 4, C.texto)
end

local function dibujarOrden(f, d, encima)
    local m, e, y = Tema.margen, d.estado, (f.height - Tema.FH) / 2
    local actual = e.actual > 0
    if encima and e.ok then Tema.panel(f, Tema.TEX.tarjeta, m, 0, f.width - m, f.height, C.encima, 1)
    elseif actual then Tema.panel(f, Tema.TEX.tarjeta, m, 0, f.width - m, f.height, C.elegida, 0.7) end
    local x = m * 2
    Tema.dibujarIcono(f, d.icono, x, (f.height - Tema.icono) / 2, Tema.icono, e.ok and (actual and C.acento or C.texto) or C.apagado)
    x = x + Tema.icono + m
    local w = Tema.texto(f, d.nombre, x, y, f.width - x - m, e.ok and C.texto or C.apagado)
    local queda, nota = f.width - x - w - m * 3, nil
    if not e.ok then nota = Filas.motivo(e.motivo)
    elseif e.pueden < e.de then nota = LN.T("Panel_Parcial", tostring(e.pueden), tostring(e.de))
    elseif actual then nota = LN.T(d.notaActual) end
    if nota and queda > Tema.FH * 2 then Tema.textoDerecha(f, nota, f.width - m, y, queda, e.ok and C.regular or C.apagado) end
end

local NOTA = { rol = "Panel_SuRol", conducta = "Panel_SuConducta", turno = "Panel_SuTurno", asignar = "Panel_EnBase" }

--- Fila de una orden. estado: el que da el panel. alOrdenar(id, estado).
function Filas.orden(o, estado, alOrdenar)
    local ayuda = LN.T("Ayuda_" .. o.id)
    if estado.motivo then ayuda = ayuda .. " " .. Filas.motivo(estado.motivo) .. "." end
    return {
        dibujar = dibujarOrden, icono = o.icono, nombre = LN.T("Orden_" .. o.id), estado = estado, ayuda = ayuda, notaActual = NOTA[o.via] or "Panel_Actual",
        pulsar = function() alOrdenar(o.id, estado) end,
    }
end

function Filas.ordenes(estados, abiertas, alAbrir, alOrdenar)
    local t = {}
    for _, s in ipairs(LN.Catalogo.SECCIONES) do
        t[#t + 1] = {
            dibujar = dibujarSeccion, icono = s.icono, nombre = LN.T("Seccion_" .. s.id), abierta = abiertas[s.id] == true,
            pulsar = function() alAbrir(s.id) end,
        }
        if abiertas[s.id] then
            for _, o in ipairs(LN.Catalogo.ORDENES) do
                if o.seccion == s.id then t[#t + 1] = Filas.orden(o, estados[o.id], alOrdenar) end
            end
        end
    end
    return t
end

return Filas
