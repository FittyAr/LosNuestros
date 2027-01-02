-- Adaptador, parte de elegir tarea. En automático, Enhanced mira sus 26 tareas de una vez, y dos de ellas (ordenar y
-- desembalar) repasan todo lo guardado en la base: casi un segundo con el juego parado. Aquí se elige lo mismo, por trozos:
--   1. Ordenar y desembalar se miran de fondo, unos milisegundos por fotograma. Mientras no se sabe, no hay nada que ordenar.
--   2. El resto de las tareas se mira sin empezar ninguna hasta que se acaba el tiempo del fotograma, y sigue en el próximo.
--   3. Con todo mirado, Enhanced elige como siempre, de un nivel de prioridad al siguiente.
-- LOS reparte así su propio orden de la base, con una corrutina que se detiene y sigue.

require "LosNuestros/LN_Medidor"
require "LosNuestros/LN_Puente"
require "LosNuestros/LN_PuenteSitios"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local PORCION_MS = 4       -- Lo que se mira de fondo en un fotograma.
local CABE_MS = 6          -- Lo que se elige en un fotograma, entre todos.
local MIRADO_MS = 9000     -- Enhanced recuerda lo que mira 15 segundos o más: se vuelve a mirar antes.
local REPARTO_MS = 1000
local MARGEN_MS = 500
local SUAVE_MS = 3500      -- Lo que Enhanced espera para volver a mirar cuando alguien acaba de ordenar.
local ADELANTO_MS, ADELANTO_MAX = 3000, 15000
local FALLOS = 3
local DETALLE_MS = 20      -- Con el medidor encendido, las tareas que tardan más que esto en mirarse salen en el registro.

-- De fondo -------------------------------------------------------------------------------------

local fondos, turno = {}, 1
local limite, actual = 0, nil

local function suelo() return los().Auto.cfg().sortGroundItems ~= false end

local function fresco(f, ahora)
    return f.hasta ~= nil and ahora < f.hasta and f.base == los().Storage.base() and f.suelo == suelo()
end

local function pausa(lista)
    if not actual or getTimestampMs() < limite then return end
    actual.lista, actual.cuantos = lista, lista and lista:size()
    coroutine.yield()
end

local function trozo(f)
    local L = los()
    local St, n = L.Storage, 0
    local tipoDe, casillas = St.typeOf, L.eachSquare
    actual, limite = f, getTimestampMs() + PORCION_MS
    local function tipo(it, ...)
        n = n + 1
        if actual and n % 4 == 0 and getTimestampMs() >= limite then
            local lista = Puente.listaDe(it)
            if lista then pausa(lista) end -- Si cambia mientras se espera, hay que empezar otra vez.
        end
        return Puente.tipoRecordado(tipoDe, it, ...)
    end
    local function recorrer(partes, fn, ...)
        local fila = nil
        return casillas(partes, function(sq, x, y, z)
            if y ~= fila then
                if fila then pausa() end
                fila = y
            end
            return fn(sq, x, y, z)
        end, ...)
    end
    Puente.renovarTipos(limite)
    St.typeOf, L.eachSquare = tipo, recorrer
    -- El medidor no sabe de pausas: contaría como trabajo lo que se espera entre un trozo y otro.
    local mide = LN.mide
    LN.mide = false
    local ok, r = coroutine.resume(f.co, f.desde + f.adelanto)
    LN.mide = mide
    actual = nil
    -- Enhanced puede envolverlas justo aquí, la primera vez que mira: entonces se quedan, y fuera de aquí no se detienen.
    if St.typeOf == tipo then St.typeOf = tipoDe end
    if L.eachSquare == recorrer then L.eachSquare = casillas end
    return ok, r
end

local function avanzar(f)
    local ahora = getTimestampMs()
    if f.co and f.lista and f.lista:size() ~= f.cuantos then f.co = nil end
    if not f.co then
        f.pide, f.hasta, f.desde, f.base, f.suelo = false, nil, ahora, los().Storage.base(), suelo()
        f.adelanto = f.adelanta and math.min(f.dura or ADELANTO_MS, ADELANTO_MAX) or 0
        f.olvidar()
        f.co = coroutine.create(f.hay)
    end
    f.lista = nil
    local seguir = Puente.sinApartados and Puente.sinApartados(trozo) or trozo
    local ok, r = seguir(f)
    if ok and coroutine.status(f.co) ~= "dead" then return end
    f.co = nil
    if ok then
        -- Lo que preguntaron mientras se miraba queda contestado con esto.
        f.pide, f.fallos, f.dura, f.ultimo = false, 0, getTimestampMs() - f.desde, r == true
        f.hasta = f.desde + f.adelanto + f.vale - MARGEN_MS
        return
    end
    f.fallos = f.fallos + 1
    f.roto = f.fallos >= FALLOS -- Como antes: de una vez y a tirones, pero funciona.
    LN.aviso("%s, de fondo: %s", f.nombre, tostring(r))
end

--- Un trozo de lo que alguien haya preguntado. Va en cada fotograma.
function Puente.pensarDeFondo()
    for _ = 1, #fondos do
        local f = fondos[turno]
        if f.co or f.pide then return avanzar(f) end
        turno = turno % #fondos + 1
    end
end

-- Quien ya está con un trabajo lo sigue, pero al acabar no busca otro repasando la base entera.
local function sinBarrer(fn, ...)
    local L = los()
    local casillas, partes = L.eachSquare, (L.Storage.base() or {}).parts
    L.eachSquare = function(de, ...)
        if de == partes then return false end
        return casillas(de, ...)
    end
    local ok, r = pcall(fn, ...)
    L.eachSquare = casillas
    if not ok then error(r, 0) end
    return r
end

-- f: { nombre, modulo, trabajo (dónde apunta lo que alguien hace), accion (su etiqueta), vale, adelanta }.
-- adelanta: lo mirado cuenta desde que se calcula que acabará, no desde que empezó.
local function deFondo(f)
    local de = f.modulo
    f.hay, f.olvidar, f.fallos = de.hasWork, de.invalidate, 0
    local paso = de.step
    fondos[#fondos + 1] = f
    function de.hasWork(ahora)
        ahora = ahora or getTimestampMs()
        if f.roto or fresco(f, ahora) then
            f.ultimo = f.hay(ahora) == true
            return f.ultimo
        end
        f.pide = true
        return false
    end
    function de.step(id, npc, br, rec, role, cur, ahora, ...)
        ahora = ahora or getTimestampMs()
        if f.roto or fresco(f, ahora) then return paso(id, npc, br, rec, role, cur, ahora, ...) end
        if not br[f.trabajo] and not (cur and f.accion and cur.tag == f.accion) then
            f.pide = true
            return false
        end
        return sinBarrer(paso, id, npc, br, rec, role, cur, ahora, ...)
    end
    function de.invalidate(todo, ...)
        f.olvidar(todo, ...)
        if todo == false and f.adelanta then
            if f.hasta then f.hasta = math.min(f.hasta, getTimestampMs() + SUAVE_MS - MARGEN_MS) end
            return
        end
        f.hasta = nil
        Puente.olvidarTipos()
        Puente.olvidarSitios()
        if f.co then f.co, f.pide = nil, true end
    end
    local nuevo = de.reset
    if nuevo then
        function de.reset(...)
            f.co, f.hasta, f.ultimo = nil, nil, nil
            return nuevo(...)
        end
    end
    return f
end

local orden = nil

--- Si hay cosas fuera de su sitio. Mientras se vuelve a mirar vale lo último que se supo.
function Puente.faltaOrdenar(ahora)
    if los().Auto.BaseSort.hasWork(ahora) == true then return true end
    return orden ~= nil and not fresco(orden, ahora) and orden.ultimo == true
end

-- Elegir ---------------------------------------------------------------------------------------

local INICIO = "lnInicio" -- Una tarea que no existe: Enhanced la busca justo al empezar a mirar las demás.
local mirando, cual, parado, estudio = false, 0, nil, false
local cuadro, gastado = nil, 0
local miradoHasta, siguiente = 0, 1
local vueltas = {}
local matriz, matrizHasta = nil, 0

-- Una pasada de Enhanced por esas tareas. modo: "mirar" (no empieza ninguna y se detiene al acabarse el tiempo), "tramo"
-- (elige entre ellas, y si no hay nada no pasa al ocio ni a patrullar) o "fin" (como siempre).
-- Devuelve lo que diría Enhanced, si llegó a elegir y si aún se puede seguir con más tareas.
local function pasada(modo, lista, trabajo, id, npc, br, rec, role, cur, now, ctx, ...)
    local L = los()
    local A, Le = L.Auto, L.Leisure
    local antes = { orden = A.JOB_ORDER, nivel = A.getPriority, reparto = A.computeAutoMatrix, estudiar = Le.study, sort = table.sort }
    local tareas = { INICIO }
    for _, k in ipairs(lista) do tareas[#tareas + 1] = k end
    mirando, cual, parado, estudio = false, 0, nil, false
    local desde, previa = getTimestampMs(), nil
    local function medir(ahora)
        if LN.mide and previa and ahora - previa >= DETALLE_MS and lista[cual] then LN.medida("Mirar %s: %d ms", lista[cual], ahora - previa) end
        previa = ahora
    end
    A.JOB_ORDER = tareas
    A.computeAutoMatrix = function(f, ...)
        if f then return antes.reparto(f, ...) end
        if not matriz or now >= matrizHasta or now < matrizHasta - REPARTO_MS then matriz, matrizHasta = antes.reparto(), now + REPARTO_MS end
        return matriz
    end
    A.getPriority = function(quien, cat, m, ...)
        if not mirando then return antes.nivel(quien, cat, m, ...) end
        if parado then return false, false end
        local ahora = getTimestampMs()
        medir(ahora)
        cual = cual + 1
        -- La primera siempre: si no, una que tarde mucho no dejaría avanzar.
        if modo == "mirar" and cual > 1 and gastado + ahora - desde >= CABE_MS then
            parado = cual
            return false, false
        end
        return antes.nivel(quien, cat, m, ...)
    end
    if modo == "mirar" then
        -- Enhanced ordena lo que ha encontrado y empieza por lo primero: sin nada en la lista, no empieza.
        table.sort = function(t, ...)
            local a = t[1]
            if mirando and type(a) == "table" and a.kind and a.prio and a.score then
                for i = #t, 1, -1 do t[i] = nil end
                return
            end
            return antes.sort(t, ...)
        end
    end
    if modo ~= "fin" then
        Le.study = function() estudio = true return true end
    end
    local ok, r = pcall(trabajo, id, npc, br, rec, role, cur, now, ctx, ...)
    A.JOB_ORDER, A.getPriority, A.computeAutoMatrix, Le.study, table.sort = antes.orden, antes.nivel, antes.reparto, antes.estudiar, antes.sort
    local llego = mirando
    mirando = false
    if llego then
        local ahora = getTimestampMs()
        if modo == "mirar" and not parado then medir(ahora) end -- En las otras, la última lleva dentro lo que empezó.
        gastado = gastado + ahora - desde
    end
    if not ok then error(r, 0) end
    return r, llego, estudio or (br.chore == "patrol" and cur ~= nil and cur.tag == "patrol")
end

-- Las tareas de alguien, por nivel y en el orden de Enhanced.
local function porNivel(id)
    local A = los().Auto
    local niveles, grupos = {}, {}
    for _, k in ipairs(A.JOB_ORDER) do
        local meta = A.JOBS[k]
        local n = meta and A.getPriority(id, meta.category, matriz)
        if n then
            niveles[n] = niveles[n] or {}
            table.insert(niveles[n], k)
        end
    end
    for n = 1, 4 do if niveles[n] then grupos[#grupos + 1] = niveles[n] end end
    if #grupos == 0 then grupos[1] = A.JOB_ORDER end
    return grupos
end

local function resto(lista, desde)
    local t = {}
    for i = desde, #lista do t[#t + 1] = lista[i] end
    return t
end

local function elegir(trabajo, id, npc, br, rec, role, cur, now, ctx, ...)
    if cuadro ~= now then cuadro, gastado = now, 0 end
    if miradoHasta > now + MIRADO_MS then miradoHasta = 0 end -- El reloj del equipo cambió.
    local v = vueltas[id]
    vueltas[id] = nil
    if not v and now >= miradoHasta then
        local todas = los().Auto.JOB_ORDER
        if siguiente > #todas then siguiente = 1 end
        local r, llego, sigue = pasada("mirar", resto(todas, siguiente), trabajo, id, npc, br, rec, role, cur, now, ctx, ...)
        if not llego or not sigue then return r end
        if parado then
            siguiente = siguiente + parado - 1
            return true
        end
        siguiente, miradoHasta = 1, now + MIRADO_MS
        if gastado >= CABE_MS then return true end
    end
    v = v or { grupos = porNivel(id), i = 1 }
    while true do
        local fin = v.i >= #v.grupos
        local r, llego, sigue = pasada(fin and "fin" or "tramo", v.grupos[v.i], trabajo, id, npc, br, rec, role, cur, now, ctx, ...)
        if fin or not llego or not sigue then return r end
        v.i = v.i + 1
        if gastado >= CABE_MS then
            vueltas[id] = v
            return true
        end
    end
end

-- Enhanced compara el nombre de cada objeto con una lista de documentos, y lo hace cuatro veces por objeto en cada repaso.
-- Solo depende del tipo: se pregunta una vez.
local function recordarDocumentos()
    local A, tipos = los().Auto, {}
    local original = A.isIdCard
    function A.isIdCard(it)
        local t = it and it.getFullType and it:getFullType()
        if not t then return original(it) end
        if tipos[t] == nil then tipos[t] = original(it) == true end
        return tipos[t]
    end
end

function Puente.repartirPlanes()
    miradoHasta, siguiente, vueltas, cuadro, gastado, matriz = 0, 1, {}, nil, 0, nil
    for _, f in ipairs(fondos) do f.co, f.hasta, f.pide, f.ultimo, f.roto, f.fallos = nil, nil, false, nil, false, 0 end
    local L = los()
    local A = L.Auto
    if not Puente.tiene("planes") or L.lnPlanes or type(A.JOB_ORDER) ~= "table" or type(A.JOBS) ~= "table" then return end
    L.lnPlanes = true
    recordarDocumentos()
    if coroutine then
        orden = deFondo({ nombre = "Ordenar", modulo = A.BaseSort, trabajo = "baseSortJob", vale = 12000, adelanta = true })
        deFondo({ nombre = "Desembalar", modulo = A.Unpack, trabajo = "unpackJob", accion = "unpack", vale = 20000 })
    end
    setmetatable(A.JOBS, { __index = function(_, k) if k == INICIO then mirando = true end end })
    local J = A.Jobs
    local trabajo = J.step
    function J.step(...) return elegir(trabajo, ...) end
end

return Puente
