-- Grupos vecinos: una fila por grupo; al abrirla, lo que esperan de ti y lo que les puedes decir.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_FilasComunidad"

local C = LN.Tema.COLOR
local Comun = LN.UI.Filas
local Filas = {}
LN.UI.FilasDiplomacia = Filas

local COLOR = { raiders = C.mal, hostile = C.mal, wary = C.regular, neutral = C.texto, friendly = C.bien, allied = C.radio }
local ICONO = { truce = "paz", need = "necesidades", where = "radiodonde", trade = "comerciar", help = "radioayuda", tribute = "tributo" }

local function motivo(clave) return LN.UI.FilasComunidad.motivo(clave) end

local function responde(h, g, r, bien)
    h.decir(r.ok and LN.T(bien, g.nombre) or LN.T("Vecino_No", g.nombre, motivo(r.motivo)), r.ok and C.bien or C.mal)
    h.actualizar()
end

local function asunto(t, g, a, h)
    local que = LN.T("Asunto_" .. a.tipo, a.otro or "", tostring(a.precio or 0))
    t[#t + 1] = { dibujar = Comun.detalle, hondo = true, icono = "aviso", color = C.regular, parte = 0.72, nombre = que, detalle = a.horas and LN.T("Vecino_Horas", tostring(a.horas)) or "", ayuda = LN.T("Asunto_" .. a.tipo .. "_ayuda") }
    for _, r in ipairs(a.respuestas) do
        local frase = LN.T("Respuesta_" .. a.tipo .. "_" .. r.id)
        local no = r.nada and "sinComida" or g.sinVoz
        t[#t + 1] = {
            dibujar = Comun.accion, hondo = true, icono = "voz", nombre = frase, ayuda = LN.T("Respuesta_" .. a.tipo .. "_" .. r.id .. "_ayuda"), apagada = no ~= nil, detalle = no and motivo(no) or nil,
            pulsar = function()
                if no then return end
                responde(h, g, LN.Canal.pedir("contestar", { clave = g.clave, id = a.id, respuesta = r.id, frase = frase }) or { motivo = "noDisponible" }, "Vecino_Dicho")
            end,
        }
    end
end

local function encargo(t, e)
    local que = LN.T("Encargo_" .. e.tipo, e.que and (LN.TO("Bien_" .. e.que) or e.que) or e.quien or e.para or "", tostring(e.van or 0), tostring(e.n or 0))
    t[#t + 1] = {
        dibujar = Comun.detalle, hondo = true, icono = "falta", color = e.hecho and C.bien or C.texto, parte = 0.72, nombre = que, detalle = e.hecho and LN.T("Encargo_Hecho") or nil,
        boton = not e.hecho and e.x and LN.T("Boton_Senalar") or nil, ayuda = LN.T(e.hecho and "Encargo_Hecho_ayuda" or "Encargo_ayuda"),
        pulsar = function(d, x, ancho) if d.boton and Comun.enBoton(d, x, ancho) then Comun.senalar({ x = e.x, y = e.y, z = 0, nombre = que }) end end,
    }
end

local function dentro(t, g, h)
    for _, a in ipairs(g.asuntos) do asunto(t, g, a, h) end
    if g.pide then
        t[#t + 1] = {
            dibujar = Comun.detalle, hondo = true, icono = "objetivo", color = C.regular, parte = 0.6, nombre = LN.T("Vecino_Pide", LN.TO("Bien_" .. g.pide) or g.pide, tostring(g.faltan)),
            boton = g.sePuedeBuscar and LN.T("Vecino_Buscar") or nil, ayuda = LN.T("Vecino_Pide_ayuda"),
            pulsar = function(d, x, ancho)
                if d.boton and Comun.enBoton(d, x, ancho) and LN.Canal.pedir("buscarvecino", { clave = g.clave }) then h.decir(LN.T("Vecino_Apuntado"), C.bien) end
            end,
        }
    end
    for _, e in ipairs(g.encargos) do encargo(t, e) end
    t[#t + 1] = { dibujar = Comun.detalle, hondo = true, parte = 0.35, icono = "comunidad", color = COLOR[g.nivel], nombre = LN.T("Vecino_Relacion"), detalle = LN.T(g.nosPagan and "Vecino_RelacionPagan" or "Vecino_RelacionDe", tostring(g.relacion)), ayuda = LN.T("Vecino_Relacion_ayuda") }
    t[#t + 1] = {
        dibujar = Comun.detalle, hondo = true, parte = 0.35, icono = "senal", color = C.tenue, nombre = LN.T("Vecino_Donde"), detalle = g.x and LN.T("Vecino_Distancia", tostring(g.distancia), LN.T("Rumbo_" .. g.rumbo)) or LN.T("Vecino_SinDonde"),
        boton = g.x and LN.T("Boton_Senalar") or nil, ayuda = LN.T("Vecino_Donde_ayuda"),
        pulsar = function(d, x, ancho) if d.boton and Comun.enBoton(d, x, ancho) then Comun.senalar({ x = g.x, y = g.y, z = g.z, nombre = g.nombre }) end end,
    }
    for _, d in ipairs(g.decir) do
        t[#t + 1] = {
            dibujar = Comun.accion, hondo = true, icono = ICONO[d.id], nombre = LN.T("Decir_" .. d.id), ayuda = LN.T("Decir_" .. d.id .. "_ayuda"), apagada = d.motivo ~= nil, detalle = d.motivo and motivo(d.motivo) or nil,
            pulsar = function()
                if d.motivo then return end
                responde(h, g, LN.Canal.pedir("decirles", { clave = g.clave, que = d.id }) or { motivo = "noDisponible" }, "Vecino_Dicho")
            end,
        }
    end
end

--- h: { abiertas, actualizar, decir }.
function Filas.seccion(t, datos, h)
    if not datos then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } return end
    if #datos == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Vecino_Ninguno") } return end
    table.sort(datos, function(a, b)
        if (#a.asuntos > 0) ~= (#b.asuntos > 0) then return #a.asuntos > 0 end
        if a.relacion ~= b.relacion then return a.relacion > b.relacion end
        return a.clave < b.clave
    end)
    for _, g in ipairs(datos) do
        local abierta = h.abiertas.vecinos == g.clave
        t[#t + 1] = {
            dibujar = Comun.padre, icono = #g.asuntos > 0 and "aviso" or "vecinos", color = #g.asuntos > 0 and C.regular or COLOR[g.nivel], nombre = g.nombre, abierta = abierta,
            detalle = #g.asuntos > 0 and LN.T("Vecino_Contesta") or LN.T("Nivel_" .. g.nivel), colorDetalle = #g.asuntos > 0 and C.regular or COLOR[g.nivel], ayuda = LN.T("Vecino_Fila", tostring(g.gente)),
            pulsar = function()
                h.abiertas.vecinos = not abierta and g.clave or nil
                h.actualizar()
            end,
        }
        if abierta then dentro(t, g, h) end
    end
end

return Filas
