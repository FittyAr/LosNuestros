-- Mudanza: cambiar de base y traer, en viajes con los vehículos, los muebles y el contenido de la anterior.
-- La base vieja se cuenta mientras está cargada; después los viajes trabajan con esa cuenta, y lo que ya se llevaron se
-- retira del mundo en cuanto el sitio vuelve a cargarse. Mientras está a la vista manda lo que hay, no la cuenta.
--   datos = { fase = nil | "contando" | "contada" | "activa", bultos, quitar = { ver Puente.retirar }, entregas = { bulto },
--             vieja = zonas, punto = { x, y, z }, pausa, viajes, hora, faltan = casillas sin ver, quedan }

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_Misiones"
require "LosNuestros/LN_Base"
require "LosNuestros/LN_Obras"
require "LosNuestros/LN_Lugares"
require "LosNuestros/LN_Diario"
require "LosNuestros/LN_PuenteMudanza"

local Mudanza = {}
LN.Mudanza = Mudanza

local POR_FOTOGRAMA = 3 -- Milisegundos.
local OTRA_CUENTA = 0.5 -- Horas entre cuentas.
local MARGEN, A_PIE = 3, 12
local RIESGO = 2        -- Vuelve quien esté malherido (ver LN_Misiones).

local function datos() return LN.Estado.datos().mudanza end
local function hora() return getGameTime():getWorldAgeHours() end

local CADA_PAGO, proximoPago = 2000, 0
local paso, total, motivo -- La cuenta en marcha, lo que queda por traer ya sumado y por qué no sale nadie.

-- Bultos ------------------------------------------------------------------------------------------------------------

local function pesoDe(lista)
    local n = 0
    for _, e in ipairs(lista) do n = n + (e.w or 0) end
    return n
end

local function listasDe(b)
    local t = {}
    if b.suelto then t[1] = b.suelto end
    for _, c in ipairs(b.cajas) do t[#t + 1] = c.objetos end
    return t
end

local function conMueble(b) return b.sprite ~= nil and not b.sinMueble and LN.Config.valor("MudanzaMuebles") end
local function pesaMueble(b) return (conMueble(b) or b.generador) and b.peso or 0 end

local function pesoBulto(b)
    local n = pesaMueble(b)
    for _, l in ipairs(listasDe(b)) do n = n + pesoDe(l) end
    return n
end

local function vacio(b)
    if b.generador or conMueble(b) then return false end
    for _, l in ipairs(listasDe(b)) do if #l > 0 then return false end end
    return true
end

local function sumar()
    if total then return total end
    total = { muebles = 0, objetos = 0, peso = 0 }
    for _, b in ipairs(datos().bultos) do
        if conMueble(b) or b.generador then total.muebles = total.muebles + 1 end
        for _, l in ipairs(listasDe(b)) do total.objetos = total.objetos + #l end
        total.peso = total.peso + pesoBulto(b)
    end
    return total
end

-- Lo que hay que retirar de la base vieja por haberse llevado eso.
local function deuda(b, objetos, mueble)
    if b.fantasma then return nil end -- Ya se retiró.
    local ids = {}
    for _, e in ipairs(objetos) do ids[#ids + 1] = e.id end
    return { x = b.x, y = b.y, z = b.z, partes = LN.copiar(b.partes), ids = ids, mueble = mueble or nil, generador = b.generador and true or nil }
end

-- Aparta de un bulto lo que quepa. Devuelve otro bulto con eso, que ya no está en el primero.
local function partir(b, cabe)
    local t = { x = b.x, y = b.y, z = b.z, nombre = b.nombre, partes = LN.copiar(b.partes), peso = 0, cajas = {}, suelto = {}, fantasma = b.fantasma }
    for _, l in ipairs(listasDe(b)) do
        local quedan = {}
        for _, e in ipairs(l) do
            if e.w <= cabe or #t.suelto == 0 then
                t.suelto[#t.suelto + 1] = e
                cabe = cabe - e.w
            else quedan[#quedan + 1] = e end
        end
        for i = #l, 1, -1 do l[i] = quedan[i] end
    end
    return t
end

--- Carga hasta ese peso. Lo que no quepa entero ni en un viaje vacío va por partes. Devuelve los bultos.
local function cargar(cabida)
    local lista, carga, quedan, llevo = datos().bultos, {}, {}, 0
    for _, b in ipairs(lista) do
        local p = pesoBulto(b)
        if vacio(b) then p = nil -- No hay nada que traer de aquí.
        elseif llevo + p <= cabida or (p > cabida and llevo == 0 and p == pesaMueble(b)) then
            carga[#carga + 1] = b
            llevo = llevo + p
        elseif p > cabida and llevo == 0 then
            local trozo = partir(b, cabida)
            carga[#carga + 1] = trozo
            llevo = cabida
            quedan[#quedan + 1] = b
        else quedan[#quedan + 1] = b end
    end
    datos().bultos, total = quedan, nil
    return carga
end

-- Apunta lo que falta retirar y, si el sitio está a la vista, lo retira ya: solo se llevan lo que de verdad está.
local function retirarCarga(carga)
    local queda = {}
    for _, b in ipairs(carga) do
        local todos = {}
        for _, l in ipairs(listasDe(b)) do for _, e in ipairs(l) do todos[#todos + 1] = e end end
        local q = deuda(b, todos, conMueble(b))
        local r = q and LN.Puente.retirar(q)
        if q and not r then table.insert(datos().quitar, q)
        elseif r then
            for _, l in ipairs(listasDe(b)) do for i = #l, 1, -1 do if not r.ids[l[i].id] then table.remove(l, i) end end end
            if not r.mueble then b.sinMueble = true end
            if b.generador and not r.generador then b.generador = nil end
        end
        b.fantasma = true
        if not conMueble(b) then b.sinMueble = true end
        if not vacio(b) then queda[#queda + 1] = b end
    end
    return queda
end

-- Contar --------------------------------------------------------------------------------------------------------------

local function pagar()
    local t = datos().quitar
    for i = #t, 1, -1 do if LN.Puente.retirar(t[i]) then table.remove(t, i) end end
end

local function claveMueble(b) return b.partes[1].sprite .. "@" .. b.x .. "," .. b.y .. "," .. b.z end

-- Lo que ya se llevaron y sigue en el mundo porque su sitio no estaba cargado: si se carga a mitad de la cuenta, no se cuenta.
local function sinPagados(bultos, ids, muebles)
    for _, b in ipairs(bultos) do
        if b.partes and muebles[claveMueble(b)] then b.sinMueble = true end
        for _, l in ipairs(listasDe(b)) do for i = #l, 1, -1 do if ids[l[i].id] then table.remove(l, i) end end end
    end
end

local function contar(zonas, salvo, alAcabar)
    pagar()
    local ids, muebles = {}, {}
    for _, q in ipairs(datos().quitar) do
        for _, id in ipairs(q.ids) do ids[id] = true end
        if q.mueble then muebles[claveMueble(q)] = true end
    end
    paso = LN.Puente.contarBase(zonas, salvo, function(bultos, sinVer, quedan)
        local d, faltan = datos(), 0
        sinPagados(bultos, ids, muebles)
        for _ in pairs(sinVer) do faltan = faltan + 1 end
        for _, b in ipairs(d.bultos) do if b.fantasma or sinVer[b.x .. "," .. b.y] then bultos[#bultos + 1] = b end end
        d.bultos, d.faltan, d.quedan, d.hora, total = bultos, faltan, quedan, hora(), nil
        LN.info("Mudanza: %d bultos contados, %d casillas sin ver, %d cosas se quedan", #bultos, faltan, quedan)
        alAcabar()
    end)
end

local function cerca(zonas)
    for _, r in ipairs(zonas or {}) do if LN.Puente.cargada(math.floor((r.x1 + r.x2) / 2), math.floor((r.y1 + r.y2) / 2)) then return true end end
    return false
end

--- Cuenta la base actual. Devuelve { ok, motivo }.
function Mudanza.preparar()
    local d, zonas = datos(), LN.Puente.zonasBase()
    if d.fase == "activa" then return { ok = false, motivo = "enMudanza" } end
    if not zonas then return { ok = false, motivo = "sinBase" } end
    if not cerca(zonas) then return { ok = false, motivo = "baseLejos" } end
    d.fase, d.bultos, d.viajes, d.pausa, d.entregas = "contando", {}, 0, nil, {}
    contar(zonas, nil, function() d.fase = "contada" end)
    return { ok = true }
end

function Mudanza.cancelar()
    local d = datos()
    if d.fase == "activa" then return false end
    d.fase, d.bultos, paso, total = nil, {}, nil, nil
    return true
end

-- Cambiar de base ----------------------------------------------------------------------------------------------------

local function dentro(p, zonas)
    for _, r in ipairs(zonas) do if p.x >= r.x1 and p.x <= r.x2 and p.y >= r.y1 and p.y <= r.y2 then return true end end
    return false
end

local function cambiar(r, jugador)
    local d, vieja = datos(), LN.Puente.zonasBase()
    if d.fase ~= "contada" then return { ok = false, motivo = "sinContar" } end
    if not vieja then return { ok = false, motivo = "sinBase" } end
    local trabajan = {}
    for _, id in ipairs(LN.Puente.miembros()) do if LN.Puente.trabajaEnBase(id) then trabajan[#trabajan + 1] = id end end
    if not LN.Puente.fijarBase(r) then return { ok = false, motivo = "noDisponible" } end
    local yo = { x = math.floor(jugador:getX()), y = math.floor(jugador:getY()), z = math.floor(jugador:getZ()) }
    d.fase, d.vieja = "activa", vieja
    d.punto = dentro(yo, { r }) and yo or { x = math.floor((r.x1 + r.x2) / 2), y = math.floor((r.y1 + r.y2) / 2), z = 0 }
    -- Lo que ya está dentro de la nueva no hay que traerlo.
    for i = #d.bultos, 1, -1 do if dentro(d.bultos[i], { r }) then table.remove(d.bultos, i) end end
    total = nil
    LN.Lugares.olvidar(function(p) return dentro(p, vieja) and not dentro(p, { r }) end)
    LN.Obras.olvidar(function(p) return dentro(p, vieja) and not dentro(p, { r }) end)
    if cerca(vieja) then contar(vieja, { r }, function() end) end
    LN.info("Mudanza a %d,%d - %d,%d", r.x1, r.y1, r.x2, r.y2)
    LN.Diario.anotar("mudanza", LN.T("Diario_mudanza"))
    if #trabajan > 0 then LN.intentar("Avisar de la mudanza", LN.Ordenes.dar, "volver", trabajan, jugador) end
    return { ok = true }
end

local function casilla(jugador, d)
    return { x = d and d.x or math.floor(jugador:getX()), y = d and d.y or math.floor(jugador:getY()), z = d and d.z or math.floor(jugador:getZ()) }
end

--- La base nueva es el edificio de esa casilla o, sin ella, el que pisas. Con d.probar solo dice si se puede y qué zona sería.
function Mudanza.aqui(jugador, d)
    local p = casilla(jugador, d)
    local r = LN.Puente.edificioEn(p, MARGEN)
    if not r then return { ok = false, motivo = "noEdificio" } end
    if dentro(p, LN.Puente.zonasBase() or {}) then return { ok = false, motivo = "mismaBase" } end
    if d and d.probar then return { ok = true, zona = r } end
    return cambiar(r, jugador)
end

--- Abre el mapa para marcar la base nueva.
function Mudanza.mapa(jugador)
    if datos().fase ~= "contada" then return { ok = false, motivo = "sinContar" } end
    local id = LN.Puente.miembros()[1]
    if not id then return { ok = false, motivo = "sinGente" } end
    local ok = LN.Puente.marcarZona({ id = id, corto = LN.T("Mision_ElGrupo"), nombres = LN.T("Mudanza_Mapa"), hora = false, alMarcar = function(zona)
        local r = cambiar(zona, jugador)
        LN.Puente.anunciar("salida", r.ok and LN.T("Mudanza_Empieza") or LN.T("Motivo_" .. r.motivo), true, { va = "pagina", pagina = "base/obras" })
    end })
    return { ok = ok, motivo = not ok and "noDisponible" or nil }
end

--- Se descarga donde estás.
function Mudanza.descargarAqui(jugador, d)
    local p = casilla(jugador, d)
    if datos().fase ~= "activa" then return { ok = false, motivo = "sinContar" } end
    if not LN.Puente.juntoABase(p.x, p.y) then return { ok = false, motivo = "lejosBase" } end
    if not (d and d.probar) then datos().punto = p end
    return { ok = true }
end

function Mudanza.pausar()
    datos().pausa = not datos().pausa or nil
    return true
end

local function acabar(clave)
    local d = datos()
    d.fase, d.bultos, d.vieja, d.pausa, total, motivo = nil, {}, nil, nil, nil, nil
    LN.Diario.anotar("mudanza", LN.T(clave, tostring(d.viajes or 0)))
    LN.Puente.anunciar("salida", LN.T(clave, tostring(d.viajes or 0)), true)
end

--- Se deja allí lo que falte. Los viajes en marcha terminan y descargan.
function Mudanza.terminar()
    if datos().fase ~= "activa" then return false end
    acabar("Mudanza_Dejada")
    return true
end

-- Viajes ---------------------------------------------------------------------------------------------------------------

local function abiertas()
    local n = 0
    for _, s in ipairs(LN.Salidas.abiertas()) do if s.origen == "mudanza" then n = n + 1 end end
    return n
end

local function zonaDe(partes)
    local z = { x1 = partes[1].x1, y1 = partes[1].y1, x2 = partes[1].x2, y2 = partes[1].y2 }
    for _, r in ipairs(partes) do z = { x1 = math.min(z.x1, r.x1), y1 = math.min(z.y1, r.y1), x2 = math.max(z.x2, r.x2), y2 = math.max(z.y2, r.y2) } end
    return { x1 = z.x1 - 2, y1 = z.y1 - 2, x2 = z.x2 + 2, y2 = z.y2 + 2 }
end

-- El siguiente viaje: { coche, ids }, o nil y el motivo.
local function elegir(jugador)
    local d, C = datos(), LN.Config.valor
    if d.pausa then return nil, "pausa" end
    if paso then return nil, "contando" end
    if #d.bultos == 0 then return nil, "nada" end
    local h = getGameTime():getHour()
    if h < C("SalidaDesde") or h >= C("SalidaHasta") then return nil, "horario" end
    if not LN.Puente.enBase(jugador, C("RadioCoche")) then return nil, "ausente" end
    local libres = LN.Base.libres(jugador)
    if #libres == 0 then return nil, "sinGente" end
    local no = "sinCoche"
    for _, c in ipairs(LN.Puente.coches(jugador, C("RadioCoche"))) do
        if LN.Vehiculos.uso(c.clave) ~= "mio" then
            local pueden = {}
            for _, id in ipairs(libres) do if LN.Vehiculos.puede(c.clave, id, true) then pueden[#pueden + 1] = id end end
            local r, porque = nil, "sinPermiso"
            if #pueden > 0 then r, porque = LN.Puente.repartir(c.id, pueden, jugador) end
            if r then
                local ids = { r.conductor }
                for _, id in ipairs(r.ids) do if id ~= r.conductor and #ids < C("MudanzaGente") then ids[#ids + 1] = id end end
                return { coche = c, ids = ids }
            end
            no = porque or no
        end
    end
    return nil, no
end

local function salir(que, jugador)
    local zona = zonaDe(datos().vieja)
    local viaje, no = LN.Puente.nuevoViaje(que.coche.id, que.ids, math.floor((zona.x1 + zona.x2) / 2), math.floor((zona.y1 + zona.y2) / 2), jugador)
    if not viaje then return no end
    local s = LN.Salidas.nueva("mudanza", {}, { zona = zona, peligro = RIESGO, cabida = LN.Puente.cabida(que.coche.id) * LN.Config.valor("MudanzaCarga") })
    LN.Viajes.asignar(s, viaje)
    local n = 0
    for _, id in ipairs(viaje.ids) do
        if LN.Salidas.enviar(s, id, function() return LN.Puente.enviarAMudanza(id, zona) end, true) then n = n + 1 end
    end
    if n == 0 then return "sinGente" end
    LN.info("Mudanza: viaje %d con %d en %s, caben %d", s.n, n, viaje.nombre, s.cabida)
    if LN.Config.valor("AvisarSalidas") then LN.Puente.anunciar("salida", LN.T("Mudanza_Sale", LN.Puente.nombre(viaje.conductor), viaje.nombre), nil, { va = "pagina", pagina = "base/obras" }) end
    return nil
end

--- En cada repaso de una salida de mudanza: al llegar todos, cargan y vuelven.
local function alRevisar(s)
    if s.carga or s.volver then return end
    local llegaron = 0
    for _, p in pairs(s.gente) do
        LN.Puente.conocenElCamino(p.id)
        local como = LN.Puente.salidaDe(p.id)
        if not como or p.viajando or como.enCamino or como.volviendo or not como.fuera then return end
        llegaron = llegaron + 1
    end
    if llegaron == 0 then return end
    -- Si perdieron el coche por el camino, solo lo que carguen a la espalda.
    s.carga = retirarCarga(cargar(s.viaje and s.viaje.fase ~= "apie" and s.cabida > 0 and s.cabida or A_PIE * llegaron))
    s.volver = true
    LN.info("Mudanza: el viaje %d carga %d bultos", s.n, #s.carga)
end

local function alCerrar(s, informe)
    if s.origen ~= "mudanza" or not s.carga then return end
    local d = datos()
    if #informe.nombres > 0 then
        for _, b in ipairs(s.carga) do table.insert(d.entregas, b) end
        d.viajes = (d.viajes or 0) + 1
        LN.Puente.anunciar("salida", LN.T("Mudanza_Llega", tostring(#s.carga)), nil, LN.Avisos.lugar(d.punto, LN.T("Marcar_descarga")) or { va = "pagina", pagina = "base/obras" })
    elseif d.fase == "activa" then -- No volvió nadie: lo que llevaban espera allí.
        for _, b in ipairs(s.carga) do table.insert(d.bultos, b) end
        total = nil
    end
    s.carga = nil
end

--- Cada diez minutos.
function Mudanza.repasar(jugador)
    local d = datos()
    if not jugador or not d.fase or paso then return end
    if not LN.Puente.tiene("mudanza") then return end
    if d.fase == "contando" then d.fase = nil return end -- Se cargó la partida a medias.
    local zonas = d.fase == "activa" and d.vieja or LN.Puente.zonasBase()
    if hora() - (d.hora or 0) >= OTRA_CUENTA and zonas and cerca(zonas) and abiertas() == 0 then
        return contar(zonas, d.fase == "activa" and LN.Puente.zonasBase() or nil, function() end)
    end
    if d.fase ~= "activa" then return end
    if sumar().objetos + total.muebles == 0 and abiertas() == 0 and #d.entregas == 0 then return acabar("Mudanza_Fin") end
    if not LN.Puente.tiene("coches") then motivo = "sinCoche" return end
    local que, no = elegir(jugador)
    motivo = que and salir(que, jugador) or no
end

--- En cada fotograma, un trozo de la cuenta o una entrega.
function Mudanza.avanzar()
    if paso then
        local p = paso
        paso = nil -- Si falla, no se repite sin fin.
        if not p(getTimestampMs() + POR_FOTOGRAMA) then paso = p end
        return
    end
    local d, ahora = datos(), getTimestampMs()
    if #d.quitar > 0 and ahora >= proximoPago then
        proximoPago = ahora + CADA_PAGO
        pagar()
    end
    if #d.entregas == 0 or not d.punto then return end
    if not LN.Puente.cargada(d.punto.x, d.punto.y) then return end
    LN.Puente.descargar(table.remove(d.entregas, 1), d.punto)
end

function Mudanza.ver()
    if not LN.Puente.tiene("mudanza") then return nil end
    local d = datos()
    local t = { fase = d.fase, pausa = d.pausa, viajes = d.viajes or 0, enCamino = abiertas(), entregas = #d.entregas, faltan = d.faltan or 0, quedan = d.quedan or 0, motivo = motivo, punto = d.fase == "activa" and LN.copiar(d.punto) or nil }
    if d.fase then
        local s = sumar()
        t.muebles, t.objetos, t.peso = s.muebles, s.objetos, math.floor(s.peso + 0.5)
        t.contando = paso ~= nil or nil
    end
    return t
end

function Mudanza.empezar()
    paso, total, motivo, proximoPago = nil, nil, nil, 0
    LN.Misiones.revisores.mudanza = alRevisar
    LN.Salidas.alCerrar.mudanza = alCerrar
end

return Mudanza
