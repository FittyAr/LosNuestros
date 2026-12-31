-- Ocio: la rocola, las recreativas, el cine y los CD levantan el ánimo de cada uno según sus gustos.
-- La rocola se deja sonando y anima despacio a quien la oye. Empieza con sus canciones viejas y mejora con cada disco
-- distinto que se le pone: sube de nivel, anima más y cambia de género, así que acaba habiendo algo para cada gusto.
--   datos = { rocolas = { ["x,y,z"] = { x, y, z, discos = { id }, encendida, volumen, toca, cambia, callada } },
--     gente = { ["id"] = { suma, dia, partidas } }, maquinas = { ["x,y,z"] = { quien, nombre, puntos } }, vistas = { [cinta] = hora },
--     mios = { [género o "juegos"] = gusto } }; tu personaje es la persona "yo".

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_PuenteOcio"

local Ocio = {}
LN.Ocio = Ocio

local Discos = LN.Discos
local NIVELES = { 0, 2, 5, 9, 14 }                    -- Discos distintos para cada nivel de la rocola.
local RITMO, TOPE = { 0.4, 0.6, 0.8, 1, 1.2 }, { 73, 76, 79, 82, 85 } -- Ánimo por hora, y hasta dónde, en cada nivel.
local RITMO_CD, TOPE_CD, ALCANCE_CD = 0.4, 73, 10
local RITMO_CINE, TOPE_CINE, ALCANCE_CINE = 2, 88, 6
local PARTIDA, TOPE_PARTIDA = 1.5, 88
local CANSA = { 1, 0.6, 0.3, 0.1 }                    -- Cada partida del mismo día anima menos.
local ALCANCE, FUERZA = { 8, 14, 22 }, { 0.35, 0.65, 1 } -- Casillas y volumen: bajo, medio y alto.
local PASO_MS, RUIDO_MS, LEJOS = 1000, 5000, 60
local CALLADA = 12                                    -- Horas que respetan que la hayas apagado.
local CADA, CADA_TRISTE, TRISTE = 4, 2, 55            -- Horas entre dos ratos de ocio, y con el ánimo bajo.
local REPETIR = 120                                   -- Horas hasta volver a ver la misma cinta.

local function datos() return LN.Estado.datos().ocio end
local function hora() return getGameTime():getWorldAgeHours() end
local function clave(p) return p.x .. "," .. p.y .. "," .. p.z end
local function activo() return LN.Config.valor("Ocio") == true and LN.Puente.tiene("ocio") == true end

-- Gustos --------------------------------------------------------------------------------------------

local gustos = {}
local function gustosDe(quien)
    if not gustos[quien] then
        local j = getSpecificPlayer(0)
        gustos[quien] = quien == "yo" and Discos.gustos(0, j:getDescriptor():getForename() .. " " .. j:getDescriptor():getSurname()) or Discos.gustos(quien, LN.Puente.nombre(quien))
    end
    return gustos[quien]
end

--- "gusta", "normal" o "no". quien: el número de alguien o "yo". que: un género o "juegos".
function Ocio.gusto(quien, que)
    return quien == "yo" and datos().mios[que] or gustosDe(quien)[que] or "normal"
end

local function factor(quien, que) return Discos.FACTOR[Ocio.gusto(quien, que)] end

--- Cambia un gusto de tu personaje al siguiente.
function Ocio.cambiarGusto(que)
    if not gustosDe("yo")[que] then return false end
    local ahora = Ocio.gusto("yo", que)
    for i, g in ipairs(Discos.GUSTOS) do if g == ahora then datos().mios[que] = Discos.GUSTOS[i % #Discos.GUSTOS + 1] end end
    return true
end

--- Si a tu personaje le gusta una cinta.
function Ocio.meGusta(it)
    local g = LN.Puente.grabacion(it)
    return g ~= nil and Discos.esCine(g.id) and Ocio.gusto("yo", g.genero) == "gusta"
end

-- Efecto --------------------------------------------------------------------------------------------

local function ficha(quien)
    local d = datos().gente
    d[tostring(quien)] = d[tostring(quien)] or { suma = 0 }
    return d[tostring(quien)]
end

-- Suma ánimo poco a poco: LOS solo lo recibe de punto en punto.
local function animar(id, n, tope, porque)
    if LN.Puente.valorAnimo(id) >= tope then return end
    local f = ficha(id)
    f.suma = f.suma + n * LN.Config.valor("OcioEfecto") / 100
    if f.suma < 1 then return end
    local puntos = math.floor(f.suma)
    f.suma = f.suma - puntos
    LN.Puente.animar(id, puntos, porque)
end

-- Rocola --------------------------------------------------------------------------------------------

function Ocio.nivel(discos)
    local n = 1
    for i, hacen in ipairs(NIVELES) do if discos >= hacen then n = i end end
    return n
end

local function rocolaDe(p)
    local d, k = datos().rocolas, clave(p)
    d[k] = d[k] or { x = p.x, y = p.y, z = p.z, discos = {}, encendida = false, volumen = 2 }
    return d[k]
end

local function tiene(r, id)
    for _, x in ipairs(r.discos) do if x == id then return true end end
    return false
end

local function generoDe(r)
    local id = r.toca and r.discos[r.toca]
    return id and Discos.genero(id) or "viejas"
end

-- Los discos de otros mods no tienen música propia: suenan las canciones viejas.
local function sonidoDe(r)
    local g = generoDe(r)
    return "LN_Musica_" .. (g == "otros" and "viejas" or g)
end

-- Por qué no debe sonar nada ahora: "alarma", "noche" o nil.
local function silencio()
    if LN.Puente.hayAlarma() or LN.Refugio.activo() then return "alarma" end
    if not LN.Config.valor("RocolaNoche") and LN.Puente.esDeNoche() then return "noche" end
    return nil
end

--- "apagada", "sinluz", "alarma", "noche" o "suena".
local function estadoDe(r, sq)
    if not r.encendida then return "apagada" end
    if not LN.Puente.conLuz(sq) then return "sinluz" end
    return silencio() or "suena"
end

-- Pone otro disco. quien, si se da, elige uno de su gusto.
local function cambiarDisco(r, quien)
    r.cambia = hora() + 1
    if #r.discos == 0 then r.toca = nil return end
    if quien then
        local desde = ZombRand(#r.discos)
        for i = 0, #r.discos - 1 do
            local n = (desde + i) % #r.discos + 1
            if Ocio.gusto(quien, Discos.genero(r.discos[n])) == "gusta" then r.toca = n return end
        end
    end
    r.toca = (r.toca or 0) % #r.discos + 1
end

local function encender(r, quien)
    r.encendida, r.callada = true, nil
    cambiarDisco(r, quien)
end

-- Devuelve si ha subido de nivel.
local function ponerDisco(r, id)
    if tiene(r, id) or not Discos.esMusica(id) then return false end
    local antes = Ocio.nivel(#r.discos)
    r.discos[#r.discos + 1] = id
    r.toca, r.cambia = #r.discos, hora() + 1
    return Ocio.nivel(#r.discos) > antes
end

local function sacarDisco(r, id)
    for i, x in ipairs(r.discos) do
        if x == id then
            table.remove(r.discos, i)
            if r.toca and r.toca >= i then r.toca = r.toca > 1 and r.toca - 1 or #r.discos > 0 and 1 or nil end
            return true
        end
    end
    return false
end

local function subio(r)
    LN.Puente.anunciar("gente", LN.T("Ocio_Sube", tostring(Ocio.nivel(#r.discos)), tostring(#r.discos)), nil, { va = "pagina", pagina = "comunidad/ocio" })
end

--- Alguien se lleva o rompe un mueble: los discos de la rocola caen al suelo.
function Ocio.alQuitar(o)
    local m = LN.Puente.deOcio(o)
    local sq = m and o:getSquare()
    if not sq then return end
    local k = clave({ x = sq:getX(), y = sq:getY(), z = sq:getZ() })
    LN.Puente.callar(k)
    local r = m.tipo == "rocola" and datos().rocolas[k]
    if r then LN.Puente.soltarDiscos(sq, r.discos) end
    datos().rocolas[k] = nil
end

local siguiente, ruido, sonando = 0, 0, {}

--- Mantiene la música. Se llama en cada fotograma, pero trabaja una vez por segundo.
function Ocio.vigilar()
    local ahora = getTimestampMs()
    local j = getSpecificPlayer(0)
    if ahora < siguiente or not j then return end
    siguiente, sonando = ahora + PASO_MS, {}
    if not activo() then return LN.Puente.callarTodo() end
    if LN.Puente.enBase(j, LEJOS) then LN.Puente.Yo.mirar(ahora) else LN.Puente.Yo.olvidar() end
    local seOye = ahora >= ruido
    if seOye then ruido = ahora + RUIDO_MS end
    for k, r in pairs(datos().rocolas) do
        local cerca = r.encendida and IsoUtils.DistanceTo(j:getX(), j:getY(), r.x, r.y) <= LEJOS
        local o, m, sq = nil, nil, nil
        if cerca then o, m, sq = LN.Puente.muebleEn(r) end
        if o and m.tipo == "rocola" and estadoDe(r, sq) == "suena" then
            if hora() >= (r.cambia or 0) then cambiarDisco(r) end
            sonando[k] = r
            LN.Puente.sonar(k, r, sonidoDe(r), FUERZA[r.volumen] * LN.Config.valor("RocolaMusica") / 100)
            if seOye and LN.Config.valor("RocolaAtrae") then LN.Puente.ruidoDeMusica(o, r, ALCANCE[r.volumen]) end
        else
            LN.Puente.callar(k)
        end
    end
    if seOye then LN.Puente.recogerMedios() end
end

-- Lo que anima en este momento: { x, y, z, alcance, genero, ritmo, tope, video }.
local function fuentes()
    local t = {}
    for _, r in pairs(sonando) do
        local n = Ocio.nivel(#r.discos)
        t[#t + 1] = { x = r.x, y = r.y, z = r.z, alcance = ALCANCE[r.volumen], genero = generoDe(r), ritmo = RITMO[n], tope = TOPE[n] }
    end
    for _, m in ipairs(LN.Puente.enMarcha()) do
        if m.video and m.genero ~= "aprende" then m.alcance, m.ritmo, m.tope = ALCANCE_CINE, RITMO_CINE, TOPE_CINE t[#t + 1] = m
        elseif not m.video and m.genero ~= "palabra" then m.alcance, m.ritmo, m.tope = ALCANCE_CD, RITMO_CD, TOPE_CD t[#t + 1] = m end
    end
    return t
end

-- Lo que más le anima de lo que oye o ve: no se suman.
local function mejorPara(quien, lista, x, y, z, viendo)
    local mejor, valor = nil, 0
    for _, f in ipairs(lista) do
        if math.abs(f.z - z) <= (f.video and 0 or 1) and (not f.video or viendo) and IsoUtils.DistanceTo(x, y, f.x + 0.5, f.y + 0.5) <= f.alcance then
            local v = f.ritmo * factor(quien, f.genero)
            if v > valor then mejor, valor = f, v end
        end
    end
    return mejor, valor
end

--- Cada diez minutos: quien oye música o ve una película se anima.
function Ocio.repasar(jugador)
    if not jugador or not activo() then return end
    local lista = fuentes()
    if #lista == 0 then return end
    for _, id in ipairs(LN.Puente.miembros()) do
        local x, y, z, viendo = LN.Puente.oyente(id)
        if x then
            local f, v = mejorPara(id, lista, x, y, z, viendo)
            if f then animar(id, v / 6, f.tope, f.video and "a good film" or "some music") end
        end
    end
    if jugador:isAsleep() then return end
    local f, v = mejorPara("yo", lista, jugador:getX(), jugador:getY(), jugador:getZ(), true)
    if f then LN.Puente.distraer(jugador, v / 6 * LN.Config.valor("OcioEfecto") / 100) end
end

-- Recreativas ---------------------------------------------------------------------------------------

local function partidasHoy(quien)
    local f, dia = ficha(quien), math.floor(hora() / 24)
    if f.dia ~= dia then f.dia, f.partidas = dia, 0 end
    return f
end

-- Termina una partida. Devuelve los puntos y si es récord de la máquina.
local function partida(quien, m)
    local f = partidasHoy(quien)
    f.partidas, f.total = f.partidas + 1, (f.total or 0) + 1
    local anima = factor(quien, "juegos") * (CANSA[f.partidas] or CANSA[#CANSA])
    if quien == "yo" then LN.Puente.distraer(getSpecificPlayer(0), 1.5 * anima * LN.Config.valor("OcioEfecto") / 100)
    else animar(quien, PARTIDA * anima, TOPE_PARTIDA, "a game") end
    -- Cuanto más se juega, mejor se da.
    local puntos = (ZombRand(80) + 20 + math.min(60, f.total * 3)) * 100
    local d, k = datos().maquinas, clave(m)
    local antes = d[k]
    if antes and antes.puntos >= puntos then return puntos, false end
    d[k] = { quien = quien, nombre = quien ~= "yo" and LN.Puente.nombre(quien) or nil, puntos = puntos }
    if antes and antes.quien == "yo" and quien ~= "yo" then
        LN.Puente.anunciar("gente", LN.T("Ocio_TeGana", LN.Puente.nombre(quien), LN.T("Ocio_Juego_" .. m.juego), tostring(puntos)), nil, { va = "pagina", pagina = "comunidad/ocio" })
    end
    return puntos, true
end

-- Los supervivientes --------------------------------------------------------------------------------

local function gustaA(id) return function(g) return Ocio.gusto(id, g.genero) == "gusta" end end

-- Qué le apetece a alguien, por orden. Primero lo que sirve a todos: que haya música.
local function elegir(id)
    if not activo() then return nil end
    local f = ficha(id)
    if hora() < (f.otra or 0) then return nil end
    f.otra = hora() + 0.5
    local planes, maquinas, musica = {}, {}, false
    for _, m in ipairs(LN.Puente.mueblesDeOcio()) do
        if m.tipo == "rocola" then
            local r = rocolaDe(m)
            local respeta = r.callada and hora() - r.callada < CALLADA
            musica = musica or m.luz and not respeta
            if m.luz and not r.encendida and not respeta and not silencio() then planes[#planes + 1] = { que = "rocola", p = m } end
            if LN.Config.valor("RocolaDiscos") then
                planes[#planes + 1] = { que = "disco", p = m, gusta = gustaA(id), vale = function(g) return not g.video and Discos.esMusica(g.id) and not tiene(r, g.id) end }
            end
        elseif m.luz and LN.Puente.maquinaLibre(m) then maquinas[#maquinas + 1] = m end
    end
    if silencio() then return planes end
    local cine = { que = "cine", gusta = gustaA(id), vale = function(g)
        return g.video and Discos.esCine(g.id) and Ocio.gusto(id, g.genero) ~= "no" and hora() - (datos().vistas[g.id] or -REPETIR) >= REPETIR
    end }
    local juego = #maquinas > 0 and { que = "jugar", p = maquinas[ZombRand(#maquinas) + 1] } or nil
    local ganas = Ocio.gusto(id, "juegos")
    local antes = juego ~= nil and partidasHoy(id).partidas < #CANSA - 1 and (ganas == "gusta" or ganas == "normal" and ZombRand(2) == 0)
    if antes then planes[#planes + 1] = juego end
    planes[#planes + 1] = cine
    if juego and not antes and ganas ~= "no" then planes[#planes + 1] = juego end
    if not musica then
        planes[#planes + 1] = { que = "cd", gusta = gustaA(id), vale = function(g) return not g.video and Discos.esMusica(g.id) and Ocio.gusto(id, g.genero) ~= "no" end }
    end
    return planes
end

local function alAcabar(id, plan, g)
    ficha(id).otra = hora() + (LN.Puente.valorAnimo(id) < TRISTE and CADA_TRISTE or CADA)
    if plan.que == "rocola" then encender(rocolaDe(plan.p), id)
    elseif plan.que == "jugar" then partida(id, plan.p)
    elseif plan.que == "cine" then datos().vistas[g.id] = hora()
    elseif plan.que == "disco" then
        local r = rocolaDe(plan.p)
        if ponerDisco(r, g.id) then subio(r) end
        ficha(id).otra = hora() + 1
    end
end

-- Tu personaje --------------------------------------------------------------------------------------

local function decir(j, texto) HaloTextHelper.addGoodText(j, texto) end

local USAR = {}

function USAR.alternar(j, r)
    if r.encendida then r.encendida, r.callada = false, hora() else encender(r, "yo") end
    siguiente = 0
end
function USAR.siguiente(j, r) cambiarDisco(r) siguiente = 0 end
function USAR.volumen(j, r) r.volumen = r.volumen % #ALCANCE + 1 siguiente = 0 end

function USAR.poner(j, r, d)
    local n, sube = 0, false
    for _, x in ipairs(LN.Puente.discosEncima(j)) do
        if (not d.disco or d.disco == x.id) and not tiene(r, x.id) and LN.Puente.tomarDisco(j, x.id) then
            sube = ponerDisco(r, x.id) or sube
            n = n + 1
        end
    end
    decir(j, LN.T("Ocio_Puestos", tostring(n)))
    if sube then subio(r) end
end

function USAR.sacar(j, r, d)
    if tiene(r, d.disco) and LN.Puente.darDisco(j, d.disco) then sacarDisco(r, d.disco) end
    siguiente = 0
end

--- Tu personaje va hasta el mueble y lo usa. d: { x, y, z, accion, disco }. Devuelve si ha ido.
function Ocio.usar(jugador, d)
    local o, m, sq = LN.Puente.muebleEn(d)
    if not o or not activo() then return false end
    local p = { x = sq:getX(), y = sq:getY(), z = sq:getZ(), juego = m.juego }
    if m.tipo == "maquina" then
        if d.accion ~= "jugar" or not LN.Puente.conLuz(sq) or not LN.Puente.maquinaLibre(p) then return false end
        return LN.Puente.usarMueble(jugador, o, true, function()
            local puntos, record = partida("yo", p)
            decir(jugador, LN.T(record and "Ocio_Record" or "Ocio_Puntos", tostring(puntos)))
        end)
    end
    if not USAR[d.accion] then return false end
    return LN.Puente.usarMueble(jugador, o, false, function() USAR[d.accion](jugador, rocolaDe(p), d) end)
end

--- Algo con lo que distraerse sin que se lo pidas: poner música o jugar una partida.
function Ocio.entretener(jugador)
    if not activo() then return false end
    local juega = Ocio.gusto("yo", "juegos") ~= "no" and partidasHoy("yo").partidas < #CANSA - 1
    for _, m in ipairs(LN.Puente.mueblesDeOcio()) do
        if m.luz and m.tipo == "rocola" then
            local r = rocolaDe(m)
            if not r.encendida and not (r.callada and hora() - r.callada < CALLADA) and not silencio() then return Ocio.usar(jugador, { x = m.x, y = m.y, z = m.z, accion = "alternar" }) end
        end
    end
    for _, m in ipairs(LN.Puente.mueblesDeOcio()) do
        if m.luz and m.tipo == "maquina" and juega and LN.Puente.maquinaLibre(m) then return Ocio.usar(jugador, { x = m.x, y = m.y, z = m.z, accion = "jugar" }) end
    end
    return false
end

-- Lo que ve la interfaz -----------------------------------------------------------------------------

local function verRocola(r, sq)
    local n, t = Ocio.nivel(#r.discos), { discos = {} }
    for i, id in ipairs(r.discos) do t.discos[i] = { id = id, titulo = LN.Puente.tituloDe(id), genero = Discos.genero(id), suena = r.toca == i or nil } end
    t.tipo, t.x, t.y, t.z, t.volumen, t.nivel, t.maximo = "rocola", r.x, r.y, r.z, r.volumen, n, #NIVELES
    t.faltan = NIVELES[n + 1] and NIVELES[n + 1] - #r.discos or nil
    t.encendida, t.estado, t.genero = r.encendida, estadoDe(r, sq), generoDe(r)
    return t
end

local function verMaquina(m, luz)
    local mejor = datos().maquinas[clave(m)]
    return {
        tipo = "maquina", x = m.x, y = m.y, z = m.z, juego = m.juego, luz = luz, libre = LN.Puente.maquinaLibre(m), puntos = mejor and mejor.puntos or nil,
        quien = mejor and mejor.nombre or nil, tuyo = mejor ~= nil and mejor.quien == "yo" or nil,
    }
end

--- El mueble de una casilla, para el menú: lo mismo que en la página y cuántos discos nuevos llevas encima.
function Ocio.mueble(d, jugador)
    if not activo() then return nil end
    local o, m, sq = LN.Puente.muebleEn(d)
    if not o then return nil end
    local p = { x = sq:getX(), y = sq:getY(), z = sq:getZ(), juego = m.juego }
    if m.tipo == "maquina" then return verMaquina(p, LN.Puente.conLuz(sq)) end
    -- Mirar no guarda nada: una rocola sin tocar no deja rastro en la partida.
    local r = datos().rocolas[clave(p)] or { x = p.x, y = p.y, z = p.z, discos = {}, encendida = false, volumen = 2 }
    local t = verRocola(r, sq)
    t.nuevos = {}
    for _, x in ipairs(LN.Puente.discosEncima(jugador)) do if not tiene(r, x.id) then t.nuevos[#t.nuevos + 1] = x end end
    return t
end

local function resumen(quien, lista)
    local t = { gusta = {}, no = {} }
    for _, g in ipairs(lista) do
        local como = Ocio.gusto(quien, g)
        if t[como] then table.insert(t[como], g) end
    end
    return t
end

--- Lo que muestra la sección «Ocio» de la comunidad.
function Ocio.ver(jugador)
    if not activo() then return nil end
    local t = { muebles = {}, yo = {}, gente = {} }
    for _, m in ipairs(LN.Puente.mueblesDeOcio()) do t.muebles[#t.muebles + 1] = Ocio.mueble(m, jugador) end
    for _, lista in ipairs({ Discos.MUSICA, Discos.CINE, { "juegos" } }) do
        for _, g in ipairs(lista) do t.yo[#t.yo + 1] = { que = g, gusto = Ocio.gusto("yo", g) } end
    end
    for _, id in ipairs(LN.Puente.miembros()) do
        t.gente[#t.gente + 1] = { id = id, nombre = LN.Puente.nombre(id), musica = resumen(id, Discos.MUSICA), cine = resumen(id, Discos.CINE), juegos = Ocio.gusto(id, "juegos") }
    end
    return t
end

--- Al empezar la partida.
function Ocio.empezar()
    gustos, siguiente, ruido, sonando = {}, 0, 0, {}
    LN.Puente.vigilarOcio(elegir, alAcabar)
end

return Ocio
