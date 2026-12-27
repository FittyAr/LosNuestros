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
    ausente = { "sinmarcar", C.apagado }, falta = { "aviso", C.mal }, antigua = { "aviso", C.mal }, conflicto = { "aviso", C.mal },
}

--- Frase sobre un mod: "1.12.0, hace falta 1.13.0 o posterior".
function Filas.detalleMod(r)
    return LN.T("Mod_" .. r.estado, r.version or "?", r.minimo or "?")
end

local function siguiente(d, valor, sentido)
    if d.tipo == "enum" then return (valor - 1 + sentido + d.opciones) % d.opciones + 1 end
    return math.max(d.min, math.min(d.max, valor + sentido * d.paso))
end

function Filas.crear(alCambiar)
    local t, valores = {}, LN.Canal.pedir("ajustes") or {}
    local function cambiar(id, v)
        LN.Canal.pedir("ajuste", { id = id, valor = v })
        alCambiar()
    end
    local grupo = nil
    for _, d in ipairs(LN.Config.LISTA) do
        if d.grupo ~= grupo then
            grupo = d.grupo
            t[#t + 1] = { dibujar = Comun.titulo, icono = "ajustes", nombre = LN.T("Grupo_" .. grupo) }
        end
        local v = valores[d.id]
        local fila = { icono = d.icono, nombre = getText("Sandbox_LosNuestros_" .. d.id), ayuda = getText("Sandbox_LosNuestros_" .. d.id .. "_tooltip"), valor = v }
        if d.tipo == "boolean" then
            fila.dibujar = Comun.casilla
            fila.pulsar = function() cambiar(d.id, not v) end
        else
            fila.dibujar = Comun.numero
            fila.textoValor = d.tipo == "enum" and getText("Sandbox_LosNuestros_" .. d.id .. "_option" .. v) or tostring(v)
            fila.pulsar = function(_, x, ancho)
                local sentido = Comun.parteNumero(fila, x, ancho)
                if sentido then cambiar(d.id, siguiente(d, v, sentido)) end
            end
        end
        t[#t + 1] = fila
    end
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
