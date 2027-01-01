-- Página «Mudanza». Con un plan, es un asistente: a la izquierda lo que falta para empezar y a la derecha qué hacer en el paso
-- elegido. Con los viajes en marcha, a la izquierda cómo va y a la derecha lo que se puede cambiar.
-- Un paso nuevo es una fila de Plan.pasos, sus textos Mudanza_Paso_<id> y Mudanza_Paso_<id>_1, y sus botones en BOTONES.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_FilasBusqueda"
require "LosNuestros/LN_Marcador"

local C = LN.Tema.COLOR
local Comun = LN.UI.Filas
local Filas = {}
LN.UI.FilasMudanza = Filas

local CONFIRMA = 4000 -- Milisegundos para pulsar otra vez.
local NOTAS = { cajas = 2, camas = 1, construido = 1, corral = 2 } -- Explicaciones de un paso, si no es una.
local pedido, seguro = 0, nil

local function titulo(t, icono, nombre) t[#t + 1] = { dibujar = Comun.titulo, icono = icono, nombre = nombre } end
local function nota(t, texto, icono, color) t[#t + 1] = { dibujar = Comun.nota, nombre = texto, icono = icono, color = color } end
local function boton(t, icono, clave, fn, mal) t[#t + 1] = { dibujar = Comun.accion, icono = icono, mal = mal, nombre = LN.T("Mudanza_" .. clave), ayuda = LN.T("Mudanza_" .. clave .. "_ayuda"), pulsar = fn } end

local function dato(t, id, icono, detalle, color)
    t[#t + 1] = { dibujar = Comun.detalle, parte = 0.45, icono = icono, nombre = LN.T("Mudanza_" .. id), detalle = detalle, colorDetalle = color, ayuda = LN.T("Mudanza_" .. id .. "_ayuda") }
end

-- Pide algo al servidor y dice cómo fue. confirmar: la frase que pide pulsar otra vez.
local function pedir(h, d, dicho, confirmar)
    if confirmar and (seguro ~= d.que or getTimestampMs() - pedido > CONFIRMA) then
        pedido, seguro = getTimestampMs(), d.que
        return h.decir(LN.T(confirmar), C.regular)
    end
    pedido, seguro = 0, nil
    local r = LN.Canal.pedir("mudanza", d) or { motivo = "noDisponible" }
    if not r.ok then h.decir(r.faltan and LN.T("Mudanza_Repartidos", tostring(r.puestos), tostring(r.faltan)) or LN.T("Motivo_" .. (r.motivo or "noDisponible")), r.faltan and C.regular or C.mal)
    elseif dicho then h.decir(LN.T(dicho), C.bien) end
    h.actualizar()
end

local function marcar(cual, grupo) return function() LN.UI.Marcador.empezar({ cual = cual, grupo = grupo }) end end

-- Los botones de cada paso. p: el paso; m: la mudanza.
local BOTONES = {
    base = function(t, _, _, h)
        boton(t, "base", "Aqui", marcar("base"))
        boton(t, "zona", "Mapa", function() pedir(h, { que = "mapa" }) end)
    end,
    zombis = function(t, _, m) if m.punto then boton(t, "senal", "VerZona", function() Comun.senalar({ x = m.punto.x, y = m.punto.y, z = m.punto.z, nombre = LN.T("Mudanza_Nueva") }) end) end end,
    aparcar = function(t, p, _, h)
        boton(t, "aparcar", "Aparcar", marcar("aparcarnueva"))
        if p.hecho then boton(t, "quitar", "QuitarAparcar", function() pedir(h, { que = "quitaraparcar" }) end, true) end
    end,
    radioVieja = function(t, _, _, h) boton(t, "radio", "VerRadio", function() h.irA("base/radio") end) end,
    corral = function(t, p, _, h)
        if p.hecho then return end
        boton(t, "animales", "HacerCorral", function()
            h.abiertas.catalogogrupo = "corrales"
            h.irA("obras")
        end)
    end,
}

-- Cajas, camas y lo construido se colocan igual.
local function colocar(t, p, _, h)
    if not p.hecho then
        boton(t, "mudanza", "Colocar", marcar("plaza", p.id))
        boton(t, "repartir", "Repartir", function() pedir(h, { que = "repartir" }, "Mudanza_TodoPuesto") end)
    end
    if p.a ~= "0" then boton(t, "refresco", "Rehacer", function() pedir(h, { que = "rehacer", grupo = p.id }, nil, "Mudanza_RehacerSeguro") end, true) end
end
for _, id in ipairs({ "cajas", "camas", "construido" }) do BOTONES[id] = colocar end

-- El paso abierto: el que se eligió o el primero sin hacer.
local function abierto(m, h)
    for _, p in ipairs(m.pasos) do if p.id == h.abiertas.mudanza then return p end end
    for _, p in ipairs(m.pasos) do if not p.hecho and p.id ~= "contar" then return p end end
    return m.pasos[1]
end

-- Lo que no viajará y por qué.
local function pegas(t, m)
    if m.faltan > 0 then dato(t, "SinVer", "aviso", tostring(m.faltan), C.regular) end
    if m.sinOficio > 0 then dato(t, "SinOficio", "romper", tostring(m.sinOficio), C.regular) end
    if m.quedan > 0 then dato(t, "SeQueda", "aviso", tostring(m.quedan), C.tenue) end
end

local function listaPlan(t, m, h)
    local hechos, son, este = 0, 0, abierto(m, h)
    for _, p in ipairs(m.pasos) do if not p.opcional then hechos, son = hechos + (p.hecho and 1 or 0), son + 1 end end
    titulo(t, "mudanza", LN.T("Mudanza_Plan", tostring(hechos), tostring(son)))
    for _, p in ipairs(m.pasos) do
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.55, icono = p.hecho and "marcada" or "sinmarcar", color = p.hecho and C.bien or C.tenue, elegida = p == este, nombre = LN.T("Mudanza_Paso_" .. p.id),
            detalle = LN.T("Mudanza_Estado_" .. p.estado, p.a, p.b), colorDetalle = p.hecho and C.bien or p.opcional and C.tenue or C.regular, ayuda = LN.T("Mudanza_Paso_" .. p.id .. "_1"),
            pulsar = function()
                h.abiertas.mudanza = p.id
                h.actualizar()
            end,
        }
    end
    pegas(t, m)
    boton(t, "quitar", "Cancelar", function() pedir(h, { que = "cancelar" }, nil, "Mudanza_CancelarSeguro") end, true)
end

local function listaViajes(t, m)
    titulo(t, "mudanza", LN.T("Mudanza_Titulo"))
    dato(t, "Relevado", "base", LN.T(m.relevo and "Mudanza_EnNueva" or "Mudanza_EnVieja"), m.relevo and C.bien or C.regular)
    if m.total and not m.relevo then dato(t, "Esencial", "marcada", LN.T("Mudanza_Van", tostring(math.max(0, m.total.esenciales - m.esenciales)), tostring(m.total.esenciales)), C.radio) end
    dato(t, "Queda", "maletero", LN.T("Mudanza_Total", tostring(m.muebles), tostring(m.objetos), tostring(m.peso)), C.radio)
    if m.animales > 0 then dato(t, "Animales", "animales", LN.T(m.sinCorral and "Mudanza_AnimalesEsperan" or "Mudanza_AnimalesVan", tostring(m.animales)), m.sinCorral and C.regular or C.radio) end
    if m.carga then dato(t, "Cargando", "mover", LN.T("Mudanza_CargandoDe", m.carga.coche, tostring(m.carga.peso), tostring(m.carga.cabida)), C.bien) end
    dato(t, "Viajes", "vehiculos", LN.T("Mudanza_ViajesDe", tostring(m.viajes), tostring(m.enCamino)), C.radio)
    if m.motivo then dato(t, "Espera", "relajarse", LN.TO("Mudanza_no_" .. m.motivo) or LN.T("Motivo_" .. m.motivo), C.regular) end
    if m.entregas > 0 then dato(t, "Descarga", "maletero", tostring(m.entregas), C.regular) end
    if m.encargado then dato(t, "Encargado", "cultivar", m.encargado, C.bien) end
    pegas(t, m)
end

--- La columna de la izquierda. h: { decir, actualizar, irA, abiertas }.
function Filas.lista(t, m, h)
    if not m then return nota(t, LN.T("Motivo_noDisponible")) end
    if m.fase == "plan" then return listaPlan(t, m, h) end
    if m.fase == "viajes" then return listaViajes(t, m) end
    titulo(t, "mudanza", LN.T("Mudanza_Titulo"))
    nota(t, LN.T("Mudanza_Explica"))
    if m.entregas > 0 then dato(t, "Descarga", "maletero", tostring(m.entregas), C.regular) end
    boton(t, "mudanza", "Preparar", function()
        h.abiertas.mudanza = nil
        pedir(h, { que = "preparar" }, "Mudanza_Contando")
    end)
    t[#t].principal = true
end

local function punto(t, m)
    if m.punto then
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.4, icono = "senal", nombre = LN.T("Mudanza_Punto"), boton = LN.T("Boton_Senalar"), ayuda = LN.T("Mudanza_Punto_ayuda"),
            pulsar = function(fila, x, ancho) if Comun.enBoton(fila, x, ancho) then Comun.senalar({ x = m.punto.x, y = m.punto.y, z = m.punto.z, nombre = LN.T("Mudanza_Punto") }) end end,
        }
    end
    boton(t, "senal", "DescargarAqui", marcar("descarga"))
end

--- La de la derecha.
function Filas.detalle(t, datos, h)
    local m = datos.mudanza
    if not m then return end
    if m.fase == "plan" then
        local p = abierto(m, h)
        titulo(t, p.hecho and "marcada" or "mas", LN.T("Mudanza_Paso_" .. p.id))
        for n = 1, NOTAS[p.id] or 1 do nota(t, LN.T("Mudanza_Paso_" .. p.id .. "_" .. n)) end
        if p.opcional then nota(t, LN.T("Mudanza_Opcional"), "ayuda", C.tenue) end
        local desde = #t + 1
        if BOTONES[p.id] then BOTONES[p.id](t, p, m, h) end
        if t[desde] and not p.hecho then t[desde].principal = true end
        if p.id == "aparcar" or p.id == "construido" then punto(t, m) end
        return
    end
    if m.fase ~= "viajes" then
        titulo(t, "ayuda", LN.T("Mudanza_Como"))
        for n = 1, 4 do nota(t, LN.T("Mudanza_Como_" .. n)) end
        return
    end
    titulo(t, "ajustes", LN.T("Mudanza_Cambiar"))
    punto(t, m)
    if m.sinCorral then BOTONES.corral(t, {}, m, h) end
    boton(t, m.pausa and "refresco" or "relajarse", m.pausa and "Seguir" or "Pausar", function() pedir(h, { que = "pausa" }) end)
    boton(t, "quitar", "Terminar", function() pedir(h, { que = "terminar" }, nil, "Mudanza_Seguro") end, true)
    LN.UI.FilasBusqueda.salidas(t, datos.salidas, "mudanza")
end

return Filas
