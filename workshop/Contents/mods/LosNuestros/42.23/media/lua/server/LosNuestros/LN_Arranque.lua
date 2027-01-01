-- Arranque de la partida y servicios que puede pedir la interfaz.

require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Dependencias"
require "LosNuestros/LN_Ordenes"
require "LosNuestros/LN_Encuentros"
require "LosNuestros/LN_Vigilancia"
require "LosNuestros/LN_PuenteAvanzado"
require "LosNuestros/LN_Luz"
require "LosNuestros/LN_Guardia"
require "LosNuestros/LN_Carros"
require "LosNuestros/LN_Almacen"
require "LosNuestros/LN_PuenteInventario"
require "LosNuestros/LN_Radio"
require "LosNuestros/LN_PuenteDesguace"
require "LosNuestros/LN_PuentePaquetes"
require "LosNuestros/LN_PuenteConvoy"
require "LosNuestros/LN_Notas"
require "LosNuestros/LN_Bitacora"
require "LosNuestros/LN_Conductor"
require "LosNuestros/LN_Ocio"
require "LosNuestros/LN_Generador"
require "LosNuestros/LN_Autonomia"
require "LosNuestros/LN_Relevo"
require "LosNuestros/LN_Mudanza"
require "LosNuestros/LN_Diario"
require "LosNuestros/LN_Diplomacia"
require "LosNuestros/LN_Planta"
require "LosNuestros/LN_Asistente"
require "LosNuestros/LN_Trazas"

local revision = nil

local function revisar()
    local lista, grave = LN.Dependencias.revisar()
    local juego = LN.Dependencias.juego()
    LN.Dependencias.registrar(lista)
    if juego.estado == "nueva" then LN.aviso("Project Zomboid %s es posterior a la version probada", juego.version) end
    revision = { lista = lista, grave = grave, juego = juego, unJugador = LN.Puente.unJugador(), rotas = {} }
    if LN.Puente.unJugador() then
        LN.Puente.revisarContrato()
        revision.rotas = LN.Puente.partesRotas()
    else
        LN.aviso("Multijugador: el mod queda desactivado")
    end
    revision.listo = LN.Puente.listo()
    for _, r in ipairs(lista) do if r.estado == "falta" then revision.listo = false end end
    return revision
end

local function listo() return (revision or revisar()).listo end

local C = LN.Canal
C.atender("dependencias", function() return revision or revisar() end)
C.atender("listo", listo, true)
C.atender("ajustes", function() return LN.Config.todos() end, true)
-- Las luces y los maleteros los gobierna Enhanced: hay que pasarle el ajuste.
local function alAjustar(ok)
    if ok and listo() then
        LN.intentar("Luces", LN.Base.luces)
        LN.intentar("Vehiculos de la base", LN.Base.coches)
    end
    return ok
end
C.atender("medidor", LN.Medidor.ver, true)
C.atender("ajuste", function(d) return alAjustar(LN.Config.fijar(d.id, d.valor)) end)
C.atender("avisos", function() return listo() and LN.Avisos.ver(LN.Config.valor("AvisosCuantos"), LN.Config.valor("AvisosHoras")) or nil end, true)
C.atender("ordenaviso", function(d, jugador) return listo() and LN.Avisos.ordenar(d.texto, jugador) or nil end)
C.atender("restablecer", function() return alAjustar(LN.Config.restablecer()) end)
C.atender("panel", function(d, jugador)
    if not jugador or not listo() then return nil end
    return LN.Ordenes.panel(d.ids, jugador, d.secciones)
end, true)
C.atender("orden", function(d, jugador)
    if not listo() then return { ok = false, motivo = "noDisponible" } end
    return LN.Ordenes.dar(d.orden, d.ids, jugador)
end)

C.atender("nivelar", function(d) return listo() and LN.Ordenes.nivelar(d.orden, d.ids) or nil end)
C.atender("repartir", function() return listo() and LN.Puente.repartirSolo() end)
-- Cerca abre su inventario junto al tuyo; lejos, o con d.leer, devuelve la lista.
C.atender("inventario", function(d, jugador)
    if not listo() or not jugador then return nil end
    if not d.leer and LN.Puente.abrirInventario(d.id, jugador) then return { abierto = true } end
    return LN.Puente.inventario(d.id, jugador)
end)

-- Lo que hace falta para empezar, para la guía del panel.
C.atender("guia", function(_, jugador)
    if not jugador or not listo() then return nil end
    local base, almacen = LN.Puente.hayBase()
    local asignados = false
    for _, id in ipairs(LN.Puente.miembros()) do asignados = asignados or LN.Base.asignada(id) end
    return { gente = #LN.Puente.miembros() > 0, radio = LN.Puente.radioLista(jugador), base = base, almacen = almacen, asignados = asignados }
end, true)

C.atender("busqueda", function()
    if not listo() then return nil end
    return LN.Busqueda.ver()
end, true)
C.atender("pedir", function(d) return listo() and LN.Busqueda.poner(d.clave, d.cantidad) end)
C.atender("vaciarlista", function() return listo() and LN.Busqueda.vaciar() end)

local function listaBase() return listo() and LN.Puente.tiene("reservas") and LN.Puente.tiene("salidas") end
C.atender("base", function(d, jugador) return jugador and listaBase() and LN.Base.ver(jugador, d and d.parte) or nil end, true)
C.atender("reordenar", function(_, jugador)
    if not listaBase() or not jugador then return nil end
    local ok, texto = LN.Almacen.reordenar(jugador)
    return { ok = ok, texto = texto }
end)
C.atender("resolver", function(d, jugador)
    if not listaBase() or not jugador then return nil end
    local ok, texto = LN.Almacen.resolver(d.id, jugador, d.cual)
    return { ok = ok, texto = texto }
end)
C.atender("quitarsitio", function(d) return listo() and LN.Almacen.deshacer(d.clave) end)
C.atender("recomendadas", function() return listaBase() and LN.Base.recomendar() end)
C.atender("reserva", function(d) return listaBase() and LN.Base.fijarReserva(d.id, d.cantidad) end)
C.atender("automatico", function(d, jugador) return listaBase() and LN.Puente.fijarAutomatico(d.valor == true, jugador) end)

C.atender("finalarma", function(_, jugador) return listo() and LN.Puente.terminarAlarma(jugador) end)
C.atender("lugar", function(d, jugador)
    if not jugador or not listo() then return { ok = false, motivo = "noDisponible" } end
    return LN.Lugares.poner(jugador, d)
end)
C.atender("menulugar", function(d) return listo() and LN.Puente.hayBase() and #LN.Puente.miembros() > 0 and LN.Lugares.en(d) or nil end)
C.atender("avanzado", function(d) return listo() and LN.Puente.abrirAvanzado(d.pagina, d.x, d.y) end)
C.atender("equipo", function(d, jugador) return listo() and jugador and LN.Ordenes.equipo(d.celdas, jugador) or nil end, true)
C.atender("quitarlugar", function(d) return listo() and LN.Lugares.quitar(d) end)
C.atender("refugio", function() return listo() and LN.Puente.tiene("refugio") and LN.Refugio.pedir() end)
C.atender("finrefugio", function() return listo() and LN.Refugio.terminar(true) end)
-- Lo que se ve de un vistazo en la página del equipo: peligro y lo que le falta a la base.
C.atender("vistazo", function(_, jugador)
    if not listo() then return nil end
    local t = { base = LN.Puente.hayBase(), alarma = LN.Puente.hayAlarma(), refugio = LN.Refugio.ver(), pendiente = LN.Puente.porHacer() }
    t.cocina, t.fuego = LN.Puente.cocina()
    t.radio = jugador and LN.Radio.ver(jugador)
    t.comida, t.linternas = jugador and LN.Puente.comidaHecha(jugador), LN.Luz.ver()
    return t
end, true)
C.atender("radio", function(d, jugador)
    if not listo() or not jugador then return nil end
    local ok, texto = LN.Radio.hacer(d.que, d.id, jugador)
    return { ok = ok, texto = texto }
end)
C.atender("senalar", function(d, jugador) return listo() and jugador and LN.Puente.senalar(jugador, d.x, d.y, d.z) end)
C.atender("guardados", function(d, jugador) return listo() and jugador and LN.Puente.guardados(d.claves, jugador) or {} end, true)
C.atender("despensa", function(d) return listo() and LN.Puente.marcarDespensa(d) end)
C.atender("cochebase", function(d) return listo() and LN.Puente.marcarCoche(d.id, d.si == true) end)

local function conCoches() return listo() and LN.Puente.tiene("coches") end
C.atender("vehiculo", function(d, jugador) return conCoches() and #LN.Puente.miembros() > 0 and LN.Vehiculos.menu(d.id, jugador) or nil end)
C.atender("marcarvehiculo", function(d)
    if not conCoches() then return false end
    if d.persona then return LN.Vehiculos.alternar(d.clave, d.persona) end
    return LN.Vehiculos.marcar(d.clave, d.uso, d.ids)
end)
C.atender("enderezar", function(d) return conCoches() and LN.Puente.enderezar(d.id) end)
C.atender("volveren", function(d, jugador)
    if not conCoches() then return { ok = false, motivo = "noDisponible" } end
    -- Si elegiste ese vehículo y no pueden usarlo, no se van andando: se quedan y se dice por qué.
    local motivo = LN.Regresos.impide(d.ids, jugador, d.coche)
    if motivo then
        LN.info("Volver en el vehiculo elegido: no (%s)", motivo)
        return { ok = false, motivo = motivo }
    end
    return LN.Ordenes.dar("volver", d.ids, jugador, d.coche)
end)
C.atender("coche", function(d) return listo() and LN.Misiones.rotarCoche(d.sentido) end)
C.atender("misiones", function(d)
    if not listo() or not LN.Puente.tiene("salidas") then return nil end
    return LN.Misiones.ver(d and d.ids)
end, true)
C.atender("zonas", function()
    if not listo() or not LN.Config.valor("MisionesEnMapa") then return nil end
    return LN.Misiones.zonas()
end, true)
C.atender("agrupar", function(d) return listo() and LN.Puente.tiene("grupos") and LN.Misiones.agrupar(d.nombre, d.ids) end)
C.atender("nuevogrupo", function(d) return listo() and LN.Puente.tiene("grupos") and LN.Misiones.nuevoGrupo(d.ids) end)

C.atender("resumen", function(_, jugador)
    if not jugador or not listo() then return nil end
    return LN.Encuentros.resumen(jugador)
end, true)
C.atender("conducta", function(_, jugador)
    if not jugador or not listo() then return { ok = false, motivo = "noDisponible" } end
    return LN.Ordenes.rotarConducta(jugador)
end)
C.atender("estados", function(_, jugador)
    if not jugador or not listo() then return nil end
    return LN.Vigilancia.estados(jugador)
end, true)
C.atender("posiciones", function(_, jugador)
    if not jugador or not listo() then return nil end
    return LN.Vigilancia.posiciones(jugador)
end, true)
C.atender("encuentro", function(d, jugador)
    if not jugador or not listo() then return nil end
    return LN.Encuentros.ver(d.contacto, jugador)
end, true)
C.atender("trato", function(d, jugador)
    if not jugador or not listo() then return { ok = false, motivo = "noDisponible" } end
    return LN.Encuentros.hacer(d.accion, d.contacto, jugador)
end)

C.atender("existencia", function(d) return listaBase() and LN.Existencias.poner(d.tipo, d.minimo) end)
C.atender("formacion", function(d, jugador) return listo() and LN.Formacion.ver(d.abierta, jugador) or nil end, true)
C.atender("meta", function(d) return listo() and LN.Puente.tiene("formacion") and LN.Formacion.fijar(d.id, d.habilidad, d.nivel) end)
C.atender("animo", function(_, jugador) return listo() and LN.Animo.ver(jugador) or nil end, true)
C.atender("animar", function(d, jugador) return listo() and LN.Puente.tiene("animo") and LN.Animo.hacer(d.id, d.accion, jugador) end)
C.atender("cenar", function(_, jugador) return listo() and LN.Puente.tiene("animo") and LN.Animo.cenar(jugador) end)
C.atender("obra", function(d, jugador) return listaBase() and LN.Puente.tiene("obras") and jugador and LN.Obras.pedir(d, jugador) or nil end)
C.atender("trazarmuro", function(d) return listaBase() and LN.Puente.trazarMuro(d, d.probar == true) or nil end)
C.atender("puertamuro", function(d) return listaBase() and LN.Puente.puertaMuro(d, d.probar == true) or nil end)
C.atender("cambiarmuro", function(d) return listaBase() and LN.Puente.cambiarMuro(d, d.probar == true) or nil end)
C.atender("girarlugar", function(d) return listo() and LN.Lugares.girar(d.n) end)
C.atender("limites", function(_, jugador) return listo() and jugador and LN.Planta.limites(jugador) or nil end)
C.atender("marcando", function() return LN.Puente.marcando() end)
C.atender("trazas", function() return listaBase() and LN.Trazas.ver() or nil end, true)
C.atender("fundar", function(d) return listo() and LN.Puente.fundar(d, d.probar == true) or nil end)
C.atender("ponalmacen", function(d) return listo() and LN.Puente.ponerAlmacen(d, d.probar == true) or nil end)
C.atender("asistente", function() return listo() and LN.Asistente.ver() or nil end, true)
C.atender("darcamas", function()
    if not listo() then return nil end
    local ok, texto = LN.Asistente.camas()
    return { ok = ok, texto = texto }
end)
C.atender("trabajar", function(_, jugador) return listo() and jugador and LN.Asistente.trabajar(jugador) or nil end)
C.atender("plano", function(_, jugador) return listaBase() and jugador and LN.Planta.ver(jugador) or nil end, true)
C.atender("planta", function(d) return listaBase() and LN.Planta.leer(d.z, d.nueva == true) or nil end, true)
-- Lo que ya hay de un tipo, para enseñarlo mientras se marca otro: { puntos = { { x, y, z, dir } }, zonas = { { x1, y1, x2, y2 } } }.
C.atender("marcas", function(d)
    if not listo() then return nil end
    if d.cual == "muro" or d.cual == "puerta" then return LN.Puente.trazoMuro() end
    if d.cual == "almacen" then return { puntos = LN.Puente.almacenes(), zonas = LN.Puente.zonasBase() or {} } end
    if d.cual == "base" then return { puntos = {}, zonas = LN.Puente.zonasBase() or {} } end
    return { puntos = d.cual == "obra" and LN.Obras.sitios() or LN.Lugares.sitios(d.cual), zonas = {} }
end)
C.atender("quitarobra", function(d) return listaBase() and LN.Obras.quitar(d.n) end)
C.atender("girarobra", function(d) return listaBase() and LN.Obras.girar(d.n) end)
C.atender("moverobra", function(d) return listaBase() and LN.Obras.mover(d.n, d.antes) end)
C.atender("cupoobras", function() return listaBase() and LN.Obras.cupo() or nil end)
C.atender("insistirobra", function(d) return listaBase() and LN.Obras.insistir(d.n) end)
C.atender("obras", function() return listaBase() and LN.Obras.catalogo() or {} end, true)
C.atender("vistaplano", function(d) return LN.Planos.vista(d.id, d.lado) or {} end)
C.atender("muro", function(d) return listaBase() and LN.Puente.llevarMuro(d.que) end)
C.atender("vecinos", function(_, jugador) return listo() and LN.Diplomacia.ver(jugador) or nil end, true)
C.atender("decirles", function(d, jugador) return listo() and LN.Puente.tiene("diplomacia") and jugador and LN.Puente.decirles(jugador, d.clave, d.que) or nil end)
C.atender("contestar", function(d, jugador) return listo() and LN.Puente.tiene("diplomacia") and jugador and LN.Puente.contestarles(jugador, d.clave, d.id, d.respuesta, d.frase) or nil end)
C.atender("buscarvecino", function(d, jugador) return listo() and LN.Puente.tiene("diplomacia") and jugador and LN.Diplomacia.buscar(d.clave, jugador) end)
local function conEquipo() return listo() and LN.Puente.tiene("equipo") end
C.atender("equipos", function(_, jugador) return listo() and LN.Equipo.ver(jugador) or nil end, true)
C.atender("guardarequipo", function(d) return conEquipo() and LN.Equipo.guardar(d.id, d.ocasion) or nil end)
C.atender("olvidarequipo", function(d) return conEquipo() and LN.Equipo.olvidar(d.id, d.ocasion) end)
C.atender("llevarequipo", function(d) return conEquipo() and LN.Equipo.poner(d.ocasion, d.tipo, d.n) end)
C.atender("ponerequipo", function(d) return conEquipo() and LN.Equipo.ahora(d.ocasion) or 0 end)
C.atender("equipomision", function(d) return conEquipo() and LN.Equipo.rotarMision(d.sentido) end)
C.atender("diario", function() return listo() and LN.Diario.ver() or nil end, true)
local MUDANZA = { preparar = "preparar", cancelar = "cancelar", aqui = "aqui", mapa = "mapa", descargar = "descargarAqui", pausa = "pausar", terminar = "terminar" }
C.atender("mudanza", function(d, jugador)
    if not jugador or not MUDANZA[d.que] or not listo() or not LN.Puente.tiene("mudanza") then return { ok = false, motivo = "noDisponible" } end
    local r = LN.Mudanza[MUDANZA[d.que]](jugador, d)
    return type(r) == "table" and r or { ok = r == true }
end)
C.atender("relevo", function(_, jugador) return listo() and LN.Relevo.ver(jugador) or nil end, true)
C.atender("relevar", function(d, jugador) return listo() and LN.Relevo.elegir(d.id, jugador) or { ok = false, motivo = "noDisponible" } end)
-- Sin id, todos. d: { id, cadena } o { id, preajuste }; sin ninguno solo consulta.
C.atender("horario", function(d)
    if not listo() or not LN.Puente.tiene("horario") then return nil end
    local t = { hora = getGameTime():getHour(), gente = {} }
    for _, id in ipairs(LN.Puente.miembros()) do
        if d.id == nil or d.id == id then
            if d.cadena then LN.Puente.fijarHorario(id, d.cadena) elseif d.preajuste then LN.Puente.preajustarHorario(id, d.preajuste) end
        end
        local cadena, propio = LN.Puente.horario(id)
        t.gente[#t.gente + 1] = { id = id, nombre = LN.Puente.nombre(id), cadena = cadena, propio = propio }
    end
    return t
end)

-- Lo pide la interfaz cada medio segundo; d.que: "saltar" o "alternar".
C.atender("autonomia", function(d, jugador)
    if not listo() or not jugador then return nil end
    if d.que == "saltar" then return LN.Autonomia.saltar(jugador) end
    if d.que == "alternar" then return LN.Autonomia.alternar(jugador) end
    return LN.Autonomia.paso(jugador, d)
end)
C.atender("tomas", function() return listaBase() and LN.Puente.tomas() or {} end)
C.atender("encargable", function(d, jugador) return listaBase() and LN.Puente.tiene("obras") and LN.Obras.encargable(d.que, jugador) or { ok = false, motivo = "sinBase" } end)
C.atender("encargarplato", function(d) return listaBase() and LN.Platos.encargar(d.id) end)
C.atender("ocio", function(_, jugador) return listo() and jugador and LN.Ocio.ver(jugador) or nil end, true)
C.atender("muebleocio", function(d, jugador) return listo() and jugador and LN.Ocio.mueble(d, jugador) or nil end)
C.atender("usarocio", function(d, jugador) return listo() and jugador ~= nil and LN.Ocio.usar(jugador, d) end)
C.atender("gustoocio", function(d) return listo() and LN.Ocio.cambiarGusto(d.que) end)

-- Tu personaje al volante. d.id: el vehículo; d.que: "ir", "elegir" (en el mapa), "parar" o nada para saber qué se puede.
C.atender("conducir", function(d, jugador)
    if not listo() or not jugador or not LN.Puente.tiene("conductor") then return nil end
    if d.que == "parar" then return LN.Conductor.parar() end
    if d.que == "ir" then return LN.Conductor.ir(d.id, jugador) end
    if d.que == "elegir" then return { ok = LN.Conductor.elegir(d.id, jugador), motivo = "sinMapa" } end
    return LN.Conductor.menu(d.id, jugador)
end)

-- Notas del mapa y registro de viajes.
C.atender("notas", function(_, jugador) return listo() and jugador and LN.Notas.ver(jugador) or nil end, true)
C.atender("borrarnota", function(d) return listo() and LN.Notas.borrar(d.n) end)
C.atender("viajes", function(d) return listo() and LN.Bitacora.ver(d.abierto) or nil end, true)
C.atender("vaciarviajes", function() return listo() and LN.Bitacora.vaciar() end)

-- Los que te siguen en otro vehículo. d.que: "venir", "parar" o nada para saber qué se puede.
C.atender("convoy", function(d, jugador)
    if not listo() or not jugador or not LN.Puente.tiene("convoy") then return nil end
    if d.que then return LN.Puente.mandarConvoy(d.id, jugador, d.que) end
    return LN.Puente.convoy(d.id, jugador)
end)

-- Por qué alguien tiene ese nivel en una tarea.
C.atender("porque", function(d)
    local o = LN.Catalogo.porId[d.orden]
    return listo() and o and o.categoria and LN.Puente.porque(d.id, o.categoria) or nil
end, true)


-- Cortar con soplete un vehículo entero ({ id }) o el elevador de un taller ({ x, y, z }).
local function marcado(clave) return LN.Vehiculos.uso(clave) ~= nil end
C.atender("desguace", function(d, jugador) return conCoches() and jugador and LN.Puente.menuDesguace(d, jugador, marcado) or nil end)
C.atender("desguazar", function(d, jugador)
    if not conCoches() or not jugador then return { ok = false, motivo = "noDisponible" } end
    local ok, motivo = LN.Puente.desguazar(d, jugador, marcado)
    return { ok = ok, motivo = motivo }
end)
local enMarcha = false
local function ponerEnMarcha()
    LN.Puente.ruedas(function() return LN.Config.valor("OcultarRuedas") end)
    LN.intentar("Rareza de los objetos", LN.Puente.medirRareza)
    LN.intentar("Reparto de tareas", LN.Puente.equilibrarReparto)
    LN.intentar("Ruta por carretera", LN.Puente.preferirCarretera)
    LN.intentar("Roles", LN.Comunidad.empezar)
    LN.intentar("Treguas", LN.Tregua.empezar)
    LN.intentar("Conductas", LN.Conducta.empezar)
    LN.intentar("Salidas", LN.Salidas.empezar)
    LN.intentar("Base", LN.Base.empezar)
    LN.intentar("Lugares", LN.Lugares.empezar)
    LN.intentar("Ventana de comercio", LN.Puente.arreglarComercio)
    LN.intentar("Comida hecha", LN.Puente.arreglarServir)
    LN.intentar("Mesa", LN.Puente.vigilarMesa, LN.Lugares.servir)
    LN.intentar("Pedidos", LN.Pedidos.empezar)
    LN.intentar("Radio", LN.Radio.empezar)
    LN.intentar("Luz", LN.Luz.empezar)
    LN.intentar("Guardias", LN.Guardia.empezar)
    LN.intentar("Misiones", LN.Misiones.empezar)
    LN.intentar("Suciedad", LN.Puente.vigilarSuciedad)
    LN.intentar("Carros", LN.Carros.empezar)
    LN.intentar("Almacen", LN.Almacen.empezar)
    LN.intentar("Obras", LN.Obras.empezar)
    LN.intentar("Practica", LN.Formacion.empezar)
    LN.intentar("Equipo", LN.Equipo.empezar)
    LN.intentar("Diario", LN.Diario.empezar)
    LN.intentar("Mudanza", LN.Mudanza.empezar)
    LN.intentar("Relevo", LN.Relevo.empezar)
    LN.intentar("Autonomia", LN.Autonomia.empezar)
    LN.intentar("Generador", LN.Generador.empezar)
    LN.intentar("Platos", LN.Platos.empezar)
    LN.intentar("Ocio", LN.Ocio.empezar)
    LN.intentar("Conductor", LN.Conductor.empezar)
    LN.intentar("Notas del mapa", LN.Notas.empezar)
    LN.intentar("Registro de viajes", LN.Bitacora.empezar)
    LN.intentar("Bolsas y cajas", LN.Puente.vigilarPaquetes)
    if enMarcha then return end
    enMarcha = true
    Events.EveryTenMinutes.Add(function() LN.intentar("Repasar roles", LN.Comunidad.repasar) end)
    Events.EveryTenMinutes.Add(function() LN.cada("Asistente", LN.Asistente.repasar) end)
    if listaBase() then Events.EveryTenMinutes.Add(function() LN.cada("Reservas", LN.Base.repasar, getSpecificPlayer(0)) end) end
    Events.EveryTenMinutes.Add(function() LN.cada("Agotados", LN.Vigilancia.avisarAgotados, getSpecificPlayer(0)) end)
    Events.OnTick.Add(function() LN.cada("Treguas", LN.Tregua.paso, getSpecificPlayer(0), getTimestampMs()) end)
    Events.EveryTenMinutes.Add(function() LN.cada("Almacen", LN.Almacen.repasar, getSpecificPlayer(0)) end)
    Events.OnTick.Add(function() LN.cada("Repaso del almacen", LN.Almacen.avanzar) end)
    if LN.Puente.tiene("accesos") then Events.EveryTenMinutes.Add(function() LN.cada("Accesos", LN.Accesos.repasar) end) end
    if LN.Puente.tiene("pedidos") then Events.EveryTenMinutes.Add(function() LN.cada("Pedidos", LN.Pedidos.repasar, getSpecificPlayer(0)) end) end
    if LN.Puente.tiene("radios") then Events.EveryTenMinutes.Add(function() LN.cada("Radio", LN.Radio.repasar, getSpecificPlayer(0)) end)
        Events.OnObjectAboutToBeRemoved.Add(function(o) LN.cada("Desenchufar", LN.Puente.desenchufar, o) end)
    end
    if LN.Puente.hayCarros() then Events.EveryTenMinutes.Add(function() LN.cada("Carros", LN.Carros.repasar) end) end
    if LN.Puente.tiene("refugio") then Events.OnTick.Add(function() LN.cada("Refugio", LN.Refugio.vigilar) end) end
    -- Antes que el microondas: un plato vale más que calentar piezas sueltas.
    if LN.Puente.tiene("platos") then
        Events.OnTick.Add(function() LN.cada("Platos", LN.Platos.vigilar) end)
        Events.EveryTenMinutes.Add(function() LN.cada("Recetas de cocina", LN.Platos.repasar, getSpecificPlayer(0)) end)
    end
    if LN.Puente.tiene("microondas") then
        Events.OnTick.Add(function()
            LN.cada("Microondas", LN.Puente.usarMicroondas)
            LN.cada("Comida olvidada", LN.Puente.recogerOlvidado, getSpecificPlayer(0))
            LN.cada("Comida servida", LN.Puente.vigilarServir, LN.Base.servida)
        end)
    end
    if LN.Puente.tiene("linternas") then
        Events.OnTick.Add(function() LN.cada("Luz", LN.Luz.vigilar) end)
        Events.EveryTenMinutes.Add(function() LN.cada("Pilas", LN.Luz.gastar) end)
    end
    if LN.Puente.tiene("paquetes") then Events.OnTick.Add(function() LN.cada("Bolsas y cajas", LN.Puente.mirarPaquetes, getTimestampMs()) end) end
    if LN.Puente.tiene("congelar") then Events.OnTick.Add(function() LN.cada("Congelar", LN.Puente.congelarSobrante) end) end
    if LN.Puente.tiene("guardias") then Events.OnTick.Add(function() LN.cada("Guardias", LN.Guardia.vigilar) end) end
    if LN.Puente.hayAftermath() then Events.OnTick.Add(function() LN.cada("Suciedad", LN.Puente.buscarSuciedad, getTimestampMs()) end) end
    if LN.Puente.tiene("coches") then
        Events.OnTick.Add(function() LN.cada("Regresos", LN.Regresos.paso, getTimestampMs()) end)
        Events.EveryTenMinutes.Add(function()
            LN.cada("Vehiculos", LN.Vehiculos.repasar)
            LN.cada("Cerraduras", LN.Vehiculos.abrir)
        end)
        if LN.Puente.tiene("aparcar") then Events.OnTick.Add(function() LN.cada("Aparcados", LN.Puente.enderezarRecientes, getTimestampMs()) end) end
    end
    if listaBase() then Events.EveryTenMinutes.Add(function() LN.cada("Existencias", LN.Existencias.repasar, getSpecificPlayer(0)) end) end
    if listaBase() then Events.EveryTenMinutes.Add(function() LN.cada("Clases", LN.Formacion.repasar, getSpecificPlayer(0)) end) end
    Events.EveryTenMinutes.Add(function() LN.cada("Animo", LN.Animo.repasar, getSpecificPlayer(0)) end)
    Events.EveryTenMinutes.Add(function() LN.cada("Diplomacia", LN.Diplomacia.repasar, getSpecificPlayer(0)) end)
    Events.OnTick.Add(function() LN.cada("Equipo", LN.Equipo.vigilar) end)
    Events.EveryTenMinutes.Add(function() LN.cada("Diario", LN.Diario.repasar) end)
    Events.EveryTenMinutes.Add(function() LN.cada("Mudanza", LN.Mudanza.repasar, getSpecificPlayer(0)) end)
    Events.OnTick.Add(function() LN.cada("Cuenta y descarga de la mudanza", LN.Mudanza.avanzar) end)
    Events.OnCreatePlayer.Add(function(n, jugador) if n == 0 then LN.intentar("Relevo", LN.Relevo.alNacer, jugador) LN.intentar("Autonomia", LN.Autonomia.empezar) end end)
    Events.OnTick.Add(function() LN.cada("Pasar el relevo", LN.Relevo.avanzar) end)
    if LN.Puente.tiene("generador") then Events.OnTick.Add(function() LN.cada("Generador", LN.Generador.vigilar) end) end
    if LN.Puente.tiene("ocio") then
        Events.OnTick.Add(function() LN.cada("Ocio", LN.Ocio.vigilar) end)
        Events.EveryTenMinutes.Add(function() LN.cada("Rato de ocio", LN.Ocio.repasar, getSpecificPlayer(0)) end)
        Events.OnObjectAboutToBeRemoved.Add(function(o) LN.cada("Retirar la rocola", LN.Ocio.alQuitar, o) end)
    end
    if LN.Puente.tiene("ruta") then
        Events.OnTick.Add(function() LN.cada("Guias de la ruta", LN.Puente.pasoGuias, getTimestampMs()) end)
        local proximo = 0
        Events.OnTick.Add(function()
            local ahora = getTimestampMs()
            if ahora < proximo then return end
            proximo = ahora + 200
            LN.cada("Recordar el camino", LN.Puente.recordarCamino, getSpecificPlayer(0))
        end)
    end
    if LN.Puente.tiene("conductor") then Events.OnTick.Add(function() LN.cada("Conductor", LN.Conductor.paso, getTimestampMs()) end) end
    if LN.Puente.tiene("notas") then
        Events.OnTick.Add(function() LN.cada("Notas del mapa", LN.Notas.paso, getSpecificPlayer(0), getTimestampMs()) end)
        Events.EveryTenMinutes.Add(function() LN.cada("Repaso de las notas", LN.Notas.repasar, getSpecificPlayer(0)) end)
    end
    if LN.Puente.tiene("bitacora") then Events.OnTick.Add(function() LN.cada("Registro de viajes", LN.Bitacora.paso, getTimestampMs()) end) end
    if LN.Puente.tiene("convoy") then Events.OnTick.Add(function() LN.cada("Convoy", LN.Puente.vigilarConvoy, getTimestampMs()) end) end
    if LN.Puente.tiene("formacion") then Events.EveryTenMinutes.Add(function() LN.cada("Carencias", LN.Formacion.avisarCarencias) end) end
    Events.OnTick.Add(function() LN.cada("Senal", LN.Puente.vigilarSenal, getSpecificPlayer(0)) end)
    if LN.Puente.tiene("salidas") then Events.OnTick.Add(function() LN.cada("Salidas", LN.Salidas.paso, getTimestampMs()) end) end
end

-- Antes de que Enhanced registre sus tareas, que es en OnGameStart.
Events.OnInitGlobalModData.Add(function() LN.intentar("Guardar el equipo", LN.Puente.prepararEquipo) end)

Events.OnGameStart.Add(function()
    LN.intentar("Depuracion", LN.Config.depurar)
    LN.info("Los Nuestros %s", LN.VERSION)
    LN.intentar("Revisar dependencias", revisar)
    if listo() then ponerEnMarcha() end
end)
