-- Unified Carts reducido a lo que usa el mod de carros. El código de LosNuestrosCarros que se prueba es el real.
-- Uso: dofile("carros.lua")(J)

return function(J)
    J.suelo = {} -- { objeto } de los carros que hay en el suelo

    function J.objetosEn(x, y)
        local t = {}
        for _, o in ipairs(J.suelo) do if math.floor(o.x) == x and math.floor(o.y) == y then t[#t + 1] = o end end
        return t
    end

    local function alSuelo(it, x, y)
        local o = { it = it, x = math.floor(x), y = math.floor(y) }
        o.getItem = function() return it end
        o.getSquare = function() return J.casilla(o.x, o.y) end
        J.suelo[#J.suelo + 1] = o
        return o
    end

    --- Un carro en el suelo. tipo: clave de CartTypes.
    function J.carro(x, y, tipo)
        local md, dentro = {}, J.bolsa("cart")
        local it = { es = "InventoryContainer", dentro = dentro }
        dentro.getCapacity = function() return 50 end
        dentro.getContentsWeight = function() return dentro.peso or #dentro.t end
        it.getFullType = function() return tipo or "UC.Shopping" end
        it.getItemContainer = function() return dentro end
        it.getEffectiveCapacity = function() return 50 end
        it.getContentsWeight = dentro.getContentsWeight
        it.getModData, it.hasModData = function() return md end, function() return true end
        return alSuelo(it, x, y), it
    end

    UnifiedCarts = {
        VERSION = "0.95.2", bothHands = {},
        CartTypes = { ["UC.Shopping"] = { group = "Shopping", capacity = 50 }, ["UC.Bolsa"] = { group = "RollerBag", capacity = 30 }, ["UC.Camilla"] = { group = "Gurney", capacity = 80 }, ["UC.Mini"] = { group = "Mini", capacity = 5 } },
        isCart = function(it) return it ~= nil and it.getFullType ~= nil and UnifiedCarts.CartTypes[it:getFullType()] ~= nil end,
        getCartData = function(it) return UnifiedCarts.CartTypes[it:getFullType()] end,
        -- El ligero va solo en la izquierda, salvo a quien se le diga que con las dos.
        isLight = function(it, chr) return it ~= nil and it:getFullType() == "UC.Bolsa" and not UnifiedCarts.bothHands[chr] end,
        heldCart = function(chr)
            local it = chr:getSecondaryHandItem()
            return UnifiedCarts.isCart(it) and (it == chr:getPrimaryHandItem() or UnifiedCarts.isLight(it, chr)) and it or nil
        end,
        canHandle = function() return true end, supportsMode = function() return true end,
        applyCapacity = function() end, updateModel = function(it) it.dibujado = (it.dibujado or 0) + 1 end, floorObject = function() end,
        Speed = { MAX_SLOWDOWN = 0.8, modifierFor = function() return J.freno or 0.9 end, share = function(it) return it:getContentsWeight() / 50 end },
        CartMove = {
            toHands = function(chr, o, modo)
                for i = #J.suelo, 1, -1 do if J.suelo[i] == o then table.remove(J.suelo, i) end end
                chr:getInventory():AddItem(o.it)
                o.it.modo = modo
                if not UnifiedCarts.isLight(o.it, chr) then chr:setPrimaryHandItem(o.it) end chr:setSecondaryHandItem(o.it)
            end,
            putDown = function(chr, it)
                if chr:getVehicle() then return false end
                if chr:getPrimaryHandItem() == it then chr:setPrimaryHandItem(nil) end
                if chr:getSecondaryHandItem() == it then chr:setSecondaryHandItem(nil) end
                chr:getInventory():Remove(it)
                alSuelo(it, chr:getX(), chr:getY())
                return true
            end,
        },
        Client = {
            worldTake = function(chr, o, modo) J.llamadas[#J.llamadas + 1] = { "toma", modo } UnifiedCarts.CartMove.toHands(chr, o, modo) end,
            dropHeldCart = function(chr, it) J.llamadas[#J.llamadas + 1] = { "deja" } return UnifiedCarts.CartMove.putDown(chr, it) end,
        },
    }
    ISUnifiedCartTake = { withinReach = function(chr, sq) return not J.pared and math.abs(chr:getX() - sq:getX() - 0.5) <= 1.6 and math.abs(chr:getY() - sq:getY() - 0.5) <= 1.6 end }
    ISTransferAction = { transferItem = function(_, _, it, de, a) de:Remove(it) a:AddItem(it) end }

    --- Lo que hace falta para llevar algo en las manos y moverse.
    function J.conManos(c)
        c.getPrimaryHandItem, c.getSecondaryHandItem = function(yo) return yo.mano end, function(yo) return yo.otra end
        c.setPrimaryHandItem, c.setSecondaryHandItem = function(yo, it) yo.mano = it end, function(yo, it) yo.otra = it end
        c.isEquipped = function(yo, it) return it == yo.mano or it == yo.otra end
        c.getCurrentSquare = function(yo) return J.casilla(math.floor(yo:getX()), math.floor(yo:getY())) end
        c.isRunning, c.isSprinting = function(yo) return yo.corre == true end, function(yo) return yo.esprinta == true end
        c.getEmitter = function() return { playSound = function(_, s) J.llamadas[#J.llamadas + 1] = { "suena", s } return 1 end, setVolume = function() end } end
        return c
    end
end
