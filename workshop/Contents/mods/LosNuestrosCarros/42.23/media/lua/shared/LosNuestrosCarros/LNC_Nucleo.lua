-- Los Nuestros, carros: lo que se añade a Unified Carts y lo que usan otros mods.
-- Los carros, sus modelos y cómo se llevan son de Unified Carts, de Ixidron. Aquí se usan sus funciones; no se
-- copia nada. Solo este archivo y los demás LNC_* lo tocan: Los Nuestros habla con la tabla LNC.
-- Los literales van sin acentos: el compilador Lua del juego daña lo que no es ASCII.

require "UnifiedCarts/Core"
require "UnifiedCarts/CartData"
require "UnifiedCarts/Speed"
require "TimedActions/ISUnifiedCartTake"
require "TimedActions/ISUnifiedCartDrop"

LNC = LNC or {}
LNC.VERSION = "1.0.1"

-- Lo que se usa de Unified Carts. tools/ln.py contrato comprueba que sigue existiendo.
LNC.CONTRATO = {
    "UnifiedCarts.isCart", "UnifiedCarts.getCartData", "UnifiedCarts.canHandle", "UnifiedCarts.supportsMode", "UnifiedCarts.applyCapacity",
    "UnifiedCarts.updateModel", "UnifiedCarts.floorObject", "UnifiedCarts.CartMove.toHands", "UnifiedCarts.CartMove.putDown",
    "UnifiedCarts.heldCart", "UnifiedCarts.isLight", "UnifiedCarts.Speed.modifierFor", "UnifiedCarts.Speed.share", "UnifiedCarts.Client.worldTake", "UnifiedCarts.Client.dropHeldCart",
}
local CLIENTE = "UnifiedCarts.Client."
local rotas = nil

local function escribir(nivel, fmt, ...) print("[LNC] " .. nivel .. "  " .. string.format(fmt, ...)) end
function LNC.info(fmt, ...) escribir("INFO", fmt, ...) end

local vistos = {}
--- Ejecuta fn sin que un fallo nuestro afecte al juego. Cada fallo se registra una vez y, si es de lo que corre a
-- cada instante, no se repite hasta pasados diez segundos: el juego escribe cada error aunque se capture.
function LNC.intentar(que, fn, ...)
    local ahora = getTimestampMs()
    if vistos[que] and ahora < vistos[que] then return false, nil end
    local ok, a = pcall(fn, ...)
    if ok then return true, a end
    if not vistos[que] then escribir("ERROR", "%s: %s", que, tostring(a)) end
    vistos[que] = ahora + 10000
    return false, nil
end

--- ¿Están las funciones de Unified Carts? Si falta una, el mod se queda quieto y lo dice una vez.
function LNC.listo()
    if rotas == nil then
        rotas = 0
        for _, ruta in ipairs(LNC.CONTRATO) do
            local v = _G
            for paso in string.gmatch(ruta, "[^%.]+") do v = type(v) == "table" and v[paso] or nil end
            -- Lo del cliente no existe en un servidor dedicado.
            if type(v) ~= "function" and not (isServer() and string.find(ruta, CLIENTE, 1, true) == 1) then
                rotas = rotas + 1
                escribir("ERROR", "Unified Carts ya no tiene %s", ruta)
            end
        end
    end
    return rotas == 0
end

local DEFECTO = { TeclaInteractuar = true, EsperaTecla = 350, FrenoTierra = 30, RuidoAndar = 3, RuidoCorrer = 20, SonidoRuedas = true }
LNC.DEFECTO = DEFECTO
function LNC.valor(id)
    local s = SandboxVars and SandboxVars.LosNuestrosCarros
    if s and s[id] ~= nil then return s[id] end
    return DEFECTO[id]
end

-- Los carros -----------------------------------------------------------------------------------------

function LNC.esCarro(item) return item ~= nil and UnifiedCarts.isCart(item) == true end

--- El carro que alguien lleva, en ambas manos o, si es ligero, solo en la izquierda. nil: ninguno.
function LNC.enManos(chr) return UnifiedCarts.heldCart(chr) end

-- Tirar con una mano lo dibuja Unified Carts solo para los jugadores: un superviviente lo lleva siempre con las dos.
local function conLasDos(chr, si)
    if UnifiedCarts.bothHands then UnifiedCarts.bothHands[chr] = si end
end

-- Los que tienen un uso propio (camilla, silla, soldadura, combustible, manguera) no sirven para cargar cosas.
local PROPIOS = { Gurney = true, Wheelchair = true, WeldingCart = true, DrumCart = true, HoseCart = true, HoseReelCart = true }
local MINIMO = 15

--- ¿Sirve para que otro cargue cosas en él?
function LNC.sirve(item)
    local d = LNC.esCarro(item) and UnifiedCarts.getCartData(item)
    if not d or d.noInventory or d.fluidCapacity or (tonumber(d.capacity) or 0) < MINIMO then return false end
    local grupo = string.match(tostring(d.group or item:getFullType()), "([^%.]+)$")
    return not PROPIOS[grupo] and item:getItemContainer() ~= nil
end

--- El objeto del suelo de un carro, si nadie lo usa (enganchado a un animal, con alguien sentado).
function LNC.libre(objeto)
    local it = objeto and instanceof(objeto, "IsoWorldInventoryObject") and objeto:getItem()
    if not LNC.esCarro(it) then return false end
    local H, S = UnifiedCarts.Hitch, UnifiedCarts.Wheelchair
    return not (H and H.isHitchedItem and H.isHitchedItem(it)) and not (S and S.sitterOf and S.sitterOf(objeto))
end

--- El carro del suelo más cercano a (x, y, z) hasta ese radio que cumpla acepta(item, objeto).
function LNC.buscar(x, y, z, radio, acepta)
    local mejor, d2, celda = nil, radio * radio, getCell()
    local cx, cy, r = math.floor(x), math.floor(y), math.ceil(radio)
    for i = cx - r, cx + r do
        for j = cy - r, cy + r do
            local sq = celda:getGridSquare(i, j, math.floor(z))
            local cosas = sq and sq:getWorldObjects()
            for n = 0, (cosas and cosas:size() or 0) - 1 do
                local o = cosas:get(n)
                if LNC.libre(o) then
                    local dx, dy = i + 0.5 - x, j + 0.5 - y
                    local e = dx * dx + dy * dy
                    if e <= d2 and (not acepta or acepta(o:getItem(), o)) then mejor, d2 = o, e end
                end
            end
        end
    end
    return mejor, mejor and math.sqrt(d2) or nil
end

--- ¿Lo alcanza desde donde está, sin una pared en medio?
function LNC.alcanza(chr, objeto)
    local sq = objeto:getSquare()
    return sq ~= nil and ISUnifiedCartTake.withinReach(chr, sq) == true
end

--- Del suelo a las manos de un superviviente, delante del cuerpo si ese carro lo permite. Devuelve el carro si lo lleva.
function LNC.tomar(chr, objeto)
    if not LNC.listo() or not LNC.libre(objeto) or not UnifiedCarts.canHandle(chr) then return nil end
    local it = objeto:getItem()
    conLasDos(chr, true)
    UnifiedCarts.CartMove.toHands(chr, objeto, UnifiedCarts.supportsMode(it, "push") and "push" or nil)
    return LNC.enManos(chr)
end

--- Deja en el suelo el carro que lleva, en las manos o en el inventario, con lo que tenga dentro.
function LNC.soltar(chr, carro)
    carro = carro or LNC.enManos(chr)
    if carro == nil or UnifiedCarts.CartMove.putDown(chr, carro) ~= true then return false end
    conLasDos(chr, nil)
    return true
end

--- Vuelve a dibujarlo según lo lleno que esté y corrige su capacidad.
function LNC.refrescar(carro)
    UnifiedCarts.applyCapacity(carro)
    UnifiedCarts.updateModel(carro)
end

--- Lo que lleva dentro y lo que cabe.
function LNC.carga(carro)
    local c = carro:getItemContainer()
    if not c then return 0, 0 end
    return c:getContentsWeight(), c:getCapacity()
end

return LNC
