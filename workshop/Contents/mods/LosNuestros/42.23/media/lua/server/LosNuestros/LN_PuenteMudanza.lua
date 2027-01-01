-- Adaptador, parte de la mudanza: contar lo que hay en una base, guardarlo como datos, retirarlo del mundo y volver a
-- colocarlo en otra. Los objetos los guarda LOS (Items); los muebles los levanta y coloca el juego (ISMoveableSpriteProps).
--   bulto = { x, y, z, nombre, sprite, partes = { { dx, dy, sprite } }, peso, md, generador, fijo,
--             cajas = { { parte, n, marcas, privada, principal, nombre, objetos } }, suelto = { objetos } }
--   objeto = lo que guarda LOS, más id, w (peso) y ln (lo que LOS no conserva)
--   clase = "caja", "cama", "agua", "compost", "radio", "generador", "animal", "suelo", "fijo" u "otro"; oficio = { clave, nivel } que pide
--   levantarlo sin romperlo; vital: caja con lo que hace falta para vivir; plaza = { x, y, z, sprite }: dónde va en la base nueva.

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local PISOS = { -1, 0, 1, 2, 3 }
local FONDO = 6    -- Bolsas dentro de bolsas.
local ALCANCE = 16 -- Hasta dónde se busca sitio para descargar.
local JUNTAS = 40  -- Hasta dónde se busca una caja recién colocada.
local LLEVABLE = { Object = true, FloorRug = true }
local OFICIO = 3   -- El nivel con el que empieza un carpintero de profesión.
local VITAL = { dryfood = true, freshfood = true, usefirst = true, water = true, cooking = true, medical = true, guns = true, ammo = true, magazines = true, melee = true, tools = true, farming = true, animalfeed = true }

-- La base ------------------------------------------------------------------------------------------------------

--- Copia de las zonas de la base: { { x1, y1, x2, y2 } }, o nil.
function Puente.zonasBase()
    local b = los().Storage.base()
    return b and LN.copiar(b.parts) or nil
end

function Puente.fijarBase(r) los().Storage.setBase(r.x1, r.y1, r.x2, r.y2) return Puente.zonasBase() ~= nil end

--- El edificio de esa casilla, con el margen dado, o nil.
function Puente.edificioEn(p, margen)
    local sq = getCell():getGridSquare(p.x, p.y, p.z)
    local def = sq and sq:getBuilding() and sq:getBuilding():getDef()
    if not def then return nil end
    return { x1 = def:getX() - margen, y1 = def:getY() - margen, x2 = def:getX() + def:getW() - 1 + margen, y2 = def:getY() + def:getH() - 1 + margen }
end

function Puente.cargada(x, y) return getCell():getGridSquare(x, y, 0) ~= nil end

-- Objetos ------------------------------------------------------------------------------------------------------

-- Lo que se estropearía al guardarlo como dato se queda donde está.
local function noSePuede(it)
    if instanceof(it, "AnimalInventoryItem") or string.sub(it:getType(), 1, 6) == "Corpse" then return true end
    if instanceof(it, "MapItem") then return it:getSymbols() ~= nil and it:getSymbols():getSymbolCount() > 0 end
    return false
end

-- Todo lo de una bolsa tiene que poder viajar.
local function viaja(it)
    if noSePuede(it) then return false end
    if not instanceof(it, "InventoryContainer") then return true end
    local dentro = it:getItemContainer():getItems()
    for i = 0, dentro:size() - 1 do if not viaja(dentro:get(i)) then return false end end
    return true
end

local function guardar(it, fondo)
    local e = los().Items.save(it, FONDO) -- Con el fondo al tope no guarda lo de dentro: lo hacemos aquí.
    if not e then return nil end
    local ln = {}
    if it:isCustomName() then ln.nombre = it:getName() end
    if it:getRecordedMediaIndex() >= 0 then ln.cinta = it:getRecordedMediaIndex() end
    if it:getHaveBeenRepaired() > 1 then ln.arreglos = it:getHaveBeenRepaired() end
    if it:hasSharpness() then ln.filo = it:getSharpness() end
    if instanceof(it, "Moveable") then ln.sprite = it:getWorldSprite() end
    if instanceof(it, "Literature") and it:canBeWrite() and it:getCustomPages() and it:getCustomPages():size() > 0 then
        ln.paginas = {}
        for i = 1, it:getCustomPages():size() do ln.paginas[i] = it:seePage(i) or "" end
    end
    if instanceof(it, "InventoryContainer") and fondo < FONDO then
        ln.dentro = {}
        local dentro = it:getItemContainer():getItems()
        for i = 0, dentro:size() - 1 do ln.dentro[#ln.dentro + 1] = guardar(dentro:get(i), fondo + 1) end
    end
    e.id, e.w, e.ln = it:getID(), it:getUnequippedWeight(), ln
    return e
end

local function crear(e, fondo)
    local it, ln = los().Items.make(e, FONDO), e.ln or {}
    if not it then return nil end
    if ln.nombre then
        it:setName(ln.nombre)
        it:setCustomName(true)
    end
    if ln.cinta then it:setRecordedMediaIndexInteger(ln.cinta) end
    if ln.arreglos then it:setHaveBeenRepaired(ln.arreglos) end
    if ln.filo and it:hasSharpness() then it:setSharpness(ln.filo) end
    if ln.sprite and instanceof(it, "Moveable") then it:ReadFromWorldSprite(ln.sprite) end
    for i, texto in ipairs(ln.paginas or {}) do it:addPage(i, texto) end
    if ln.dentro and instanceof(it, "InventoryContainer") then
        for _, x in ipairs(ln.dentro) do
            local otro = crear(x, fondo + 1)
            if otro then it:getItemContainer():AddItem(otro) end
        end
    end
    return it
end

local function guardarTodo(items, visto)
    local t = {}
    for i = 0, items:size() - 1 do
        local it = items:get(i)
        local ok, e
        if viaja(it) then ok, e = LN.intentar("Contar " .. tostring(it:getFullType()), guardar, it, 0) end
        if ok and e then t[#t + 1] = e else visto.quedan = visto.quedan + 1 end
    end
    return t
end

-- Contar --------------------------------------------------------------------------------------------------------

-- Sin objeto que lo represente el juego no lo retira, y quedaría repetido.
local levantan = {}
local function seLevanta(props)
    if levantan[props.spriteName] == nil then levantan[props.spriteName] = props:instanceItem(props.spriteName) ~= nil end
    return levantan[props.spriteName]
end

-- Lo que hay que saber para levantarlo sin romperlo: { clave, nivel } o nil. Lo que no pide ningún oficio y aun así puede
-- romperse, como un cristal, lo lleva quien sepa de carpintería.
local function oficioDe(props)
    if not props.canBreak and (props.pickUpLevel or 0) == 0 then return nil end
    local def = props.pickUpTool and ISMoveableDefinitions:getInstance().getToolDefinition(props.pickUpTool)
    local clave = def and def.perk and def.perk:getId() or "Woodwork"
    return { clave = clave, nivel = math.max(props.pickUpLevel or 0, props.canBreak and OFICIO or 0) }
end

-- El mueble al que pertenece: { sprite, partes, x, y, z, nombre, peso } o nil si no se puede llevar.
local function mueble(o)
    local spr = o:getSprite()
    local props = spr and spr:getProperties()
    if not (props and props:has("IsMoveAble")) or props:has(IsoFlagType.waterPiped) or instanceof(o, "IsoDoor") or instanceof(o, "IsoWindow") then return nil end
    local p = los().Movers.piece(o)
    if not p or not LLEVABLE[p.props.type] or not seLevanta(p.props) then return nil end
    local m = { sprite = p.sprite, x = p.x, y = p.y, z = p.z, nombre = p.name, partes = {} }
    if p.multi then
        local red = p.props.sprite:getSpriteGrid()
        for dx = 0, red:getWidth() - 1 do for dy = 0, red:getHeight() - 1 do
            local s = red:getSprite(dx, dy)
            if s then m.partes[#m.partes + 1] = { dx = dx, dy = dy, sprite = s:getName() } end
        end end
    else m.partes[1] = { dx = 0, dy = 0, sprite = p.sprite } end
    m.peso = (p.props.weight or 1) * #m.partes
    m.oficio = oficioDe(p.props)
    return m
end

-- Para qué sirve un mueble. Se decide al contar, con el objeto delante.
local function claseDe(o, props)
    if instanceof(o, "IsoWaveSignal") and o:getDeviceData() and o:getDeviceData():getIsTwoWay() then return "radio" end
    if instanceof(o, "IsoCompost") then return "compost" end
    if props and props.isWaterCollector then return "agua" end
    if los().Beds.isBed(o) then return "cama" end
    return nil
end

local function marcasDe(o, n)
    local St, t = los().Storage, {}
    local m = St.markOf(o, n)
    if m then
        t.privada = m.private or nil
        for clave in pairs(m.types or {}) do
            t.marcas = t.marcas or {}
            t.marcas[#t.marcas + 1] = clave
        end
    end
    t.principal = St.mainOf(o, n) ~= nil or nil
    local nombre = o:getContainerByIndex(n):getCustomName()
    if nombre and not (m and m.named == nombre) then t.nombre = nombre end
    return t
end

local function mirarObjeto(o, sq, visto)
    if instanceof(o, "IsoWorldInventoryObject") then return end
    local x, y, z = sq:getX(), sq:getY(), sq:getZ()
    if instanceof(o, "IsoGenerator") then
        visto.lista[#visto.lista + 1] = { x = x, y = y, z = z, nombre = LN.T("Mudanza_Generador"), peso = 40, partes = { { dx = 0, dy = 0, sprite = "generador" } }, cajas = {}, clase = "generador", generador = { tipo = o:getGeneratorItemType(), estado = o:getCondition(), gasolina = o:getFuel() } }
        return
    end
    local m, n = mueble(o), o:getContainerCount()
    if not m and n == 0 then return end
    local nombre = o:getSprite() and o:getSprite():getName() or "?"
    local clave = m and m.sprite .. "@" .. m.x .. "," .. m.y .. "," .. m.z or nombre .. "#" .. x .. "," .. y .. "," .. z
    local b = visto.bultos[clave]
    if not b then
        b = m or { x = x, y = y, z = z, nombre = LN.T("Mudanza_Fijo"), fijo = true, partes = { { dx = 0, dy = 0, sprite = nombre } }, peso = 0 }
        b.cajas, b.clase = {}, m and (claseDe(o, ISMoveableSpriteProps.new(m.sprite)) or "otro") or "fijo"
        visto.bultos[clave] = b
        visto.lista[#visto.lista + 1] = b
    end
    if m and instanceof(o, "IsoThumpable") then
        local datos = {}
        ISMoveableSpriteProps:saveThumpableParameters(datos, o)
        b.md = los().Items.copyPlain(datos)
        local suyos = {}
        for k in pairs(b.md.modData or {}) do if string.find(k, "customContainerName", 1, true) or k == "LOS_GroupStorage" then suyos[#suyos + 1] = k end end
        for _, k in ipairs(suyos) do b.md.modData[k] = nil end
    end
    for i = 0, n - 1 do
        local e = marcasDe(o, i)
        e.parte, e.n, e.objetos = 1, i, guardarTodo(o:getContainerByIndex(i):getItems(), visto)
        for j, q in ipairs(b.partes) do if b.x + q.dx == x and b.y + q.dy == y and q.sprite == nombre then e.parte = j end end
        b.cajas[#b.cajas + 1] = e
        b.vital = b.vital or e.principal
        for _, marca in ipairs(e.marcas or {}) do b.vital = b.vital or VITAL[marca] or nil end
        -- Un mueble vacío y sin marcar no es una caja en uso: no hace falta guardarle sitio.
        if b.clase == "otro" and (e.principal or e.privada or e.marcas or #e.objetos > 0) then b.clase = "caja" end
    end
end

local function mirarCasilla(sq, visto)
    local objetos = sq:getObjects()
    for i = 0, objetos:size() - 1 do mirarObjeto(objetos:get(i), sq, visto) end
    local suelo = {}
    local caidos = sq:getWorldObjects()
    for i = 0, caidos:size() - 1 do
        local it = caidos:get(i):getItem()
        if it then
            local ok, e
            if viaja(it) then ok, e = LN.intentar("Contar del suelo", guardar, it, 0) end
            if ok and e then suelo[#suelo + 1] = e else visto.quedan = visto.quedan + 1 end
        end
    end
    if #suelo > 0 then visto.lista[#visto.lista + 1] = { x = sq:getX(), y = sq:getY(), z = sq:getZ(), nombre = LN.T("Mudanza_Suelo"), peso = 0, partes = { { dx = 0, dy = 0, sprite = "suelo" } }, cajas = {}, clase = "suelo", suelto = suelo } end
end

--- Un paso que cuenta esas zonas en varias llamadas: paso(hasta) devuelve si acabó. No mira las casillas de «salvo».
-- Al acabar llama a fin(bultos, sinVer, quedan): sinVer["x,y"] son las casillas sin cargar; quedan, lo que no puede viajar.
function Puente.contarBase(zonas, salvo, fin)
    local casillas, i, sinVer, visto = {}, 0, {}, { lista = {}, bultos = {}, quedan = 0 }
    los().eachTile(zonas, function(x, y)
        for _, r in ipairs(salvo or {}) do if x >= r.x1 and x <= r.x2 and y >= r.y1 and y <= r.y2 then return false end end
        casillas[#casillas + 1] = { x, y }
        return false
    end)
    return function(hasta)
        while i < #casillas do
            i = i + 1
            local x, y = casillas[i][1], casillas[i][2]
            if not Puente.cargada(x, y) then sinVer[x .. "," .. y] = true
            else
                for _, z in ipairs(PISOS) do
                    local sq = getCell():getGridSquare(x, y, z)
                    if sq then mirarCasilla(sq, visto) end
                end
            end
            if hasta and getTimestampMs() >= hasta then break end
        end
        if i < #casillas then return false end
        fin(visto.lista, sinVer, visto.quedan)
        return true
    end
end

--- Pone al día un bulto con lo que hay ahora en su sitio, si está a la vista. false si ya no está.
function Puente.mirarBulto(b, clave)
    for _, q in ipairs(b.partes) do if not Puente.cargada(b.x + q.dx, b.y + q.dy) then return true end end
    local r, hay = { x1 = b.x, y1 = b.y, x2 = b.x, y2 = b.y }, nil
    for _, q in ipairs(b.partes) do r.x2, r.y2 = math.max(r.x2, b.x + q.dx), math.max(r.y2, b.y + q.dy) end
    Puente.contarBase({ r }, nil, function(lista)
        for _, o in ipairs(lista) do if o.partes[1].sprite .. "@" .. o.x .. "," .. o.y .. "," .. o.z == clave then hay = o end end
    end)(nil)
    if hay then b.cajas, b.suelto, b.md, b.generador = hay.cajas, hay.suelto, hay.md, hay.generador end
    return hay ~= nil
end

--- El almacén principal de la base: ese contenedor. nil si su sitio no está cargado.
function Puente.ponerPrincipal(p)
    local sq = getCell():getGridSquare(p.x, p.y, p.z)
    if not sq then return nil end
    for i = 0, sq:getObjects():size() - 1 do
        local o = sq:getObjects():get(i)
        if o:getContainerCount() > p.n then return los().Storage.set(o, p.n) == true end
    end
    return false
end

-- Retirar ---------------------------------------------------------------------------------------------------------

local function quitarDelSuelo(sq, wo)
    local it = wo:getItem()
    sq:transmitRemoveItemFromSquare(wo)
    wo:removeFromWorld()
    wo:removeFromSquare()
    it:setWorldItem(nil)
end

local function alSuelo(sq, it) sq:AddWorldInventoryItem(it, 0.2 + ZombRandFloat(0, 0.6), 0.2 + ZombRandFloat(0, 0.6), 0) end

--- Retira del mundo lo que ya se llevaron. q: { x, y, z, ids = { id }, partes, mueble, generador }. nil si el sitio no está cargado;
-- si lo está, lo que de verdad se retiró: { ids = { [id] = true }, mueble }.
function Puente.retirar(q)
    if q.animal then return Puente.retirarAnimal(q) end
    local partes, sitios = q.partes or { { dx = 0, dy = 0 } }, {}
    for i, p in ipairs(partes) do
        sitios[i] = getCell():getGridSquare(q.x + p.dx, q.y + p.dy, q.z)
        if not sitios[i] then
            if not Puente.cargada(q.x + p.dx, q.y + p.dy) then return nil end
            return { ids = {} }
        end
    end
    local r, jugador = { ids = {}, mueble = q.mueble }, getSpecificPlayer(0)
    for i, p in ipairs(partes) do
        local sq, objetos, suyo = sitios[i], {}, nil
        for j = 0, sq:getObjects():size() - 1 do objetos[#objetos + 1] = sq:getObjects():get(j) end
        for _, o in ipairs(objetos) do
            if instanceof(o, "IsoWorldInventoryObject") then
                local it = o:getItem()
                for _, id in ipairs(q.ids) do
                    if it and it:getID() == id and not r.ids[id] then
                        r.ids[id] = true
                        quitarDelSuelo(sq, o)
                    end
                end
            elseif instanceof(o, "IsoGenerator") then
                if q.generador then
                    o:remove()
                    r.generador = true
                end
            else
                for n = 0, o:getContainerCount() - 1 do
                    local c = o:getContainerByIndex(n)
                    for _, id in ipairs(q.ids) do
                        local it = not r.ids[id] and c:getItemWithID(id)
                        if it then
                            c:Remove(it)
                            r.ids[id] = true
                        end
                    end
                end
                if q.mueble and not suyo and o:getSprite() and o:getSprite():getName() == p.sprite then suyo = o end
            end
        end
        if q.mueble and not suyo then r.mueble = nil end
        if suyo then
            for n = 0, suyo:getContainerCount() - 1 do
                local c, quedan = suyo:getContainerByIndex(n), {}
                for j = 0, c:getItems():size() - 1 do quedan[#quedan + 1] = c:getItems():get(j) end
                for _, it in ipairs(quedan) do -- Lo que alguien metió después no se pierde.
                    c:Remove(it)
                    alSuelo(sq, it)
                end
                if los().Storage.mainOf(suyo, n) then los().Storage.clear(suyo, nil, n) end
                los().Storage.clearMark(suyo, n)
            end
            local props = ISMoveableSpriteProps.new(p.sprite)
            props:pickUpMoveableInternal(jugador, sq, suyo, nil, p.sprite, false, true)
        end
    end
    return r
end

-- Descargar -------------------------------------------------------------------------------------------------------

local function libre(x, y, z)
    local sq = getCell():getGridSquare(x, y, z)
    return sq and sq:isSolidFloor() and sq:isFree(true) and not sq:HasStairs() and not sq:isVehicleIntersecting() and not sq:has("IsTable") and sq:getWorldObjects():size() == 0 and sq or nil
end

-- Una columna sí y otra no: siempre queda un pasillo para llegar a todo.
local function sitioPara(partes, p)
    for r = 0, ALCANCE do
        for dx = -r, r do for dy = -r, r do
            if math.max(math.abs(dx), math.abs(dy)) == r and dx % 2 == 0 then
                local t = {}
                for i, q in ipairs(partes) do t[i] = libre(p.x + dx + q.dx, p.y + dy + q.dy, p.z) end
                if #t == #partes then return t end
            end
        end end
    end
    return nil
end

-- Las cajas que se acaban de colocar, para guardar en ellas lo suelto mientras la base nueva todavía no lo es.
local recientes = {}

local function enReciente(it, p)
    for _, r in ipairs(recientes) do
        local sq = r.o:getSquare()
        local caja = sq and sq:getZ() == p.z and IsoUtils.DistanceTo(sq:getX(), sq:getY(), p.x, p.y) <= JUNTAS and r.o:getContainerCount() > r.n and r.o:getContainerByIndex(r.n)
        if caja and caja:hasRoomFor(getSpecificPlayer(0), it) then return caja end
    end
    return nil
end

-- Un objeto suelto va a donde corresponda en el almacén o, si no hay sitio, junto al punto de descarga.
local function guardarSuelto(it, p)
    local nueva = enReciente(it, p)
    if nueva then nueva:AddItem(it) return end
    if not los().Storage.inBase(p.x, p.y) then return alSuelo(getCell():getGridSquare(p.x, p.y, p.z), it) end
    local St = los().Storage
    local _, c = St.placeFor(St.typeOf(it), p.x, p.y, it, function(caja) return not caja:hasRoomFor(getSpecificPlayer(0), it) end)
    if c then c:AddItem(it) return end
    local sq = getCell():getGridSquare(p.x + ZombRand(3) - 1, p.y + ZombRand(3) - 1, p.z) or getCell():getGridSquare(p.x, p.y, p.z)
    alSuelo(sq, it)
end

-- La caja de un mueble ya colocado. Girado, sus partes pueden venir en otro orden: vale la primera que tenga.
local function cajaDe(puestos, c, usadas)
    local orden = { puestos[c.parte] }
    for _, o in ipairs(puestos) do orden[#orden + 1] = o end
    for _, o in ipairs(orden) do
        local caja = o:getContainerCount() > c.n and o:getContainerByIndex(c.n)
        if caja and not usadas[caja] then
            usadas[caja] = true
            return o, caja
        end
    end
    return nil
end

-- partes: las del bulto o, si se giró, las de la forma elegida. alPrincipal(o, n): para el almacén principal, si aún no es la base.
local function colocar(b, sitios, partes, alPrincipal)
    local St, puestos, usadas = los().Storage, {}, {}
    for i, q in ipairs(partes) do
        local props = ISMoveableSpriteProps.new(q.sprite)
        local item = props:instanceItem(q.sprite)
        if not item then return nil end
        for k, v in pairs(b.md or {}) do item:getModData()[k] = v end
        puestos[i] = props:placeMoveableInternal(getSpecificPlayer(0), sitios[i], item, q.sprite)
        if not puestos[i] then return nil end
    end
    for _, c in ipairs(b.cajas) do
        local o, caja = cajaDe(puestos, c, usadas)
        if caja then
            c.lleno = true
            if not c.privada then recientes[#recientes + 1] = { o = o, n = c.n } end
            for _, e in ipairs(c.objetos) do
                local ok, it = LN.intentar("Descargar " .. tostring(e.type), crear, e, 0)
                if ok and it then caja:AddItem(it) end
            end
            if c.nombre then caja:setCustomName(c.nombre) end
            if c.privada then St.setPrivate(o, c.n, true) end
            for _, marca in ipairs(c.marcas or {}) do St.mark(o, c.n, marca, true) end
            if c.principal and not (alPrincipal and alPrincipal(o, c.n)) then St.set(o, c.n) end
        end
    end
    return puestos
end

-- Las casillas de su silueta, si todavía cabe ahí, y las partes ya giradas.
local function enSuPlaza(b)
    local q = b.plaza
    local forma = q and q.sprite and Puente.formaDe(q.sprite)
    if not forma or Puente.cabeMueble(q.sprite, q.x, q.y, q.z) then return nil end
    local t = {}
    for i, c in ipairs(forma.partes) do t[i] = getCell():getGridSquare(q.x + c.dx, q.y + c.dy, q.z) end
    return #t == #forma.partes and t or nil, forma.partes
end

function Puente.olvidarRecientes() recientes = {} end

--- Pone un bulto en su plaza o, sin ella, cerca del punto p. false si el sitio no está cargado. alPrincipal: ver colocar.
function Puente.descargar(b, p, alPrincipal)
    if not getCell():getGridSquare(p.x, p.y, p.z) then return false end
    if b.animal then return Puente.soltarAnimal(b.animal, p) end
    if b.generador then
        local it = instanceItem(b.generador.tipo)
        if it then
            it:setCondition(b.generador.estado)
            if b.generador.gasolina > 0 then it:getModData().fuel = b.generador.gasolina end
            alSuelo(getCell():getGridSquare(p.x, p.y, p.z), it)
        end
        return true
    end
    if b.sprite and not b.sinMueble then
        local sitios, partes = enSuPlaza(b)
        if not sitios then sitios, partes = sitioPara(b.partes, p), b.partes end
        if not (sitios and colocar(b, sitios, partes, alPrincipal)) then -- Sin sitio: queda en el suelo, desmontado, para que lo pongas tú.
            for i, q in ipairs(b.partes) do
                local props = ISMoveableSpriteProps.new(q.sprite)
                local it = (i == 1 or not props.isForceSingleItem) and props:instanceItem(q.sprite)
                if it then alSuelo(getCell():getGridSquare(p.x, p.y, p.z), it) end
            end
        end
    end
    local sueltos = { b.suelto or {} }
    for _, c in ipairs(b.cajas) do if not c.lleno then sueltos[#sueltos + 1] = c.objetos end end
    for _, lista in ipairs(sueltos) do for _, e in ipairs(lista) do
        local ok, it = LN.intentar("Descargar " .. tostring(e.type), crear, e, 0)
        if ok and it then guardarSuelto(it, p) end
    end end
    return true
end

-- Viajes -----------------------------------------------------------------------------------------------------------

-- Lo que cabe en los asientos que no ocupa nadie.
local function enAsientos(v, van)
    local n = 0
    for a = van, v:getMaxPassengers() - 1 do
        local p = v:isSeatInstalled(a) and v:getPartForSeatContainer(a)
        local caja = p and p:getItemContainer()
        if caja then n = n + caja:getCapacity() end
    end
    return n
end

--- Lo que cabe en un vehículo en el que van tantas personas: el maletero y los asientos libres.
function Puente.cabida(cocheId, van)
    local lista = los().vehicles()
    for i = 0, lista:size() - 1 do
        local v = lista:get(i)
        if v:getId() == cocheId then
            local p = los().Storage.trunkPart(v)
            return (p and p:getItemContainer():getCapacity() or 0) + enAsientos(v, van)
        end
    end
    return 0
end

--- Van a un sitio que ya conocen: no se lo piensan ni se esconden al anochecer.
function Puente.enviarAMudanza(id, zona) return los().Expedition.send(id, zona, false, true) == true end
function Puente.conocenElCamino(id)
    local rec = los().Records.get(id)
    if rec and rec.order and rec.order.kind == "expedition" then rec.order.escorted = true end
end

return Puente
