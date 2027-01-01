-- Mudanza: cambiar de base sin dejar de vivir en la anterior. El jugador prepara la nueva (LN_PlanMudanza) y el grupo lleva todo en
-- viajes; cuando lo esencial está allí, la nueva pasa a ser la base y siguen hasta vaciar la vieja. El flujo, en docs/MUDANZA.md.
-- La vieja se cuenta mientras está cargada; lo que ya se llevaron se retira del mundo en cuanto su sitio vuelve a cargarse.
-- Mientras está a la vista manda lo que hay, no la cuenta.
--   datos = { fase = nil | "plan" | "viajes", relevo = la nueva ya es la base, bultos, quitar = { ver Puente.retirar },
--             entregas = { bulto }, vieja = zonas, nueva = zona, punto = { x, y, z }, plazas, aparcar, carga = lo que se está subiendo
--             a un vehículo, principales, encargado, pausa, viajes, hora, contado, faltan = casillas sin ver, quedan, total }

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_Misiones"
require "LosNuestros/LN_Base"
require "LosNuestros/LN_Obras"
require "LosNuestros/LN_Lugares"
require "LosNuestros/LN_Diario"
require "LosNuestros/LN_Comunidad"
require "LosNuestros/LN_PlanMudanza"

local Mudanza = {}
LN.Mudanza = Mudanza
local Bultos, Plan = LN.Bultos, LN.PlanMudanza

local POR_FOTOGRAMA = 3 -- Milisegundos.
local OTRA_CUENTA = 0.5 -- Horas entre cuentas.
local MARGEN, A_PIE = 3, 12
local CORRALES = 8      -- Casillas fuera de la base en las que un animal sigue siendo suyo.
local JUNTO = 25        -- Lo que se marcó fuera de la base vieja pero es suyo, como un aparcamiento en la calle.
local RIESGO = 2        -- Vuelve quien esté malherido (ver LN_Misiones).
local CARGANDO = 1.5    -- Horas que se tarda como mucho en cargar; después suben lo que falte de una vez.
local CADA_PAGO, CADA_REPASO, CADA_ENTREGA, CADA_MIRADA = 2000, 5000, 700, 15000 -- Milisegundos.
local PAGINA = { va = "pagina", pagina = "base/mudanza" }

local paso, total, motivo -- La cuenta en marcha, lo que queda por traer ya sumado y por qué no sale nadie.
local proximoPago, proximoRepaso, proximaEntrega, proximaMirada = 0, 0, 0, 0

local function datos() return LN.Estado.datos().mudanza end
local function hora() return getGameTime():getWorldAgeHours() end
local function no(porque) return { ok = false, motivo = porque } end

local function dentro(p, zonas, margen)
    local m = margen or 0
    for _, r in ipairs(zonas) do if p.x >= r.x1 - m and p.x <= r.x2 + m and p.y >= r.y1 - m and p.y <= r.y2 + m then return true end end
    return false
end

local function centro(r) return math.floor((r.x1 + r.x2) / 2), math.floor((r.y1 + r.y2) / 2) end
local function cerca(zonas)
    for _, r in ipairs(zonas or {}) do if LN.Puente.cargada(centro(r)) then return true end end
    return false
end

-- Cuentas ------------------------------------------------------------------------------------------------------------

-- Lo que queda en la vieja: { muebles, objetos, animales, peso, bultos, esenciales }. Sin corral, los animales no cuentan como esenciales.
local function sumar()
    if total then return total end
    total = { muebles = 0, objetos = 0, animales = 0, peso = 0, bultos = 0, esenciales = 0 }
    for _, b in ipairs(datos().bultos) do
        if not Bultos.vacio(b) then
            if b.animal then total.animales = total.animales + 1
            elseif b.generador or Bultos.conMueble(b) then total.muebles = total.muebles + 1 end
            total.objetos, total.peso, total.bultos = total.objetos + Bultos.cuantos(b), total.peso + Bultos.peso(b), total.bultos + 1
            if Bultos.esencial(b) and not (b.animal and not datos().corral) then total.esenciales = total.esenciales + 1 end
        end
    end
    return total
end

local function pesoDe(lista)
    local n = 0
    for _, b in ipairs(lista) do n = n + Bultos.peso(b) end
    return n
end

local function soloRadios()
    for _, b in ipairs(datos().bultos) do if b.clase ~= "radio" and not Bultos.vacio(b) and not (b.animal and not datos().corral) then return false end end
    return true
end

--- Saca de la lista lo siguiente que quepa: resto es lo que queda libre y cabida, lo que cabe en un viaje vacío. nil si nada.
local function sacarUno(resto, cabida)
    local lista, radios = datos().bultos, soloRadios()
    for i, b in ipairs(lista) do
        if not Bultos.vacio(b) and (b.clase ~= "radio" or radios) and not (b.animal and not datos().corral) then
            local p, vacio = Bultos.peso(b), resto >= cabida
            if p <= resto or vacio and p == Bultos.pesoVacio(b) then -- Un armario o una vaca que no cabe va solo.
                table.remove(lista, i)
                total = nil
                return b
            elseif vacio and p > cabida then
                total = nil
                return Bultos.partir(b, cabida)
            end
        end
    end
    return nil
end

local function pagar()
    local d = datos()
    for i = #d.quitar, 1, -1 do if LN.Puente.retirar(d.quitar[i]) then table.remove(d.quitar, i) end end
    for i = #(d.principales or {}), 1, -1 do
        if d.relevo and LN.Puente.ponerPrincipal(d.principales[i]) ~= nil then table.remove(d.principales, i) end
    end
end

-- Lo que ya se llevaron y sigue en el mundo porque su sitio no estaba cargado: si se carga a mitad de la cuenta, no se cuenta.
local function sinPagados(bultos, ids, muebles)
    for i = #bultos, 1, -1 do
        local b = bultos[i]
        if muebles[Bultos.clave(b)] then b.sinMueble = true end
        if b.animal and ids["animal" .. b.animal.id] then table.remove(bultos, i) end
        for _, l in ipairs(Bultos.listas(b)) do for j = #l, 1, -1 do if ids[l[j].id] then table.remove(l, j) end end end
    end
end

local function contar(zonas, salvo, alAcabar)
    pagar()
    local ids, muebles = {}, {}
    for _, q in ipairs(datos().quitar) do
        for _, id in ipairs(q.ids) do ids[id] = true end
        if q.mueble then muebles[Bultos.clave(q)] = true end
        if q.animal then ids["animal" .. q.animal.id] = true end
    end
    paso = LN.Puente.contarBase(zonas, salvo, function(bultos, sinVer, quedan)
        local d, faltan = datos(), 0
        local _, animales = LN.intentar("Contar los animales", LN.Puente.contarAnimales, LN.Puente.tiene("traslado") and zonas or {}, CORRALES)
        for _, b in ipairs(type(animales) == "table" and animales or {}) do bultos[#bultos + 1] = b end
        sinPagados(bultos, ids, muebles)
        for _ in pairs(sinVer) do faltan = faltan + 1 end
        for _, b in ipairs(d.bultos) do if b.fantasma or sinVer[b.x .. "," .. b.y] then bultos[#bultos + 1] = b end end
        -- Se decide con la primera cuenta: más tarde, lo marcado ya puede estar en la base nueva.
        if d.sinMarcas == nil then d.sinMarcas = not Bultos.hayVitales(bultos) end
        if d.sinMarcas then Bultos.valorar(bultos) end
        Bultos.ordenar(bultos)
        d.bultos, d.faltan, d.quedan, d.hora, d.contado, total = bultos, faltan, quedan, hora(), true, nil
        d.cultiva = d.cultiva or LN.Puente.cultivaEn(zonas) or nil
        Plan.cambiado()
        LN.info("Mudanza: %d bultos contados, %d casillas sin ver, %d cosas se quedan", #bultos, faltan, quedan)
        alAcabar()
    end)
end

-- Preparar -------------------------------------------------------------------------------------------------------------

--- Empieza el plan contando la base actual. Devuelve { ok, motivo }.
function Mudanza.preparar()
    local d, zonas = datos(), LN.Puente.zonasBase()
    if d.fase == "viajes" then return no("enMudanza") end
    if not zonas or not zonas[1] then return no("sinBase") end
    if not cerca(zonas) then return no("baseLejos") end
    d.fase, d.vieja, d.relevo, d.viajes, d.pausa, d.contado, d.total, d.encargado, d.cultiva, d.sinMarcas = "plan", zonas, nil, 0, nil, nil, nil, nil, nil, nil
    d.bultos, d.nueva, d.plazas, d.aparcar, d.principales, d.carga, total = {}, nil, {}, {}, {}, nil, nil
    d.zombis, d.radioVieja, d.radioNueva, d.corral, d.parcelaNueva, d.mirada = nil, nil, nil, nil, nil, nil
    contar(zonas, nil, function() end)
    return { ok = true }
end

function Mudanza.cancelar()
    local d = datos()
    if d.fase ~= "plan" then return false end
    d.fase, d.bultos, d.nueva, d.plazas, d.aparcar, paso, total = nil, {}, nil, {}, {}, nil, nil
    LN.Puente.fijarFutura(nil)
    Plan.cambiado()
    return true
end

local function casilla(jugador, d)
    return { x = d and d.x or math.floor(jugador:getX()), y = d and d.y or math.floor(jugador:getY()), z = d and d.z or math.floor(jugador:getZ()) }
end

local function elegir(r, jugador)
    if datos().fase ~= "plan" then return no("sinPlan") end
    local x, y = centro(r)
    if dentro({ x = x, y = y }, datos().vieja) then return no("mismaBase") end
    local yo = casilla(jugador)
    Plan.elegir({ x1 = r.x1, y1 = r.y1, x2 = r.x2, y2 = r.y2 }, dentro(yo, { r }) and yo or { x = x, y = y, z = 0 })
    LN.info("Mudanza: la base nueva sera %d,%d - %d,%d", r.x1, r.y1, r.x2, r.y2)
    proximoRepaso, proximaMirada = 0, 0
    return { ok = true }
end

--- La base nueva es el edificio de esa casilla o, sin ella, el que pisas. Con d.probar solo dice si se puede y qué zona sería.
function Mudanza.aqui(jugador, d)
    if datos().fase ~= "plan" then return no("sinPlan") end
    local p = casilla(jugador, d)
    local r = LN.Puente.edificioEn(p, MARGEN)
    if not r then return no("noEdificio") end
    if dentro(p, LN.Puente.zonasBase() or {}) then return no("mismaBase") end
    if d and d.probar then return { ok = true, zona = r } end
    return elegir(r, jugador)
end

--- Abre el mapa para marcar la base nueva.
function Mudanza.mapa(jugador)
    if datos().fase ~= "plan" then return no("sinPlan") end
    local id = LN.Puente.miembros()[1]
    if not id then return no("sinGente") end
    local ok = LN.Puente.marcarZona({ id = id, corto = LN.T("Mision_ElGrupo"), nombres = LN.T("Mudanza_Mapa"), hora = false, alMarcar = function(zona)
        local r = elegir(zona, jugador)
        LN.Puente.anunciar("salida", r.ok and LN.T("Mudanza_Elegida") or LN.T("Motivo_" .. r.motivo), true, PAGINA)
    end })
    return { ok = ok, motivo = not ok and "noDisponible" or nil }
end

--- Se descarga en esa casilla lo que no tiene sitio propio.
function Mudanza.descargarAqui(jugador, d)
    local p, m = casilla(jugador, d), datos()
    if not m.fase then return no("sinPlan") end
    if m.nueva and not dentro(p, { m.nueva }) or not m.nueva and not LN.Puente.juntoABase(p.x, p.y) then return no("fueraNueva") end
    if not (d and d.probar) then m.punto = p end
    return { ok = true }
end

function Mudanza.aparcar(_, d) return datos().fase == "plan" and d.x and Plan.aparcar(d) or no("sinPlan") end
function Mudanza.quitarAparcar() return datos().fase == "plan" and Plan.quitarAparcar() end
function Mudanza.siguiente(_, d) return datos().fase and Plan.siguiente(d.grupo) or no("sinPlan") end
function Mudanza.plaza(_, d) return datos().fase and d.x and Plan.poner(d) or no("sinPlan") end
function Mudanza.repartir(jugador) return datos().fase and Plan.repartir(jugador) or no("sinPlan") end
function Mudanza.rehacer(_, d) return datos().fase == "plan" and Plan.rehacer(d.grupo) end

function Mudanza.pausar()
    datos().pausa = not datos().pausa or nil
    return true
end

local function empezarViajes()
    local d = datos()
    d.fase = "viajes"
    Bultos.ordenar(d.bultos)
    total = nil
    d.total = { bultos = sumar().bultos, esenciales = sumar().esenciales }
    LN.info("Mudanza: empiezan los viajes, %d bultos y %d esenciales", d.total.bultos, d.total.esenciales)
    LN.Diario.anotar("mudanza", LN.T("Diario_mudanza"))
    LN.Puente.anunciar("salida", LN.T("Mudanza_Empieza"), true, PAGINA)
end

-- El relevo --------------------------------------------------------------------------------------------------------------

-- Quien cuida el huerto y los animales: el granjero o, si no hay, quien más sepa. nil si no hay nada que cuidar.
local function elegirEncargado()
    local d, mejor, sabe = datos(), nil, -1
    if not (d.cultiva or d.parcelaNueva or d.corral or Plan.animales() > 0) then return nil end
    for _, id in ipairs(LN.Puente.miembros()) do
        if LN.Comunidad.rolDe(id) == "granjero" then return id end
        local h = (LN.Puente.capacidades(id) or {}).habilidades or {}
        local n = (h.Farming or 0) + (h.Husbandry or 0)
        if LN.Puente.trabajaEnBase(id) and n > sabe then mejor, sabe = id, n end
    end
    return mejor
end

--- La nueva pasa a ser la base.
local function relevar(jugador)
    local d, trabajan = datos(), {}
    local vieja = LN.Puente.zonasBase() or d.vieja
    for _, id in ipairs(LN.Puente.miembros()) do if LN.Puente.trabajaEnBase(id) and not LN.Salidas.deQuien(id) then trabajan[#trabajan + 1] = id end end
    if not LN.Puente.fijarBase(d.nueva) then return false end
    d.relevo, d.vieja, total = true, vieja, nil
    local function sobra(p) return dentro(p, vieja, JUNTO) and not dentro(p, { d.nueva }, JUNTO) end
    LN.Lugares.olvidar(sobra)
    LN.Obras.olvidar(sobra)
    LN.Puente.fijarFutura(nil)
    LN.Puente.olvidarRonda()
    LN.Puente.olvidarDespensa()
    for _, p in ipairs(d.aparcar) do LN.Lugares.poner(jugador, { cual = "aparcar", x = p.x, y = p.y, z = p.z }) end
    if d.corral then LN.Puente.marcarCorral(d.corral) end
    pagar()
    -- Lo que se estaba cargando espera allí; quien está de viaje ya no vuelve a la vieja.
    for _, b in ipairs(d.carga and d.carga.lleva or {}) do table.insert(d.bultos, 1, b) end
    for _, b in pairs(d.carga and d.carga.mano or {}) do table.insert(d.bultos, 1, b) end
    d.carga = nil
    local casa = d.aparcar[1] or d.punto
    for _, s in ipairs(LN.Salidas.abiertas()) do if s.origen == "mudanza" and s.viaje then s.viaje.casa = { x = casa.x, y = casa.y } end end
    d.encargado = elegirEncargado()
    LN.info("Mudanza: relevo, la base es %d,%d - %d,%d", d.nueva.x1, d.nueva.y1, d.nueva.x2, d.nueva.y2)
    LN.Diario.anotar("mudanza", LN.T("Diario_relevobase"))
    LN.Puente.anunciar("base", d.encargado and LN.T("Mudanza_RelevoCon", LN.Puente.nombre(d.encargado)) or LN.T("Mudanza_Relevo"), true, PAGINA)
    if #trabajan > 0 then LN.intentar("Avisar de la mudanza", LN.Ordenes.dar, "volver", trabajan, jugador) end
    return true
end

-- Terminar -----------------------------------------------------------------------------------------------------------------

local function acabar(clave)
    local d = datos()
    d.fase, d.bultos, d.pausa, d.carga, d.encargado, total, motivo = nil, {}, nil, nil, nil, nil, nil
    LN.Puente.fijarFutura(nil)
    Plan.cambiado()
    LN.Diario.anotar("mudanza", LN.T(clave, tostring(d.viajes or 0)))
    LN.Puente.anunciar("salida", LN.T(clave, tostring(d.viajes or 0)), true)
end

--- Se deja de viajar. Lo que ya se había levantado y no llegó a entregarse no se pierde: antes del relevo vuelve a su sitio en la
-- vieja; después, se descarga en la nueva. Los viajes en marcha terminan.
function Mudanza.terminar()
    local d = datos()
    if d.fase ~= "viajes" then return false end
    local sueltos = {}
    for _, b in ipairs(d.bultos) do if b.fantasma and not Bultos.vacio(b) then sueltos[#sueltos + 1] = b end end
    for _, b in ipairs(d.carga and d.carga.lleva or {}) do sueltos[#sueltos + 1] = b end
    for _, b in pairs(d.carga and d.carga.mano or {}) do if b.fantasma then sueltos[#sueltos + 1] = b end end
    for _, b in ipairs(sueltos) do
        b.plaza = not d.relevo and { x = b.x, y = b.y, z = b.z, sprite = b.sprite } or nil
        table.insert(d.entregas, b)
    end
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

-- Quiénes pueden ir: el encargado del huerto se queda, salvo que no haya nadie más.
local function disponibles(jugador)
    local t, libres = {}, LN.Base.libres(jugador)
    for _, id in ipairs(libres) do if id ~= datos().encargado then t[#t + 1] = id end end
    return #t > 0 and t or libres
end

-- El siguiente viaje: { coche, ids }, o nil y el motivo.
local function elegirViaje(jugador)
    local d, C = datos(), LN.Config.valor
    if d.pausa then return nil, "pausa" end
    if paso then return nil, "contando" end
    local s = sumar()
    if s.bultos == 0 then return nil, "nada" end
    if s.bultos == s.animales and not d.corral then return nil, "corral" end
    local h = getGameTime():getHour()
    if h < C("SalidaDesde") or h >= C("SalidaHasta") then return nil, "horario" end
    if not LN.Puente.enBase(jugador, C("RadioCoche")) then return nil, d.relevo and "ausente" or "ausentevieja" end
    local libres = disponibles(jugador)
    if #libres == 0 then return nil, "sinGente" end
    local porque = "sinCoche"
    for _, c in ipairs(LN.Puente.coches(jugador, C("RadioCoche"))) do
        if LN.Vehiculos.uso(c.clave) ~= "mio" then
            local pueden = {}
            for _, id in ipairs(libres) do if LN.Vehiculos.puede(c.clave, id, true) then pueden[#pueden + 1] = id end end
            local r, falla = nil, "sinPermiso"
            if #pueden > 0 then r, falla = LN.Puente.repartir(c.id, pueden, jugador) end
            if r then
                local ids = { r.conductor }
                for _, id in ipairs(r.ids) do if id ~= r.conductor and #ids < C("MudanzaGente") then ids[#ids + 1] = id end end
                return { coche = c, ids = ids }
            end
            porque = falla or porque
        end
    end
    return nil, porque
end

local function cabidaDe(coche, cuantos)
    local n = LN.Puente.cabida(coche.id, cuantos) * LN.Config.valor("MudanzaCarga")
    return n > 0 and n or A_PIE * cuantos
end

-- Sale un vehículo. lleva: lo cargado, si va a la base nueva; sin eso, va a la vieja por más. Devuelve el motivo si no puede.
local function salir(coche, ids, lleva, jugador)
    local d = datos()
    local zona = lleva and d.nueva or zonaDe(d.vieja)
    local x, y = centro(zona)
    local viaje, porque = LN.Puente.nuevoViaje(coche.id, ids, x, y, jugador)
    if not viaje then return porque end
    local s = LN.Salidas.nueva("mudanza", {}, { zona = LN.copiar(zona), peligro = RIESGO, cabida = cabidaDe(coche, #ids), sentido = lleva and "llevar" or "traer", carga = lleva })
    LN.Viajes.asignar(s, viaje)
    local n = 0
    for _, id in ipairs(viaje.ids) do
        if LN.Salidas.enviar(s, id, function() return LN.Puente.enviarAMudanza(id, zona) end, true) then n = n + 1 end
    end
    if n == 0 then return "sinGente" end
    LN.info("Mudanza: viaje %d (%s) con %d en %s, caben %d", s.n, s.sentido, n, viaje.nombre, s.cabida)
    if LN.Config.valor("AvisarSalidas") then LN.Puente.anunciar("salida", LN.T(lleva and "Mudanza_Lleva" or "Mudanza_Sale", LN.Puente.nombre(viaje.conductor), viaje.nombre, lleva and tostring(#lleva) or nil), nil, PAGINA) end
    return nil
end

-- Cargar en la base vieja, antes del relevo: cada uno va por una caja y la sube. Lo que lleva cada persona está en mano.
local function deLaCarga(id)
    local c = datos().carga
    for _, x in ipairs(c and c.ids or {}) do if x == id then return c end end
    return nil
end

local function enManos(c)
    local t = {}
    for _, b in pairs(c.mano) do t[#t + 1] = b end
    return t
end

local function libreEn(c) return c.cabida - pesoDe(c.lleva) - pesoDe(enManos(c)) end

local function queLleva(id)
    local c, k = deLaCarga(id), tostring(id)
    if not c or datos().pausa then return nil end
    c.mano[k] = c.mano[k] or sacarUno(libreEn(c), c.cabida)
    return c.mano[k]
end

local function levantar(id)
    local c, k = deLaCarga(id), tostring(id)
    if not c or not c.mano[k] then return false end
    c.mano[k] = Bultos.recoger(c.mano[k], datos().quitar)
    return c.mano[k] ~= nil
end

local function subir(id)
    local c, k = deLaCarga(id), tostring(id)
    if not c or not c.mano[k] then return end
    local b = Bultos.recoger(c.mano[k], datos().quitar)
    if b then table.insert(c.lleva, b) end
    c.mano[k] = nil
end

local function cocheDe(clave, jugador)
    for _, c in ipairs(LN.Puente.coches(jugador, LN.Config.valor("RadioCoche"))) do if c.clave == clave then return c end end
    return nil
end

-- Cuando ya no cabe o no queda nada, salen. Si se ha hecho tarde, suben lo que falte de una vez.
local function seguirCarga(jugador)
    local d = datos()
    local c = d.carga
    if not c or d.pausa then return end
    local tarde = hora() - c.desde > CARGANDO or not LN.Puente.tiene("traslado")
    if tarde then
        for _, id in ipairs(c.ids) do subir(id) end
        local b = sacarUno(libreEn(c), c.cabida)
        while b do
            b = Bultos.recoger(b, d.quitar)
            if b then table.insert(c.lleva, b) end
            b = sacarUno(libreEn(c), c.cabida)
        end
    else
        if #enManos(c) > 0 then return end
        local b = sacarUno(libreEn(c), c.cabida)
        if b then -- Aún cabe algo: vuelve a la lista y lo toma el primero que esté libre.
            if not b.trozo then table.insert(d.bultos, 1, b) return end
            b = Bultos.recoger(b, d.quitar)
            if b then table.insert(c.lleva, b) end
        end
    end
    d.carga = nil
    if #c.lleva == 0 then return end
    local coche = cocheDe(c.coche, jugador)
    motivo = coche and salir(coche, c.ids, c.lleva, jugador) or not coche and "sinCoche" or nil
    if motivo then -- No pudieron salir: lo que subieron va en el próximo.
        for _, b in ipairs(c.lleva) do table.insert(d.bultos, 1, b) end
        total = nil
    end
end

-- A dónde va cada cosa al llegar.
local function destino(b)
    local d = datos()
    local clave = Bultos.clave(b)
    if b.animal and d.corral then
        local x, y = centro(d.corral)
        b.plaza = { x = x, y = y, z = 0 }
    else
        b.plaza = not b.trozo and d.plazas[clave] or b.plaza
        if b.plaza and not b.trozo then d.plazas[clave] = nil end
    end
end

local function entregar(s, jugador)
    local d, n = datos(), #s.carga
    for _, b in ipairs(s.carga) do
        destino(b)
        table.insert(d.entregas, b)
    end
    s.carga, s.entregado, s.volver, d.viajes = nil, true, true, (d.viajes or 0) + 1
    Plan.cambiado()
    LN.Puente.anunciar("salida", LN.T("Mudanza_Llega", tostring(n)), nil, d.punto and LN.Avisos.lugar(d.punto, LN.T("Marcar_descarga")) or PAGINA)
    if d.fase ~= "viajes" or d.relevo or sumar().esenciales > 0 then return end
    for _, o in ipairs(LN.Salidas.abiertas()) do
        for _, b in ipairs(o.origen == "mudanza" and o.carga or {}) do if Bultos.esencial(b) then return end end
    end
    relevar(jugador or getSpecificPlayer(0))
end

--- En cada repaso de una salida de mudanza, una vez que han llegado todos.
local function alRevisar(s)
    if s.volver then return end
    local llegaron = 0
    for _, p in pairs(s.gente) do
        LN.Puente.conocenElCamino(p.id)
        local como = LN.Puente.salidaDe(p.id)
        if not como or p.viajando or como.enCamino or como.volviendo or not como.fuera then return end
        llegaron = llegaron + 1
    end
    if llegaron == 0 then return end
    if s.sentido == "llevar" then return entregar(s) end
    -- Si perdieron el coche por el camino, solo lo que carguen a la espalda.
    local cabida = s.viaje and s.viaje.fase ~= "apie" and s.cabida > 0 and s.cabida or A_PIE * llegaron
    s.carga = s.carga or {}
    repeat -- A la vista, una caja en cada repaso; lejos, todas a la vez.
        local b = sacarUno(cabida - pesoDe(s.carga), cabida)
        s.volver = b == nil or b.trozo or nil
        b = b and Bultos.recoger(b, datos().quitar)
        if b then table.insert(s.carga, b) end
    until s.volver or b and LN.Puente.cargada(b.x, b.y)
    if s.volver then LN.info("Mudanza: el viaje %d carga %d bultos", s.n, #s.carga) end
end

local function alCerrar(s, informe)
    if s.origen ~= "mudanza" or not s.carga then return end
    local d = datos()
    if s.sentido ~= "llevar" and #informe.nombres > 0 then
        local carga = s.carga
        s.carga = nil
        if #carga == 0 then return end
        for _, b in ipairs(carga) do
            destino(b)
            table.insert(d.entregas, b)
        end
        d.viajes = (d.viajes or 0) + 1
        Plan.cambiado()
        return LN.Puente.anunciar("salida", LN.T("Mudanza_Llega", tostring(#carga)), nil, d.punto and LN.Avisos.lugar(d.punto, LN.T("Marcar_descarga")) or PAGINA)
    end
    -- No llegaron a entregarlo: espera en la vieja o, si la mudanza ya se dejó, vuelve a donde estaba.
    for _, b in ipairs(s.carga) do
        if d.fase == "viajes" then table.insert(d.bultos, 1, b)
        else
            b.plaza = not d.relevo and { x = b.x, y = b.y, z = b.z, sprite = b.sprite } or nil
            table.insert(d.entregas, b)
        end
    end
    s.carga, total = nil, nil
end

--- Cada diez minutos.
function Mudanza.repasar(jugador)
    local d = datos()
    if not jugador or not d.fase or paso or not LN.Puente.tiene("mudanza") then return end
    local quietos = abiertas() == 0 and not d.carga
    if (not d.contado or hora() - (d.hora or 0) >= OTRA_CUENTA) and cerca(d.vieja) and quietos then
        return contar(d.vieja, d.relevo and LN.Puente.zonasBase() or d.nueva and { d.nueva } or nil, function() end)
    end
    if d.fase ~= "viajes" then return end
    local s = sumar()
    if quietos and not d.relevo and s.esenciales == 0 then relevar(jugador) end
    if quietos and s.bultos == 0 and #d.entregas == 0 then return acabar("Mudanza_Fin") end
    if not LN.Puente.tiene("coches") then motivo = "sinCoche" return end
    if d.carga then motivo = nil return end
    local que, porque = elegirViaje(jugador)
    motivo = porque
    if not que then return end
    if d.relevo then motivo = salir(que.coche, que.ids, nil, jugador) return end
    d.carga = { coche = que.coche.clave, nombre = que.coche.nombre, ids = que.ids, cabida = cabidaDe(que.coche, #que.ids), lleva = {}, mano = {}, desde = hora() }
    LN.info("Mudanza: %d personas cargan %s, caben %d", #que.ids, que.coche.nombre, d.carga.cabida)
end

-- Lo que se mira cada pocos segundos mientras hay un plan o falta el corral.
local function vigilar(jugador)
    local d = datos()
    if not d.relevo then LN.cada("Plan de la mudanza", Plan.mirar) end
    if getTimestampMs() >= proximaMirada and (d.fase == "plan" or Plan.animales() > 0 and not d.corral) then
        proximaMirada = getTimestampMs() + CADA_MIRADA
        paso = Plan.recorrer()
    end
    if d.fase == "plan" and Plan.completo() then empezarViajes() end
    if d.fase == "viajes" then LN.cada("Cargar la mudanza", seguirCarga, jugador) end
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
    if d.fase and ahora >= proximoRepaso then
        proximoRepaso = ahora + CADA_REPASO
        local jugador = getSpecificPlayer(0)
        if jugador then return vigilar(jugador) end
    end
    if (#d.quitar > 0 or d.principales and #d.principales > 0) and ahora >= proximoPago then
        proximoPago = ahora + CADA_PAGO
        pagar()
    end
    if #d.entregas == 0 or ahora < proximaEntrega then return end
    proximaEntrega = ahora + CADA_ENTREGA
    for i, b in ipairs(d.entregas) do
        local p = b.plaza or d.punto
        if p and LN.Puente.cargada(p.x, p.y) then
            table.remove(d.entregas, i)
            Plan.cambiado()
            LN.Puente.descargar(b, p, function(o, n)
                if d.relevo or not d.fase then return false end
                local sq = o:getSquare()
                d.principales = d.principales or {}
                table.insert(d.principales, { x = sq:getX(), y = sq:getY(), z = sq:getZ(), n = n })
                return true
            end)
            return
        end
    end
end

--- Si esa persona está cargando un vehículo: no se cuenta con ella para otra salida.
function Mudanza.ocupado(id) return deLaCarga(id) ~= nil end

--- Lo que hay que enseñar en el escenario: { piezas, punto, aparcar }.
function Mudanza.trazas()
    local d = datos()
    if not d.fase then return nil end
    return { piezas = Plan.trazas(), punto = d.punto, aparcar = not d.relevo and d.aparcar or {} }
end

--- Lo marcado en la base nueva, para el cursor.
function Mudanza.marcas(cual) return Plan.marcas(cual) end

function Mudanza.ver()
    if not LN.Puente.tiene("mudanza") then return nil end
    local d = datos()
    local t = {
        fase = d.fase, relevo = d.relevo, pausa = d.pausa, viajes = d.viajes or 0, enCamino = abiertas(), entregas = #d.entregas, faltan = d.faltan or 0, quedan = d.quedan or 0, motivo = motivo,
        punto = d.fase and LN.copiar(d.punto) or nil, contando = paso ~= nil and not d.contado or nil, encargado = d.encargado and LN.Puente.nombre(d.encargado) or nil,
    }
    if not d.fase then return t end
    local s = sumar()
    t.muebles, t.objetos, t.animales, t.peso, t.esenciales, t.bultos = s.muebles, s.objetos, s.animales, math.floor(s.peso + 0.5), s.esenciales, s.bultos
    t.total, t.sinCorral = LN.copiar(d.total), Plan.animales() > 0 and not d.corral or nil
    t.sinOficio = 0
    for _, b in ipairs(d.bultos) do if b.oficio and b.sprite and not b.sinMueble and not Bultos.alguienSabe(b) then t.sinOficio = t.sinOficio + 1 end end
    if d.fase == "plan" then t.pasos = Plan.pasos() end
    if d.carga then t.carga = { coche = d.carga.nombre, van = #d.carga.lleva, peso = math.floor(pesoDe(d.carga.lleva) + 0.5), cabida = math.floor(d.carga.cabida) } end
    return t
end

function Mudanza.empezar()
    paso, total, motivo, proximoPago, proximoRepaso, proximaEntrega, proximaMirada = nil, nil, nil, 0, 0, 0, 0
    -- Hasta la 1.53 los asientos no contaban y el ajuste lo compensaba con tres maleteros por viaje.
    if not datos().cabidaReal then
        datos().cabidaReal = true
        if LN.Config.valor("MudanzaCarga") == 3 then LN.Config.fijar("MudanzaCarga", 1) end
    end
    -- Empezada con una versión anterior: la base de ahora ya es la nueva.
    if datos().relevo and datos().fase and not datos().nueva and LN.Puente.tiene("mudanza") then datos().nueva = (LN.Puente.zonasBase() or {})[1] end
    Plan.empezar()
    LN.Puente.olvidarRecientes()
    LN.Misiones.revisores.mudanza = alRevisar
    LN.Salidas.alCerrar.mudanza = alCerrar
    LN.Puente.vigilarTraslado({ siguiente = queLleva, tomada = levantar, subida = subir, aparcado = function()
        local c, yo = datos().carga, getSpecificPlayer(0)
        return c and yo and cocheDe(c.coche, yo) or nil
    end })
end

return Mudanza
