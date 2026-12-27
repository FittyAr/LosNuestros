-- Filas de la página de ajustes: opciones de la partida y estado de los mods base.

require "LosNuestros/LN_Tema"
require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Config"

local Tema = LN.Tema
local C = Tema.COLOR
local Filas = {}
LN.UI = LN.UI or {}
LN.UI.FilasAjustes = Filas

local function base(f, d, encima)
    local m = Tema.margen
    Tema.panel(f, Tema.TEX.tarjeta, 0, 0, f.width, f.height, encima and d.pulsar and C.encima or C.tarjeta, 0.95)
    Tema.dibujarIcono(f, d.icono, m, (f.height - Tema.icono) / 2, Tema.icono, d.color or C.tenue)
    return m * 2 + Tema.icono, (f.height - Tema.FH) / 2
end

local function dibujarTitulo(f, d)
    local y = f.height - Tema.FH - 4
    Tema.dibujarIcono(f, d.icono, Tema.margen, y - (Tema.icono - Tema.FH) / 2, Tema.icono, C.acento)
    Tema.texto(f, d.nombre, Tema.margen * 2 + Tema.icono, y, f.width - Tema.icono - Tema.margen * 3, C.acento)
end

local function dibujarCasilla(f, d, encima)
    local x, y = base(f, d, encima)
    local lado = Tema.icono
    Tema.dibujarIcono(f, d.valor and "marcada" or "sinmarcar", f.width - Tema.margen - lado, (f.height - lado) / 2, lado, d.valor and C.acento or C.apagado)
    Tema.texto(f, d.nombre, x, y, f.width - x - lado - Tema.margen * 2, C.texto)
end

-- Zona del valor, compartida por el dibujo y el clic.
local function zonaValor(ancho)
    local w = math.floor(ancho * 0.42)
    return ancho - w - Tema.margen, w
end

local function dibujarNumero(f, d, encima)
    local x, y = base(f, d, encima)
    local vx, vw = zonaValor(f.width)
    local lado = Tema.iconoMini
    Tema.dibujarIcono(f, "menos", vx, (f.height - lado) / 2, lado, C.texto)
    Tema.dibujarIcono(f, "mas", vx + vw - lado, (f.height - lado) / 2, lado, C.texto)
    local s = NeatTool.truncateText(d.textoValor, vw - lado * 2 - 8, UIFont.Small)
    f:drawTextCentre(s, vx + vw / 2, y, C.acento.r, C.acento.g, C.acento.b, 1, UIFont.Small)
    Tema.texto(f, d.nombre, x, y, vx - x - Tema.margen, C.texto)
end

local function dibujarMod(f, d, encima)
    local x, y = base(f, d, encima)
    local w = Tema.texto(f, d.nombre, x, y, f.width * 0.5, C.texto)
    Tema.textoDerecha(f, d.detalle, f.width - Tema.margen, y, f.width - x - w - Tema.margen * 3, d.color)
end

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
            t[#t + 1] = { dibujar = dibujarTitulo, icono = "ajustes", nombre = LN.T("Grupo_" .. grupo) }
        end
        local v = valores[d.id]
        local fila = { icono = d.icono, nombre = getText("Sandbox_LosNuestros_" .. d.id), ayuda = getText("Sandbox_LosNuestros_" .. d.id .. "_tooltip"), valor = v }
        if d.tipo == "boolean" then
            fila.dibujar = dibujarCasilla
            fila.pulsar = function() cambiar(d.id, not v) end
        else
            fila.dibujar = dibujarNumero
            fila.textoValor = d.tipo == "enum" and getText("Sandbox_LosNuestros_" .. d.id .. "_option" .. v) or tostring(v)
            fila.pulsar = function(_, x, ancho)
                local vx, vw = zonaValor(ancho)
                if x >= vx then cambiar(d.id, siguiente(d, v, x < vx + vw / 2 and -1 or 1)) end
            end
        end
        t[#t + 1] = fila
    end
    t[#t + 1] = {
        dibujar = dibujarMod, icono = "refresco", nombre = LN.T("Ajustes_Restablecer"), detalle = "", color = C.tenue,
        ayuda = LN.T("Ajustes_Restablecer_ayuda"),
        pulsar = function()
            LN.Canal.pedir("restablecer")
            alCambiar()
        end,
    }
    local r = LN.Canal.pedir("dependencias")
    if r then
        t[#t + 1] = { dibujar = dibujarTitulo, icono = "mods", nombre = LN.T("Grupo_Mods") }
        local j = ESTADO[r.juego.estado]
        t[#t + 1] = { dibujar = dibujarMod, icono = j[1], color = j[2], nombre = "Project Zomboid", detalle = LN.T("Mod_" .. r.juego.estado, r.juego.version, ""), ayuda = LN.T("ModAyuda_" .. r.juego.estado) }
        for _, m in ipairs(r.lista) do
            local e = ESTADO[m.estado]
            t[#t + 1] = { dibujar = dibujarMod, icono = e[1], color = e[2], nombre = m.nombre, detalle = Filas.detalleMod(m), ayuda = LN.T("ModAyuda_" .. m.estado) }
        end
        for _, parte in ipairs(r.rotas) do
            t[#t + 1] = { dibujar = dibujarMod, icono = "aviso", color = C.mal, nombre = LN.T("Mod_ParteRota"), detalle = parte, ayuda = LN.T("Mod_ParteRota_ayuda") }
        end
    end
    return t
end

return Filas
