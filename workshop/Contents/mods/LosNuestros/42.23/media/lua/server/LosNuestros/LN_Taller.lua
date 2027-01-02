-- El taller de tu personaje: entrenar mecánica con un vehículo marcado y pasar sus piezas buenas a otro. Reúne él mismo las
-- herramientas y al acabar las guarda. De desmontar y montar para aprender se encarga Better Auto Mechanics (BAM), si está.
--   faena = { tipo = "entrenar", v, empezado } o { tipo = "repuestos", v, lista, n, puestas, intentos, pieza }

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Vehiculos"
require "LosNuestros/LN_PuenteTaller"
require "LosNuestros/LN_PuenteAlcance"

local Taller = {}
LN.Taller = Taller
local P, Alcance = LN.Puente.Taller, LN.Puente.Alcance
local Yo = LN.Puente.Yo

local MAXIMO = 10
local HORAS = 12          -- Entre dos entrenamientos por su cuenta: el juego da experiencia por cada pieza una vez al día.
local INTENTOS = 3        -- Quitar o poner una pieza puede salir mal.
local faena, ultimo = nil, nil

local function bam()
    local B = rawget(_G, "BAM")
    return B and type(B.StartMechanicsTraining) == "function" and type(B.CanGainXP) == "function" and type(B.StopMechanicsWork) == "function" and B or nil
end

local function decir(j, mal, clave, ...)
    if mal then HaloTextHelper.addBadText(j, LN.T(clave, ...)) else HaloTextHelper.addGoodText(j, LN.T(clave, ...)) end
end

--- Si está con algo del taller.
function Taller.enFaena() return faena ~= nil end
Alcance.retener = Taller.enFaena

-- Lo que falta traer para unas herramientas: añade a cosas; false si alguna no está en ninguna parte.
local function buscar(j, piden, cosas)
    local nuevas = {}
    for _, n in ipairs(piden) do
        local ya = P.encima(j, n.vale) ~= nil
        for _, lista in ipairs({ cosas, nuevas }) do for _, it in ipairs(lista) do ya = ya or n.vale(it) end end
        if not ya then
            local it = Alcance.encontrar(j, n.vale)
            if not it then return false end
            nuevas[#nuevas + 1] = it
        end
    end
    for _, it in ipairs(nuevas) do cosas[#cosas + 1] = it end
    return true
end

-- Lo que hay que traer para entrenar en un vehículo, o nil y por qué no.
local function paraEntrenar(j, v)
    local B, cosas, aprende, puede = bam(), {}, false, false
    if not B then return nil, "sinModTaller" end
    for i = 0, v:getPartCount() - 1 do
        local p = v:getPartByIndex(i)
        if p:getInventoryItem() and p:getItemType() and not p:getItemType():isEmpty() and B.CanGainXP(j, v, p, 1) then
            local kv, tapa = P.permite(j, v, p, "uninstall")
            if kv or tapa then
                aprende = true
                local piden = P.herramientas(p, p:getTable("uninstall"))
                if p:getTable("install") then P.herramientas(p, p:getTable("install"), piden) end
                if buscar(j, piden, cosas) then puede = true end
            end
        end
    end
    if not aprende then return nil, "nadaQueAprender" end
    if not puede then return nil, "sinHerramientas" end
    return cosas
end

local function parar(j)
    local B = bam()
    if faena and faena.empezado and B and B.IsCurrentlyTraining then B.StopMechanicsWork(j) end
    faena = nil
end

function Taller.parar(j)
    if not faena then return false end
    ISTimedActionQueue.clear(j)
    parar(j)
    return true
end

local function empezar(j, nueva, cosas)
    faena = nueva
    if #cosas > 0 then
        decir(j, false, "Taller_Herramientas")
        Alcance.reunir(j, cosas)
    end
    return true
end

--- Entrena con ese vehículo. Devuelve si empieza y, si no, por qué.
function Taller.entrenar(j, v)
    local cosas, porque = paraEntrenar(j, v)
    if not cosas then return false, porque end
    ultimo = getGameTime():getWorldAgeHours()
    return empezar(j, { tipo = "entrenar", v = v }, cosas)
end

--- Por su cuenta: con el primero de los marcados que aún le enseñe algo.
function Taller.porSuCuenta(j)
    for _, v in ipairs(P.coches()) do if Taller.entrenar(j, v) then return Yo.firmar(j) or true end end
    ultimo = getGameTime():getWorldAgeHours()
    return false
end

--- Si le toca entrenar. Se pregunta a menudo: primero lo barato.
function Taller.toca(j)
    return bam() ~= nil and LN.Puente.tiene("taller") and (not ultimo or getGameTime():getWorldAgeHours() - ultimo >= HORAS)
        and j:getPerkLevel(Perks.Mechanics) < MAXIMO and #P.coches() > 0
end

--- Pasa a ese vehículo las piezas de los marcados que lo mejoran.
function Taller.reparar(j, v)
    local lista = P.repuestos(j, v)
    if #lista == 0 then return false, "sinRepuestos" end
    return empezar(j, { tipo = "repuestos", v = v, lista = lista, n = 1, puestas = 0, intentos = 0 }, {})
end

-- Los pasos del cambio de una pieza: lo que tapa la buena, la buena, la gastada y poner la nueva.
local function siguiente()
    faena.n, faena.intentos = faena.n + 1, 0
end

local function cambiar(j)
    local r = faena.lista[faena.n]
    if not r then
        decir(j, faena.puestas == 0, faena.puestas == 0 and "Taller_NadaPuesto" or "Taller_Puestas", tostring(faena.puestas))
        faena = nil
        return
    end
    r.it = r.it or r.pieza:getInventoryItem()
    if r.it and r.parte:getInventoryItem() == r.it then
        faena.puestas = faena.puestas + 1
        return siguiente()
    end
    local que, v, parte = "uninstall", r.de, r.pieza
    if r.pieza:getInventoryItem() == r.it then
        if r.previa and r.previa:getInventoryItem() then parte = r.previa end
    else
        if r.it:getContainer() ~= j:getInventory() then -- No cabía encima y quedó en el suelo.
            decir(j, true, "Taller_Pesa")
            return siguiente()
        end
        v, parte = r.v, r.parte
        if not r.parte:getInventoryItem() then que = "install" end
    end
    if r.paso ~= parte or r.que ~= que then
        -- Otro paso: primero, sus herramientas.
        local cosas, kv = {}, P.permite(j, v, parte, que)
        if not kv or not buscar(j, P.herramientas(parte, kv), cosas) then
            decir(j, true, "Taller_SinPoder")
            return siguiente()
        end
        r.paso, r.que, faena.intentos = parte, que, 0
        if #cosas > 0 then return Alcance.reunir(j, cosas) end
    end
    faena.intentos = faena.intentos + 1
    if faena.intentos > INTENTOS then
        decir(j, true, "Taller_SinPoder")
        return siguiente()
    end
    if que == "install" then ISVehiclePartMenu.onInstallPart(j, parte, r.it)
    else
        local sale = parte:getInventoryItem()
        ISVehiclePartMenu.onUninstallPart(j, parte)
        if sale ~= r.it then Alcance.guardarLuego(j, sale) end
    end
end

--- Cinco veces por segundo, mientras haya faena: cada vez que se queda sin acciones, lo que sigue.
function Taller.paso()
    if not faena then return end
    local j = getSpecificPlayer(0)
    if not j or j:isDead() then
        faena = nil
        return
    end
    if Yo.ocupado(j) then return end
    if j:isPlayerMoving() or LN.Puente.hayAlarma() or faena.v:isRemovedFromWorld() then return parar(j) end
    if faena.tipo == "repuestos" then return cambiar(j) end
    local B = bam()
    if not faena.empezado then
        faena.empezado = true
        B.StartMechanicsTraining(nil, j, faena.v)
    elseif not B.IsCurrentlyTraining then faena = nil end
end

--- Para el menú de un vehículo. d: { id, que }; que: "entrenar", "repuestos" o "parar". Sin que: { entrenar, motivo, repuestos, ocupado }.
function Taller.pedir(j, d)
    if d.que == "parar" then return { ok = Taller.parar(j) } end
    local v = LN.Puente.buscarCoche(function(x) return x:getId() == d.id end)
    if not v or not LN.Puente.cercaDeBase({ x = v:getX(), y = v:getY() }, 12) then return nil end
    local suyo = LN.Vehiculos.uso(LN.Puente.claveCoche(v)) == "taller"
    if not d.que then
        local cosas, porque = nil, nil
        if suyo then cosas, porque = paraEntrenar(j, v) end
        return { ocupado = faena ~= nil, entrenar = suyo and bam() ~= nil, motivo = not cosas and porque or nil, repuestos = suyo and 0 or #P.repuestos(j, v) }
    end
    ISTimedActionQueue.clear(j)
    parar(j)
    local ok, motivo = false, nil
    if d.que == "entrenar" then ok, motivo = Taller.entrenar(j, v) else ok, motivo = Taller.reparar(j, v) end
    return { ok = ok, motivo = motivo }
end

function Taller.empezar()
    faena, ultimo = nil, nil
    LN.Puente.vigilarTaller(function(clave) return LN.Vehiculos.uso(clave) == "taller" end, LN.Vehiculos.hayTaller, LN.Formacion.mecanica, function(id) LN.Formacion.practicado(id, { habilidad = "Mechanics" }) end)
end

return Taller
