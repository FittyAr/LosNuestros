-- Pruebas de cortar con soplete un vehículo entero y el elevador de un taller, y de los iconos de los menús.
return function(J)
local M = {}

function M.pruebas(P)
    local prueba, igual, L = P.prueba, P.igual, P.L
    local antes, hechas, suelo, usos = nil, nil, nil, nil

    local function soplete(n) usos = n return { getType = function() return "BlowTorch" end, hasTag = function() return false end, getCurrentUses = function() return usos end, setJobDelta = function() end, setJobType = function() end } end
    local function empieza(cosas)
        P.base() hechas, suelo = {}, {} antes = { ISRemoveBurntVehicle, ISWorldObjectContextMenu, ISInventoryPaneContextMenu, luautils, J.casilla, getCell, ISTimedActionQueue.add, J.jugador.getInventory, J.coches, ISModalDialog, ISBaseTimedAction.new, ZombRandFloat, ItemTag, J.jugador.getPrimaryHandItem }
        J.coches = {} ItemTag = setmetatable({ BLOW_TORCH = "soplete", WELDING_MASK = "mascara" }, { __index = ItemTag }) ZombRandFloat, ISBaseTimedAction.new = function(a) return a end, function(clase, quien) return setmetatable({ character = quien }, { __index = clase }) end
        -- La acción del juego: lo que usa la nuestra.
        ISRemoveBurntVehicle = setmetatable({}, { __index = ISBaseTimedAction }) function ISRemoveBurntVehicle:derive() return setmetatable({}, { __index = self }) end function ISRemoveBurntVehicle:getDuration() return 800 end function ISRemoveBurntVehicle:complete() self.vehicle:getSquare():AddWorldInventoryItem("ScrapMetal", 0, 0, 0) usos = usos - 10 self.vehicle:permanentlyRemove() return true end
        local mano = nil ISWorldObjectContextMenu = { addToolTip = function() return {} end, equip = function(_, _, vale) for _, it in ipairs(cosas) do if vale(it) then mano = it end end end } ISInventoryPaneContextMenu = { wearItem = function(it) hechas.puesta = it end }
        luautils = { walkAdj = function(_, sq) hechas.va = sq return sq ~= nil and hechas.lejos ~= true end } J.jugador.getPrimaryHandItem = function() return mano end
        J.jugador.getInventory = function() return { containsEvalRecurse = function(_, f) for _, it in ipairs(cosas) do if f(it) then return true end end return false end, getFirstEvalRecurse = function(_, f) for _, it in ipairs(cosas) do if f(it) then return it end end end, getBestEvalRecurse = function(_, f) for _, it in ipairs(cosas) do if f(it) then return it end end end } end
        ISTimedActionQueue.add = function(a) hechas[#hechas + 1] = a end
        ISModalDialog = { new = function(_, x, y, w, h, texto, _, _, fn) local v = ISPanel:new(x, y, w, h) v.texto, v.pulsa = texto, function(que) fn(nil, { internal = que }) end function v:destroy() self.visible = false end hechas.pregunta = v return v end }
    end
    local function acaba() ISRemoveBurntVehicle, ISWorldObjectContextMenu, ISInventoryPaneContextMenu, luautils, J.casilla, getCell, ISTimedActionQueue.add, J.jugador.getInventory, J.coches, ISModalDialog, ISBaseTimedAction.new, ZombRandFloat, ItemTag, J.jugador.getPrimaryHandItem = unpack(antes, 1, 14) J.apuntado = nil P.fueraBase() end
    local mascara = { getType = function() return "WeldingMask" end, hasTag = function() return false end }
    local function busca(m, texto) for _, o in ipairs(m.opciones) do if o.nombre == texto then return o end end end

    prueba("desguace: un vehiculo entero, con lo guardado a salvo", function()
        empieza({ mascara, soplete(25) }) local v = J.coche(7, 10) local sq = { AddWorldInventoryItem = function(_, it) suelo[#suelo + 1] = it end } v.getSquare = function() return sq end
        local lata, bolsa = { "lata" }, J.bolsa("TruckBed") bolsa:AddItem(lata) bolsa:AddItem({ "venda" }) v:getPartById("TruckBed").getItemContainer = function() return bolsa end
        local function opcion() local t = {} LN.UI.MenuDesguace.coche(t, v) return t[1] end
        J.apuntado = v local viejo, m = getTextOrNull, J.menu() getTextOrNull = function(k) return k == "ContextMenu_RemoveVehicle" and "Desmantelar" or viejo(k) end m:addOption("Desmantelar") J.emitir("OnFillWorldObjectContextMenu", 0, m, {}, false) getTextOrNull = viejo igual(#m.opciones, 0, "la que no hace nada se quita")
        local function elige() local o = opcion() o.fn(o.d) end LN.Canal.pedir("marcarvehiculo", { clave = "1007:Base.Van", uso = "grupo" }) igual(opcion().motivo, nil)
        elige() igual(#hechas, 0, "si es de los tuyos, pregunta antes") local q = hechas.pregunta q.pulsa("NO") igual(#hechas, 0) igual(q:isKeyConsumed(Keyboard.KEY_ESCAPE), true) q.pulsa("YES") igual(#hechas, 1) hechas[1], hechas.pregunta, hechas.puesta = nil, nil, nil
        LN.Canal.pedir("marcarvehiculo", { clave = "1007:Base.Van" }) elige() igual(hechas.pregunta, nil, "sin marcar, sin preguntar")
        igual(#hechas, 1) igual(hechas.puesta, mascara) local a = hechas[1] igual(a.maxTime, 800) igual(a:isValid(), true)
        v.isEngineRunning = function() return true end igual(a:isValid(), false, "si lo arrancan, no") assert(opcion().motivo) v.isEngineRunning = function() return false end
        v.asientos[1] = {} igual(LN.Canal.pedir("desguazar", { id = 7 }).motivo, "genteDentro") v.asientos[1] = nil v.datos.remolca = {} igual(LN.Canal.pedir("desguace", { id = 7 }).motivo, "remolca") v.datos.remolca = nil
        igual(a:complete(), true) igual(#suelo, 3) igual(suelo[1], lata) igual(#bolsa.t, 0) igual(#J.coches, 0) igual(LN.Canal.pedir("desguace", { id = 7 }), nil) igual(LN.Canal.pedir("desguazar", { id = 7 }).motivo, "sinCoche")
        -- Los quemados son del juego y los del grupo no se tocan sin querer.
        local quemado = J.coche(8, 10) quemado.getScript = function() return { getName = function() return "VanBurnt" end } end igual(LN.Canal.pedir("desguace", { id = 8 }), nil) v = J.coche(9, 10) v.getSquare = function() return sq end usos = 25
        LN.Canal.pedir("marcarvehiculo", { clave = "1009:Base.Van", uso = "grupo" }) igual(LN.Canal.pedir("desguazar", { id = 9 }).motivo, "cocheMarcado", "sin confirmar, no") LN.Canal.pedir("marcarvehiculo", { clave = "1009:Base.Van" }) usos = 9 igual(LN.Canal.pedir("desguazar", { id = 9 }).motivo, "sinSoplete") usos = 25 hechas.lejos = true igual(LN.Canal.pedir("desguazar", { id = 9 }).motivo, "sinCamino")
        acaba()
    end)

    prueba("desguace: el elevador de un taller", function()
        empieza({ mascara, soplete(25) }) local B = "location_business_machinery_01_" local casillas = {}
        -- Dos elevadores pegados y, al lado, el rodillo de un lavadero.
        local function pon(x, y, pie, placa) local objetos = {} local function objeto(nombre, pegadas) local t = pegadas or {} return { getSpriteName = function() return nombre end, getAttachedAnimSprite = function() return pegadas and J.lista(t) or nil end, RemoveAttachedAnim = function(_, i) table.remove(t, i + 1) end, t = t } end
            objetos[1] = objeto("suelo", placa and { { getName = function() return "mancha" end }, { getName = function() return B .. placa end } } or nil) objetos[2] = objeto(B .. pie) local sq = { objetos = objetos, getX = function() return x end, getY = function() return y end, getZ = function() return 0 end, getObjects = function() return J.lista(objetos) end, AddWorldInventoryItem = function(_, it) suelo[#suelo + 1] = it end, RecalcProperties = function() end, RecalcAllWithNeighbours = function() end }
            sq.transmitRemoveItemFromSquare = function(_, o) for i, q in ipairs(objetos) do if q == o then table.remove(objetos, i) end end end casillas[x .. "," .. y] = sq end
        for i = 0, 2 do pon(5, 10 - i, i, i + 3) pon(6, 10 - i, i, i + 3) end pon(4, 9, 6) getCell = function() return { getGridSquare = function(_, x, y) return casillas[x .. "," .. y] end } end
        local m = J.menu() LN.UI.MenuDesguace.elevador(m, casillas["4,9"]) igual(#m.opciones, 0, "un rodillo no es un elevador") LN.UI.MenuDesguace.elevador(m, casillas["5,9"]) igual(#m.opciones, 1) assert(string.find(m.opciones[1].iconTexture.ruta, "desguace", 1, true)) m.opciones[1].elegir() igual(#hechas, 1) local a = hechas[1] igual(a:isValid(), true) igual(a:complete(), true)
        for i = 8, 10 do igual(#casillas["5," .. i].objetos, 1, "la columna") igual(#casillas["5," .. i].objetos[1].t, 1, "la placa; la mancha se queda") igual(#casillas["6," .. i].objetos, 2, "el de al lado sigue") end igual(#casillas["4,9"].objetos, 2) igual(#suelo, 1) igual(a:isValid(), false, "ya no esta") igual(LN.Canal.pedir("desguace", { x = 5, y = 9, z = 0 }), nil) acaba()
    end)
end

return M
end
