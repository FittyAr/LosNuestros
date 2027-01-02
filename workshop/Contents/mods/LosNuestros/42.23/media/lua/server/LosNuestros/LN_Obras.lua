-- Obras de la base: qué se quiere construir, dónde, lo que falta y quién puede hacerlo. El trabajo está en LN_PuenteObras.
--   datos = { n, muro, lista = { { n, id, que, x, y, z, lado, materiales, puesto = { [tipo] = cuántos }, pausa, fallo } } }
-- Lo que se encarga desde el menú de construcción del juego y no está en LISTA lleva id = "libre" (LN_PuenteLibres).
-- Un plano es una obra de muchas piezas, con plano = true y sin que: lo que tiene de más está en LN_ObrasPlano.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_PuenteObras"
require "LosNuestros/LN_PuenteMuro"
require "LosNuestros/LN_PuenteRecetas"
require "LosNuestros/LN_ObrasPlano"

local Obras = {}
LN.Obras = Obras
local Plano = LN.ObrasPlano

local PAUSA = 6 -- Horas sin insistir en una que falló.
local UTILES = 4 -- Lo que se pide de cada útil a las salidas de una vez: los sacos de cemento pesan.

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
local por, deJuego = {}, {}
for _, o in ipairs(Obras.LISTA) do por[o.id], deJuego[o.que] = o, o end
for _, p in ipairs(LN.Planos.LISTA) do por[p.id] = { id = p.id, grupo = p.grupo, plano = true, zona = p.zona } end

-- Su fila del catálogo; la de una libre se saca de la receta del juego. nil si el juego ya no la tiene.
local function fila(o)
    if o.id ~= "libre" then return por[o.id] end
    local f = o.que and LN.Puente.fichaLibre(o.que)
    return f and { id = "libre", grupo = "libre", que = o.que, materiales = f.materiales, utiles = f.utiles } or nil
end

--- Cómo se llama una obra: { id, que }.
function Obras.nombre(o) return o.id == "libre" and LN.Puente.nombreEstructura(o.que) or LN.T("Obra_" .. o.id) end

local function datos() return LN.Estado.datos().obras end
local function hora() return getGameTime():getWorldAgeHours() end

-- Lo que hay que saber: { { que, habilidad, id, nivel } }, un renglón por oficio; o nil.
local function requisitos(q, acabado)
    if q.plano then return Plano.requisitos(q.id, acabado) end
    local r = LN.Puente.requisito(q.que)
    return r and { { que = q.que, habilidad = r.habilidad, id = r.id, nivel = r.nivel } } or nil
end

local function disponible(q) return q ~= nil and requisitos(q) ~= nil and not (q.knox and not LN.Puente.hayKnox()) end

-- Marca en t las casillas de una obra: { id, que, x, y, z, lado, plano }.
local function pisar(o, t)
    local function pon(x, y, z) t[x .. "," .. y .. "," .. z] = true end
    if not o.plano then
        -- Una pared, el suelo y un mueble caben en la misma casilla.
        local capa = LN.Puente.capa(o.que, o.lado)
        for _, c in ipairs(LN.Puente.ocupa(o.que, o.lado)) do pon(o.x + c.x, o.y + c.y, o.z + c.z .. capa) end
        return t
    end
    local r = Plano.zona(o.id, o.x, o.y, o.lado)
    for z = o.z, o.z + #LN.Planos.de(o.id).plantas - 1 do for x = r.x1, r.x2 do for y = r.y1, r.y2 do for _, capa in ipairs({ "", "n", "w", "s" }) do pon(x, y, z .. capa) end end end end
    return t
end

local function buscar(n)
    for i, o in ipairs(datos().lista) do if o.n == n then return o, i end end
    return nil
end

--- Cuántas hay en cola y cuántas caben.
function Obras.cupo() return { van = #datos().lista, caben = LN.Config.valor("ObrasMaximo") } end

local function llena()
    local c = Obras.cupo()
    return c.van >= c.caben
end

--- Si una estructura del menú del juego se puede encargar: { ok, id, que, nombre, giros, enBase } o { ok, motivo }.
-- enBase: si el jugador está ahora en la base.
function Obras.encargable(que, jugador)
    local q = deJuego[que]
    if not disponible(q) then q = fila({ id = "libre", que = que }) end
    if not q then return { ok = false, motivo = "noEncargable" } end
    return { ok = true, id = q.id, que = que, nombre = Obras.nombre(q), giros = LN.Puente.giros(que), enBase = jugador ~= nil and LN.Puente.enTerreno(jugador:getX(), jugador:getY()) }
end

--- Pide una obra. d: { id, x, y, z }, que si es libre y acabado si es un plano; sin casilla, donde está el jugador. Con mueve, la obra con ese número
-- pasa a estar ahí, con lo que ya se había llevado. Devuelve { ok, motivo }.
function Obras.pedir(d, jugador)
    local vieja, i = buscar(d.mueve)
    if d.mueve and not vieja then return { ok = false, motivo = "noDisponible" } end
    local q = fila(vieja or d)
    if not disponible(q) then return { ok = false, motivo = "noDisponible" } end
    local x, y, z = d.x or math.floor(jugador:getX()), d.y or math.floor(jugador:getY()), d.z or math.floor(jugador:getZ())
    if not vieja and llena() then return { ok = false, motivo = "muchasObras" } end
    -- Un plano se mueve por su centro, que es donde se señala.
    if vieja and vieja.en then x, y = x - vieja.en.x + vieja.x, y - vieja.en.y + vieja.y end
    local lado = vieja and vieja.lado or d.lado
    if q.plano then lado = Plano.lado(q.id, lado) else lado = math.min(math.max(math.floor(lado or 1), 1), 4) end
    local nueva = { id = q.id, que = q.que, plano = q.plano, x = x, y = y, z = z, lado = lado, acabado = q.plano and Plano.acabado(vieja and vieja.acabado or not vieja and d.acabado) or nil }
    local zona, pisa = q.plano and Plano.zona(q.id, x, y, lado) or nil, {}
    for _, o in ipairs(datos().lista) do if o ~= vieja then pisar(o, pisa) end end
    for k in pairs(pisar(nueva, {})) do if pisa[k] then return { ok = false, motivo = "estorba", zona = zona } end end
    local fallo, hechas, van = nil, nil, nil
    if q.plano then fallo, hechas, van = Plano.comprobar(nueva)
    elseif q.id == "libre" then fallo = LN.Puente.falloLibre(x, y, z, q.que, lado, jugador)
    else fallo = LN.Puente.falloObra(x, y, z, q, lado) end
    if fallo then return { ok = false, motivo = fallo, zona = zona } end
    if d.probar then
        if q.plano then
            local ancho, alto = LN.Planos.medidas(q.id, lado)
            return { ok = true, zona = zona, sirve = true, nota = LN.T("Plano_Nota", tostring(ancho), tostring(alto), tostring(#LN.Planos.piezas(q.id, lado, nueva.acabado) - van)) }
        end
        if q.grupo ~= "agua" or z < 1 then return { ok = true } end
        local cuantas, cuales = LN.Puente.alcanza(x, y, z)
        return { ok = true, nota = cuantas > 0 and LN.T("Toma_Llega", cuales) or LN.T("Toma_Ninguna"), sirve = cuantas > 0 }
    end
    if vieja then
        -- Una copia: quien estuviera con ella ve que la vieja ya no está y vuelve a empezar en el sitio nuevo.
        local o = LN.copiar(vieja)
        o.x, o.y, o.z, o.pausa, o.fallo, vieja.quitada = x, y, z, nil, nil, true
        if o.plano then Plano.preparar(o, hechas, van) end
        datos().lista[i] = o
        return { ok = true }
    end
    datos().n = (datos().n or 0) + 1
    nueva.n, nueva.puesto = datos().n, {}
    if q.plano then Plano.preparar(nueva, hechas, van) else nueva.materiales = LN.copiar(q.materiales) end
    table.insert(datos().lista, nueva)
    Obras.explicar(jugador)
    return { ok = true, cupo = Obras.cupo() }
end

-- El muro va en la misma cola aunque lo construya LOS: datos().muro es cuántas obras tiene delante; sin él, es lo último.
local function delanteDelMuro() return math.min(datos().muro or math.huge, #datos().lista) end

local function sacar(i)
    if datos().muro and i <= datos().muro then datos().muro = datos().muro - 1 end
    table.remove(datos().lista, i)
end

--- Cambia el orden de la cola: pone n delante de antes, o al final sin antes. Cada uno es el número de una obra o "muro".
function Obras.mover(n, antes)
    local cola, por, de, a = {}, {}, nil, nil
    for i, o in ipairs(datos().lista) do
        if i == delanteDelMuro() + 1 then cola[#cola + 1] = "muro" end
        cola[#cola + 1], por[o.n] = o.n, o
    end
    if delanteDelMuro() == #datos().lista then cola[#cola + 1] = "muro" end
    for i, x in ipairs(cola) do if x == n then de = i end end
    if not de or n == antes then return false end
    table.remove(cola, de)
    for i, x in ipairs(cola) do if x == antes then a = i end end
    if antes ~= nil and not a then return false end
    table.insert(cola, a or #cola + 1, n)
    local lista, van = datos().lista, 0
    for _, x in ipairs(cola) do
        if x == "muro" then datos().muro = van
        else
            van = van + 1
            lista[van] = por[x]
        end
    end
    if datos().muro == #lista then datos().muro = nil end
    return true
end

--- Si esa estructura está en la cola.
function Obras.pedida(que)
    for _, o in ipairs(datos().lista) do if o.que == que then return true end end
    return false
end

function Obras.sitios()
    local t = {}
    for i, o in ipairs(datos().lista) do t[i] = { n = o.n, id = o.id, x = (o.en or o).x, y = (o.en or o).y, z = o.z, nombre = Obras.nombre(o) } end
    return t
end

--- Las obras como se verán terminadas, con lo que llevan hecho, para enseñarlas en su sitio. Un plano trae sus piezas.
function Obras.trazas()
    local t = {}
    for i, o in ipairs(datos().lista) do
        local hacen, hay = 0, 0
        if o.plano then hay, hacen = Plano.avance(o)
        else
            for _, m in ipairs(o.materiales) do if m[1] ~= "Base.Hammer" then hacen, hay = hacen + m[2], hay + math.min(m[2], o.puesto[m[1]] or 0) end end
        end
        t[i] = { id = o.id, nombre = Obras.nombre(o), que = o.que, piezas = o.plano and Plano.vista(o) or nil, lado = o.lado or 1, x = (o.en or o).x, y = (o.en or o).y, z = o.z, hecho = hacen > 0 and hay / hacen or 0, estado = (o.pausa or 0) > hora() and "fallo" or hay > 0 and "enMarcha" or "espera" }
    end
    return t
end

--- Lo que ya se había llevado queda en el suelo. Falso si está demasiado lejos para dejarlo.
function Obras.quitar(n)
    local o, i = buscar(n)
    if not o or not LN.Puente.devolver(o) then return false end
    o.quitada = true
    sacar(i)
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
    if o.plano then
        -- A medio hacer no se gira. Se prueba cada postura hasta dar con una que quepa.
        if Plano.avance(o) > 0 then return false end
        local giros = LN.Planos.giros(o.id)
        for i = 1, giros - 1 do
            local prueba = { id = o.id, acabado = o.acabado, x = o.x, y = o.y, z = o.z, lado = (o.lado - 1 + i) % giros + 1 }
            local fallo, hechas, van = Plano.comprobar(prueba)
            if not fallo then
                o.lado, o.pausa, o.fallo = prueba.lado, nil, nil
                Plano.preparar(o, hechas, van)
                return true
            end
        end
        return false
    end
    local giros = LN.Puente.giros(o.que)
    for i = 1, giros - 1 do
        local lado = ((o.lado or 1) - 1 + i) % giros + 1
        if o.id ~= "libre" or not LN.Puente.falloLibre(o.x, o.y, o.z, o.que, lado, getSpecificPlayer(0)) then
            o.lado, o.pausa, o.fallo = lado, nil, nil
            return true
        end
    end
    return false
end

function Obras.insistir(n)
    local o = buscar(n)
    if not o then return false end
    o.pausa, o.fallo = nil, nil
    if o.plano then o.pausas = {} end
    return true
end

local function faltaDe(o, f)
    for _, m in ipairs(o.materiales) do
        local n = m[2] - (o.puesto[m[1]] or 0)
        if n > 0 then f(m[1], n, m) end
    end
end

-- Lo que se construye con revista: lo de una obra suelta o las piezas de oficio de un plano.
local function deRevista(o) return o.que and { o.que } or o.plano and Plano.deOficio(o) or {} end

-- Cuántos hay guardados de un material, de cualquiera de los tipos que valen. sueltos: sin contar las cajas cerradas.
local function hayDe(m, hay, sueltos)
    local n = 0
    for _, tipo in ipairs(m.vale or { m[1] }) do
        local g = hay["t:" .. tipo]
        n = n + (g and (sueltos and g.sueltos or g.n) or 0)
    end
    return n
end

-- Los útiles que hay que llevar a una obra.
local function utiles(o)
    if o.plano then return Plano.utiles(o) end
    local q = o.id == "libre" and fila(o)
    return q and q.utiles or {}
end

-- Cuántos hay de un útil; un saco de cemento vale por el balde que se mezcla con él.
local function hayUtil(u, hay) return hayDe(u, hay) + (u.saco and hayDe({ u.saco }, hay) or 0) end
local function faltaUtil(u, hay, n) return hayUtil(u, hay) < (n or 1) and not LN.Puente.llevaAlguien(u.vale or { u[1] }) end

local function enAlmacen(lista, jugador)
    local claves, visto = {}, {}
    local function mira(tipo) if tipo and not visto[tipo] then visto[tipo], claves[#claves + 1] = true, "t:" .. tipo end end
    for _, o in ipairs(lista) do
        for _, ms in ipairs({ o.materiales, utiles(o) }) do for _, m in ipairs(ms) do for _, tipo in ipairs(m.vale or { m[1] }) do mira(tipo) end end end
        for _, u in ipairs(utiles(o)) do
            mira(u.saco)
            mira(u.gas)
            for _, tipo in ipairs(u.saco and LN.Puente.BALDES or {}) do mira(tipo) end
        end
        for _, que in ipairs(deRevista(o)) do mira(LN.Puente.revistaDe(que)) end
    end
    return #claves > 0 and jugador and LN.Puente.guardados(claves, jugador) or {}
end

local function hayAlgo(o, hay)
    local algo, completa = false, true
    faltaDe(o, function(tipo, _, m) if tipo ~= "Base.Hammer" then completa, algo = false, algo or hayDe(m, hay, true) > 0 end end)
    return algo or completa
end

local function encargada(n)
    for _, id in ipairs(LN.Puente.miembros()) do if LN.Puente.obraDe(id) == n then return id end end
    return nil
end

local function puedeSeguir(o, id, hay)
    if #LN.Puente.trabajosDe(o.n) >= LN.Config.valor("PersonasPlano") then return false end
    local i, faltan, fin = Plano.paso(o, id)
    if fin then Obras.terminar(o, id, fin == "hecho", o.motivo) end
    for _, m in ipairs(faltan or {}) do if hayDe(m, hay(), true) > 0 then return true end end
    for _, u in ipairs(i and Plano.utilesDe(o, i) or {}) do if faltaUtil(u, hay()) then return false end end
    return i ~= nil
end

--- La primera obra de la lista en la que puede avanzar esa persona. Si antes toca el muro y puede trabajar en él, ninguna.
-- hasta: mira solo las primeras.
function Obras.siguiente(id, hasta)
    if not LN.Config.valor("Obras") or #datos().lista == 0 or LN.Puente.esMenorPara(id, "chores") then return nil end
    local visto = nil
    local function hay()
        visto = visto or enAlmacen(datos().lista, getSpecificPlayer(0))
        return visto
    end
    -- Una copia: al mirarlo, un plano puede darse por terminado y salir de la lista.
    local lista = {}
    for i, o in ipairs(datos().lista) do lista[i] = o end
    local muro = hasta or delanteDelMuro()
    for i, o in ipairs(lista) do
        if i == muro + 1 and (hasta or LN.Puente.muroEspera(id)) then return nil end
        if (o.pausa or 0) <= hora() then
            if o.plano then
                if puedeSeguir(o, id, hay) then return o end
            elseif LN.Puente.sabeConstruir(id, o.que) and not encargada(o.n) and hayAlgo(o, hay()) then return o end
        end
    end
    return nil
end

--- Cierra una obra o, con pieza, una parte de un plano.
function Obras.terminar(obra, id, hecha, fallo, pieza)
    local o, i = buscar(obra.n)
    if not o then return end
    if pieza then
        if hecha then Plano.hecha(o, pieza) else Plano.fallo(o, pieza, fallo or "estorba") end
        return
    end
    if hecha then
        sacar(i)
        if o.plano then
            o.quitada = true
            LN.Puente.devolver(o)
        end
        local nombre = Obras.nombre(o)
        local texto = LN.T("Obra_Hecha", LN.Puente.nombre(id), nombre)
        LN.Puente.anunciar("base", texto, nil, LN.Avisos.lugar(o, nombre))
        LN.Diario.anotar("obra", texto)
        local sigue = LN.TO("Obra_Despues_" .. o.id)
        if o.plano and por[o.id].zona then
            local r = Plano.zona(o.id, o.x, o.y, o.lado)
            LN.Puente.zonaAnimal(nombre .. " " .. o.n, r.x1, r.y1, o.z, r.x2 - r.x1 + 1, r.y2 - r.y1 + 1)
            sigue = LN.T("Plano_Zona")
        end
        if sigue then LN.Puente.anunciar("base", sigue, nil, LN.Avisos.lugar(o, nombre)) end
    else
        o.pausa, o.fallo = hora() + PAUSA, fallo or "estorba"
        LN.Puente.anunciar("base", LN.T("Obra_Fallo", Obras.nombre(o), LN.T("Motivo_" .. o.fallo)), nil, { va = "pagina", pagina = "base/obras" })
    end
end

--- Materiales que no hay en la base: { { clave, cantidad, parte } } para las salidas.
function Obras.faltan()
    local t, suma, cual = {}, {}, {}
    if not LN.Config.valor("BuscarMateriales") or #datos().lista == 0 then return t end
    for _, o in ipairs(datos().lista) do faltaDe(o, function(tipo, n, m)
        if o.plano then n = Plano.tanda(n) end
        suma[tipo], cual[tipo] = tipo == "Base.Hammer" and 1 or (suma[tipo] or 0) + n, m
    end) end
    local hay = enAlmacen(datos().lista, getSpecificPlayer(0))
    for tipo, n in pairs(suma) do
        local falta = n - hayDe(cual[tipo], hay)
        if falta > 0 and not (tipo == "Base.Hammer" and LN.Puente.alguienLleva("martillo")) then t[#t + 1] = { clave = "t:" .. tipo, cantidad = falta, parte = 0.4 } end
    end
    -- Los útiles valen para todas las obras: de cada uno, lo de la que más pide.
    local pide = {}
    for _, o in ipairs(datos().lista) do for _, u in ipairs(utiles(o)) do
        local tipo, falta = u.saco or u[1], math.min(u[2], UTILES) - hayUtil(u, hay)
        if falta > (pide[tipo] or 0) and not suma[tipo] and not LN.Puente.llevaAlguien(u.vale or { u[1] }) then pide[tipo] = falta end
        -- Sin balde no hay mezcla, y un plano grande gasta más de un soplete.
        if u.saco and hayDe(u, hay) + hayDe({ vale = LN.Puente.BALDES }, hay) == 0 then pide["Base.Bucket"] = 1 end
        if u.gas and u.usos > u.cada * math.max(1, hayDe(u, hay)) and hayDe({ u.gas }, hay) == 0 then pide[u.gas] = 1 end
    end end
    for que in pairs(Obras.planosPendientes()) do
        local revista = LN.Puente.revistaDe(que)
        if revista and hayDe({ revista }, hay) == 0 then pide[revista] = 1 end
    end
    for tipo, n in pairs(pide) do t[#t + 1] = { clave = "t:" .. tipo, cantidad = n, parte = 0.4 } end
    return t
end

local function quien(que, fn)
    for _, id in ipairs(LN.Puente.miembros()) do if fn(id, que) then return LN.Puente.nombre(id) end end
    return nil
end
local function sabeAlguien(que) return quien(que, LN.Puente.sabeConstruir) end

-- Los planos por aprender -------------------------------------------------------------------------------------------

--- Los de las obras encargadas que nadie del grupo conoce: { [estructura] = true }.
function Obras.planosPendientes()
    local t = {}
    for _, o in ipairs(datos().lista) do
        for _, que in ipairs(deRevista(o)) do if not quien(que, LN.Puente.conocePlano) then t[que] = true end end
    end
    return t
end

--- Los que le toca aprender a alguien: los pendientes en los que nadie tiene más nivel.
function Obras.planosPara(id)
    if not LN.Config.valor("Obras") or not LN.Config.valor("AprenderPlanos") or #datos().lista == 0 then return nil end
    local t, hay = {}, false
    for que in pairs(Obras.planosPendientes()) do
        local q = LN.Puente.requisito(que)
        local mio, mejor = q and q.id and LN.Puente.nivelDe(id, q.id) or 0, 0
        for _, otro in ipairs(q and q.id and LN.Puente.miembros() or {}) do mejor = math.max(mejor, LN.Puente.nivelDe(otro, q.id) or 0) end
        if mio >= mejor then t[que], hay = true, true end
    end
    return hay and t or nil
end

--- Lo que tú sabes construir y nadie más, lo explicas al estar en la base.
function Obras.explicar(jugador)
    if not jugador or not LN.Config.valor("AprenderPlanos") then return end
    local t, gente = {}, 0
    for que in pairs(Obras.planosPendientes()) do
        local n = LN.Puente.explicarPlano(que, jugador)
        if n > 0 then t[#t + 1], gente = LN.Puente.nombreEstructura(que), math.max(gente, n) end
    end
    if #t == 0 then return end
    table.sort(t)
    LN.Puente.anunciar("gente", LN.T("Plano_Explicado", table.concat(t, ", "), tostring(gente)))
end

local function aprendido(id, _, revista) LN.Puente.anunciar("gente", LN.T("Plano_Leido", LN.Puente.nombre(id), revista), nil, { va = "pagina", pagina = "base/obras" }) end

-- El estado y, en marcha, quiénes. que: lo que hay que saber hacer ahora.
local function estadoDe(o, hay, que, piden)
    local van = {}
    for _, j in ipairs(LN.Puente.trabajosDe(o.n)) do van[#van + 1] = LN.Puente.nombre(j.id) end
    if #van > 0 then return "enMarcha", table.concat(van, ", ") end
    if o.fallo and (o.pausa or 0) > hora() then return "fallo" end
    if not LN.Config.valor("Obras") then return "apagadas" end
    if que and not sabeAlguien(que) then return quien(que, LN.Puente.tieneOficio) and "sinPlano" or "sinSaber" end
    local falta = false
    for _, u in ipairs(piden.utiles or utiles(o)) do falta = falta or faltaUtil(u, hay, piden.utiles and 1 or u[2]) end
    faltaDe(piden, function(tipo, n, m) falta = falta or tipo ~= "Base.Hammer" and hayDe(m, hay) < n end)
    if falta then return "sinMaterial" end
    -- El saco o el soplete están, pero la última vez no hubo con qué prepararlos.
    if o.sinUtil then return "sinUtil", o.sinUtil == "agua" and LN.T("Obra_Agua") or LN.Puente.nombreObjeto(o.sinUtil) end
    return "espera"
end

--- Lo que piden las obras encargadas y nadie sabe: { { nombre, habilidad, nivel } }.
function Obras.sinSaber()
    local t = {}
    if not LN.Config.valor("Obras") or not LN.Puente.tiene("obras") then return t end
    for _, o in ipairs(datos().lista) do
        local f = fila(o)
        for _, q in ipairs(f and requisitos(f, o.acabado) or {}) do
            if q.id and not quien(q.que, LN.Puente.tieneOficio) then t[#t + 1] = { nombre = Obras.nombre(o), habilidad = q.id, nivel = q.nivel } end
        end
    end
    return t
end

--- Si las obras esperan ese material.
function Obras.gastan(tipo)
    for _, o in ipairs(datos().lista) do for _, m in ipairs(o.materiales) do if m[1] == tipo then return true end end end
    return false
end

--- Lo pendiente, para la página de la base.
function Obras.ver(jugador)
    if not LN.Puente.tiene("obras") then return nil end
    local t, hay = { lista = {}, muro = LN.Puente.muro(), cupo = Obras.cupo(), delante = delanteDelMuro() }, enAlmacen(datos().lista, jugador)
    for i, o in ipairs(datos().lista) do
        local e = { n = o.n, id = o.id, nombre = Obras.nombre(o), que = o.que, grupo = (fila(o) or {}).grupo, x = (o.en or o).x, y = (o.en or o).y, z = o.z, fallo = o.fallo, materiales = {} }
        local que, piden = o.que, o
        if o.plano then
            local ahora, llevan = nil, nil
            que, ahora, llevan = Plano.proximo(o)
            piden = { materiales = ahora, puesto = o.puesto, utiles = llevan }
            e.van, e.son = Plano.avance(o)
        end
        e.estado, e.quien = estadoDe(o, hay, que, piden)
        local q = que and LN.Puente.requisito(que)
        e.habilidad, e.nivel = q and q.habilidad, q and q.nivel
        for _, m in ipairs(o.materiales) do
            if m[1] ~= "Base.Hammer" then
                e.materiales[#e.materiales + 1] = { tipo = m[1], nombre = m.nombre, similar = m.vale and not m.nombre or nil, n = m[2], puesto = o.puesto[m[1]] or 0, hay = hayDe(m, hay) }
            end
        end
        for _, u in ipairs(utiles(o)) do
            e.utiles = e.utiles or {}
            table.insert(e.utiles, { tipo = u.saco or u[1], similar = not u.saco and u.vale ~= nil, n = u[2], usos = not u.saco and u.usos or nil, hay = hayUtil(u, hay) })
        end
        for _, x in ipairs(deRevista(o)) do
            if not quien(x, LN.Puente.conocePlano) then
                local revista = LN.Puente.revistaDe(x)
                e.plano = { revista = revista, hay = revista and hayDe({ revista }, hay) or 0 }
                break
            end
        end
        t.lista[i] = e
    end
    return t
end

--- Un plano de cerca: lo que pide y cómo quedará. d: { id, lado, acabado }.
function Obras.muestra(d)
    local r = LN.Planos.muestra(d.id, d.lado, d.acabado)
    if not r then return nil end
    r.materiales = {}
    for i, m in ipairs(LN.Planos.materiales(d.id, d.acabado)) do r.materiales[i] = { tipo = m[1], n = m[2] } end
    for _, u in ipairs(Plano.utilesDePlano(d.id, d.acabado)) do r.materiales[#r.materiales + 1] = { tipo = u.saco or u[1], n = u[2], usos = u.gas and u.usos or nil } end
    return r
end

--- Todo lo que se puede pedir. Un plano trae lo que hay que saber para cada acabado y cuál se propone; lo demás, en Obras.muestra.
function Obras.catalogo()
    local t, sabe = {}, {}
    if not LN.Puente.tiene("obras") then return t end
    -- Quiénes cubren entre todos unos oficios, o nil si falta alguno.
    local function entre(pide)
        local nombres, visto = {}, {}
        for _, q in ipairs(pide) do
            if sabe[q.que] == nil then sabe[q.que] = sabeAlguien(q.que) or false end
            local x = sabe[q.que]
            if not x then return nil end
            if not visto[x] then visto[x], nombres[#nombres + 1] = true, x end
        end
        return table.concat(nombres, ", ")
    end
    for _, o in ipairs(Obras.LISTA) do
        local q = disponible(o) and requisitos(o)[1]
        if q then
            local e = { id = o.id, que = o.que, giros = LN.Puente.giros(o.que), grupo = o.grupo, habilidad = q.habilidad, nivel = q.nivel, sabe = sabeAlguien(o.que), materiales = {} }
            for i, m in ipairs(o.materiales) do e.materiales[i] = { tipo = m[1], nombre = m.nombre, n = m[2] } end
            t[#t + 1] = e
        end
    end
    for _, p in ipairs(LN.Planos.LISTA) do
        local e = { id = p.id, plano = true, giros = LN.Planos.giros(p.id), ancho = p.ancho, alto = p.alto, grupo = p.grupo, plantas = #p.plantas, acabados = {} }
        for a = 1, #LN.Planos.ACABADOS do
            local pide = LN.Planos.cambia(p.id, a) and requisitos(por[p.id], a)
            if pide then
                local saben, oficios = entre(pide), {}
                for i, q in ipairs(pide) do oficios[i] = { habilidad = q.habilidad, nivel = q.nivel } end
                e.acabados[#e.acabados + 1] = { n = a, nivel = oficios[1].nivel, pide = oficios, sabe = saben }
                -- De entrada, el mejor de tablas que sepa hacer alguien.
                if a == 1 or a < 4 and saben then e.acabado = a end
            end
        end
        if e.acabado then t[#t + 1] = e end
    end
    return t
end

function Obras.empezar()
    Plano.olvidar()
    LN.Puente.vigilarObras(Obras.siguiente, Obras.terminar, Plano)
    -- Al muro no va quien tenga antes en la cola una obra en la que pueda avanzar.
    LN.Puente.ordenarMuro(function(id) return delanteDelMuro() > 0 and Obras.siguiente(id, delanteDelMuro()) ~= nil end)
    LN.Puente.vigilarRecetas("obras", Obras.planosPara, aprendido)
end

return Obras
