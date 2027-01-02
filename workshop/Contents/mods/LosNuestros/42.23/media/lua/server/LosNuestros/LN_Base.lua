-- La base: quién vive en ella, cuánto debe haber como mínimo de cada cosa y quién sale a buscarlo.
-- El trabajo diario lo reparten LOS y Enhanced; aquí se decide quién se queda y cuándo se sale.

require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Salidas"
require "LosNuestros/LN_Comunidad"
require "LosNuestros/LN_PuenteCocina"
require "LosNuestros/LN_Lugares"
require "LosNuestros/LN_Refugio"
require "LosNuestros/LN_Luz"
require "LosNuestros/LN_Existencias"
require "LosNuestros/LN_Formacion"
require "LosNuestros/LN_Obras"
require "LosNuestros/LN_Equipo"
require "LosNuestros/LN_Platos"

local Base = {}
LN.Base = Base

local CONTAR_MS = 10000
local RENGLONES, CADA_VEZ = 3, 30 -- Lo que se encarga en una salida.
local SIN_SUERTE = 2              -- Horas de espera si no hay edificios seguros cerca.
local MAXIMO = 999
local VITAL = { comida = 2, bebida = 2 }  -- Por persona: con menos, se busca antes que nada y sale hasta quien tiene hambre.
local HAMBRE, HAMBRIENTO = 0.6, 0.85     -- Con cuánta hambre o sed no se sale, y cuando la salida es para remediarlo.
local CERCA, AL_DIA = 60, 24      -- Casillas a las que se cuenta la despensa; horas entre avisos.

local function datos() return LN.Estado.datos().base end
local function hora() return getGameTime():getWorldAgeHours() end

-- Personas ------------------------------------------------------------------------------

function Base.asignada(id) return datos().gente[tostring(id)] == true end

function Base.asignar(id, si)
    datos().gente[tostring(id)] = si and true or nil
    return true
end

local function limpiar()
    local estan = {}
    for _, id in ipairs(LN.Puente.miembros()) do estan[tostring(id)] = true end
    for _, t in ipairs({ datos().gente, datos().descanso }) do
        local fuera = {}
        for clave in pairs(t) do if not estan[clave] then fuera[#fuera + 1] = clave end end
        for _, clave in ipairs(fuera) do t[clave] = nil end
    end
end

-- Reservas ------------------------------------------------------------------------------

function Base.fijarReserva(id, cantidad)
    if not LN.Categorias.porId[id] or type(cantidad) ~= "number" or cantidad ~= math.floor(cantidad) or cantidad < 0 or cantidad > MAXIMO then return false end
    datos().reservas[id] = cantidad
    return true
end

--- El mínimo de una categoría y si es el recomendado: vale hasta que pongas el tuyo, aunque sea cero.
-- gente: cuántos sois, o nil si no se usan las recomendadas.
local function minimo(c, gente)
    local tuyo = datos().reservas[c.id]
    if tuyo then return tuyo, false end
    return gente and LN.Categorias.recomendado(c, gente) or 0, true
end
local function gente() return LN.Config.valor("ReservasRecomendadas") and #LN.Puente.miembros() or nil end

--- Olvida lo que fijaste y vuelve a lo recomendado.
function Base.recomendar()
    datos().reservas = {}
    LN.Existencias.recomendar()
    return true
end

local proximaCuenta = 0
--- Cuenta el almacén si estás cerca; si no, vale la última cuenta.
local function contar(jugador)
    local ahora = getTimestampMs()
    if ahora < proximaCuenta then return end
    proximaCuenta = ahora + CONTAR_MS
    local hay = LN.Puente.existencias(jugador)
    if hay then datos().existencias = hay end
end

--- Lo que queda de comida o bebida si no llega para todos, o nil.
function Base.escasea(cual)
    local hay = datos().existencias
    local n = hay and (hay[cual] or 0)
    return n and VITAL[cual] and n < VITAL[cual] * (#LN.Puente.miembros() + 1) and n or nil
end

--- Lo que falta por categoría, de más a menos urgente. Descuenta lo que ya viene de camino.
function Base.faltas()
    local d, viene, t = datos(), {}, {}
    if not d.existencias then return t end
    local trae, somos = {}, gente() -- Objetos concretos que ya vienen.
    for _, s in ipairs(LN.Salidas.abiertas()) do
        for _, p in ipairs(s.lista) do
            local c = LN.Categorias.de(p.clave)
            local n = s.origen == "reserva" and p.cantidad or p.hechos
            if c then viene[c.id] = (viene[c.id] or 0) + n else trae[p.clave] = (trae[p.clave] or 0) + n end
        end
    end
    for _, c in ipairs(LN.Categorias.LISTA) do
        local debe = minimo(c, somos)
        local falta = debe - (d.existencias[c.id] or 0) - (viene[c.id] or 0)
        if falta > 0 then t[#t + 1] = { clave = c.clave, cantidad = math.min(falta, CADA_VEZ), parte = falta / debe + (Base.escasea(c.id) and 1 or 0) } end
    end
    for _, otros in ipairs({ LN.Existencias.faltan(), LN.Formacion.faltan(), LN.Obras.faltan(), LN.Platos.faltan(), LN.Huerta.faltan() }) do
        for _, p in ipairs(otros) do
            local falta = p.cantidad - (trae[p.clave] or 0)
            if falta > 0 then t[#t + 1] = { clave = p.clave, cantidad = math.min(falta, CADA_VEZ), parte = p.parte } end
        end
    end
    table.sort(t, function(a, b)
        if a.parte ~= b.parte then return a.parte > b.parte end
        return a.clave < b.clave
    end)
    while #t > RENGLONES do table.remove(t) end
    return t
end

local function listo(p, C)
    local tope = (Base.escasea("comida") or Base.escasea("bebida")) and HAMBRIENTO or HAMBRE
    return p and not p.perdido and not p.puesto and not p.duerme and (p.salud or 0) >= C("SaludSalida") / 100
        and p.hambre < tope and p.sed < tope and p.cansancio < 0.7 and LN.Puente.turno(p.id) ~= "night" and not LN.Puente.ocupadoPorHorario(p.id)
        and (datos().descanso[tostring(p.id)] or 0) <= hora() and not LN.Puente.esMenorPara(p.id, "explore") and not LN.Puente.desanimo(p.id)
end

--- Quién saldría ahora. Devuelve su id, o nil y el motivo por el que no sale nadie.
function Base.elegir(jugador)
    local C = LN.Config.valor
    if not C("ReservasAuto") then return nil, "apagadas" end
    if not datos().existencias then return nil, "sinCuenta" end
    if #Base.faltas() == 0 then return nil, "completas" end
    local h = getGameTime():getHour()
    if h < C("SalidaDesde") or h >= C("SalidaHasta") then return nil, "horario" end
    if hora() < (datos().espera or 0) then return nil, "sinEdificios" end
    local fuera = 0
    for _, s in ipairs(LN.Salidas.abiertas()) do
        if s.origen == "reserva" then for _ in pairs(s.gente) do fuera = fuera + 1 end end
    end
    if fuera >= C("SalidasMaximo") then return nil, "fuera" end
    if LN.Equipo.preparando() then return nil, "preparando" end
    local enBase, mejor, nota, asignados = 0, nil, nil, 0
    for _, id in ipairs(LN.Puente.miembros()) do
        if Base.asignada(id) then
            asignados = asignados + 1
            if LN.Puente.trabajaEnBase(id) then
                enBase = enBase + 1
                local p = LN.Puente.integrante(id, jugador)
                if listo(p, C) then
                    local n = p.salud - p.cansancio + (LN.Comunidad.rolDe(id) == "saqueador" and 5 or 0)
                    if not nota or n > nota then mejor, nota = id, n end
                end
            end
        end
    end
    if asignados == 0 then return nil, "sinAsignados" end
    if enBase - 1 < C("MinimoEnBase") then return nil, "pocos" end
    if not mejor then return nil, "nadieListo" end
    return mejor
end

--- Quienes podrían hacer un viaje largo ahora, con los más enteros primero. Siempre queda en la base el mínimo de Ajustes.
function Base.libres(jugador)
    local C, t, enBase = LN.Config.valor, {}, 0
    for _, id in ipairs(LN.Puente.miembros()) do
        if LN.Puente.trabajaEnBase(id) then
            enBase = enBase + 1
            local p = LN.Puente.integrante(id, jugador)
            if listo(p, C) and not (LN.Mudanza and LN.Mudanza.ocupado(id)) then t[#t + 1] = p end
        end
    end
    table.sort(t, function(a, b) return a.salud - a.cansancio > b.salud - b.cansancio end)
    local ids = {}
    for i, p in ipairs(t) do if i <= enBase - C("MinimoEnBase") then ids[i] = p.id end end
    return ids
end

--- Una vez al día, si hay comida a punto de estropearse.
local function avisarCaducidad(jugador)
    local d = LN.Estado.datos().despensa
    if LN.Config.valor("CaducaDias") == 0 or not jugador or not LN.Puente.enBase(jugador, CERCA) or hora() - (d.aviso or -AL_DIA) < AL_DIA then return end
    local c = LN.Puente.comidaHecha(jugador)
    if not c or not c.pronto then return end
    d.aviso = hora()
    LN.Puente.anunciar("base", LN.T("Caduca_Aviso", tostring(c.pronto.total), c.pronto.lugar.nombre), nil, LN.Avisos.lugar(c.pronto.lugar))
end

local function sale(id)
    local lista, claves = Base.faltas(), {}
    for _, p in ipairs(lista) do claves[#claves + 1] = p.clave end
    LN.Puente.reabrirLugares(claves)
    local s = LN.Salidas.nueva("reserva", lista)
    if not LN.Salidas.enviar(s, id, function() return LN.Puente.explorar(id, LN.Config.horaRegreso()) end, true) then
        datos().espera = hora() + SIN_SUERTE
        return
    end
    LN.info("Reservas: sale %s a por %s", tostring(id), table.concat(claves, ", "))
    if LN.Config.valor("AvisarSalidas") then
        local c = LN.Categorias.de(claves[1])
        LN.Puente.anunciar("base", LN.T("Reserva_Sale", LN.Puente.nombre(id), c and LN.T("Categoria_" .. c.id) or LN.Puente.nombreObjeto(LN.Categorias.objetoDe(claves[1]))), nil, { va = "pagina", pagina = "base/estado" })
    end
end

--- Alguien sale ahora a por lo que falta, si se puede. Devuelve si va alguien y el motivo por el que no.
function Base.salir(jugador)
    contar(jugador)
    local id, motivo = Base.elegir(jugador)
    if id then LN.Equipo.preparar({ id }, LN.Equipo.deSalida(), function(ids) if ids[1] then sale(ids[1]) end end) end
    return id ~= nil, motivo
end

--- Cada diez minutos del juego.
function Base.repasar(jugador)
    limpiar()
    LN.cada("Caducidad", avisarCaducidad, jugador)
    Base.salir(jugador)
end

--- Al terminar cualquier salida: descanso para quien vuelve y lo traído se suma a la cuenta.
local function alCerrar(s)
    for _, id in ipairs(s.origen ~= "mudanza" and s.ids or {}) do datos().descanso[tostring(id)] = hora() + LN.Config.valor("DescansoSalida") end
    local hay = datos().existencias
    if not hay then return end
    for _, p in ipairs(s.lista) do
        local c = LN.Categorias.de(p.clave)
        if c then hay[c.id] = (hay[c.id] or 0) + p.hechos else LN.Existencias.sumar(LN.Categorias.objetoDe(p.clave), p.hechos) end
    end
end

-- Valor de LucesBase -> { encender, apagar }.
local LUCES = { { false, false }, { true, false }, { true, true } }

function Base.luces()
    local l = LUCES[LN.Config.valor("LucesBase")]
    return LN.Puente.fijarLuces(l[1], l[2])
end

function Base.coches() LN.Puente.vaciarCoches() end

function Base.empezar()
    proximaCuenta = 0
    Base.luces()
    Base.coches()
    LN.Salidas.alCerrar.base = alCerrar
end

--- Alguien acaba de guardar lo que cocinó.
function Base.servida(id, cuantas, lugar, en)
    LN.info("Cocina: %s guarda %d alimentos hechos en %s", tostring(id), cuantas, lugar)
    if LN.Config.valor("AvisarComida") then LN.Puente.anunciar("base", LN.T("Comida_Aviso", LN.Puente.nombre(id), tostring(cuantas), lugar), nil, LN.Avisos.lugar(en, lugar)) end
end

-- Lo que hace falta para cada subpestaña de la base.
local PARTE = {
    estado = function(t)
        t.orden = LN.Almacen and LN.Almacen.ver()
    end,
    gente = function(t, jugador)
        t.automatico, t.trabajo = LN.Puente.automatico(), {}
        for _, id in ipairs(LN.Puente.miembros()) do
            local p = LN.Puente.integrante(id, jugador)
            t.trabajo[#t.trabajo + 1] = { id = id, estado = LN.Puente.trabajo(id), nombre = p and p.nombre, actividad = p and p.actividad }
        end
        t.linternas = LN.Luz.ver()
    end,
    cocina = function(t, jugador)
        t.cocina, t.fuego = LN.Puente.cocina()
        t.comida, t.platos = LN.Puente.comidaHecha(jugador), LN.Platos.ver()
        t.huerta = LN.Huerta.ver()
    end,
    reservas = function(t, jugador)
        local d, somos = datos(), gente()
        t.contado, t.reservas = d.existencias ~= nil, {}
        for _, c in ipairs(LN.Categorias.LISTA) do
            local debe, recomendada = minimo(c, somos)
            t.reservas[#t.reservas + 1] = { id = c.id, minimo = debe, recomendada = recomendada, hay = d.existencias and d.existencias[c.id] or 0 }
        end
        t.existencias = LN.Existencias.ver(jugador)
    end,
    lugares = function(t, jugador) t.lugares, t.coches = LN.Lugares.ver(jugador), LN.Puente.cochesBase() end,
    obras = function(t, jugador) t.obras, t.mudanza = LN.Obras.ver(jugador), LN.Mudanza and LN.Mudanza.ver() or nil end,
    mudanza = function(t) t.mudanza = LN.Mudanza and LN.Mudanza.ver() or nil end,
    radio = function(t, jugador) t.radio, t.avisos = LN.Radio.ver(jugador), LN.Avisos.ver() end,
}

-- Por qué no sale nadie: repasa todo lo que falta. La página se rehace dos veces por segundo; esto, cada pocos segundos.
local MOTIVO_MS = 3000
local visto = { hasta = 0 }
local function porQueNo(jugador)
    local ahora = getTimestampMs()
    if ahora >= visto.hasta or visto.cambios ~= LN.Canal.cambios then
        local _, motivo = Base.elegir(jugador)
        visto = { hasta = ahora + MOTIVO_MS, cambios = LN.Canal.cambios, motivo = motivo or "saldran" }
    end
    return visto.motivo
end

--- Lo que muestra la página de la base. parte: la subpestaña; sin ella, todo.
function Base.ver(jugador, parte)
    contar(jugador)
    local base, almacen = LN.Puente.hayBase()
    local t = { base = base, almacen = almacen, salidas = {}, informes = LN.copiar(LN.Salidas.informes()), alarma = LN.Puente.hayAlarma(), refugio = LN.Refugio.ver() }
    for _, s in ipairs(LN.Salidas.abiertas()) do t.salidas[#t.salidas + 1] = LN.Salidas.ver(s) end
    for id, fn in pairs(PARTE) do if parte == nil or parte == id then fn(t, jugador) end end
    if parte == nil or parte == "estado" or parte == "reservas" then
        t.motivo = porQueNo(jugador)
    end
    return t
end

return Base
