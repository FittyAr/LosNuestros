-- Filas de la página de ajustes: opciones de la partida y estado de los mods base.

require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Config"

local Tema = LN.Tema
local C = Tema.COLOR
local Filas = {}
LN.UI = LN.UI or {}
LN.UI.FilasAjustes = Filas
local Comun = LN.UI.Filas

local ESTADO = {
    ok = { "marcada", C.bien }, nueva = { "aviso", C.regular }, desconocida = { "aviso", C.regular },
    ausente = { "sinmarcar", C.apagado }, falta = { "aviso", C.mal }, antigua = { "aviso", C.mal }, apagado = { "aviso", C.mal }, conflicto = { "aviso", C.mal },
}

--- Frase sobre un mod: "1.12.0, hace falta 1.13.0 o posterior".
function Filas.detalleMod(r)
    return LN.T("Mod_" .. r.estado, r.version or "?", r.minimo or "?")
end

local function siguiente(d, valor, sentido)
    if d.tipo == "enum" then return (valor - 1 + sentido + d.opciones) % d.opciones + 1 end
    return math.max(d.min, math.min(d.max, valor + sentido * d.paso))
end

--- Fila de un ajuste, para esta página o para la que lo necesite.
function Filas.opcion(d, v, alCambiar)
    local clave = "Sandbox_LosNuestros_" .. d.id
    local fila = { icono = d.icono, nombre = getText(clave), ayuda = getText(clave .. "_tooltip"), valor = v }
    local function cambiar(nuevo)
        LN.Canal.pedir("ajuste", { id = d.id, valor = nuevo })
        alCambiar()
    end
    if d.tipo == "boolean" then
        fila.dibujar = Comun.casilla
        fila.pulsar = function() cambiar(not v) end
    else
        fila.dibujar = Comun.numero
        fila.textoValor = d.tipo == "enum" and getText(clave .. "_option" .. v) or tostring(v)
        fila.pulsar = function(_, x, ancho)
            local sentido = Comun.parteNumero(fila, x, ancho)
            if sentido then cambiar(siguiente(d, v, sentido)) end
        end
    end
    return fila
end

local PARTES = { { "nuestro", "integrantes" }, { "los", "quienes" }, { "enhanced", "automatico" }, { "resto", "mods" } }
-- Tanto por ciento del tiempo desde el que se nota.
local MUCHO, BASTANTE = 25, 10

local function decimal(n) return (string.gsub(string.format("%.1f", n), "%.", ",")) end

--- Lo que mide el medidor: fotogramas por segundo y qué parte del tiempo se lleva cada mod.
local function medidas(t)
    local m = LN.Canal.pedir("medidor")
    if not m then return end
    if m.vacio then
        t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Medidor_Esperando") }
        return
    end
    t[#t + 1] = {
        dibujar = Comun.detalle, parte = 0.45, icono = "velocidad", color = m.fps >= 50 and C.bien or m.fps >= 25 and C.regular or C.mal,
        nombre = LN.T("Medidor_FPS"), detalle = LN.T("Medidor_FPS_detalle", tostring(m.fps), tostring(m.peor)), ayuda = LN.T("Medidor_FPS_ayuda"),
    }
    for _, p in ipairs(PARTES) do
        local n = m.partes[p[1]]
        local color = p[1] == "resto" and C.tenue or n >= MUCHO and C.mal or n >= BASTANTE and C.regular or C.bien
        t[#t + 1] = { dibujar = Comun.detalle, parte = 0.45, icono = p[2], color = color, nombre = LN.T("Medidor_" .. p[1]), detalle = LN.T("Medidor_Parte", decimal(n)), ayuda = LN.T("Medidor_" .. p[1] .. "_ayuda") }
    end
end

-- Subpestañas y los grupos de LN_Config que lleva cada una.
Filas.SUBS = {
    { id = "panel", icono = "ajustes", sola = true, grupos = { "Interfaz", "Pestana", "Iconos" } },
    { id = "escenario", icono = "zona", sola = true, grupos = { "Escenario", "Autonomia" } },
    { id = "avisos", icono = "aviso", sola = true, grupos = { "Avisos" } },
    { id = "gente", icono = "integrantes", sola = true, grupos = { "Ordenes", "Encuentros", "Diplomacia" } },
    { id = "comunidad", icono = "comunidad", sola = true, grupos = { "Formacion", "Animo", "Diario", "Relevo" } },
    { id = "base", icono = "base", sola = true, grupos = { "Base" } },
    { id = "obras", icono = "obras", sola = true, grupos = { "Obras", "Mudanza" } },
    { id = "comida", icono = "catcomida", sola = true, grupos = { "Comida" } },
    { id = "almacen", icono = "almacen", sola = true, grupos = { "Almacen" } },
    { id = "peligro", icono = "horda", sola = true, grupos = { "Peligro", "Combate", "Noche" } },
    { id = "salidas", icono = "explorar", sola = true, grupos = { "Salidas", "Equipo", "Mapa" } },
    { id = "sistema", icono = "mods", sola = true, grupos = { "Depuracion" } },
}

function Filas.crear(sub, alCambiar)
    local t, valores = {}, LN.Canal.pedir("ajustes") or {}
    for _, s in ipairs(Filas.SUBS) do
        for _, grupo in ipairs(s.id == sub and s.grupos or {}) do
            local primera = true
            for _, d in ipairs(LN.Config.LISTA) do
                if d.grupo == grupo and (not d.mod or getActivatedMods():contains(d.mod)) then
                    if primera then t[#t + 1] = { dibujar = Comun.titulo, icono = s.icono, nombre = LN.T("Grupo_" .. grupo) } end
                    primera = false
                    t[#t + 1] = Filas.opcion(d, valores[d.id], alCambiar)
                end
            end
        end
    end
    if sub ~= "sistema" then return t end
    medidas(t)
    t[#t + 1] = {
        dibujar = Comun.detalle, icono = "refresco", nombre = LN.T("Ajustes_Restablecer"), detalle = "", color = C.tenue,
        ayuda = LN.T("Ajustes_Restablecer_ayuda"),
        pulsar = function()
            LN.Canal.pedir("restablecer")
            alCambiar()
        end,
    }
    local r = LN.Canal.pedir("dependencias")
    if r then
        t[#t + 1] = { dibujar = Comun.titulo, icono = "mods", nombre = LN.T("Grupo_Mods") }
        local j = ESTADO[r.juego.estado]
        t[#t + 1] = { dibujar = Comun.detalle, icono = j[1], color = j[2], nombre = "Project Zomboid", detalle = LN.T("Mod_" .. r.juego.estado, r.juego.version, ""), ayuda = LN.T("ModAyuda_" .. r.juego.estado) }
        for _, m in ipairs(r.lista) do
            local e = ESTADO[m.estado]
            t[#t + 1] = { dibujar = Comun.detalle, icono = e[1], color = e[2], nombre = m.nombre, detalle = Filas.detalleMod(m), ayuda = LN.T("ModAyuda_" .. m.estado) }
        end
        for _, parte in ipairs(r.rotas) do
            t[#t + 1] = { dibujar = Comun.detalle, icono = "aviso", color = C.mal, nombre = LN.T("Mod_ParteRota"), detalle = parte, ayuda = LN.T("Mod_ParteRota_ayuda") }
        end
    end
    return t
end

return Filas
