-- Los Nuestros: espacio de nombres, registro y ejecución protegida.
-- Los literales van sin acentos: el compilador Lua del juego daña los caracteres
-- que no son ASCII. Todo texto visible vive en Translate/ES/*.json.

LN = LN or {}
LN.ID = "LosNuestros"
-- Las caras de lo que se construye, según hacia dónde mire: 1 oeste, 2 norte, 3 este y 4 sur. El juego las numera
-- 0 norte, 1 oeste, 2 sur y 3 este, y si falta una usa la siguiente.
LN.CARAS = { { 1, 0, 3, 2 }, { 0, 3, 2, 1 }, { 3, 2, 1, 0 }, { 2, 1, 0, 3 } }

LN.VERSION = "1.55.0"

local ARCHIVO = "LosNuestros.log"
-- El almacén pertenece al mod que lo pide: hay que pedirlo al cargar este archivo.
local almacen = getModStorage and getModStorage() or nil
local iniciado = false

local function escribir(linea)
    if not almacen then return end
    local ok = pcall(function()
        local w = iniciado and almacen:appender(ARCHIVO) or almacen:writer(ARCHIVO)
        iniciado = true
        w:write(linea .. "\r\n")
        w:close()
    end)
    if not ok then
        almacen = nil
        print("[LN] WARN  No se puede escribir " .. ARCHIVO .. "; sigo solo en console.txt")
    end
end

local function registrar(nivel, fmt, ...)
    local ok, msg = pcall(string.format, fmt, ...)
    if not ok then msg = tostring(fmt) end
    local linea = "[LN] " .. nivel .. (nivel == "ERROR" and " " or "  ") .. msg
    print(linea)
    escribir(linea)
end

-- Depuración: apagada no mide ni escribe nada. Las dos cambian con sus ajustes (LN_Config).
LN.detalla = false -- Contar en el registro lo que hace el mod.
LN.alFallar = nil  -- fn(texto): a quién más se le cuentan los errores.
LN.mide = false    -- Medir lo que tarda (LN_Medidor).

function LN.info(fmt, ...) if LN.detalla then registrar("INFO", fmt, ...) end end
function LN.aviso(fmt, ...) if LN.detalla then registrar("WARN", fmt, ...) end end

local cabecera = false
--- Los errores se escriben siempre; el primero, con la versión.
function LN.error(fmt, ...)
    if not cabecera then
        cabecera = true
        registrar("INFO", "Los Nuestros %s", LN.VERSION)
    end
    registrar("ERROR", fmt, ...)
    local oye = LN.alFallar
    if not oye then return end
    LN.alFallar = nil -- Un fallo al contarlo no debe volver aquí.
    local ok, texto = pcall(string.format, fmt, ...)
    pcall(oye, ok and texto or tostring(fmt))
    LN.alFallar = oye
end

--- Lo que pide el medidor, aunque el detalle esté apagado.
function LN.medida(fmt, ...) registrar("INFO", fmt, ...) end

local vistos = {}
--- Registra un fallo una sola vez por clave (para código que corre a cada instante).
function LN.unaVez(clave, fmt, ...)
    if vistos[clave] then return end
    vistos[clave] = true
    LN.error(fmt, ...)
end

--- Ejecuta fn sin que un fallo nuestro afecte al juego ni a los mods base.
-- Devuelve ok y hasta tres resultados. Cada fallo distinto se registra una vez.
function LN.intentar(que, fn, ...)
    local ok, a, b, c
    if LN.mide then
        local desde, antes = LN.Medidor.entrar()
        ok, a, b, c = pcall(fn, ...)
        LN.Medidor.salir("nuestro", que, desde, antes)
    else ok, a, b, c = pcall(fn, ...) end
    if not ok then
        LN.unaVez(que .. tostring(a), "%s: %s", que, tostring(a))
        return false, nil
    end
    return true, a, b, c
end

local pausas = {}
--- Como LN.intentar, para lo que corre a cada instante. El juego escribe en su registro cada
-- fallo aunque se capture y, si un tipo de dato no le vale, estropea la llamada siguiente de cualquier otro mod.
-- Tras un fallo se espera un segundo, y el doble cada vez que se repite. Lo que falla solo a veces tampoco se
-- libra: la cuenta se olvida cuando lleva un minuto sin fallar.
local MAXIMO_MS, OLVIDO_MS = 300000, 60000
function LN.cada(que, fn, ...)
    local p = pausas[que]
    local ahora = p and getTimestampMs()
    if p and ahora < p.hasta then return false, nil end
    local ok, a, b, c = LN.intentar(que, fn, ...)
    if ok then
        if p and ahora - p.hasta >= OLVIDO_MS then pausas[que] = nil end
        return true, a, b, c
    end
    local espera = p and math.min(p.espera * 2, MAXIMO_MS) or 1000
    pausas[que] = { espera = espera, hasta = getTimestampMs() + espera }
    return false, nil
end

--- Texto traducido por clave corta: LN.T("Panel_Titulo") -> IGUI_LosNuestros_Panel_Titulo.
function LN.T(clave, ...)
    return getText("IGUI_LosNuestros_" .. clave, ...)
end

--- Como LN.T, pero devuelve nil si la clave no existe.
function LN.TO(clave, ...)
    return getTextOrNull("IGUI_LosNuestros_" .. clave, ...)
end

--- Copia profunda de datos simples.
function LN.copiar(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = LN.copiar(x) end
    return t
end

return LN
