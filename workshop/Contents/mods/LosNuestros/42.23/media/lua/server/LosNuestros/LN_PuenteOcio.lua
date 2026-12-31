-- Adaptador, parte del ocio: la rocola, las recreativas, la tele y los reproductores de CD.
-- En el juego, la rocola y las recreativas son muebles sin función: aquí se les da sonido, corriente y uso.
-- Quién usa qué, cuándo y qué efecto tiene lo decide LN_Ocio.

require "TimedActions/ISBaseTimedAction"
require "LosNuestros/LN_Discos"
require "LosNuestros/LN_PuenteYo"
require "LosNuestros/LN_PuenteTareas"
require "LosNuestros/LN_PuenteAnimo"

local Puente = LN.Puente
local Tareas = Puente.Tareas
local Discos = LN.Discos
local function los() return LastOnesStanding end

local PESO = 0.4                             -- Por debajo de cualquier trabajo y de ensayar.
local ESPERA, ESPERA_FALLO = 60000, 300000   -- Milisegundos entre intentos.
local REINTENTO_MS = 20000                   -- Si un sonido no arranca, no se insiste a cada momento.
local PARTIDA, GESTO = 2400, 120             -- Lo que duran una partida y tocar un botón, en la medida del juego.
local JUNTO_TV, INVITADOS, CERCA = 6, 2, 15
local CD, VIDEO = 0, 1                       -- Tipos de grabación del juego.

-- Muebles --------------------------------------------------------------------------------------------

local LAMINA = "recreational_01_"
local MUEBLES = {}
for i = 0, 1 do MUEBLES[LAMINA .. i] = { tipo = "rocola" } end
for i = 16, 19 do MUEBLES[LAMINA .. i] = { tipo = "maquina", juego = "oids" } end
for i = 20, 23 do MUEBLES[LAMINA .. i] = { tipo = "maquina", juego = "kaboom" } end
-- El pinball ocupa dos casillas: cuenta la primera.
for i = 24, 27 do MUEBLES[LAMINA .. i] = { tipo = "maquina", juego = "paws", otra = i % 2 == 1 or nil } end

--- { tipo = "rocola" o "maquina", juego, otra } si el objeto es un mueble de ocio.
function Puente.deOcio(o)
    local s = o:getSprite()
    return s and MUEBLES[s:getName() or ""] or nil
end

local function enCasilla(sq, tipo)
    local cosas = sq:getObjects()
    for i = 0, cosas:size() - 1 do
        local m = Puente.deOcio(cosas:get(i))
        if m and (not tipo or m.tipo == tipo) then return cosas:get(i), m end
    end
    return nil
end

local LADOS = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }

--- El mueble de una casilla: objeto, qué es y su casilla. Sin mueble, nil y si la casilla está cargada.
function Puente.muebleEn(p)
    local sq = getCell():getGridSquare(p.x, p.y, p.z)
    if not sq then return nil, false end
    local o, m = enCasilla(sq)
    if m and m.otra then
        for _, l in ipairs(LADOS) do
            local al = getCell():getGridSquare(p.x + l[1], p.y + l[2], p.z)
            local o2, m2 = nil, nil
            if al then o2, m2 = enCasilla(al, "maquina") end
            if m2 and m2.juego == m.juego and not m2.otra then return o2, m2, al end
        end
    end
    if not o then return nil, true end
    return o, m, sq
end

function Puente.esDeNoche() return los().isNight() == true end

function Puente.conLuz(sq) return sq:haveElectricity() or sq:hasGridPower() and sq:getRoom() ~= nil end

--- Los muebles de ocio de la base que ya se han visto: { { x, y, z, tipo, juego, luz } }.
function Puente.mueblesDeOcio()
    local t = {}
    for _, o in ipairs(Puente.Yo.vistos("ocio")) do
        local m, sq = Puente.deOcio(o), o:getSquare()
        if m and not m.otra then t[#t + 1] = { x = sq:getX(), y = sq:getY(), z = sq:getZ(), tipo = m.tipo, juego = m.juego, luz = Puente.conLuz(sq) } end
    end
    return t
end

-- Sonido ---------------------------------------------------------------------------------------------

local suena = {} -- [clave] = { em, id, sonido, volumen, desde }

function Puente.callar(clave)
    local s = suena[clave]
    if s then s.em:stopSound(s.id) end
    suena[clave] = nil
end

function Puente.callarTodo()
    local claves = {}
    for k in pairs(suena) do claves[#claves + 1] = k end
    for _, k in ipairs(claves) do Puente.callar(k) end
end

--- Mantiene un sonido en bucle en un sitio. Se puede llamar a menudo.
function Puente.sonar(clave, p, sonido, volumen)
    local s = suena[clave]
    if s and s.sonido == sonido then
        if s.em:isPlaying(s.id) then
            if s.volumen ~= volumen then s.em:setVolume(s.id, volumen) end
            s.volumen = volumen
            return
        end
        if getTimestampMs() - s.desde < REINTENTO_MS then return end
    end
    Puente.callar(clave)
    local em = getWorld():getFreeEmitter(p.x + 0.5, p.y + 0.5, p.z)
    local id = em:playSound(sonido)
    em:setVolume(id, volumen)
    suena[clave] = { em = em, id = id, sonido = sonido, volumen = volumen, desde = getTimestampMs() }
end

--- La música también la oyen los zombis.
function Puente.ruidoDeMusica(o, p, radio) addSound(o, p.x, p.y, p.z, radio, radio) end

-- Discos y cintas ------------------------------------------------------------------------------------

--- { id, video, genero, titulo } de un disco o una cinta, o nil.
function Puente.grabacion(it)
    local m = it:isRecordedMedia() and it:getMediaData()
    if not m then return nil end
    return { id = m:getId(), video = it:getMediaType() == VIDEO, genero = Discos.genero(m:getId()), titulo = m:getTranslatedItemDisplayName() }
end

function Puente.tituloDe(id)
    local m = getZomboidRadio():getRecordedMedia():getMediaData(id)
    return m and m:getTranslatedItemDisplayName() or "?"
end

local function crearDisco(id)
    local m = getZomboidRadio():getRecordedMedia():getMediaData(id)
    local it = m and instanceItem("Base.Disc_Retail")
    if it then it:setRecordedMediaData(m) end
    return it
end

--- Un disco de la rocola vuelve al inventario del jugador.
function Puente.darDisco(jugador, id)
    local it = crearDisco(id)
    if not it then return false end
    jugador:getInventory():AddItem(it)
    return true
end

function Puente.soltarDiscos(sq, ids)
    for i, id in ipairs(ids) do
        local it = crearDisco(id)
        if it then sq:AddWorldInventoryItem(it, 0.2 + (i % 4) * 0.2, 0.2 + math.floor(i / 4) % 4 * 0.2, 0) end
    end
end

--- Los discos de música que lleva encima el jugador: { { id, titulo } }.
function Puente.discosEncima(jugador)
    local t, todos = {}, jugador:getInventory():getAllEvalRecurse(function(it) return it:isRecordedMedia() end)
    for i = 0, todos:size() - 1 do
        local g = Puente.grabacion(todos:get(i))
        if g and not g.video and Discos.esMusica(g.id) then t[#t + 1] = { id = g.id, titulo = g.titulo } end
    end
    return t
end

--- Quita del inventario del jugador el disco con esa grabación.
function Puente.tomarDisco(jugador, id)
    local it = jugador:getInventory():getFirstEvalRecurse(function(x)
        local g = Puente.grabacion(x)
        return g ~= nil and g.id == id
    end)
    if not it then return false end
    it:getContainer():Remove(it)
    return true
end

-- Teles y reproductores ------------------------------------------------------------------------------

local function sitio(o)
    local sq = o:getSquare()
    return { x = sq:getX(), y = sq:getY(), z = sq:getZ() }
end

local function conCorriente(dd) return dd:getIsBatteryPowered() and dd:getPower() > 0 or dd:canBePoweredHere() end

--- Lo que se está viendo u oyendo en la base: { { x, y, z, genero, video } }.
function Puente.enMarcha()
    local t = {}
    for _, clase in ipairs({ "teles", "radios" }) do
        for _, o in ipairs(Puente.Yo.vistos(clase)) do
            local dd = o:getDeviceData()
            local m = dd and dd:getIsTurnedOn() and dd:isPlayingMedia() and dd:getMediaData()
            if m then
                local p = sitio(o)
                p.genero, p.video = Discos.genero(m:getId()), dd:getMediaType() == VIDEO
                t[#t + 1] = p
            end
        end
    end
    return t
end

local function jugadorJunto(o)
    local j, sq = getSpecificPlayer(0), o:getSquare()
    return j ~= nil and math.floor(j:getZ()) == sq:getZ() and IsoUtils.DistanceTo(j:getX(), j:getY(), sq:getX() + 0.5, sq:getY() + 0.5) <= JUNTO_TV
end

--- Un aparato en el que se puede poner algo ahora sin quitárselo a nadie, o nil.
local function aparatoLibre(npc, clase, tipo)
    for _, o in ipairs(Puente.Yo.vistos(clase)) do
        local dd = o:getDeviceData()
        if dd and dd:getMediaType() == tipo and not dd:isPlayingMedia() and conCorriente(dd) and not jugadorJunto(o) and los().Scavenge.standingSquare(npc, o:getSquare(), true) then return o end
    end
    return nil
end

local puestos = {} -- Lo que pusieron ellos: { o, de = contenedor, encendido }.

-- Lo que hubiera dentro se lo lleva quien pone lo nuevo, para guardarlo.
local function vaciar(npc, dd)
    if not dd:hasMedia() then return end
    local inv = npc:getInventory()
    dd:removeMediaItem(inv)
    local it = inv:getFirstEvalRecurse(function(x) return x:isRecordedMedia() and not x:getModData().lnOcio end)
    if it then it:getModData().LOS_Haul = true end
end

local function origen(job)
    local sq = job.de.sq
    local t = { x = sq:getX(), y = sq:getY(), z = sq:getZ(), ci = 0, t = job.c:getType() }
    for ci = 0, job.de.obj and job.de.obj:getContainerCount() - 1 or -1 do
        if job.de.obj:getContainerByIndex(ci) == job.c then t.ci = ci end
    end
    return t
end

local function reproducir(npc, id, job)
    local o, it = job.plan.aparato, job.it
    local dd = o:getDeviceData()
    if dd:isPlayingMedia() then return false end
    it:getModData().lnOcio = true
    vaciar(npc, dd)
    it:getModData().lnOcio = nil
    local encendido = not dd:getIsTurnedOn()
    if encendido then dd:setIsTurnedOn(true) end
    if dd:getDeviceVolume() <= 0 then dd:setDeviceVolume(0.4) end
    dd:addMediaItem(it)
    dd:StartPlayMedia()
    puestos[#puestos + 1] = { o = o, c = job.c, encendido = encendido }
    if job.plan.que ~= "cine" then return true end
    -- LOS sienta a la gente delante de la tele y, al levantarse el último, devuelve la cinta a su caja.
    o:getModData().LOS_TapeFrom = origen(job)
    los().Leisure.request(id, "tv")
    local van = 0
    for _, otro in ipairs(Puente.miembros()) do
        local b = los().Bodies.byId[otro]
        if otro ~= id and van < INVITADOS and b and Puente.trabajaEnBase(otro) and Puente.bloque(otro) == "r" and not los().Brain.state[otro].asleep
            and b:getZ() == npc:getZ() and IsoUtils.DistanceTo(b:getX(), b:getY(), npc:getX(), npc:getY()) <= CERCA then
            los().Leisure.request(otro, "tv")
            van = van + 1
        end
    end
    return true
end

local function espectador(o)
    for _, br in pairs(los().Brain.state) do if br.leisure and br.leisure.tv == o then return true end end
    return jugadorJunto(o)
end

--- Cuando acaba lo que pusieron y no queda nadie, apagan y guardan el disco o la cinta.
function Puente.recogerMedios()
    for i = #puestos, 1, -1 do
        local p = puestos[i]
        local dd = p.o:getSquare() and p.o:getObjectIndex() ~= -1 and p.o:getDeviceData()
        if not dd then table.remove(puestos, i)
        elseif not dd:isPlayingMedia() and not espectador(p.o) then
            if dd:hasMedia() then
                local s = sitio(p.o)
                local _, c = los().Storage.placeFor("media", s.x, s.y)
                dd:removeMediaItem(c or p.c)
            end
            p.o:getModData().LOS_TapeFrom = nil
            if p.encendido and dd:getIsTurnedOn() then dd:setIsTurnedOn(false) end
            table.remove(puestos, i)
        end
    end
end

-- La acción ------------------------------------------------------------------------------------------

local Usar = nil

-- d: { o, tiempo, sonido, tag, vale, fin }.
local function accion(quien, d)
    if not Usar then
        Usar = ISBaseTimedAction:derive("LNOcio")
        function Usar:isValid() return self.d.o:getSquare() ~= nil and self.d.o:getObjectIndex() ~= -1 and (not self.d.vale or self.d.vale()) end
        function Usar:waitToStart()
            self.character:faceThisObject(self.d.o)
            return self.character:shouldBeTurning()
        end
        function Usar:update() self.character:faceThisObject(self.d.o) end
        function Usar:start()
            self:setActionAnim("Loot")
            self.character:SetVariable("LootPosition", "Mid")
            if self.d.sonido then Puente.sonar(self.d.clave, sitio(self.d.o), self.d.sonido, 1) end
        end
        function Usar:stop()
            if self.d.sonido then Puente.callar(self.d.clave) end
            ISBaseTimedAction.stop(self)
        end
        function Usar:perform()
            if self.d.sonido then Puente.callar(self.d.clave) end
            LN.intentar("Ocio", self.d.fin)
            ISBaseTimedAction.perform(self)
        end
    end
    local a = ISBaseTimedAction.new(Usar, quien)
    a.maxTime, a.stopOnWalk, a.stopOnRun, a.tag, a.d = d.tiempo, true, true, d.tag, d
    ISTimedActionQueue.add(a)
end

local function claveDe(p) return "maquina" .. p.x .. "," .. p.y .. "," .. p.z end

local function deMaquina(d, o)
    d.tiempo, d.sonido, d.clave = PARTIDA, "LN_Recreativa", claveDe(sitio(o))
    return d
end

--- Si nadie juega en esa máquina ni va de camino.
function Puente.maquinaLibre(p)
    if suena[claveDe(p)] then return false end
    for _, br in pairs(los().Brain.state) do
        local plan = br.lnOcio and br.lnOcio.plan
        if plan and plan.que == "jugar" and claveDe(plan.p) == claveDe(p) then return false end
    end
    return true
end

--- Tu personaje va hasta un mueble y lo usa. fin se llama al terminar.
function Puente.usarMueble(jugador, o, partida, fin)
    if not luautils.walkAdj(jugador, o:getSquare(), false) then return false end
    local d = { o = o, tiempo = GESTO, fin = fin }
    accion(jugador, partida and deMaquina(d, o) or d)
    return Puente.Yo.firmar(jugador)
end

-- La tarea de los supervivientes ---------------------------------------------------------------------

local elegir, alAcabar = function() return nil end, function() end

--- Un disco o una cinta del almacén que cumpla vale(grabación), y dónde. gusta(grabación) va primero.
local function delAlmacen(npc, gusta, vale)
    local function busca(fn)
        return Tareas.buscar(npc, function(it)
            local g = Puente.grabacion(it)
            return g ~= nil and fn(g)
        end)
    end
    return busca(function(g) return vale(g) and gusta(g) end) or busca(vale)
end

-- Convierte lo que decide LN_Ocio en un trabajo, o nil si no se puede ahora.
local function preparar(c, plan)
    local npc, job, de = c.npc, { plan = plan }, nil
    if plan.que == "cine" or plan.que == "cd" then
        plan.aparato = aparatoLibre(npc, plan.que == "cine" and "teles" or "radios", plan.que == "cine" and VIDEO or CD)
        if not plan.aparato then return nil end
    else
        plan.aparato = Puente.muebleEn(plan.p)
        if not plan.aparato then return nil end
    end
    if plan.vale then
        de = delAlmacen(npc, plan.gusta, plan.vale)
        if not de then return nil end
        job.c, job.it, job.de = de.c, de.it, de
        return Tareas.hacia(npc, job, "traer", de.sq) and job or nil
    end
    return Tareas.hacia(npc, job, "usar", plan.aparato:getSquare(), true) and job or nil
end

local function quiere(c)
    local br, L = c.br, los()
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnOcio then return PESO end
    if c.cur or c.now < (br.lnOcioEn or 0) or not Puente.esNuestro(c.id) or L.Orders.of(c.rec).kind ~= "chores" or c.npc:getVehicle() then return nil end
    br.lnOcioEn = c.now + ESPERA
    local hora = Puente.bloque(c.id) or "a"
    if br.asleep or hora ~= "a" and hora ~= "r" or L.isNight() and hora ~= "r" or not L.Auto.isNearBase(c.npc:getX(), c.npc:getY(), 0) then return nil end
    for _, plan in ipairs(elegir(c.id) or {}) do
        local job = preparar(c, plan)
        if job then
            br.lnOcio = job
            return PESO
        end
    end
    br.lnOcioEn = c.now + ESPERA_FALLO
    return nil
end

local function acabar(c, espera)
    local job = c.br.lnOcio
    -- Lo que no llegó a usar vuelve al almacén.
    if job and job.tomado and c.npc:getInventory():contains(job.it) then job.it:getModData().LOS_Haul = true end
    c.br.lnOcio, c.br.lnOcioEn = nil, c.now + espera
    return false
end

local function usar(c, job)
    local id, npc, plan = c.id, c.npc, job.plan
    local d = { o = plan.aparato, tiempo = GESTO, tag = "lnOcio" }
    if plan.que == "jugar" then deMaquina(d, plan.aparato) end
    if job.it then d.vale = function() return npc:getInventory():contains(job.it) end end
    d.fin = function()
        local g = job.it and Puente.grabacion(job.it)
        if plan.que == "disco" then npc:getInventory():Remove(job.it)
        elseif (plan.que == "cine" or plan.que == "cd") and not reproducir(npc, id, job) then return end
        job.hecho = true
        alAcabar(id, plan, g)
    end
    job.empezado = true
    accion(npc, d)
    return true
end

local function trabajar(c)
    local job = c.br.lnOcio
    if c.cur then return c.cur.tag == "lnOcio" end
    if not job then return false end
    if job.empezado then return acabar(c, ESPERA) end
    local r = Tareas.andar(c, job, "lnOcio", "to have some fun")
    if r == "busy" then return true end
    if r == "failed" then return acabar(c, ESPERA_FALLO) end
    if job.fase == "usar" then return usar(c, job) end
    if not Tareas.tomar(c.npc, job.c, job.it) then return acabar(c, ESPERA_FALLO) end
    job.tomado = true
    if not Tareas.hacia(c.npc, job, "usar", job.plan.aparato:getSquare(), true) then return acabar(c, ESPERA_FALLO) end
    return true
end

--- cual(id) da una lista de planes por orden: { que, p, vale, gusta }. fin(id, plan, grabación), al terminar uno.
function Puente.vigilarOcio(cual, fin)
    elegir, alAcabar, puestos = cual, fin, {}
    Puente.callarTodo()
    if not Puente.tiene("ocio") then return end
    Tareas.registrar({ nombre = "lnOcio", quiere = quiere, trabajar = trabajar, soltar = function(c) acabar(c, ESPERA_FALLO) end })
end

-- Quién lo disfruta ----------------------------------------------------------------------------------

--- Dónde está alguien que se ve: x, y, z y si está viendo la tele; nil si no está o duerme.
function Puente.oyente(id)
    local npc, br = los().Bodies.byId[id], los().Brain.state[id]
    if not npc or not br or br.asleep then return nil end
    return npc:getX(), npc:getY(), npc:getZ(), br.leisure ~= nil and br.leisure.kind == "tv"
end

function Puente.valorAnimo(id) return los().Morale.of(los().Records.get(id)) end

--- Tu personaje se distrae. n: cuánto, de 0 en adelante; 1 es una hora de algo normal.
function Puente.distraer(jugador, n)
    local s = jugador:getStats()
    s:add(CharacterStat.BOREDOM, -12 * n)
    s:add(CharacterStat.UNHAPPINESS, -6 * n)
    s:add(CharacterStat.STRESS, -0.04 * n)
end

return Puente
