-- Secciones «Radio» y «Últimos avisos» de la página de la base.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Atender"

local C = LN.Tema.COLOR
local Comun = LN.UI.Filas
local Filas = {}
LN.UI.FilasRadio = Filas

-- Lo que impide que te oigan, y no solo que vaya a hacerlo pronto.
local MAL = { sin = true, sinPila = true, apagada = true }

local function canal(n) return string.format("%.1f", n / 1000) end

--- La radio: la tuya, la emisora de la base, quién no puede oírte y los mensajes de Knox Dominion.
function Filas.radio(t, r, h)
    local function pon(icono, color, nombre, detalle, ayuda, que, id)
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.35, icono = icono, color = color, nombre = nombre, detalle = detalle, ayuda = ayuda,
            boton = que and LN.T("Radio_" .. que) or nil,
            pulsar = que and function()
                if que == "dar" then h.ordenar("darradio", { ok = true }, { id }) else Comun.pedirYDecir("radio", { que = que, id = id }, h) end
            end or nil,
        }
    end
    local m, e = r.mia, r.emisora
    if m.falta then pon("radio", C.mal, LN.T("Radio_Tuya"), LN.T("Radio_Estado_" .. m.falta), LN.T("Radio_Tuya_ayuda"))
    else
        local otro = m.grupo ~= nil and m.grupo ~= m.canal
        pon("radio", otro and C.regular or C.bien, LN.T("Radio_Tuya"), LN.T(otro and "Radio_TuyaOtro" or "Radio_TuyaEn", canal(m.canal), otro and canal(m.grupo) or tostring(r.oyen), tostring(r.total)),
            LN.T("Radio_canal_ayuda"), (otro or m.grupo == nil) and "canal" or nil)
    end
    if e.base then
        local cual = not e.hay and "no" or e.nexo and "nexo" or e.lista and "lista" or e.corriente and "apagada" or "sinLuz"
        pon("frecuencia", e.lista and C.bien or e.hay and C.regular or C.tenue, LN.T("Radio_Emisora"), LN.T("Radio_Emisora_" .. cual), LN.T("Radio_Emisora_ayuda"), cual == "apagada" and "emisora" or nil)
    end
    for _, p in ipairs(r.gente) do
        pon(p.estado == "sinPila" and "pila" or "radio", MAL[p.estado] and C.mal or C.regular, p.nombre, LN.T("Radio_Estado_" .. p.estado, tostring(p.pila or "")), LN.T("Radio_Estado_" .. p.estado .. "_ayuda"), p.arreglo, p.id)
    end
    if r.mando then
        local n = r.mando.mensajes
        pon("radionoticias", n > 0 and C.regular or C.tenue, LN.T("Radio_Mando"), LN.T(n > 0 and "Radio_Mensajes" or "Radio_SinMensajes", tostring(n)), LN.T(r.mando.puede and "Radio_Mando_ayuda" or "Radio_mando_no"), r.mando.puede and "mando" or nil)
    end
end

--- Los últimos avisos, por si se escapó alguno.
function Filas.avisos(t, avisos, h)
    if #avisos == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Avisos_Ninguno") } end
    for _, a in ipairs(avisos) do
        local hace = a.hace == 0 and LN.T("Avisos_Ahora") or LN.T("Avisos_Hace", tostring(a.hace))
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.78, icono = "aviso", color = C.tenue, nombre = a.texto, detalle = a.n > 1 and LN.T("Avisos_Veces", hace, tostring(a.n)) or hace, ayuda = a.texto,
            boton = a.accion and LN.UI.Atender.etiqueta(a.accion) or nil,
            pulsar = a.accion and function()
                LN.UI.Atender.hacer(a)
                h.actualizar()
            end or nil,
        }
    end
end

return Filas
