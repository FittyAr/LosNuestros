-- El camino entre dos puntos lejanos por la red de carreteras del mapa. LOS busca cuadro a cuadro: en un viaje de 7000
-- casillas mira 300000 y tarda minutos. Aquí cada carretera es un paso, y bastan unos cientos. No mira el terreno: eso lo
-- hace LOS en cada tramo, al llegar. Una carretera es una zona «Nav» del mapa; las que se tocan se comunican.
--   busca = { meta, abiertos, mejor, puntos (al acabar), miradas, largo, sinMarcar: las casillas por huecos del mapa }

local Red = {}
LN.Red = Red

local JUNTO = 4               -- Casillas de separación con las que dos carreteras aún se comunican.
local CRUCE = 24              -- Hasta este tamaño, el contacto entre dos es un cruce y se pasa por su centro.
local CAMPO = 8               -- Cuánto más cuesta ir fuera de la carretera.
-- Dónde se buscan las carreteras de la salida y de la meta, y si se saltan los huecos: al mapa del juego le faltan
-- trozos de carretera (entre West Point y Muldraugh, por ejemplo). Solo cuando no hay otra manera.
-- Un hueco se ve desde la carretera que se corta, no desde la otra: por eso se prueba también de la meta a la salida.
local INTENTOS = { { radio = 60 }, { radio = 150 }, { radio = 150, huecos = true }, { radio = 400, huecos = true }, { radio = 400, huecos = true, alReves = true } }
local HUECO, LADO = 900, 60   -- Lo más largo de un hueco (al sur de Louisville faltan 830 casillas) y cuánto puede apartarse la carretera que sigue.
local MUESTRA = 3             -- Cada cuántas casillas se pregunta a una carretera que no es recta.
local CUADRO, CLAVE, PASO = 3, 100000, 6 -- Los cuadros de las notas del mapa, y cada cuánto se miran.
local MIRADAS = 400            -- Por paso, aunque sobre tiempo.

-- El mapa no cambia: lo averiguado sirve para toda la sesión.
local fichas, vecinas, saltos = {}, {}, {}

local function distancia(a, b) return IsoUtils.DistanceTo(a.x, a.y, b.x, b.y) end
local function entre(v, a, b) return math.max(a, math.min(b, v)) end

local function ficha(z)
    local f = fichas[z]
    if not f then
        f = { zona = z, x1 = z:getX(), y1 = z:getY(), recta = z:isRectangle() }
        f.x2, f.y2 = f.x1 + z:getWidth() - 1, f.y1 + z:getHeight() - 1
        fichas[z] = f
    end
    return f
end

local function carreteras(x1, y1, x2, y2)
    local t, zonas = {}, getWorld():getMetaGrid():getZonesIntersecting(math.floor(x1), math.floor(y1), 0, math.ceil(x2 - x1) + 1, math.ceil(y2 - y1) + 1)
    for i = 0, zonas:size() - 1 do
        local z = zonas:get(i)
        if z:getType() == "Nav" then t[#t + 1] = ficha(z) end
    end
    return t
end

-- El punto de esa carretera más cercano a p, dentro de un recuadro. nil si no pasa por él.
local function puntoEn(f, p, x1, y1, x2, y2)
    x1, y1, x2, y2 = math.max(x1, f.x1), math.max(y1, f.y1), math.min(x2, f.x2), math.min(y2, f.y2)
    if x1 > x2 or y1 > y2 then return nil end
    if f.recta then return { x = entre(p.x, x1, x2), y = entre(p.y, y1, y2) } end
    local mejor, d
    for x = x1, x2, MUESTRA do
        for y = y1, y2, MUESTRA do
            local e = (x - p.x) ^ 2 + (y - p.y) ^ 2
            if (not d or e < d) and f.zona:contains(x, y, 0) then mejor, d = { x = x, y = y }, e end
        end
    end
    return mejor
end

-- Por dónde se pasa de a hasta b: un punto fijo si es un cruce; si van pegadas un buen trecho, el recuadro que comparten.
local function paso(a, b)
    local x1, y1, x2, y2 = math.max(a.x1 - JUNTO, b.x1), math.max(a.y1 - JUNTO, b.y1), math.min(a.x2 + JUNTO, b.x2), math.min(a.y2 + JUNTO, b.y2)
    if x1 > x2 or y1 > y2 then return nil end
    local medio = { x = math.floor((x1 + x2) / 2), y = math.floor((y1 + y2) / 2) }
    if a.recta and b.recta then
        if x2 - x1 <= CRUCE and y2 - y1 <= CRUCE then return { a = b, punto = medio } end
        return { a = b, x1 = x1, y1 = y1, x2 = x2, y2 = y2 }
    end
    local mejor, d
    for x = x1, x2, MUESTRA do
        for y = y1, y2, MUESTRA do
            local e = (x - medio.x) ^ 2 + (y - medio.y) ^ 2
            if (not d or e < d) and (b.recta or b.zona:contains(x, y, 0)) and puntoEn(a, { x = x, y = y }, x - JUNTO, y - JUNTO, x + JUNTO, y + JUNTO) then mejor, d = { x = x, y = y }, e end
        end
    end
    return mejor and { a = b, punto = mejor } or nil
end

local function salidas(f)
    local t = vecinas[f]
    if t then return t end
    t = {}
    for _, o in ipairs(carreteras(f.x1 - JUNTO, f.y1 - JUNTO, f.x2 + JUNTO, f.y2 + JUNTO)) do
        local p = o ~= f and paso(f, o)
        if p then t[#t + 1] = p end
    end
    vecinas[f] = t
    return t
end

-- Hacia dónde sigue una carretera que se corta: la primera que hay delante de cada extremo suelto.
local function seguidas(f)
    local t = saltos[f]
    if t then return t end
    t = {}
    saltos[f] = t
    local largoX = f.x2 - f.x1 >= f.y2 - f.y1
    for _, sentido in ipairs({ -1, 1 }) do
        local fin = largoX and { x = sentido < 0 and f.x1 or f.x2, y = math.floor((f.y1 + f.y2) / 2) } or { x = math.floor((f.x1 + f.x2) / 2), y = sentido < 0 and f.y1 or f.y2 }
        local sale = puntoEn(f, fin, f.x1, f.y1, f.x2, f.y2)
        local r, suelto = JUNTO + math.ceil((largoX and f.y2 - f.y1 or f.x2 - f.x1) / 2), sale ~= nil
        for _, s in ipairs(suelto and salidas(f) or {}) do
            local q = s.punto or { x = entre(sale.x, s.x1, s.x2), y = entre(sale.y, s.y1, s.y2) }
            if distancia(q, sale) <= r + JUNTO then suelto = false end
        end
        if suelto then
            local x1, y1, x2, y2 = sale.x - LADO, sale.y - LADO, sale.x + LADO, sale.y + LADO
            if largoX then x1, x2 = math.min(sale.x, sale.x + sentido * HUECO), math.max(sale.x, sale.x + sentido * HUECO)
            else y1, y2 = math.min(sale.y, sale.y + sentido * HUECO), math.max(sale.y, sale.y + sentido * HUECO) end
            local mejor, d
            for _, o in ipairs(carreteras(x1, y1, x2, y2)) do
                local q = o ~= f and puntoEn(o, sale, x1, y1, x2, y2)
                local e = q and distancia(q, sale)
                if e and (not d or e < d) then mejor, d = { a = o, sale = sale, punto = q }, e end
            end
            t[#t + 1] = mejor
        end
    end
    return t
end

-- Lo que cuesta ir de p a q, con lo anotado en el mapa por el que conviene no pasar.
local function coste(caras, p, q)
    local d = distancia(p, q)
    if not caras then return d end
    local c, n = d, math.ceil(d / PASO)
    for i = 1, n do
        local x, y = p.x + (q.x - p.x) * i / n, p.y + (q.y - p.y) * i / n
        c = c + (caras[math.floor(x / CUADRO) * CLAVE + math.floor(y / CUADRO)] or 0) * d / n / CUADRO
    end
    return c
end

-- Montículo: el de menor total, arriba.
local function meter(h, e)
    local i = #h + 1
    while i > 1 do
        local p = math.floor(i / 2)
        if h[p].total <= e.total then break end
        h[i], i = h[p], p
    end
    h[i] = e
end

local function sacar(h)
    local arriba, ultimo = h[1], table.remove(h)
    local n, i = #h, 1
    if n == 0 then return arriba end
    while true do
        local j = i * 2
        if j > n then break end
        if j < n and h[j + 1].total < h[j].total then j = j + 1 end
        if h[j].total >= ultimo.total then break end
        h[i], i = h[j], j
    end
    h[i] = ultimo
    return arriba
end

local function cercanas(p, r)
    local t = {}
    for _, f in ipairs(carreteras(p.x - r, p.y - r, p.x + r, p.y + r)) do
        local q = puntoEn(f, p, p.x - r, p.y - r, p.x + r, p.y + r)
        if q then t[#t + 1] = { f = f, p = q, d = distancia(p, q) } end
    end
    return t
end

local function anadir(b, f, p, gastado, de)
    if b.mejor[f] and b.mejor[f] <= gastado then return end
    b.mejor[f] = gastado
    meter(b.abiertos, { f = f, p = p, gastado = gastado, total = gastado + distancia(p, b.meta), de = de })
end

local function preparar(b)
    b.intento = b.intento + 1
    local como = INTENTOS[b.intento]
    if not como then return false end
    local r = como.radio
    b.huecos = como.huecos
    if como.alReves then b.salida, b.meta, b.alReves = b.meta, b.salida, true end
    b.abiertos, b.mejor, b.llegan = {}, {}, {}
    for _, c in ipairs(cercanas(b.salida, r)) do anadir(b, c.f, c.p, c.d * CAMPO, nil) end
    for _, c in ipairs(cercanas(b.meta, r)) do b.llegan[c.f] = c end
    return true
end

--- caras: { [cuadro] = lo que se encarece } o nil.
function Red.plan(x1, y1, x2, y2, caras)
    return { salida = { x = x1, y = y1 }, meta = { x = x2, y = y2 }, caras = caras, intento = 0, miradas = 0, abiertos = {} }
end

local function acabar(b, e)
    local t, largo = { { x = b.meta.x, y = b.meta.y } }, 0
    b.sinMarcar = 0
    while e do
        table.insert(t, 1, { x = e.p.x, y = e.p.y })
        b.sinMarcar = b.sinMarcar + (e.hueco or 0)
        e = e.de
    end
    table.insert(t, 1, { x = b.salida.x, y = b.salida.y })
    for i = 2, #t do largo = largo + distancia(t[i - 1], t[i]) end
    if b.alReves then
        local vuelta = {}
        for i = #t, 1, -1 do vuelta[#vuelta + 1] = t[i] end
        t = vuelta
    end
    b.puntos, b.largo, b.hecho = t, largo, true
end

--- Sigue buscando hasta que se acabe el tiempo. Devuelve si terminó: con puntos, o sin ellos si no hay camino.
function Red.paso(b, ms)
    if b.hecho then return true end
    local hasta = getTimestampMs() + ms
    for _ = 1, MIRADAS do
        while not b.abiertos[1] do
            b.hecho = not preparar(b)
            if b.hecho then return true end
        end
        local e = sacar(b.abiertos)
        if e.fin then
            acabar(b, e.de)
            return true
        end
        if e.gastado <= b.mejor[e.f] then
            b.miradas = b.miradas + 1
            local llega = b.llegan[e.f]
            if llega then
                local ultimo = { f = e.f, p = llega.p, de = e, gastado = e.gastado + coste(b.caras, e.p, llega.p) }
                meter(b.abiertos, { fin = true, de = ultimo, total = ultimo.gastado + llega.d * CAMPO })
            end
            for _, s in ipairs(salidas(e.f)) do
                local q = s.punto or { x = entre(e.p.x, s.x1, s.x2), y = entre(e.p.y, s.y1, s.y2) }
                anadir(b, s.a, q, e.gastado + coste(b.caras, e.p, q), e)
            end
            for _, s in ipairs(b.huecos and seguidas(e.f) or {}) do
                local medio = { f = e.f, p = s.sale, de = e, hueco = distancia(s.sale, s.punto) }
                anadir(b, s.a, s.punto, e.gastado + coste(b.caras, e.p, s.sale) + medio.hueco * CAMPO, medio)
            end
        end
        if getTimestampMs() >= hasta then return false end
    end
    return false
end

return Red
