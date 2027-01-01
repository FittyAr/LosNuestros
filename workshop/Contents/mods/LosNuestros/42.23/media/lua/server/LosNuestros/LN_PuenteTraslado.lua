-- Adaptador, parte del traslado: cómo queda un mueble al girarlo y si cabe en un sitio, cómo está la zona elegida para la base
-- nueva, los animales como datos y la tarea de cargar caja por caja. Qué se lleva y cuándo lo decide LN_Mudanza.
--   forma = { sprite, partes = { { dx, dy, sprite } } }
--   animal = { tipo, raza, nombre, edad, hembra, salud, talla, peso, hambre, sed, lena, leche, prenada, genes, id }

require "LosNuestros/LN_PuenteMudanza"
require "LosNuestros/LN_PuenteTareas"

local Puente = LN.Puente
local Tareas = Puente.Tareas
local function los() return LastOnesStanding end

local PISOS = { 0, 1, 2, 3, -1 }
local TOPE_PILA = 96                       -- La altura a la que el juego deja de apilar cajas.
local PESO, ESPERA = 0.6, 3000             -- Lo que pesa cargar entre las tareas de la base, y cada cuánto se vuelve a mirar.
local SUJETA = 1500                        -- Milisegundos que tarda en levantar o dejar una caja.
local REPASOS = 20                         -- Veces que se busca un animal que ya se llevaron antes de darlo por ido.

-- Muebles -----------------------------------------------------------------------------------------------------------

local formas = {}

--- La forma que empieza por ese dibujo, o nil si no es un mueble.
function Puente.formaDe(sprite)
    if formas[sprite] then return formas[sprite] end
    local props = ISMoveableSpriteProps.new(sprite)
    if not props or not props.sprite then return nil end
    local f, red = { sprite = sprite, partes = {} }, props.isMultiSprite and props.sprite:getSpriteGrid()
    if red then
        for dx = 0, red:getWidth() - 1 do for dy = 0, red:getHeight() - 1 do
            local s = red:getSprite(dx, dy)
            if s then f.partes[#f.partes + 1] = { dx = dx, dy = dy, sprite = s:getName() } end
        end end
    else f.partes[1] = { dx = 0, dy = 0, sprite = sprite } end
    f.alto = props.isStackable and props.isTable and props.surface or nil
    formas[sprite] = f
    return f
end

--- Sus giros, empezando por como está: { forma }.
function Puente.formasDe(sprite)
    local t, visto, s = {}, {}, sprite
    while s and not visto[s] and #t < 4 do
        visto[s] = true
        t[#t + 1] = Puente.formaDe(s)
        s = los().Movers.turned(s)
    end
    return t
end

--- Por qué no cabe ahí, o nil si cabe.
function Puente.cabeMueble(sprite, x, y, z)
    if not Puente.cargada(x, y) then return "lejos" end
    return los().Movers.blocked(sprite, x, y, z) and "estorba" or nil
end

--- Si sobre lo que ya se va a poner en una casilla se puede apilar otra. altos: los de las que ya hay.
function Puente.seApila(forma, altos)
    if not forma.alto then return false end
    local n = forma.alto
    for _, a in ipairs(altos) do
        if not a then return false end
        n = n + a
    end
    return n <= TOPE_PILA
end

--- Si alguien del grupo puede levantar lo que pide ese oficio sin romperlo.
function Puente.hayOficio(oficio)
    for _, id in ipairs(Puente.miembros()) do
        local rec, npc = los().Records.get(id), los().Bodies.byId[id]
        local nivel = rec and rec.skills and tonumber(rec.skills[oficio.clave]) or 0
        if npc and Perks[oficio.clave] then nivel = math.max(nivel, npc:getPerkLevel(Perks[oficio.clave])) end
        if nivel >= oficio.nivel then return true end
    end
    return false
end

--- Si en esa casilla cae la lluvia.
function Puente.alRaso(x, y, z)
    local sq = getCell():getGridSquare(x, y, z)
    return sq ~= nil and sq:isOutside()
end

-- Una puerta a la que se entra desde esta casilla.
local function anteUnaPuerta(sq)
    local x, y, z = sq:getX(), sq:getY(), sq:getZ()
    if sq:has(IsoFlagType.doorN) or sq:has(IsoFlagType.doorW) then return true end
    local s, e = getCell():getGridSquare(x, y + 1, z), getCell():getGridSquare(x + 1, y, z)
    return s ~= nil and s:has(IsoFlagType.doorN) or e ~= nil and e:has(IsoFlagType.doorW)
end

--- Casillas libres de una zona, de cerca a lejos del punto: { { x, y, fuera } }. Una columna sí y otra no: queda un pasillo.
function Puente.sitiosLibres(r, p, radio)
    local t = {}
    for x = math.max(r.x1, p.x - radio), math.min(r.x2, p.x + radio) do
        for y = math.max(r.y1, p.y - radio), math.min(r.y2, p.y + radio) do
            local sq = (x - r.x1) % 2 == 0 and getCell():getGridSquare(x, y, p.z)
            if sq and sq:isSolidFloor() and sq:isFree(true) and not sq:HasStairs() and not anteUnaPuerta(sq) then
                t[#t + 1] = { x = x, y = y, fuera = sq:isOutside(), d = math.max(math.abs(x - p.x), math.abs(y - p.y)) }
            end
        end
    end
    table.sort(t, function(a, b)
        if a.d ~= b.d then return a.d < b.d end
        if a.x ~= b.x then return a.x < b.x end
        return a.y < b.y
    end)
    return t
end

-- La zona nueva -------------------------------------------------------------------------------------------------------

local function dentro(r, x, y, margen) return x >= r.x1 - margen and x <= r.x2 + 1 + margen and y >= r.y1 - margen and y <= r.y2 + 1 + margen end

--- Zombis vivos en la zona o a menos de margen. nil si no está cargada entera.
function Puente.zombisEn(r, margen)
    for _, c in ipairs({ { r.x1, r.y1 }, { r.x2, r.y1 }, { r.x1, r.y2 }, { r.x2, r.y2 } }) do if not Puente.cargada(c[1], c[2]) then return nil end end
    local lista, n = getCell():getZombieList(), 0
    for i = 0, lista:size() - 1 do
        local z = lista:get(i)
        if not z:isDead() and dentro(r, z:getX(), z:getY(), margen) and not los().notOneOfTheDead(z) then n = n + 1 end
    end
    return n
end

local function corralDe(x, y)
    local z = DesignationZoneAnimal.getZone(x, y, 0)
    return z and { x1 = z:getX(), y1 = z:getY(), x2 = z:getX() + z:getW() - 1, y2 = z:getY() + z:getH() - 1 } or nil
end

--- Un paso que recorre la zona en varias llamadas: paso(hasta) devuelve si acabó. Al acabar llama a fin(visto), con
-- visto = { radio = nil | "apagada" | "lista", corral, parcela, sinVer }.
function Puente.mirarZona(r, fin)
    local visto, x, y = { sinVer = 0 }, r.x1, r.y1
    for _, p in ipairs(Puente.tiene("traslado") and los().Livestock.pens() or {}) do
        if dentro(r, p.x1, p.y1, 0) or dentro(r, p.x2, p.y2, 0) then visto.corral = { x1 = p.x1, y1 = p.y1, x2 = p.x2, y2 = p.y2, marcado = true } end
    end
    for _, p in ipairs(Puente.tiene("huerta") and los().Farm.plots() or {}) do if dentro(r, p.x1, p.y1, 0) then visto.parcela = true end end
    if Puente.mesaDeMando(math.floor((r.x1 + r.x2) / 2), math.floor((r.y1 + r.y2) / 2)) then visto.radio = "lista" end
    return function(hasta)
        while y <= r.y2 do
            if not Puente.cargada(x, y) then visto.sinVer = visto.sinVer + 1
            else
                visto.corral = visto.corral or corralDe(x, y)
                for _, z in ipairs(PISOS) do
                    local sq = visto.radio ~= "lista" and getCell():getGridSquare(x, y, z)
                    for i = 0, sq and sq:getObjects():size() - 1 or -1 do
                        local estado = Puente.estadoEmisora(sq:getObjects():get(i))
                        if estado then visto.radio = estado end
                    end
                end
            end
            x = x + 1
            if x > r.x2 then x, y = r.x1, y + 1 end
            if hasta and getTimestampMs() >= hasta then break end
        end
        if y <= r.y2 then return false end
        fin(visto)
        return true
    end
end

--- Que los atiendan: LOS solo cuida los corrales que tiene marcados.
function Puente.marcarCorral(r)
    local Lv = los().Livestock
    if not Lv.penAt(math.floor((r.x1 + r.x2) / 2), math.floor((r.y1 + r.y2) / 2), 0) then Lv.addPen(r.x1, r.y1, r.x2, r.y2, 0) end
end

--- Si en esas zonas se cultiva.
function Puente.cultivaEn(zonas)
    for _, p in ipairs(Puente.tiene("huerta") and los().Farm.plots() or {}) do
        for _, r in ipairs(zonas) do if dentro(r, p.x1, p.y1, 0) then return true end end
    end
    return false
end

-- Animales --------------------------------------------------------------------------------------------------------------

local function genesDe(a)
    local t = {}
    for nombre, gen in pairs(transformIntoKahluaTable(a:getFullGenome())) do
        if gen:getAllele1() and gen:getAllele2() then t[#t + 1] = { n = nombre, a = gen:getAllele1():getCurrentValue(), b = gen:getAllele2():getCurrentValue() } end
    end
    return t
end

local function guardarAnimal(a)
    local d, s = a:getData(), a:getStats()
    return {
        id = a:getAnimalID(), tipo = a:getAnimalType(), raza = a:getBreed():getName(), nombre = a:getCustomName(), edad = d:getAge(), hembra = a:isFemale(), salud = a:getHealth(), talla = d:getSize(), peso = d:getWeight(),
        hambre = s:get(CharacterStat.HUNGER), sed = s:get(CharacterStat.THIRST), lana = d:getWoolQuantity(), leche = d:getMilkQuantity(), daLeche = d:canHaveMilk(), prenada = d:isPregnant() and d:getPregnancyTime() or nil, genes = genesDe(a),
    }
end

--- Los animales domésticos de esas zonas, sueltos o en un gallinero: { bulto }.
function Puente.contarAnimales(zonas, margen)
    local t, lista = {}, getCell():getAnimals()
    for i = 0, (lista and lista:size() or 0) - 1 do
        local a = lista:get(i)
        local suyo = false
        for _, r in ipairs(zonas) do suyo = suyo or dentro(r, a:getX(), a:getY(), margen) end
        if suyo and not a:isDead() and not a:isWild() then
            local ok, e = LN.intentar("Contar un animal", guardarAnimal, a)
            if ok and e then
                t[#t + 1] = { x = math.floor(a:getX()), y = math.floor(a:getY()), z = math.floor(a:getZ()), nombre = a:getFullName(), clase = "animal", animal = e, peso = e.peso, partes = { { dx = 0, dy = 0, sprite = "animal" .. e.id } }, cajas = {} }
            end
        end
    end
    return t
end

local function esEse(a, e)
    if a:isDead() or a:getAnimalType() ~= e.tipo then return false end
    return a:getAnimalID() == e.id or a:getCustomName() == e.nombre and a:getBreed():getName() == e.raza and math.abs(a:getData():getAge() - e.edad) <= 3
end

--- Quita del mundo el animal que ya se llevaron. nil si su sitio no está cargado o puede que aún no haya aparecido.
function Puente.retirarAnimal(q)
    if not Puente.cargada(q.x, q.y) then return nil end
    local lista, otro = getCell():getAnimals(), nil
    for i = 0, lista:size() - 1 do
        local a = lista:get(i)
        if esEse(a, q.animal) and (not otro or a:getAnimalID() == q.animal.id) then otro = a end
    end
    if otro then
        if otro:getHutch() then otro:getHutch():removeAnimal(otro) end
        otro:remove()
        return { ids = {}, animal = true }
    end
    q.veces = (q.veces or 0) + 1
    return q.veces > REPASOS and { ids = {} } or nil
end

local function crearAnimal(e, p)
    local def = AnimalDefinitions.getDef(e.tipo)
    local raza = def and def:getBreedByName(e.raza)
    if not raza then return false end
    local a = addAnimal(getCell(), p.x, p.y, p.z or 0, e.tipo, raza, false)
    local d, s = a:getData(), a:getStats()
    a:setWild(false)
    a:setFemale(e.hembra)
    for _, g in ipairs(e.genes or {}) do
        local gen = a:getFullGenome():get(g.n)
        if gen and gen:getAllele1() and gen:getAllele2() then
            gen:getAllele1():setCurrentValue(g.a)
            gen:getAllele2():setCurrentValue(g.b)
        end
    end
    d:setAge(e.edad)
    d:setSize(e.talla)
    d:setWeight(e.peso)
    if e.nombre then a:setCustomName(e.nombre) end
    a:setHealth(e.salud)
    s:set(CharacterStat.HUNGER, e.hambre)
    s:set(CharacterStat.THIRST, e.sed)
    d:setWoolQuantity(e.lana)
    d:setCanHaveMilk(e.daLeche)
    d:setMilkQuantity(e.leche)
    if e.prenada then
        d:setMaleGenome(a:getFullGenome()) -- El del padre no se conserva; sin ninguno, el parto falla.
        d:setPregnant(true)
        d:setPregnancyTime(e.prenada)
    end
    a:addToWorld()
    return true
end

--- Lo suelta en el corral nuevo.
function Puente.soltarAnimal(e, p)
    local ok, si = LN.intentar("Soltar un animal", crearAnimal, e, p)
    if not ok or not si then LN.info("Mudanza: no se pudo soltar %s", tostring(e.tipo)) end
    return true
end

-- Cargar caja por caja --------------------------------------------------------------------------------------------------

local siguiente, tomada, subida, aparcado -- Los da LN_Mudanza: qué lleva esa persona, cuándo la levanta, cuándo la sube y dónde está el vehículo.

local function hacia(npc, job, fase, p)
    local sq = getCell():getGridSquare(math.floor(p.x), math.floor(p.y), p.z or 0)
    return sq ~= nil and Tareas.hacia(npc, job, fase, sq, true)
end

local function soltar(c, espera)
    local job = c.br.lnTraslado
    c.br.lnTraslado, c.br.lnTrasladoEn = nil, c.now + (espera or ESPERA)
    if job then subida(c.id) end -- Si no llega hasta el vehículo, la sube igual: nada se queda a medias.
    return false
end

local function quiere(c)
    local br = c.br
    if c.role ~= "companion" or not c.rec then return nil end
    if br.lnTraslado then return PESO end
    if c.cur or c.now < (br.lnTrasladoEn or 0) then return nil end
    br.lnTrasladoEn = c.now + ESPERA
    if br.asleep or c.npc:getVehicle() then return nil end
    local b = siguiente(c.id)
    if not b then return nil end
    br.lnTraslado = {}
    if not hacia(c.npc, br.lnTraslado, "caja", b) then
        tomada(c.id)
        soltar(c)
        return nil
    end
    return PESO
end

local function trabajar(c)
    local job = c.br.lnTraslado
    if not job or c.cur then return false end
    local r = Tareas.andar(c, job, "lnTraslado", "to load the truck")
    if r == "busy" then return true end
    if r == "failed" then
        if job.fase == "caja" then tomada(c.id) end
        return soltar(c)
    end
    job.desde = job.desde or c.now
    if c.now - job.desde < SUJETA then return true end
    job.desde = nil
    if job.fase == "caja" then
        local coche = tomada(c.id) and aparcado()
        return coche and hacia(c.npc, job, "coche", coche) or soltar(c)
    end
    return soltar(c, 0)
end

--- fns: { siguiente(id) -> bulto, tomada(id) -> si queda algo que llevar, subida(id), aparcado() -> { x, y } }.
function Puente.vigilarTraslado(fns)
    siguiente, tomada, subida, aparcado = fns.siguiente, fns.tomada, fns.subida, fns.aparcado
    if not Puente.tiene("traslado") then return end
    Tareas.registrar({ nombre = "lnTraslado", quiere = quiere, trabajar = trabajar, soltar = function(c) soltar(c) end })
end

return Puente
