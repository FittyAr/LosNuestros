-- Decide qué órdenes se pueden dar a la selección y las ejecuta.

require "LosNuestros/LN_Nucleo"
require "LosNuestros/LN_Catalogo"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_Puente"
require "LosNuestros/LN_Comunidad"
require "LosNuestros/LN_Conducta"
require "LosNuestros/LN_Busqueda"
require "LosNuestros/LN_Base"
require "LosNuestros/LN_Misiones"
require "LosNuestros/LN_PuenteKnox"
require "LosNuestros/LN_Refugio"
require "LosNuestros/LN_Carros"
require "LosNuestros/LN_Animo"
require "LosNuestros/LN_Equipo"

local Ordenes = {}
LN.Ordenes = Ordenes

-- Cada vía recibe (orden, ids, jugador, vias) y devuelve
-- cuántos la recibieron y el texto del primer rechazo.
local VIAS = {}

local function unoPorUno(ids, fn)
    local n, rechazo = 0, nil
    for _, id in ipairs(ids) do
        -- Con UnaVoz solo contesta el primero que la acepta.
        local callado = n > 0 and LN.Config.valor("UnaVoz")
        local ok, hecho, linea = LN.intentar("Orden a " .. tostring(id), fn, id, callado)
        if ok and hecho then n = n + 1 else rechazo = rechazo or linea end
    end
    return n, rechazo
end

function VIAS.orden(o, ids, jugador, vias)
    local hora = LN.Config.horaRegreso()
    local n, rechazo = unoPorUno(ids, function(id, callado)
        return LN.Puente.ordenar(id, jugador, vias[id], o.kind, callado, hora)
    end)
    -- Seguirte con prisa: despiertan, dejan de huir y corren hacia ti.
    if n > 0 and o.kind == "follow" and LN.Puente.tiene("combate") then LN.intentar("Reunir", LN.Puente.reunir, ids, jugador) end
    return n, rechazo
end

-- Quien esté lejos de la base vuelve en un vehículo que pueda usar. La nota dice en qué van o por qué a pie.
local function enVehiculo(ids, jugador, cocheId)
    if not LN.Puente.tiene("coches") or not (cocheId or LN.Config.valor("VolverEnCoche")) then return nil end
    local van, total, motivo = LN.Regresos.salir(ids, jugador, cocheId)
    if total == 0 then return nil end
    if motivo then LN.info("Volver: %d de %d en vehiculo (%s)", van, total, motivo) end
    return van == total and "enVehiculo" or van > 0 and "parteEnVehiculo" or "pie" .. motivo
end

-- cocheId: el vehículo que eligió el jugador, si eligió uno.
function VIAS.base(o, ids, jugador, vias, cocheId)
    local conContacto, sin = {}, {}
    for _, id in ipairs(ids) do table.insert(vias[id] and conContacto or sin, id) end
    local n = 0
    if #conContacto > 0 and LN.Puente.aLaBase(conContacto, jugador) then n = #conContacto end
    local m, rechazo = unoPorUno(sin, function(id, callado)
        return LN.Puente.ordenar(id, jugador, nil, o.kind, callado)
    end)
    return n + m, rechazo, enVehiculo(ids, jugador, cocheId)
end

-- Quien tenía un puesto en una región de Knox Dominion lo deja si la orden cambió lo que hace.
-- mandar() da la orden y devuelve lo mismo que una vía.
local function relevando(personas, mandar)
    local antes = {}
    for _, p in ipairs(personas) do if p.puesto then antes[p.id] = LN.Puente.ordenDe(p.id) or {} end end
    local n, rechazo, nota = mandar()
    for id, a in pairs(antes) do
        local b = LN.Puente.ordenDe(id) or {}
        if a.kind ~= b.kind or a.x ~= b.x or a.y ~= b.y then LN.Puente.dejarPuesto(id) end
    end
    return n, rechazo, nota
end

-- Una orden tuya vale más que la alarma y que el refugio.
local function soltar(id)
    LN.Puente.dejarAlarma(id)
    LN.Refugio.dejar(id)
    LN.Guardia.dejar(id)
    LN.Regresos.dejar(id)
    LN.Animo.soltar(id)
    LN.Equipo.soltar(id)
end

-- Se marca la zona y, al confirmar, sale quien aún pueda recibir la orden.
function VIAS.mapa(o, ids, jugador)
    local exigir = LN.Config.valor("ExigirContacto")
    local abierto = LN.Misiones.marcar(ids, function(zona, hora)
        local personas, sigue = {}, {}
        for _, id in ipairs(LN.Puente.miembros()) do sigue[id] = true end
        for _, id in ipairs(ids) do if sigue[id] then personas[#personas + 1] = LN.Puente.integrante(id, jugador) end end
        local e = Ordenes.evaluar(o, personas, #personas, exigir)
        for _, id in ipairs(e.pueden) do soltar(id) end
        -- Quien esté en la base se equipa antes; mientras tanto puede recibir otra orden y quedarse.
        local n = LN.Equipo.preparar(e.pueden, LN.Equipo.deMision(), function(listos)
            relevando(personas, function() return LN.Misiones.salir(listos, zona, hora) end)
        end)
        if n > 0 then LN.Puente.anunciar("gente", LN.T("Equipo_Preparan", tostring(n))) end
    end)
    return abierto and #ids or 0
end

function VIAS.regresar(_, ids)
    return unoPorUno(ids, function(id) return LN.Misiones.volver(id) end)
end

-- Asignar es enviar a la base y recordarlo.
function VIAS.asignar(o, ids, jugador, vias)
    local n, rechazo, nota = VIAS.base(o, ids, jugador, vias)
    for _, id in ipairs(ids) do
        if LN.Puente.trabajaEnBase(id) or LN.Puente.sigueDeViaje(id) then LN.Base.asignar(id, true) end
    end
    return n, rechazo, nota
end

function VIAS.liberar(_, ids)
    return unoPorUno(ids, function(id) return LN.Base.asignar(id, false) end)
end

function VIAS.turno(o, ids)
    return unoPorUno(ids, function(id) return LN.Puente.fijarTurno(id, o.kind) end)
end

function VIAS.grito(o, ids, jugador)
    local uno = #ids == 1 and o.cuantos ~= "todos" and ids[1] or nil
    if not LN.Puente.gritar(jugador, o.kind, uno) then return 0 end
    -- "Abran fuego" contradice a una conducta prudente: gana lo último que ordenaste.
    if o.kind == "fire" then for _, id in ipairs(ids) do LN.Conducta.fijar(id, "libre") end end
    return #ids
end

function VIAS.descanso(_, ids, jugador, vias)
    return unoPorUno(ids, function(id, callado) return LN.Puente.descansar(id, jugador, vias[id], callado) end)
end

function VIAS.informe(_, ids, jugador, vias)
    return unoPorUno(ids, function(id) return LN.Puente.informe(id, jugador, vias[id]) end)
end

function VIAS.radio(_, ids, jugador)
    return unoPorUno(ids, function(id) return LN.Puente.darRadio(id, jugador) end)
end

-- El rol y lo primero de cada uno solo cuentan mientras se trabaja en la base. Quien esté en ella sin
-- nada que hacer, o con una sola tarea, se pone a ello; la nota dice por qué alguien no lo hará todavía.
local function alTrabajo(ids, jugador, vias, n, rechazo)
    local van, nota = {}, nil
    if LN.Config.valor("RolAlTrabajo") then
        for _, id in ipairs(ids) do if vias[id] and not LN.Refugio.esta(id) and LN.Puente.ociosoEnBase(id) then van[#van + 1] = id end end
        if #van > 0 and LN.Puente.aLaBase(van, jugador) then nota = "aTrabajar" end
    end
    for _, id in ipairs(ids) do
        if LN.Puente.enAlarma(id) or LN.Refugio.esta(id) then return n, rechazo, "alarma" end
        if not LN.Puente.trabajaEnBase(id) then nota = LN.Puente.hayBase() and "otraOrden" or "sinBase" end
    end
    return n, rechazo, nota
end

function VIAS.rol(o, ids, jugador, vias)
    local n, rechazo = unoPorUno(ids, function(id) return LN.Comunidad.asignar(id, o.kind, true) end)
    return alTrabajo(ids, jugador, vias, n, rechazo)
end

-- Si el jugador lo puso como lo primero de esta persona.
local function centrado(o, id)
    local n, mano = LN.Puente.nivel(id, o.categoria)
    return n == 1 and mano
end

-- Interruptor: si ya lo pusiste primero en todos los elegidos, vuelve a decidirlo Enhanced.
function VIAS.foco(o, ids, jugador, vias)
    local quitar = true
    for _, id in ipairs(ids) do quitar = quitar and centrado(o, id) end
    local n, rechazo = unoPorUno(ids, function(id) return LN.Puente.ponerPrioridad(id, o.categoria, not quitar and 1 or nil) end)
    if quitar then return n, rechazo end
    return alTrabajo(ids, jugador, vias, n, rechazo)
end

function VIAS.salida(o, ids, jugador, vias)
    local s, hora = LN.Busqueda.preparar(), LN.Config.horaRegreso()
    return unoPorUno(ids, function(id, callado)
        return LN.Salidas.enviar(s, id, function() return LN.Puente.ordenar(id, jugador, vias[id], o.kind, callado, hora) end)
    end)
end

function VIAS.conducta(o, ids)
    return unoPorUno(ids, function(id) return LN.Conducta.fijar(id, o.kind) end)
end

-- Interruptor: si todos los elegidos tienen carro, lo dejan. No cambia lo que estaban haciendo.
function VIAS.carro(_, ids)
    local quitar = true
    for _, id in ipairs(ids) do quitar = quitar and LN.Carros.de(id) ~= nil end
    return unoPorUno(ids, function(id)
        if quitar then return LN.Carros.dejar(id) end
        local ok, motivo = LN.Carros.asignar(id)
        return ok, motivo and LN.T("Motivo_" .. motivo) or nil
    end)
end

function VIAS.ventana(o, ids, _, vias)
    return unoPorUno(ids, function(id) return LN.Puente.abrir(o.id, id, vias[id]) end)
end

Ordenes.VIAS = VIAS

-- Vías que valen para alguien lejano (sin cuerpo en el mundo) si no se exige contacto.
local SIN_CUERPO = { orden = true, base = true, conducta = true, salida = true, asignar = true, mapa = true, regresar = true }
-- Decisiones de organización: no hace falta que te oigan.
local SIN_CONTACTO = { rol = true, foco = true, liberar = true, turno = true, ficha = true }

-- Vías que sacan a alguien de donde está.
local MUEVE = { orden = true, base = true, asignar = true, salida = true, mapa = true, descanso = true }

local AL_LADO = 15 -- Casillas para lo que se hace en persona: dar algo o registrar juntos un edificio.

local function porCantidad(o, n, total)
    if n == 0 then return "sinSeleccion" end
    if o.cuantos == "uno" and n ~= 1 then return "soloUno" end
    if o.cuantos == "todos" and n ~= total then return "soloTodos" end
    if o.cuantos == "unoOTodos" and n ~= 1 and n ~= total then return "unoOTodos" end
    return nil
end

local function porPersona(o, p, exigir)
    if SIN_CONTACTO[o.via] or SIN_CONTACTO[o.id] then return nil end
    if p.perdido then return "perdido" end
    if MUEVE[o.via] and p.puesto then
        if p.puesto == "viaje" or p.puesto == "espia" then return "deEncargo" end
        if LN.Config.valor("RespetarPuestos") then return "enPuesto" end
    end
    if o.cerca and (not p.presente or p.via ~= "voz" or (p.distancia or AL_LADO) > AL_LADO) then return "alLado" end
    if o.via == "regresar" and not p.salida then return "noEstaFuera" end
    if not p.via then
        if exigir or o.via == "grito" then return p.motivo or "lejos" end
        if not p.presente and not (SIN_CUERPO[o.via] and o.kind ~= "house") then return "lejos" end
    end
    if (o.via == "descanso" or o.via == "carro") and not p.presente then return "lejos" end
    if (o.via == "orden" or o.via == "ventana" or o.via == "salida" or o.via == "mapa") and LN.Puente.esMenorPara(p.id, o.kind) then return "menor" end
    return nil
end

--- Qué pasa si se da la orden a estas personas (copias de Puente.integrante).
-- Devuelve { ok, motivo, pueden = { ids } }. motivo: el que bloquea, o el del
-- primero que se queda fuera cuando solo pueden algunos.
function Ordenes.evaluar(o, personas, total, exigir)
    if not LN.Puente.tiene(o.parte) or (o.via == "carro" and not LN.Puente.hayCarros()) then return { ok = false, motivo = "noDisponible", pueden = {} } end
    local motivo = porCantidad(o, #personas, total) or LN.Puente.falta(o)
    if not motivo and o.via == "salida" and #LN.Busqueda.lista() == 0 then motivo = "listaVacia" end
    if motivo then return { ok = false, motivo = motivo, pueden = {} } end
    local pueden = {}
    for _, p in ipairs(personas) do
        local no = porPersona(o, p, exigir)
        if no then motivo = motivo or no else pueden[#pueden + 1] = p.id end
    end
    return { ok = #pueden > 0, motivo = motivo, pueden = pueden }
end

-- De dónde viene su salida ("lista", "reserva", "mision"), "propia" si la decidió LOS, o nil.
local function fuera(id)
    local s = LN.Salidas.deQuien(id)
    if s then return s.origen end
    local como = LN.Puente.salidaDe(id)
    return como and como.fuera and "propia" or nil
end

--- Da la orden. cocheId: el vehículo en el que ir, en las que llevan a la base.
-- Devuelve { ok, enviados, pedidos, motivo, texto, nota }.
function Ordenes.dar(idOrden, ids, jugador, cocheId)
    local o = LN.Catalogo.porId[idOrden]
    if not o or type(ids) ~= "table" then return { ok = false, motivo = "noDisponible" } end
    if not jugador or jugador:isDead() or jugador:isAsleep() then return { ok = false, motivo = "noPuedes" } end
    local miembros, pedido = LN.Puente.miembros(), {}
    for _, id in ipairs(ids) do pedido[id] = true end
    local personas, vias = {}, {}
    -- Se recorre el grupo, no lo recibido: así nadie ajeno puede colarse.
    for _, id in ipairs(miembros) do
        local p = pedido[id] and LN.Puente.integrante(id, jugador)
        if p then
            p.salida = fuera(id)
            personas[#personas + 1] = p
            vias[id] = p.via
        end
    end
    -- Contesta el más cercano.
    table.sort(personas, function(a, b)
        local x, y = a.distancia or 1e9, b.distancia or 1e9
        if x ~= y then return x < y end
        return tostring(a.id) < tostring(b.id)
    end)
    local e = Ordenes.evaluar(o, personas, #miembros, LN.Config.valor("ExigirContacto"))
    if not e.ok then return { ok = false, motivo = e.motivo, enviados = 0, pedidos = #personas } end
    if MUEVE[o.via] and o.via ~= "mapa" then for _, id in ipairs(e.pueden) do soltar(id) end end
    local n, rechazo, nota = relevando(MUEVE[o.via] and o.via ~= "mapa" and personas or {}, function() return VIAS[o.via](o, e.pueden, jugador, vias, cocheId) end)
    LN.info("Orden %s: %d de %d", o.id, n, #personas)
    return {
        ok = n > 0, enviados = n, pedidos = #personas, texto = rechazo, nota = nota,
        motivo = n < #personas and (e.motivo or "rechazada") or nil,
    }
end

-- Lo que recorre el clic derecho en una prioridad. nil al final: la decide Enhanced.
local NIVELES = { 1, 2, 3, 4, false }

--- Pasa una tarea al nivel siguiente en todos los elegidos, a partir del primero que puede hacerla.
-- Devuelve { ok, nivel } con nivel 0 si queda apagada y nil si vuelve a ser automática.
function Ordenes.nivelar(idOrden, ids)
    local o = LN.Catalogo.porId[idOrden]
    if not o or o.via ~= "foco" or not LN.Puente.tiene("roles") then return { ok = false, motivo = "noDisponible" } end
    local van, pedido = {}, {}
    for _, id in ipairs(ids or {}) do pedido[id] = true end
    for _, id in ipairs(LN.Puente.miembros()) do if pedido[id] and LN.Puente.puedeCategoria(id, o.categoria) then van[#van + 1] = id end end
    if #van == 0 then return { ok = false, motivo = "menor" } end
    local n, mano = LN.Puente.nivel(van[1], o.categoria)
    local valor = NIVELES[1]
    if mano then valor = NIVELES[(n == 0 and #NIVELES or n) + 1] end
    for _, id in ipairs(van) do LN.Puente.ponerPrioridad(id, o.categoria, valor) end
    return { ok = true, nivel = valor == false and 0 or valor }
end

--- Cambio rápido: pasa al grupo a la conducta siguiente. Devuelve lo mismo que dar y la conducta.
function Ordenes.rotarConducta(jugador)
    local siguiente = LN.Conductas.siguiente(LN.Conducta.delGrupo(jugador))
    local r = Ordenes.dar(LN.Conductas.porId[siguiente].orden, LN.Puente.miembros(), jugador)
    r.conducta = siguiente
    return r
end

-- Si una persona ya está con esa orden, rol, conducta...
local ACTUAL = {
    orden = function(o, p) return not p.refugio and p.orden == (o.resulta or o.kind) end,
    rol = function(o, p) return p.rol == o.kind end,
    foco = function(o, p) return LN.Puente.nivel(p.id, o.categoria) == 1 end,
    salida = function(_, p) return p.salida == "lista" end,
    mapa = function(_, p) return p.salida == "mision" end,
    asignar = function(_, p) return p.asignada == true end,
    turno = function(o, p) return p.turno == o.kind end,
    conducta = function(o, p) return p.conducta == o.kind end,
    carro = function(_, p) return p.carro == true end,
}
ACTUAL.ventana = ACTUAL.orden

local function leer(id, jugador)
    local ok, p = LN.intentar("Leer integrante", LN.Puente.integrante, id, jugador)
    if not ok or not p then return nil end
    p.rol, p.conducta, p.salida = LN.Comunidad.rolDe(id), LN.Conducta.de(id), fuera(id)
    p.asignada, p.turno = LN.Base.asignada(id), LN.Puente.turno(id)
    p.carro = LN.Carros.de(id) ~= nil
    p.refugio = LN.Refugio.esta(id)
    if p.refugio then p.actividad = LN.T("Haciendo_refugio") end
    return p
end

--- La página del equipo: cada integrante con las órdenes que ya cumple y por qué no puede con otras.
-- celdas: ids de órdenes. niveles: el de cada tarea, como en Puente.niveles.
function Ordenes.equipo(celdas, jugador)
    local t, exigir = {}, LN.Config.valor("ExigirContacto")
    for _, id in ipairs(LN.Puente.miembros()) do
        local p = leer(id, jugador)
        if p then
            p.activas, p.no, p.niveles = {}, {}, {}
            local niveles = LN.Puente.niveles(id)
            for _, c in ipairs(celdas) do
                local o = LN.Catalogo.porId[c]
                if o.via == "foco" then
                    p.niveles[c] = niveles[o.categoria]
                    if not p.niveles[c] then p.no[c] = "menor" end
                else
                    -- Asignado es una condición; aquí importa si está en la base trabajando.
                    p.activas[c] = o.via == "asignar" and p.orden == o.kind or o.via ~= "asignar" and ACTUAL[o.via](o, p) or nil
                    p.no[c] = porPersona(o, p, exigir)
                end
            end
            t[#t + 1] = p
        end
    end
    return { integrantes = t }
end

--- Todos los tuyos, como los enseña el panel.
function Ordenes.integrantes(jugador)
    local t = {}
    for _, id in ipairs(LN.Puente.miembros()) do t[#t + 1] = leer(id, jugador) end
    return t
end

--- Lo que muestra el panel: integrantes y estado de cada orden para la selección.
function Ordenes.panel(ids, jugador, secciones)
    local elegido, integrantes, seleccion = {}, {}, {}
    for _, id in ipairs(ids or {}) do elegido[id] = true end
    for _, id in ipairs(LN.Puente.miembros()) do
        local p = leer(id, jugador)
        if p then
            integrantes[#integrantes + 1] = p
            if elegido[id] then seleccion[#seleccion + 1] = p end
        end
    end
    local exigir, ordenes = LN.Config.valor("ExigirContacto"), {}
    for _, o in ipairs(LN.Catalogo.ORDENES) do
        local ok, e, vista = false, nil, not secciones or secciones[o.seccion]
        if vista then ok, e = LN.intentar("Evaluar " .. o.id, Ordenes.evaluar, o, seleccion, #integrantes, exigir) end
        e = ok and e or { ok = false, motivo = "noDisponible", pueden = {} }
        local actual, es = 0, vista and ACTUAL[o.via]
        if es then for _, p in ipairs(seleccion) do if es(o, p) then actual = actual + 1 end end end
        ordenes[o.id] = { ok = e.ok, motivo = e.motivo, pueden = #e.pueden, de = #seleccion, actual = actual }
    end
    return { integrantes = integrantes, ordenes = ordenes }
end

return Ordenes
