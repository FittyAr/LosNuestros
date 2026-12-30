-- Grupos que están fuera buscando algo: qué deben traer, cuánto llevan y quién sigue fuera.
-- LOS mueve a las personas; aquí solo se lleva la cuenta. Se guarda con la partida en LN.Estado.
--   salida = { n, origen, desde, total, lista = { { clave, cantidad, hechos } }, gente = { ["id"] = persona } }
--   persona = { id, nombre, antes, registrados }
--   cantidad 0: todo lo que puedan traer.

require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_Categorias"
require "LosNuestros/LN_PuenteSalidas"
require "LosNuestros/LN_Carros"

local Salidas = { alCerrar = {} } -- alCerrar[nombre](salida, informe)
LN.Salidas = Salidas

local PASO_MS = 2000
local ESPERA_MS = 120000 -- Lo que tarda como mucho alguien en convencerse (LOS.Trust).
local INFORMES = 6
local SUERTE_SIN_SALA = 0.25

local function datos() return LN.Estado.datos().salidas end

local function vacia(t) for _ in pairs(t) do return false end return true end

--- Falta por traer de un renglón: nil si no hay límite.
local function falta(p)
    if p.cantidad == 0 then return nil end
    return math.max(0, p.cantidad - p.hechos)
end

function Salidas.completa(s)
    if #s.lista == 0 then return false end
    for _, p in ipairs(s.lista) do if falta(p) ~= 0 then return false end end
    return true
end

function Salidas.abiertas() return datos().abiertas end
function Salidas.informes() return datos().informes end

function Salidas.deQuien(id)
    for _, s in ipairs(datos().abiertas) do if s.gente[tostring(id)] then return s end end
    return nil
end

--- Deja de contar con alguien sin darlo por perdido.
function Salidas.olvidar(id)
    local s = Salidas.deQuien(id)
    if s then s.gente[tostring(id)] = nil end
end

--- Prepara una salida sin gente. Solo se guarda cuando alguien sale.
-- lista: { { clave, cantidad } }. extra: campos propios de quien la crea.
function Salidas.nueva(origen, lista, extra)
    local d, s = datos(), { origen = origen, lista = {}, gente = {}, total = 0, desde = getGameTime():getWorldAgeHours() }
    for _, p in ipairs(lista) do s.lista[#s.lista + 1] = { clave = p.clave, cantidad = p.cantidad, hechos = 0 } end
    for k, v in pairs(extra or {}) do s[k] = v end
    d.numero = (d.numero or 0) + 1
    s.n = d.numero
    return s
end


local function meter(s, id, antes)
    Salidas.olvidar(id)
    s.gente[tostring(id)] = { id = id, nombre = LN.Puente.nombre(id), antes = antes, registrados = 0 }
    LN.Puente.alVolver(id, antes)
    if not s.viaje then LN.Carros.alSalir(id) end
    -- Lo que ya llevaba encima no cuenta como encontrado.
    LN.Puente.cargaNueva(id, s.n, function() end)
    for _, x in ipairs(datos().abiertas) do if x == s then return end end
    table.insert(datos().abiertas, s)
end

local esperando = {}

--- Envía a alguien. mandar() da la orden a LOS y devuelve ok y el texto del rechazo.
-- decidido: no hay que esperar a que se lo piense.
function Salidas.enviar(s, id, mandar, decidido)
    local ya = Salidas.deQuien(id)
    local antes = ya and ya.gente[tostring(id)].antes or LN.Puente.tareaActual(id)
    local ok, texto = mandar()
    if ok then
        esperando[tostring(id)] = nil
        meter(s, id, antes)
    elseif not decidido then
        -- Puede haber pedido una razón: si después acepta, sale con esta misma lista.
        esperando[tostring(id)] = { salida = s, id = id, antes = antes, hasta = getTimestampMs() + ESPERA_MS }
    end
    return ok, texto
end

--- Lo que debe recoger alguien ahora mismo, para el adaptador; nil si sale sin lista.
function Salidas.pedidosDe(id)
    local s = Salidas.deQuien(id)
    if not s or #s.lista == 0 then return nil end
    local t = {}
    for _, p in ipairs(s.lista) do t[#t + 1] = { clave = p.clave, falta = falta(p) } end
    return t, not LN.Config.valor("SoloLista")
end

local function sumar(s, que)
    for _, p in ipairs(s.lista) do
        if falta(p) ~= 0 and LN.Categorias.encaja(p.clave, que) then
            p.hechos = p.hechos + 1
            return true
        end
    end
    return false
end

-- Lejos de ti LOS solo sabe traer comida, medicinas, herramientas y munición. Se cambia parte de lo
-- encontrado por lo pedido, según las habitaciones que tuviera el edificio.
local function cambiar(s, habitaciones)
    local suerte = LN.Config.valor("SuerteLejana") / 100
    for _, p in ipairs(s.lista) do
        if falta(p) ~= 0 then
            local objeto, c = LN.Categorias.objetoDe(p.clave), LN.Categorias.de(p.clave)
            c = c or LN.Categorias.buscar(LN.Puente.queEs(objeto))
            local enSuSitio = c ~= nil and LN.Categorias.sala(c, habitaciones)
            local rareza = objeto and LN.Puente.frecuencia(objeto) or 1
            if ZombRand(1000) < 1000 * suerte * rareza * (enSuSitio and 1 or SUERTE_SIN_SALA) then
                p.hechos = p.hechos + 1
                return objeto or c.muestra[ZombRand(#c.muestra) + 1]
            end
        end
    end
    return nil
end

local function revisarCarga(s, persona, como)
    local nuevos = not como.presente and como.registrados > persona.registrados
    persona.registrados = como.registrados
    local habitaciones = nuevos and #s.lista > 0 and LN.Puente.habitaciones(como.x, como.y) or nil
    LN.Puente.cargaNueva(persona.id, s.n, function(que)
        s.total = s.total + 1
        if not sumar(s, que) and habitaciones then return cambiar(s, habitaciones) end
        return nil
    end)
end

local function cerrar(s)
    local d = datos()
    for i = #d.abiertas, 1, -1 do if d.abiertas[i] == s then table.remove(d.abiertas, i) end end
    local informe = {
        n = s.n, origen = s.origen, lista = LN.copiar(s.lista), total = s.total, nombres = s.volvieron or {}, perdidos = s.perdidos or {},
        horas = getGameTime():getWorldAgeHours() - s.desde, completa = Salidas.completa(s),
    }
    table.insert(d.informes, 1, informe)
    while #d.informes > INFORMES do table.remove(d.informes) end
    LN.info("Salida %d (%s) terminada: %d cosas, %d de vuelta, %d bajas", s.n, s.origen, s.total, #informe.nombres, #informe.perdidos)
    if s.origen ~= "mudanza" and #informe.nombres + #informe.perdidos > 0 and LN.Config.valor("AvisarSalidas") then
        LN.Puente.anunciar("salida", LN.T(informe.completa and "Salida_Completa" or "Salida_Terminada", tostring(s.total)), nil, { va = "pagina", pagina = "busqueda/fuera" })
    end
    for nombre, fn in pairs(Salidas.alCerrar) do LN.intentar("Al cerrar: " .. nombre, fn, s, informe) end
end

local function terminar(s, persona, donde)
    s.gente[tostring(persona.id)] = nil
    s[donde] = s[donde] or {}
    table.insert(s[donde], persona.nombre)
end

local function revisar(s, jugador)
    if Salidas.alRevisar then LN.cada("Mision", Salidas.alRevisar, s, jugador) end
    local gente = {}
    for _, p in pairs(s.gente) do gente[#gente + 1] = p end
    for _, p in ipairs(gente) do
        local como = LN.Puente.salidaDe(p.id)
        if not como then terminar(s, p, "perdidos")
        elseif p.viajando then revisarCarga(s, p, como) -- En el coche: de eso se ocupa LN.Viajes.
        elseif not como.fuera then
            revisarCarga(s, p, como)
            terminar(s, p, "volvieron")
            s.ids = s.ids or {}
            table.insert(s.ids, p.id)
        else
            LN.Puente.alVolver(p.id, p.antes)
            revisarCarga(s, p, como)
            if Salidas.alCargar then LN.cada("Maletero", Salidas.alCargar, s, p.id) end -- Después de contarlo.
            local completa = Salidas.completa(s)
            if not como.volviendo and (completa or s.volver or LN.Puente.cargaLlena(p.id)) then LN.Puente.regresar(p.id, completa) end
        end
    end
    if vacia(s.gente) then cerrar(s) end
end

local function revisarEsperas(ahora)
    local fuera = {}
    for clave, e in pairs(esperando) do
        local como = LN.Puente.salidaDe(e.id)
        if not como or ahora > e.hasta then fuera[#fuera + 1] = clave
        elseif como.fuera and not Salidas.deQuien(e.id) then
            meter(e.salida, e.id, e.antes)
            fuera[#fuera + 1] = clave
        end
    end
    for _, clave in ipairs(fuera) do esperando[clave] = nil end
end

local proximo = 0
function Salidas.paso(ahora)
    if ahora < proximo then return end
    proximo = ahora + PASO_MS
    revisarEsperas(ahora)
    local copia = {}
    for _, s in ipairs(datos().abiertas) do copia[#copia + 1] = s end
    if Salidas.alPaso then LN.cada("Coches", Salidas.alPaso) end
    for _, s in ipairs(copia) do LN.cada("Salida " .. s.n, revisar, s, getSpecificPlayer(0)) end
end

function Salidas.empezar()
    esperando, proximo = {}, 0
    LN.Puente.vigilarBusqueda(Salidas.pedidosDe)
end

--- Copia simple para la interfaz.
function Salidas.ver(s)
    local gente = {}
    for _, p in pairs(s.gente) do
        local como = LN.Puente.salidaDe(p.id) or {}
        local fase = como.perdido and "perdido" or como.refugiado and "refugiado" or p.viajando and "encoche" or como.volviendo and "volviendo" or como.enCamino and "yendo" or "buscando"
        gente[#gente + 1] = { id = p.id, nombre = p.nombre, fase = fase }
    end
    table.sort(gente, function(a, b) return tostring(a.id) < tostring(b.id) end)
    return { n = s.n, origen = s.origen, lista = LN.copiar(s.lista), total = s.total, gente = gente, hora = s.hora, volver = s.volver == true, coche = s.viaje and s.viaje.fase ~= "apie" and s.viaje.nombre or nil }
end

return Salidas
