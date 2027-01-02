-- Reunir lo que hace falta: la cola del juego con sitios de verdad, tres cajas de la base y una obra.
return function(J)
local raiz = arg[1]
local M = {}

function M.mods() end

function M.pruebas(P)
    local prueba, igual = P.prueba, P.igual
    local antes, cola, hechos, al, inv, cajas, donde, mesa, suelo

    local casillas = {}
    local function sq(x, y)
        local k = x .. "," .. y
        casillas[k] = casillas[k] or { getX = function() return x end, getY = function() return y end, getZ = function() return 0 end, canReachTo = function() return true end, k = k,
            DistToProper = function(_, o) return math.max(math.abs(x - o.getX()), math.abs(y - o.getY())) end }
        return casillas[k]
    end
    local function lista(t) local l = J.lista(t) l.add = function(_, v) t[#t + 1] = v end l.contains = function(_, v) for _, x in ipairs(t) do if x == v then return true end end return false end l.t = t return l end
    local function cosa(n, peso) local it = { es = "InventoryItem", n = n } it.getUnequippedWeight = function() return peso or 1 end it.getContainer = function() return it.caja end return it end
    local function caja(x, y, ...) local c = J.bolsa("crate", ...) local s = sq(x, y) c.sq = s local o = { es = "IsoObject", getSquare = function() return s end } c.getParent = function() return o end c.obj = o c.isInCharacterInventory = function() return false end return c end
    local function pesa() local n = 0 for _, it in ipairs(inv.t) do n = n + it.getUnequippedWeight() end return n end
    -- Hace lo que haya en la cola como el juego: para mover algo hay que estar al lado.
    local function trabaja(hasta)
        local n = 0
        while cola[1] and (not hasta or n < hasta) do
            n = n + 1 assert(n < 80, "cola sin fin")
            local a = table.remove(cola, 1)
            if a.location then donde = a.location hechos[#hechos + 1] = "va " .. donde.k
            elseif a.Type == "ISInventoryTransferAction" then
                for _, c in ipairs({ a.srcContainer, a.destContainer }) do if c.sq then assert(c.sq:DistToProper(donde) <= 1, "mueve sin estar al lado") end end
                assert(a.item.caja == a.srcContainer, "no estaba ahí") a.srcContainer:Remove(a.item) a.destContainer:AddItem(a.item) hechos[#hechos + 1] = (a.destContainer == inv and "toma " or a.destContainer == suelo and "suelta " or "guarda ") .. a.item.n
            else if a.haz then a.haz() end hechos[#hechos + 1] = a.que end
        end
    end
    local function vive(pasos) for _ = 1, pasos or 60 do J.reloj = J.reloj + 200 al.paso() trabaja() end end
    local function hizo() return table.concat(hechos, " | ") end
    local function receta(cosas, conMesa) return { Type = "ISHandcraftAction", character = J.jugador, items = lista(cosas), containers = lista({}), isoObject = conMesa and mesa or nil, craftBench = conMesa and {} or nil, craftRecipe = { isAnySurfaceCraft = function() return false end }, que = "fabrica",
        haz = function() for _, it in ipairs(cosas) do assert(it.caja == inv or it.caja.sq:DistToProper(donde) <= 1, "fabrica sin tenerlo") end if conMesa then assert(mesa.getSquare():DistToProper(donde) <= 1, "fabrica lejos de la mesa") end end } end

    local function empieza()
        P.base() local L = P.L()
        cola, hechos, donde, J.anda = {}, {}, sq(5, 5), false
        inv = J.bolsa("none") inv.isInCharacterInventory = function() return true end inv.getCapacityWeight = pesa inv.hasRoomFor = function(_, _, que) return pesa() + (type(que) == "number" and que or que.getUnequippedWeight()) <= 12 end
        suelo = J.bolsa("floor") suelo.isInCharacterInventory = function() return false end
        mesa = { getSquare = function() return sq(2, 2) end }
        cajas = { caja(15, 5), caja(5, 15), caja(18, 18) }
        antes = { yo = {} }
        for _, k in ipairs({ "ISInventoryPaneContextMenu", "ISTimedActionQueue", "luautils", "ISEntityUI", "ISBuildIsoEntity", "ISBuildMenu", "ISWalkToTimedAction", "ISInventoryTransferUtil", "AdjacentFreeTileFinder", "ISInventoryPage", "getCell", "NC_HandCraftPanel", "ISBaseEntityWindow", "HaloTextHelper" }) do antes[k] = rawget(_G, k) or false end
        antes.st = { L.Storage.containers, L.Storage.looseBoxes, L.Storage.marks, L.Storage.coldPlaces, L.Auto.isNearBase, L.Storage.boxOfMark }
        local function pj(k, v) antes.yo[k] = J.jugador[k] or false J.jugador[k] = function() return v() end end
        pj("getInventory", function() return inv end) pj("getCurrentSquare", function() return donde end) pj("getVehicle", function() end) pj("isPlayerMoving", function() return J.anda end) pj("isBuildCheat", function() return false end) pj("getMaxWeight", function() return 8 end)
        L.Auto.isNearBase = function() return J.lejos ~= true end
        L.Storage.containers = function() return { { c = cajas[1], obj = cajas[1].obj, sq = cajas[1].sq } } end L.Storage.coldPlaces = function() return {} end
        L.Storage.looseBoxes = function() return { { c = cajas[2], obj = cajas[2].obj, sq = cajas[2].sq } } end
        L.Storage.marks = function() return { a = { private = true, x = 18, y = 18 } } end L.Storage.boxOfMark = function() return cajas[3].obj, cajas[3], cajas[3].sq end
        _G.HaloTextHelper = { addGoodText = function(_, t) hechos[#hechos + 1] = "dice" J.dicho = t end, addBadText = function(_, t) J.dicho = t end }
        _G.ISInventoryPaneContextMenu = { getContainers = function() return lista({ inv }) end }
        _G.ISTimedActionQueue = { getTimedActionQueue = function() return { queue = cola } end, isPlayerDoingAction = function() return false end, clear = function() while cola[1] do table.remove(cola) end end, add = function(a) cola[#cola + 1] = a end }
        _G.luautils = { walkToContainer = function(c) ISTimedActionQueue.clear() cola[1] = { location = c.sq } return true end }
        _G.ISEntityUI = { WalkToEntity = function() hechos[#hechos + 1] = "a la mesa" return true end }
        _G.ISBuildMenu, _G.ISBuildIsoEntity = {}, { tryBuild = function() cola[#cola + 1] = { que = "construye", haz = function() while inv.t[1] do local it = inv.t[1] inv:Remove(it) it.caja = nil end end } end }
        _G.ISWalkToTimedAction = { new = function(_, j, s) assert(j == J.jugador) return { location = s } end }
        _G.ISInventoryTransferUtil = { newInventoryTransferAction = function(j, it, de, a) assert(it and de and a) return { Type = "ISInventoryTransferAction", character = j, item = it, srcContainer = de, destContainer = a } end }
        _G.AdjacentFreeTileFinder = { Find = function(s) if J.tapiado == s then return nil end return s end } _G.ISInventoryPage = { GetFloorContainer = function() return suelo end }
        _G.getCell = function() return { setDrag = function() J.cursor = nil end, getDrag = function() return J.cursor end, getGridSquare = function(_, x, y) return sq(x, y) end } end
        _G.NC_HandCraftPanel = { updateContainers = function() return ISInventoryPaneContextMenu.getContainers(J.jugador) end, update = function() error("ventana rota", 0) end, needUpdate = function() return true end, prerender = function() end }
        _G.ISBaseEntityWindow = { shouldAutoClose = function() return true end }
        local P2 = LN.Puente.Alcance J.reloj = J.reloj + 10000 LN.Puente.Yo.empezar()
        J.cargar(raiz .. "/server/LosNuestros/LN_PuenteAlcance.lua") al = LN.Puente.Alcance antes.al = P2 al.empezar()
    end
    local function acaba()
        local L = P.L() local st = L.Storage LN.Puente.Yo.empezar()
        st.containers, st.looseBoxes, st.marks, st.coldPlaces, L.Auto.isNearBase, st.boxOfMark = antes.st[1], antes.st[2], antes.st[3], antes.st[4], antes.st[5], antes.st[6]
        for k, v in pairs(antes.yo) do J.jugador[k] = v or nil end
        for k, v in pairs(antes) do if k ~= "yo" and k ~= "st" and k ~= "al" then _G[k] = v or nil end end
        LN.Puente.Alcance, J.lejos, J.anda, J.tapiado, J.cursor = antes.al, nil, nil, nil, nil
        LN.Config.fijar("ReunirCosas", true) LN.Config.fijar("DevolverCosas", true) P.fueraBase()
    end

    prueba("alcance: las ventanas ven los almacenes de la base, lo demás no", function()
        empieza() igual(#NC_HandCraftPanel.updateContainers().t, 4, "lo suyo, lo principal, lo suelto y lo privado del jugador")
        igual(#ISInventoryPaneContextMenu.getContainers(J.jugador).t, 1, "fuera de esas ventanas, lo de siempre")
        pcall(NC_HandCraftPanel.update) igual(#ISInventoryPaneContextMenu.getContainers(J.jugador).t, 4, "una ventana que falla lo deja abierto") al.paso() igual(#ISInventoryPaneContextMenu.getContainers(J.jugador).t, 1, "y el repaso lo cierra")
        J.lejos = true igual(#NC_HandCraftPanel.updateContainers().t, 1, "fuera de la base") J.lejos = nil LN.Config.fijar("ReunirCosas", false) igual(#NC_HandCraftPanel.updateContainers().t, 1, "apagado") acaba()
    end)

    prueba("alcance: fabrica yendo a dos cajas, vuelve a la mesa y devuelve lo que sobra", function()
        empieza() local sierra, tabla = cosa("sierra"), cosa("tabla") cajas[1]:AddItem(sierra) cajas[2]:AddItem(tabla) NC_HandCraftPanel.updateContainers()
        ISTimedActionQueue.add(receta({ sierra, tabla }, true)) igual(NC_HandCraftPanel.needUpdate(), false, "no refresca a medias") igual(ISBaseEntityWindow.shouldAutoClose({ player = J.jugador, entity = {}, wasEntityRemoved = function() return false end }), false, "ni se cierra")
        trabaja() igual(hizo(), "dice | va 15,5 | toma sierra | va 5,15 | toma tabla | va 2,2 | fabrica") inv:Remove(tabla) tabla.caja = nil
        NC_HandCraftPanel.prerender() hechos = {} vive(10) igual(hizo(), "", "con la ventana abierta espera") vive(60) igual(hizo(), "va 15,5 | guarda sierra") igual(al.deViaje(), false) igual(NC_HandCraftPanel.needUpdate(), true) acaba()
    end)

    prueba("alcance: un lote no pide dos veces lo mismo", function()
        empieza() local sierra, a, b = cosa("sierra"), cosa("a"), cosa("b") for _, it in ipairs({ sierra, a, b }) do cajas[1]:AddItem(it) end NC_HandCraftPanel.updateContainers() LN.Config.fijar("DevolverCosas", false)
        ISTimedActionQueue.add(receta({ sierra, a })) ISTimedActionQueue.add(receta({ sierra, b })) trabaja() igual(hizo(), "dice | va 15,5 | toma sierra | toma a | fabrica | fabrica", "lo que queda al lado se toma de ahí") hechos = {} vive(60) igual(hizo(), "", "sin devolver si no quieres") acaba()
    end)

    prueba("alcance: mover dos cosas de sitios distintos no borra la cola", function()
        empieza() local a, b = cosa("a"), cosa("b") cajas[1]:AddItem(a) cajas[2]:AddItem(b) NC_HandCraftPanel.updateContainers()
        for _, it in ipairs({ a, b }) do assert(luautils.walkToContainer(it.caja, 0)) ISTimedActionQueue.add(ISInventoryTransferUtil.newInventoryTransferAction(J.jugador, it, it.caja, inv)) end
        trabaja() igual(hizo(), "va 15,5 | toma a | va 5,15 | toma b") acaba()
    end)

    local function obra(cosas, lista2) local l = { getRecipe = function() return "muro" end, getRecipeData = function() return { getAllInputItems = function() return lista(cosas) end } end, setContainers = function() end, canPerformCurrentRecipe = function() return J.falta ~= true end } J.cursor = {} return setmetatable({ character = J.jugador, buildPanelLogic = l }, { __index = ISBuildIsoEntity }), lista2 end

    prueba("alcance: una obra pesada se hace en viajes", function()
        empieza() local t = {} for i = 1, 4 do t[i] = cosa("t" .. i, 5) cajas[1]:AddItem(t[i]) end NC_HandCraftPanel.updateContainers()
        local o = obra(t) o:tryBuild(8, 8, 0) igual(J.cursor, nil, "quita el fantasma") igual(al.deViaje(), true) vive(20)
        igual(hizo(), "dice | va 15,5 | toma t1 | toma t2 | va 8,8 | suelta t1 | suelta t2 | va 15,5 | toma t3 | toma t4 | construye") igual(al.deViaje(), false) acaba()
    end)

    prueba("alcance: la obra se deja si lo mueves, si no llega o si falta algo", function()
        empieza() local t = { cosa("a"), cosa("b") } cajas[1]:AddItem(t[1]) cajas[2]:AddItem(t[2]) NC_HandCraftPanel.updateContainers()
        local o = obra(t) o:tryBuild(8, 8, 0) al.paso() trabaja(2) ISTimedActionQueue.clear() al.paso() igual(al.deViaje(), false) igual(J.dicho, LN.T("Alcance_Corte"))
        J.tapiado = cajas[2].sq o:tryBuild(8, 8, 0) vive(5) igual(al.deViaje(), false) igual(J.dicho, LN.T("Alcance_Peso"))
        J.tapiado, J.falta = nil, true o:tryBuild(8, 8, 0) vive(5) igual(J.dicho, LN.T("Alcance_Falta")) J.falta = nil igual(hizo():find("construye"), nil)
        o:tryBuild(8, 8, 0) trabaja() assert(hizo():find("construye"), "con todo encima, como siempre") acaba()
    end)
end

return M
end
