-- Adaptador, parte de la mudanza: contar lo que hay en una base, guardarlo como datos, retirarlo del mundo y volver a
-- colocarlo en otra. Los objetos los guarda LOS (Items); los muebles los levanta y coloca el juego (ISMoveableSpriteProps).
--   bulto = { x, y, z, nombre, sprite, partes = { { dx, dy, sprite } }, peso, md, generador, fijo,
--             cajas = { { parte, n, marcas, privada, principal, nombre, objetos } }, suelto = { objetos } }
--   objeto = lo que guarda LOS, más id, w (peso) y ln (lo que LOS no conserva)

require "LosNuestros/LN_Puente"

local Puente = LN.Puente
local function los() return LastOnesStanding end

local PISOS = { -1, 0, 1, 2, 3 }
local FONDO = 6    -- Bolsas dentro de bolsas.
local ALCANCE = 16 -- Hasta dónde se busca sitio para descargar.
local LLEVABLE = { Object = true, FloorRug = true }

-- La base ------------------------------------------------------------------------------------------------------

--- Copia de las zonas de la base: { { x1, y1, x2, y2 } }, o nil.
function Puente.zonasBase()
    local b = los().Storage.base()
    return b and LN.copiar(b.parts) or nil
end

function Puente.fijarBase(r) los().Storage.setBase(r.x1, r.y1, r.x2, r.y2) return Puente.zonasBase() ~= nil end

--- El edificio en el que está el jugador, con el margen dado, o nil.
function Puente.edificioDe(jugador, margen)
    local sq = jugador:getCurrentSquare()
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
    return m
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
        visto.lista[#visto.lista + 1] = { x = x, y = y, z = z, nombre = LN.T("Mudanza_Generador"), peso = 40, partes = { { dx = 0, dy = 0, sprite = "generador" } }, cajas = {}, generador = { tipo = o:getGeneratorItemType(), estado = o:getCondition(), gasolina = o:getFuel() } }
        return
    end
    local m, n = mueble(o), o:getContainerCount()
    if not m and n == 0 then return end
    local nombre = o:getSprite() and o:getSprite():getName() or "?"
    local clave = m and m.sprite .. "@" .. m.x .. "," .. m.y .. "," .. m.z or nombre .. "#" .. x .. "," .. y .. "," .. z
    local b = visto.bultos[clave]
    if not b then
        b = m or { x = x, y = y, z = z, nombre = LN.T("Mudanza_Fijo"), fijo = true, partes = { { dx = 0, dy = 0, sprite = nombre } }, peso = 0 }
        b.cajas = {}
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
    if #suelo > 0 then visto.lista[#visto.lista + 1] = { x = sq:getX(), y = sq:getY(), z = sq:getZ(), nombre = LN.T("Mudanza_Suelo"), peso = 0, partes = { { dx = 0, dy = 0, sprite = "suelo" } }, cajas = {}, suelto = suelo } end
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

-- Un objeto suelto va a donde corresponda en el almacén o, si no hay sitio, junto al punto de descarga.
local function guardarSuelto(it, p)
    local St = los().Storage
    local _, c = St.placeFor(St.typeOf(it), p.x, p.y, it, function(caja) return not caja:hasRoomFor(getSpecificPlayer(0), it) end)
    if c then c:AddItem(it) return end
    local sq = getCell():getGridSquare(p.x + ZombRand(3) - 1, p.y + ZombRand(3) - 1, p.z) or getCell():getGridSquare(p.x, p.y, p.z)
    alSuelo(sq, it)
end

local function colocar(b, sitios)
    local St, puestos = los().Storage, {}
    for i, q in ipairs(b.partes) do
        local props = ISMoveableSpriteProps.new(q.sprite)
        local item = props:instanceItem(q.sprite)
        if not item then return nil end
        for k, v in pairs(b.md or {}) do item:getModData()[k] = v end
        puestos[i] = props:placeMoveableInternal(getSpecificPlayer(0), sitios[i], item, q.sprite)
        if not puestos[i] then return nil end
    end
    for _, c in ipairs(b.cajas) do
        local o = puestos[c.parte]
        local caja = o and o:getContainerCount() > c.n and o:getContainerByIndex(c.n)
        if caja then
            c.lleno = true
            for _, e in ipairs(c.objetos) do
                local ok, it = LN.intentar("Descargar " .. tostring(e.type), crear, e, 0)
                if ok and it then caja:AddItem(it) end
            end
            if c.nombre then caja:setCustomName(c.nombre) end
            if c.privada then St.setPrivate(o, c.n, true) end
            for _, marca in ipairs(c.marcas or {}) do St.mark(o, c.n, marca, true) end
            if c.principal then St.set(o, c.n) end
        end
    end
    return puestos
end

--- Pone un bulto en la base nueva. p: punto de descarga. false si el sitio no está cargado.
function Puente.descargar(b, p)
    if not getCell():getGridSquare(p.x, p.y, p.z) then return false end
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
        local sitios = sitioPara(b.partes, p)
        if not (sitios and colocar(b, sitios)) then -- Sin sitio: queda en el suelo, desmontado, para que lo pongas tú.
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

--- Lo que cabe en el maletero de un vehículo.
function Puente.cabida(cocheId)
    local lista = los().vehicles()
    for i = 0, lista:size() - 1 do
        local v = lista:get(i)
        if v:getId() == cocheId then
            local p = los().Storage.trunkPart(v)
            return p and p:getItemContainer():getCapacity() or 0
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
