-- Obras de la base: qué se quiere construir, dónde, lo que falta y quién puede hacerlo. El trabajo está en LN_PuenteObras.
--   datos = { n, lista = { { n, id, que, x, y, z, lado, materiales, puesto = { [tipo] = cuántos }, pausa, fallo } } }

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_PuenteObras"
require "LosNuestros/LN_PuenteMuro"

local Obras = {}
LN.Obras = Obras

local MAXIMO, PAUSA = 12, 6 -- Obras a la vez y horas sin insistir en una que falló.

local T, C, H = "Base.Plank", "Base.Nails", { "Base.Hammer", 1 }
-- Un material con "vale" se puede cubrir con cualquiera de esos tipos; su nombre es el texto Vale_.
local RADIO = { "Base.WalkieTalkie1", 1, nombre = "radio", vale = {} }
for tipo in string.gmatch("WalkieTalkie1 WalkieTalkie2 WalkieTalkie3 WalkieTalkie4 WalkieTalkie5 WalkieTalkieMakeShift ManPackRadio HamRadio1 HamRadio2 HamRadioMakeShift RadioBlack RadioRed RadioMakeShift", "%w+") do
    table.insert(RADIO.vale, "Base." .. tipo)
end

--- que: nombre en el juego. fuera: solo a cielo abierto. dentro: solo en un edificio. knox: solo con Knox Dominion en marcha.
-- Añadir una obra es añadir una fila y su texto Obra_.
Obras.LISTA = {
    { id = "recolector", grupo = "agua", que = "RainCollector_Tarp", fuera = true, materiales = { H, { T, 4 }, { C, 4 }, { "Base.Tarp", 1 } } },
    { id = "deposito", grupo = "agua", que = "RainCollectorRound_Tarp", fuera = true, materiales = { H, { T, 6 }, { C, 5 }, { "Base.Tarp", 1 } } },
    { id = "compostador", grupo = "huerto", que = "ComposterShoddy", fuera = true, materiales = { H, { T, 4 }, { C, 4 } } },
    { id = "gallinero", grupo = "huerto", que = "ChickenHutch", fuera = true, materiales = { H, { T, 5 }, { C, 5 } } },
    { id = "cajon", grupo = "almacen", que = "Wood_Crate_Lvl1", materiales = { H, { T, 4 }, { C, 4 } } },
    { id = "estanteria", grupo = "almacen", que = "Wood_Bookcase_Lvl1", materiales = { H, { T, 4 }, { C, 4 } } },
    { id = "cama", grupo = "dormitorio", que = "Wood_Bed", materiales = { H, { T, 6 }, { C, 4 }, { "Base.Mattress", 1 } } },
    { id = "mesa", grupo = "comedor", que = "Wood_TableLvl1", materiales = { H, { T, 4 }, { C, 4 } } },
    { id = "silla", grupo = "comedor", que = "Wood_Chair_Lvl1", materiales = { H, { T, 2 }, { C, 2 } } },
    { id = "cajonera", grupo = "comedor", que = "Wood_TableDrawerLvl1", materiales = { H, { T, 4 }, { C, 4 } } },
    { id = "radioknox", grupo = "mando", que = "FW_CommandRadioDesk", dentro = true, knox = true, materiales = { H, { T, 4 }, { C, 4 }, RADIO } },
}
local por = {}
for _, o in ipairs(Obras.LISTA) do por[o.id] = o end

local function datos() return LN.Estado.datos().obras end
local function hora() return getGameTime():getWorldAgeHours() end

local function disponible(q) return q ~= nil and LN.Puente.requisito(q.que) ~= nil and not (q.knox and not LN.Puente.hayKnox()) end

local function buscar(n)
    for i, o in ipairs(datos().lista) do if o.n == n then return o, i end end
    return nil
end

--- Pide una obra. d: { id, x, y, z }; sin casilla, donde está el jugador. Con mueve, la obra con ese número
-- pasa a estar ahí, con lo que ya se había llevado. Devuelve { ok, motivo }.
function Obras.pedir(d, jugador)
    local vieja, i = buscar(d.mueve)
    if d.mueve and not vieja then return { ok = false, motivo = "noDisponible" } end
    local q = por[vieja and vieja.id or d.id]
    if not disponible(q) then return { ok = false, motivo = "noDisponible" } end
    local x, y, z = d.x or math.floor(jugador:getX()), d.y or math.floor(jugador:getY()), d.z or math.floor(jugador:getZ())
    if not vieja and #datos().lista >= MAXIMO then return { ok = false, motivo = "muchasObras" } end
    local lado = (vieja and vieja.lado or d.lado) == 2 and 2 or 1
    local pisa = {}
    for _, o in ipairs(datos().lista) do
        if o ~= vieja then for _, c in ipairs(LN.Puente.ocupa(o.que, o.lado)) do pisa[(o.x + c.x) .. "," .. (o.y + c.y) .. "," .. (o.z + c.z)] = true end end
    end
    for _, c in ipairs(LN.Puente.ocupa(q.que, lado)) do if pisa[(x + c.x) .. "," .. (y + c.y) .. "," .. (z + c.z)] then return { ok = false, motivo = "estorba" } end end
    local fallo = LN.Puente.falloObra(x, y, z, q, lado)
    if fallo then return { ok = false, motivo = fallo } end
    if d.probar then
        if q.grupo ~= "agua" or z < 1 then return { ok = true } end
        local cuantas, cuales = LN.Puente.alcanza(x, y, z)
        return { ok = true, nota = cuantas > 0 and LN.T("Toma_Llega", cuales) or LN.T("Toma_Ninguna"), sirve = cuantas > 0 }
    end
    if vieja then
        -- Una copia: quien estuviera con ella ve que la vieja ya no está y vuelve a empezar en el sitio nuevo.
        local o = LN.copiar(vieja)
        o.x, o.y, o.z, o.pausa, o.fallo, vieja.quitada = x, y, z, nil, nil, true
        datos().lista[i] = o
        return { ok = true }
    end
    datos().n = (datos().n or 0) + 1
    table.insert(datos().lista, { n = datos().n, id = q.id, que = q.que, x = x, y = y, z = z, lado = lado, materiales = LN.copiar(q.materiales), puesto = {} })
    return { ok = true }
end

function Obras.sitios()
    local t = {}
    for i, o in ipairs(datos().lista) do t[i] = { n = o.n, id = o.id, x = o.x, y = o.y, z = o.z } end
    return t
end

--- Las obras como se verán terminadas, con lo que llevan hecho, para enseñarlas en su sitio.
function Obras.trazas()
    local t = {}
    for i, o in ipairs(datos().lista) do
        local hacen, hay = 0, 0
        for _, m in ipairs(o.materiales) do
            if m[1] ~= "Base.Hammer" then hacen, hay = hacen + m[2], hay + math.min(m[2], o.puesto[m[1]] or 0) end
        end
        t[i] = { id = o.id, que = o.que, lado = o.lado or 1, x = o.x, y = o.y, z = o.z, hecho = hacen > 0 and hay / hacen or 0, estado = (o.pausa or 0) > hora() and "fallo" or hay > 0 and "enMarcha" or "espera" }
    end
    return t
end

--- Lo que ya se había llevado queda en el suelo. Falso si está demasiado lejos para dejarlo.
function Obras.quitar(n)
    local o, i = buscar(n)
    if not o or not LN.Puente.devolver(o) then return false end
    o.quitada = true
    table.remove(datos().lista, i)
    return true
end

--- Deja las obras que cumplan fn(obra).
function Obras.olvidar(fn)
    local t = datos().lista
    for i = #t, 1, -1 do if fn(t[i]) then Obras.quitar(t[i].n) end end
end

function Obras.girar(n)
    local o = buscar(n)
    if not o then return false end
    o.lado, o.pausa, o.fallo = o.lado == 2 and 1 or 2, nil, nil
    return true
end

function Obras.insistir(n)
    local o = buscar(n)
    if not o then return false end
    o.pausa, o.fallo = nil, nil
    return true
end

local function faltaDe(o, f)
    for _, m in ipairs(o.materiales) do
        local n = m[2] - (o.puesto[m[1]] or 0)
        if n > 0 then f(m[1], n, m) end
    end
end

-- Cuántos hay guardados de un material, de cualquiera de los tipos que valen.
local function hayDe(m, hay)
    local n = 0
    for _, tipo in ipairs(m.vale or { m[1] }) do n = n + (hay["t:" .. tipo] and hay["t:" .. tipo].n or 0) end
    return n
end

local function enAlmacen(lista, jugador)
    local claves, visto = {}, {}
    for _, o in ipairs(lista) do for _, m in ipairs(o.materiales) do for _, tipo in ipairs(m.vale or { m[1] }) do
        if not visto[tipo] then visto[tipo], claves[#claves + 1] = true, "t:" .. tipo end
    end end end
    return #claves > 0 and jugador and LN.Puente.guardados(claves, jugador) or {}
end

local function hayAlgo(o, hay)
    local algo, completa = false, true
    faltaDe(o, function(tipo, _, m) if tipo ~= "Base.Hammer" then completa, algo = false, algo or hayDe(m, hay) > 0 end end)
    return algo or completa
end

local function encargada(n)
    for _, id in ipairs(LN.Puente.miembros()) do if LN.Puente.obraDe(id) == n then return id end end
    return nil
end

--- La primera obra de la lista en la que puede avanzar esa persona.
function Obras.siguiente(id)
    if not LN.Config.valor("Obras") or #datos().lista == 0 or LN.Puente.esMenorPara(id, "chores") then return nil end
    local hay = nil
    for _, o in ipairs(datos().lista) do
        if (o.pausa or 0) <= hora() and LN.Puente.sabeConstruir(id, o.que) and not encargada(o.n) then
            hay = hay or enAlmacen(datos().lista, getSpecificPlayer(0))
            if hayAlgo(o, hay) then return o end
        end
    end
    return nil
end

function Obras.terminar(obra, id, hecha, fallo)
    local o, i = buscar(obra.n)
    if not o then return end
    if hecha then
        table.remove(datos().lista, i)
        local texto = LN.T("Obra_Hecha", LN.Puente.nombre(id), LN.T("Obra_" .. o.id))
        LN.Puente.anunciar("base", texto, nil, LN.Avisos.lugar(o, LN.T("Obra_" .. o.id)))
        LN.Diario.anotar("obra", texto)
        local sigue = LN.TO("Obra_Despues_" .. o.id)
        if sigue then LN.Puente.anunciar("base", sigue, nil, LN.Avisos.lugar(o, LN.T("Obra_" .. o.id))) end
    else
        o.pausa, o.fallo = hora() + PAUSA, fallo or "estorba"
        LN.Puente.anunciar("base", LN.T("Obra_Fallo", LN.T("Obra_" .. o.id), LN.T("Motivo_" .. o.fallo)), nil, { va = "pagina", pagina = "base/obras" })
    end
end

--- Materiales que no hay en la base: { { clave, cantidad, parte } } para las salidas.
function Obras.faltan()
    local t, suma, cual = {}, {}, {}
    if not LN.Config.valor("BuscarMateriales") or #datos().lista == 0 then return t end
    for _, o in ipairs(datos().lista) do faltaDe(o, function(tipo, n, m) suma[tipo], cual[tipo] = tipo == "Base.Hammer" and 1 or (suma[tipo] or 0) + n, m end) end
    local hay = enAlmacen(datos().lista, getSpecificPlayer(0))
    for tipo, n in pairs(suma) do
        local falta = n - hayDe(cual[tipo], hay)
        if falta > 0 and not (tipo == "Base.Hammer" and LN.Puente.alguienLleva("martillo")) then t[#t + 1] = { clave = "t:" .. tipo, cantidad = falta, parte = 0.4 } end
    end
    return t
end

local function sabeAlguien(que)
    for _, id in ipairs(LN.Puente.miembros()) do if LN.Puente.sabeConstruir(id, que) then return LN.Puente.nombre(id) end end
    return nil
end

local function estadoDe(o, hay)
    local quien = encargada(o.n)
    if quien then return "enMarcha", LN.Puente.nombre(quien) end
    if o.fallo and (o.pausa or 0) > hora() then return "fallo" end
    if not LN.Config.valor("Obras") then return "apagadas" end
    if not sabeAlguien(o.que) then return "sinSaber" end
    local falta = false
    faltaDe(o, function(tipo, n, m) falta = falta or tipo ~= "Base.Hammer" and hayDe(m, hay) < n end)
    return falta and "sinMaterial" or "espera"
end

--- Lo pendiente, para la página de la base.
function Obras.ver(jugador)
    if not LN.Puente.tiene("obras") then return nil end
    local t, hay = { lista = {}, muro = LN.Puente.muro() }, enAlmacen(datos().lista, jugador)
    for i, o in ipairs(datos().lista) do
        local e = { n = o.n, id = o.id, x = o.x, y = o.y, z = o.z, fallo = o.fallo, materiales = {} }
        e.estado, e.quien = estadoDe(o, hay)
        local q = LN.Puente.requisito(o.que)
        e.habilidad, e.nivel = q and q.habilidad, q and q.nivel
        for _, m in ipairs(o.materiales) do
            if m[1] ~= "Base.Hammer" then
                e.materiales[#e.materiales + 1] = { tipo = m[1], nombre = m.nombre, n = m[2], puesto = o.puesto[m[1]] or 0, hay = hayDe(m, hay) }
            end
        end
        t.lista[i] = e
    end
    return t
end

--- Todo lo que se puede pedir.
function Obras.catalogo()
    local t = {}
    if not LN.Puente.tiene("obras") then return t end
    for _, o in ipairs(Obras.LISTA) do
        local q = disponible(o) and LN.Puente.requisito(o.que)
        if q then
            local e = { id = o.id, que = o.que, grupo = o.grupo, habilidad = q.habilidad, nivel = q.nivel, sabe = sabeAlguien(o.que), materiales = {} }
            for i, m in ipairs(o.materiales) do e.materiales[i] = { tipo = m[1], nombre = m.nombre, n = m[2] } end
            t[#t + 1] = e
        end
    end
    return t
end

function Obras.empezar() LN.Puente.vigilarObras(Obras.siguiente, Obras.terminar) end

return Obras
