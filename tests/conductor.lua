-- Tu personaje conduce solo hasta la base.
return function(J)
local M = {}

function M.pruebas(P)
    local prueba, igual, llamadas = P.prueba, P.igual, P.llamadas
    local L, v, cola, teclas, ahora, volante, antes, YO

    local function pasa(ms) J.reloj = J.reloj + (ms or 100) LN.Puente.pasoGuias(J.reloj) LN.Conductor.paso(J.reloj) end
    local function pide(que) return LN.Canal.pedir("conducir", { id = 7, que = que }) end
    local function conductor() for id in pairs(volante) do return id end end
    --- Lo que diría el menú.
    local function menu()
        local m = J.menu() J.emitir("OnFillWorldObjectContextMenu", 0, m, {}, false)
        for _, o in ipairs(m.opciones) do if o.nombre == LN.T("Conductor_Ir") or o.nombre == LN.T("Conductor_Parar") then return o end end
    end

    local function empieza(datos)
        P.base() P.fueraBase() L = P.L() L.base = true cola, teclas, volante, J.coches = {}, {}, {}, {} v = J.coche(7, 10, datos) J.apuntado = v
        antes = { cola = ISTimedActionQueue, menu = ISVehicleMenu, tecla = isKeyDown, drive = L.Drive, j = {}, mundo = getWorld, ancla = L.Auto.baseAnchor, cerca = L.Auto.isNearBase }
        for k, f in pairs({ getVehicle = function() return J.enCoche end,
            getInventory = function() return { haveThisKeyId = function() return J.conLlave end } end }) do antes.j[k] = J.jugador[k] or false J.jugador[k] = f end
        ISTimedActionQueue = { getTimedActionQueue = function() return { queue = cola } end, clear = function() cola = {} end, add = function() end }
        ISVehicleMenu = { onEnter = function(_, c, a) cola = { { Type = "ISEnterVehicle" } } J.sube = { c, a } end, onSwitchSeat = function(_, a) cola = { {} } J.cambia = a end }
        isKeyDown = function(k) return teclas[k] == true end
        L.Drive = {
            takeWheel = function(id, c, o) volante[id] = { c = c, o = o } return true end, isDriver = function(id) return volante[id] ~= nil end, endNow = function(id) volante[id] = nil return true end,
            go = function(id, x, y) volante[id].x, volante[id].y = x, y volante[id].veces = (volante[id].veces or 0) + 1 return true end,
            driverOf = function(c) for id, d in pairs(volante) do if d.c == c then return id end end end,
        }
        local sin = { size = function() return 0 end } getWorld = function() return { getMetaGrid = function() return { getZonesIntersecting = function() return sin end } end } end
        L.Auto.baseAnchor, L.Auto.isNearBase = function() return { x = 1000, y = 0, z = 0 } end, function(x) return x > 980 end
        for _, r in pairs(L.fichas) do r.order = { kind = "stay" } end
        LN.Conductor.empezar() J.llamadas = {}
    end
    local function sienta() cola = {} v.asientos[0], J.enCoche = J.jugador, v end
    local function acaba(ok, motivo) local id = conductor() local o = volante[id].o volante[id] = nil o.onDone(id, ok, motivo) end
    local function fin()
        LN.Conductor.parar() L.Auto.baseAnchor, L.Auto.isNearBase = antes.ancla, antes.cerca ISTimedActionQueue, ISVehicleMenu, isKeyDown, L.Drive, getWorld = antes.cola, antes.menu, antes.tecla, antes.drive, antes.mundo
        for k, f in pairs(antes.j) do J.jugador[k] = f or nil end J.enCoche, J.conLlave, J.apuntado, J.coches, J.sube, J.cambia = nil, nil, nil, {}, nil, nil P.fueraBase()
    end

    prueba("conducir solo: sube, espera a los tuyos y llega", function()
        empieza() local o = menu() assert(not o.notAvailable) o.elegir() igual(J.sube[1], v) igual(J.sube[2], 0) pasa() pasa(2000) igual(conductor(), nil, "todavia no ha subido")
        sienta() L.fichas[1].order = { kind = "follow" } L.Bodies.byId[1].getVehicle = function() end pasa() for _ = 1, 4 do pasa() end igual(conductor(), nil, "espera a quien le sigue")
        L.fichas[1].order = { kind = "stay" } pasa() local id = conductor() assert(id) igual(volante[id].o.kmh, 50) igual(L.Bodies.byId[id], J.jugador, "LOS lo encuentra")
        for k in pairs(L.Bodies.byId) do assert(k ~= id, "nadie mas lo ve") end
        igual(volante[id].x, 120, "por tramos") v.x = 80 pasa(2000) igual(volante[id].x, 190) v.x = 170 pasa(2000) igual(volante[id].x, 280) igual(pide().conduciendo, true) igual(menu().nombre, LN.T("Conductor_Parar"))
        v.x = 990 acaba(true, "there") igual(L.Bodies.byId[id], nil) igual(pide(), nil, "ya esta en la base") fin()
    end)

    prueba("conducir solo: cualquier mando te lo devuelve", function()
        empieza() pide("ir") sienta() teclas[KeybindId.FORWARD] = true for _ = 1, 5 do pasa() end igual(conductor(), nil, "no lo cede con una tecla pulsada") teclas = {} for _ = 1, 3 do pasa() end assert(conductor())
        teclas[KeybindId.BRAKE] = true pasa() igual(conductor(), nil) igual(pide().conduciendo, nil) teclas = {}
        pide("ir") for _ = 1, 4 do pasa() end assert(conductor()) cola = { { Type = "ISExitVehicle" } } pasa() igual(conductor(), nil, "bajarse") cola = {}
        pide("ir") for _ = 1, 4 do pasa() end cola = { { Type = "ISEatFoodAction" } } pasa() assert(conductor(), "comer no lo para") cola = {} v.litros = 0 pasa() igual(conductor(), nil, "sin gasolina") v.litros = 20
        pide("ir") for _ = 1, 4 do pasa() end menu().elegir() igual(conductor(), nil, "desde el menu") fin()
    end)

    prueba("conducir solo: no llega", function()
        empieza() pide("ir") cola = {} pasa(2000) igual(LN.Conductor.parar(), false, "no pudo subir")
        pide("ir") sienta() for _ = 1, 4 do pasa() end acaba(true, "there") for _ = 1, 4 do pasa() end assert(conductor(), "acabo un tramo: sigue") acaba(false, "gave up") for _ = 1, 4 do pasa() end igual(conductor(), nil) igual(LN.Conductor.parar(), false) fin()
    end)

    prueba("conducir solo: por que no se puede", function()
        local function motivo(datos, algo) empieza(datos) if algo then algo() end local r = pide("ir") igual(r.ok, false) if not J.enCoche then igual(menu().notAvailable, true) end fin() assert(LN.T("Motivo_" .. r.motivo) ~= "Motivo_" .. r.motivo) return r.motivo end
        igual(motivo({ roto = true }), "noArranca") igual(motivo({ sinLlave = true }), "sinLlaveTuya") igual(motivo({ litros = 0.5 }), "sinGasolinaIda") igual(motivo({ techo = 0 }), "volcado")
        igual(motivo(nil, function() v.asientos[0] = {} end), "ocupado") igual(motivo(nil, function() v.x = 90 end), "cocheLejosTuyo") igual(motivo(nil, function() J.enCoche = J.coche(8, 5) end), "enOtroCoche")
        empieza({ sinLlave = true }) J.conLlave = true igual(pide("ir").ok, true) fin()
        empieza() J.enCoche = v pide("ir") igual(J.cambia, 0, "de pasajero al volante") fin()
        empieza() v.x = 995 igual(menu(), nil, "en la base no viene a cuento") fin()
    end)
end

return M
end
