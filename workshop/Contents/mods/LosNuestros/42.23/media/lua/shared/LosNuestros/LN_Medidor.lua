-- Medidor opcional: cuántos fotogramas por segundo hay y cuánto tiempo gastan este mod, Last Ones Standing y Enhanced.
-- Cada minuto lo escribe en el registro y lo enseña en Ajustes. Apagado no mide nada: ni en cada fotograma ni en
-- LN.intentar, y las funciones de los otros mods vuelven a ser las suyas.

require "LosNuestros/LN_Nucleo"

local Medidor = {}
LN.Medidor = Medidor

local INFORME_MS = 60000
local PAUSA_MS = 10000 -- Más entre dos fotogramas es una carga o una pausa: no cuenta.
local LENTO_MS = 100
local CAROS = 6        -- Funciones que se nombran en cada informe.
local TIRON_MS = 70    -- Un fotograma así se nota como un tirón si los demás van bien: se apunta qué corrió en él.
local TIRONES = 20     -- Los que se apuntan por minuto.
local PESA_MS = 4      -- Lo que tarda menos no explica un tirón.

local c, dentro = nil, 0
local ultimo, informe = nil, nil
local marco, hubo = {}, false -- Lo que pesó en el fotograma en curso: marco[que] = { ms, veces }.

local function vaciar(ahora) c = { desde = ahora, n = 0, total = 0, peor = 0, lentos = 0, partes = {}, caros = {}, tirones = 0, mayor = 0 } end

--- Antes de ejecutar algo: devuelve lo que hay que darle a salir. Lo que se mida dentro no se cuenta dos veces.
function Medidor.entrar()
    local antes = dentro
    dentro = 0
    return getTimestampMs(), antes
end

--- parte: "nuestro", "los" o "enhanced". que: nombre para el informe.
function Medidor.salir(parte, que, desde, antes)
    local tardo = getTimestampMs() - desde
    local propio = tardo - dentro
    dentro = antes + tardo
    if not c or propio <= 0 then return end
    c.partes[parte] = (c.partes[parte] or 0) + propio
    c.caros[que] = (c.caros[que] or 0) + propio
    -- Mil llamadas de un milisegundo también hacen un tirón: se suman por nombre.
    local m = marco[que]
    if not m then
        m = { que = que, ms = 0, veces = 0 }
        marco[que], hubo = m, true
    end
    m.ms, m.veces = m.ms + propio, m.veces + 1
    if parte == "nuestro" and propio >= LENTO_MS then LN.medida("Lento: %s, %d ms", que, propio) end
end

local function resumir()
    local r = { fps = math.floor(c.n * 1000 / c.total + 0.5), peor = c.peor, lentos = c.lentos, partes = {}, caros = {} }
    local resto = 100
    for _, parte in ipairs({ "nuestro", "los", "enhanced" }) do
        r.partes[parte] = (c.partes[parte] or 0) * 100 / c.total
        resto = resto - r.partes[parte]
    end
    r.partes.resto = math.max(0, resto)
    for que, ms in pairs(c.caros) do r.caros[#r.caros + 1] = { que = que, parte = ms * 100 / c.total } end
    table.sort(r.caros, function(a, b)
        if a.parte ~= b.parte then return a.parte > b.parte end
        return a.que < b.que
    end)
    for i = #r.caros, CAROS + 1, -1 do r.caros[i] = nil end
    return r
end

local function informar()
    local r, t = resumir(), {}
    for _, x in ipairs(r.caros) do t[#t + 1] = string.format("%s %.1f", x.que, x.parte) end
    local p = r.partes
    -- Con -debug el juego va mucho más lento: sin decirlo, las cifras engañan.
    LN.medida("Medidor%s: %d FPS, peor fotograma %d ms, %d de mas de %d ms. Tiempo: este mod %.1f, LOS %.1f, Enhanced %.1f, juego y otros %.1f por ciento. Lo mas caro: %s",
        getDebug and getDebug() and " (juego en modo debug)" or "", r.fps, r.peor, r.lentos, LENTO_MS, p.nuestro, p.los, p.enhanced, p.resto, #t > 0 and table.concat(t, ", ") or "nada")
    return r
end

-- Un fotograma largo: lo nuestro, lo de LOS y lo de Enhanced que corrió en él. Si no suma, fue del juego o de otro mod.
local function tiron(tardo)
    c.tirones = c.tirones + 1
    if c.tirones > TIRONES and tardo <= c.mayor then return end -- El peor del minuto se apunta siempre.
    c.mayor = math.max(c.mayor, tardo)
    local t, lista, suma = {}, {}, 0
    for _, x in pairs(marco) do
        suma = suma + x.ms
        if x.ms >= PESA_MS then lista[#lista + 1] = x end
    end
    table.sort(lista, function(a, b)
        if a.ms ~= b.ms then return a.ms > b.ms end
        return a.que < b.que
    end)
    for i = 1, math.min(#lista, CAROS) do t[i] = lista[i].que .. " " .. lista[i].ms .. (lista[i].veces > 1 and " (" .. lista[i].veces .. ")" or "") end
    LN.medida("Tiron de %d ms: %s. Del juego y otros mods: %d ms", tardo, #t > 0 and table.concat(t, ", ") or "nada nuestro ni de LOS", math.max(0, tardo - suma))
end

local function cuadro()
    local ahora = getTimestampMs()
    dentro = 0 -- Si algo falló a medias, la cuenta empieza de nuevo.
    if not c then
        vaciar(ahora)
        if LN.Puente and LN.Puente.medirMapa then LN.Puente.medirMapa() end
    end
    local tardo = ultimo and ahora - ultimo or 0
    ultimo = ahora
    if tardo > 0 and tardo < PAUSA_MS and not isGamePaused() then
        c.n, c.total, c.peor = c.n + 1, c.total + tardo, math.max(c.peor, tardo)
        if tardo >= LENTO_MS then c.lentos = c.lentos + 1 end
        if tardo >= TIRON_MS and tardo * c.n >= c.total * 2 then tiron(tardo) end
    end
    if hubo then marco, hubo = {}, false end
    if c.total >= INFORME_MS then
        informe = informar()
        vaciar(ahora)
    end
end

--- Lo último que se sabe: { fps, peor, lentos, partes = { nuestro, los, enhanced, resto } } en tanto por ciento. nil
-- si está apagado; vacio = true si acaba de encenderse.
function Medidor.ver()
    if not LN.mide then return nil end
    if informe then return informe end
    if c and c.total >= 1000 then return resumir() end
    return { vacio = true }
end

--- Envuelve una función de otro mod para que cuente como parte.
function Medidor.envolver(parte, que, fn)
    return function(...)
        if not LN.mide then return fn(...) end
        local desde, antes = Medidor.entrar()
        local a, b, d, e, f, g = fn(...)
        Medidor.salir(parte, que, desde, antes)
        return a, b, d, e, f, g
    end
end

function Medidor.activar(si)
    if si == LN.mide then return end
    LN.mide = si
    c, ultimo, informe, dentro = nil, nil, nil, 0
    if si then Events.OnTick.Add(cuadro) else Events.OnTick.Remove(cuadro) end
    if LN.Puente and LN.Puente.medirOtros then LN.Puente.medirOtros(si) end
end

return Medidor
