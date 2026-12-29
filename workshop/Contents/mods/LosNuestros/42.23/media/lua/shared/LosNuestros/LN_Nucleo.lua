-- Los Nuestros: espacio de nombres, registro y ejecución protegida.
-- Los literales van sin acentos: el compilador Lua del juego daña los caracteres
-- que no son ASCII. Todo texto visible vive en Translate/ES/*.json.

LN = LN or {}
LN.ID = "LosNuestros"
LN.VERSION = "1.14.2"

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

function LN.info(fmt, ...) registrar("INFO", fmt, ...) end
function LN.aviso(fmt, ...) registrar("WARN", fmt, ...) end
function LN.error(fmt, ...) registrar("ERROR", fmt, ...) end

local LENTO_MS, CADA_AVISO_MS = 100, 60000
local lentos = {}
-- Lo nuestro que tarde tanto como para notarse queda en el registro, una vez por minuto y por función.
local function medir(que, desde)
    local ahora = getTimestampMs()
    if ahora - desde < LENTO_MS or ahora < (lentos[que] or 0) then return end
    lentos[que] = ahora + CADA_AVISO_MS
    LN.info("Lento: %s, %d ms", que, ahora - desde)
end

local vistos = {}
--- Registra un fallo una sola vez por clave (para código que corre a cada instante).
function LN.unaVez(clave, fmt, ...)
    if vistos[clave] then return end
    vistos[clave] = true
    registrar("ERROR", fmt, ...)
end

--- Ejecuta fn sin que un fallo nuestro afecte al juego ni a los mods base.
-- Devuelve ok y hasta tres resultados. Cada fallo distinto se registra una vez.
function LN.intentar(que, fn, ...)
    local desde = getTimestampMs()
    local ok, a, b, c = pcall(fn, ...)
    medir(que, desde)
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
    local p, ahora = pausas[que], getTimestampMs()
    if p and ahora < p.hasta then return false, nil end
    local ok, a, b, c = LN.intentar(que, fn, ...)
    if ok then
        if p and ahora - p.hasta >= OLVIDO_MS then pausas[que] = nil end
        return true, a, b, c
    end
    local espera = p and math.min(p.espera * 2, MAXIMO_MS) or 1000
    pausas[que] = { espera = espera, hasta = ahora + espera }
    return false, nil
end

--- Texto traducido por clave corta: LN.T("Panel_Titulo") -> IGUI_LosNuestros_Panel_Titulo.
function LN.T(clave, ...)
    return getText("IGUI_LosNuestros_" .. clave, ...)
end

--- Como LN.T, pero devuelve nil si la clave no existe.
function LN.TO(clave)
    return getTextOrNull("IGUI_LosNuestros_" .. clave)
end

--- Copia profunda de datos simples.
function LN.copiar(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = LN.copiar(x) end
    return t
end

return LN
