-- Página de la base: quién trabaja, qué hacer ante el peligro, sitios, vehículos, turnos y reservas.
-- Cada sección se pliega.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_FilasBusqueda"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_FilasAjustes"
require "LosNuestros/LN_FilasEquipo"
require "LosNuestros/LN_MenuSuelo"
require "LosNuestros/LN_FilasRadio"
require "LosNuestros/LN_FilasExistencias"
require "LosNuestros/LN_FilasObras"
require "LosNuestros/LN_FilasMudanza"
require "LosNuestros/LN_FilasHorario"

local C = LN.Tema.COLOR
local Comun, Busqueda, Comunidad = LN.UI.Filas, LN.UI.FilasBusqueda, LN.UI.FilasComunidad
local Filas = {}
LN.UI.FilasBase = Filas

local function reserva(r, contado, alCambiar)
    local c = LN.Categorias.porId[r.id]
    local hay = contado and tostring(r.hay) or "?"
    local color = r.minimo == 0 and C.tenue or not contado and C.regular or r.hay >= r.minimo and C.bien or r.hay * 2 >= r.minimo and C.regular or C.mal
    return {
        dibujar = Comun.numero, icono = c.icono, nombre = LN.T("Categoria_" .. r.id), colorValor = color, ayuda = LN.T("Reserva_Ayuda"),
        textoValor = r.minimo == 0 and hay or LN.T("Salida_Progreso", hay, tostring(r.minimo)),
        pulsar = function(d, x, ancho)
            local sentido = Comun.parteNumero(d, x, ancho)
            if not sentido then return end
            LN.Canal.pedir("reserva", { id = r.id, cantidad = Busqueda.paso(r.minimo, sentido) })
            alCambiar()
        end,
    }
end

-- Estado de cada uno -> icono y color. Quien no trabaja lleva un botón para asignarlo a la base.
local ESTADO = {
    trabaja = { "oficio", C.bien }, alDia = { "relajarse", C.bien }, defiende = { "conductadefender", C.bien }, guardia = { "puesto", C.bien }, duerme = { "duerme", C.radio },
    necesidades = { "hambre", C.regular }, sinMaterial = { "aviso", C.regular }, sinAlmacen = { "aviso", C.mal }, sinTareas = { "aviso", C.mal },
    ocio = { "relajarse", C.radio }, ejercicio = { "salud", C.bien },
    alarma = { "alerta", C.mal }, contigo = { "seguir", C.radio }, otra = { "mover", C.tenue },
}
local PENDIENTE = { alarma = true, contigo = true, otra = true }

local SECCION = {}

-- Lo que falta: icono de cada línea. Las que tienen solución la aplican con un clic; el resto dice qué hacer.
local FALTA = { agua = "agua", camas = "sincama", camaslibres = "cama", sitio = "almacen", cubo = "basura", cubolleno = "basura", fuera = "ordenar", cura = "catmedicina", curapedida = "catmedicina", compost = "podrida" }

function SECCION.falta(t, datos, _, h)
    local o = datos.orden
    for _, x in ipairs(o.faltas) do
        t[#t + 1] = x.id == "acceso" and {
            dibujar = Comun.detalle, parte = 0.42, icono = "acceso", color = C.regular, nombre = LN.T("Falta_acceso", x.dato), detalle = LN.T("Acceso_" .. x.causa),
            boton = LN.T("Falta_acceso_boton"), ayuda = LN.T("Acceso_" .. x.causa .. "_ayuda") .. (x.espera and " " .. LN.T("Acceso_Descansa", tostring(x.espera)) or ""), pulsar = function() Comun.senalar(x.lugar) end,
        } or {
            dibujar = Comun.detalle, parte = 0.68, icono = FALTA[x.id], color = x.nivel == "mal" and C.mal or C.regular, nombre = LN.T("Falta_" .. x.id, x.dato or ""),
            boton = LN.T((x.puede or x.id == "curapedida") and "Falta_" .. x.id .. "_boton" or "Falta_Como"), ayuda = x.causa and LN.T("Quema_" .. x.causa) or LN.T("Falta_" .. x.id .. "_ayuda", x.quienes or ""),
            pulsar = x.id == "curapedida" and function() h.irA("busqueda") end or function() Comun.pedirYDecir("resolver", { id = x.id, cual = x.cual }, h) end,
        }
    end
    if #o.faltas == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T(o.mirado and "Falta_Nada" or "Falta_SinMirar") } end
    if o.agua and o.agua.estado ~= "pronto" then
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.5, icono = "agua", color = o.agua.estado == "bien" and C.bien or C.tenue, nombre = LN.T("Agua_Titulo"),
            detalle = LN.T("Agua_" .. o.agua.estado, tostring(o.agua.dias or "")), ayuda = LN.T("Agua_ayuda"),
        }
    end
    t[#t + 1] = {
        dibujar = Comun.accion, icono = "ordenar", nombre = LN.T("Almacen_Reordenar"), ayuda = LN.T("Almacen_Reordenar_ayuda"),
        pulsar = function() Comun.pedirYDecir("reordenar", nil, h) end,
    }
    for _, p in ipairs(o.puestas) do
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.5, icono = "almacen", color = C.tenue, nombre = LN.T("Almacen_Puesta", p.nombre), detalle = p.tipos, boton = LN.T("Lugar_Quitar"), ayuda = LN.T("Almacen_Puesta_ayuda"),
            pulsar = function()
                LN.Canal.pedir("quitarsitio", { clave = p.clave })
                h.decir(LN.T("Almacen_Puesta_Quitada", p.nombre), C.bien)
                h.actualizar()
            end,
        }
    end
end

function SECCION.trabajo(t, datos, r, h)
    local de = {}
    for _, p in ipairs(r.integrantes) do de[p.id] = p end
    if datos.alarma then Comun.boton(t, "alerta", "Trabajo_FinAlarma", "finalarma", h.actualizar) end
    for _, q in ipairs(datos.trabajo) do
        local p, e = de[q.id], ESTADO[q.estado]
        if p then
            local propio = q.estado ~= "trabaja" and q.estado ~= "otra" and LN.T("Trabajo_" .. q.estado)
            t[#t + 1] = {
                dibujar = Comun.detalle, parte = 0.45, icono = e[1], color = e[2], nombre = p.nombre, detalle = propio or p.actividad,
                boton = PENDIENTE[q.estado] and LN.T("Trabajo_Boton") or nil,
                ayuda = LN.T(PENDIENTE[q.estado] and "Trabajo_Asignar" or "Trabajo_" .. q.estado .. "_ayuda"),
                pulsar = PENDIENTE[q.estado] and function() h.ordenar("asignar", { ok = true }, { q.id }) end or nil,
            }
        end
    end
    if datos.cocina then
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.3, icono = "cocinar", color = datos.cocina == "lista" and C.bien or C.regular, nombre = LN.T("Cocina"),
            detalle = LN.UI.FilasEquipo.cocina(datos), ayuda = LN.T("Cocina_" .. datos.cocina .. "_ayuda"),
        }
    end
    t[#t + 1] = LN.UI.FilasEquipo.comida(datos)
    LN.UI.FilasEquipo.caducidad(t, datos)
    t[#t + 1] = LN.UI.FilasEquipo.linternas(datos)
end

-- Los mismos ajustes que en su página, donde hacen falta.
function SECCION.peligro(t, datos, _, h)
    if datos.refugio.motivo then Comun.boton(t, "refugio", "Refugio_Terminar", "finrefugio", h.actualizar)
    else Comun.boton(t, "refugio", "Refugio_Pedir", "refugio", h.actualizar) end
    for _, d in ipairs(LN.Config.LISTA) do
        if d.grupo == "Peligro" then t[#t + 1] = LN.UI.FilasAjustes.opcion(d, h.valores[d.id], h.actualizar) end
    end
end

-- Un lugar puesto por el jugador: el botón lo quita y el resto de la fila lleva hasta él con una flecha.
local function sitio(t, icono, nombre, detalle, mal, pedido, h, l)
    t[#t + 1] = {
        dibujar = Comun.detalle, hondo = true, parte = 0.4, icono = icono, color = mal and C.mal or C.bien, nombre = nombre, detalle = detalle,
        boton = LN.T("Lugar_Quitar"), ayuda = LN.T("Lugar_ayuda"),
        pulsar = function(d, x, ancho)
            if not Comun.enBoton(d, x, ancho) then return Comun.senalar({ x = l.x, y = l.y, z = l.z, nombre = nombre }) end
            LN.Canal.pedir("quitarlugar", pedido)
            h.actualizar()
        end,
    }
end

local function poner(t, cual, h)
    t[#t + 1] = {
        dibujar = Comun.accion, hondo = true, icono = "mas", nombre = LN.T("Lugar_Anadir"), ayuda = LN.T("Lugar_Aqui_" .. cual .. "_ayuda"),
        pulsar = function()
            local ok, texto = LN.UI.MenuSuelo.poner({ cual = cual })
            h.decir(texto, ok and C.bien or C.mal)
            h.actualizar()
        end,
    }
end

local function aDistancia(l) return LN.T("Panel_Distancia", tostring(l.distancia)) end

-- Tipos de lugar, cada uno con los suyos dentro. detalle(l) devuelve el texto y si algo va mal.
local LUGARES = {
    { id = "guardia", icono = "puesto", detalle = function(l)
        local quien = l.quien or LN.T("Lugar_Guardia_Nadie")
        return l.luz == false and LN.T("Lugar_Guardia_Oscuro", quien) or LN.T("Lugar_Guardia_Cubierto", quien, aDistancia(l)), l.luz == false
    end },
    { id = "aparcar", icono = "aparcar", detalle = function(l) return aDistancia(l), false end },
    { id = "servir", icono = "servir", detalle = function(l)
        return l.quitada and Comunidad.motivo("sinMesa") or LN.T("Lugar_Platos", tostring(l.platos), aDistancia(l)), l.quitada
    end },
    { id = "quema", icono = "quema", detalle = function(l)
        return l.fallo and Comunidad.motivo("quema" .. l.fallo) or LN.T("Lugar_Cuerpos", tostring(l.cuerpos), aDistancia(l)), l.fallo ~= nil
    end },
    { id = "refugio", icono = "refugio", uno = true, detalle = function(l) return aDistancia(l), false end },
}

function SECCION.lugares(t, datos, _, h)
    local l = datos.lugares
    for _, q in ipairs(LUGARES) do
        local puestos, clave = l[q.id] or {}, "lugar" .. q.id
        if q.uno then puestos = l[q.id] and { l[q.id] } or {} end
        local mal = false
        for _, x in ipairs(puestos) do
            local _, falla = q.detalle(x)
            mal = mal or falla
        end
        local abierta = not h.cerradas[clave]
        t[#t + 1] = {
            dibujar = Comun.padre, icono = q.icono, color = mal and C.mal or #puestos > 0 and C.bien or C.apagado, nombre = LN.T("Lugar_Tipo_" .. q.id), abierta = abierta,
            detalle = #puestos == 0 and LN.T("Lugar_Ninguno") or tostring(#puestos), colorDetalle = mal and C.mal or nil, ayuda = LN.T("Lugar_Aqui_" .. q.id .. "_ayuda"),
            pulsar = function()
                h.cerradas[clave] = abierta
                h.actualizar()
            end,
        }
        if abierta then
            for i, x in ipairs(puestos) do
                local detalle, falla = q.detalle(x)
                sitio(t, q.icono, x.nombre or LN.T("Lugar_Uno_" .. q.id, tostring(i)), detalle, falla, { cual = q.id, n = not q.uno and i or nil }, h, x)
            end
            if q.id == "quema" and l.para and not (l.para.gasolina and l.para.mechero) then
                t[#t + 1] = { dibujar = Comun.nota, hondo = true, nombre = LN.T(l.para.gasolina and "Lugar_SinMechero" or l.para.mechero and "Lugar_SinGasolina" or "Lugar_SinNada") }
            end
            if not (q.uno and #puestos > 0) then poner(t, q.id, h) end
        end
    end
    if l.zonas then
        local z = l.zonas.lugar
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.4, icono = z and "zonaoscura" or "luz", color = z and C.regular or C.bien, nombre = LN.T("Lugar_Zonas"), ayuda = LN.T("Lugar_Zonas_ayuda"),
            detalle = z and LN.T("Lugar_Zonas_Cuantas", tostring(l.zonas.oscuras), tostring(l.zonas.total), aDistancia(z)) or LN.T("Lugar_Zonas_Ninguna"),
            pulsar = z and function() Comun.senalar({ x = z.x, y = z.y, z = z.z, nombre = LN.T("Senal_Zona") }) end or nil,
        }
    end
end

function SECCION.coches(t, datos, _, h)
    t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T(#datos.coches == 0 and "CocheBase_Ninguno" or h.valores.VaciarCoches and "CocheBase_Nota" or "CocheBase_NotaDos") }
    for _, v in ipairs(datos.coches) do
        t[#t + 1] = {
            dibujar = Comun.casilla, icono = "coche", valor = v.marcado, nombre = LN.T(v.cerrado and "CocheBase_Cerrado" or "CocheBase_Objetos", v.nombre, tostring(v.objetos)),
            ayuda = LN.T("CocheBase_ayuda"),
            pulsar = function()
                if not LN.Canal.pedir("cochebase", { id = v.id, si = not v.marcado }) then h.decir(LN.T("CocheBase_Tope"), C.mal) end
                h.actualizar()
            end,
        }
    end
end

function SECCION.turnos(t, datos, r, h)
    for _, o in ipairs(LN.Catalogo.ORDENES) do
        if o.seccion == "asignacion" then t[#t + 1] = Comunidad.orden(o, r.ordenes[o.id], h.ordenar) end
    end
    t[#t + 1] = {
        dibujar = Comun.casilla, icono = "automatico", nombre = LN.T("Base_Automatico"), valor = datos.automatico, ayuda = LN.T("Base_Automatico_ayuda"),
        pulsar = function()
            LN.Canal.pedir("automatico", { valor = not datos.automatico })
            h.actualizar()
        end,
    }
end

function SECCION.reservas(t, datos, _, h)
    t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Reserva_" .. datos.motivo) }
    for _, x in ipairs(datos.reservas) do t[#t + 1] = reserva(x, datos.contado, h.actualizar) end
end

function SECCION.horario(t, _, _, h) LN.UI.FilasHorario.seccion(t, h) end
function SECCION.existencias(t, datos, _, h) LN.UI.FilasExistencias.seccion(t, datos.existencias, h) end
function SECCION.obras(t, datos, _, h) LN.UI.FilasObras.seccion(t, datos.obras, h) end
function SECCION.mudanza(t, datos, _, h)
    LN.UI.FilasMudanza.seccion(t, datos.mudanza, h)
    Busqueda.salidas(t, datos.salidas, "mudanza")
end
function SECCION.radio(t, datos, _, h) if datos.radio then LN.UI.FilasRadio.radio(t, datos.radio, h) end end
function SECCION.avisos(t, datos) LN.UI.FilasRadio.avisos(t, datos.avisos) end

local ORDEN = {
    { id = "falta", icono = "falta", texto = "Falta_Titulo", base = true }, { id = "radio", icono = "radio", texto = "Radio_Titulo" },
    { id = "trabajo", icono = "integrantes", texto = "Trabajo_Titulo", base = true }, { id = "peligro", icono = "horda", texto = "Grupo_Peligro", base = true },
    { id = "lugares", icono = "zona", texto = "Lugar_Titulo", base = true }, { id = "coches", icono = "maletero", texto = "CocheBase_Titulo", base = true },
    { id = "reservas", icono = "reserva", texto = "Reserva_Titulo" }, { id = "existencias", icono = "existencias", texto = "Existencia_Titulo", base = true },
    { id = "obras", icono = "obras", texto = "Obra_Titulo", base = true },
    { id = "mudanza", icono = "mudanza", texto = "Mudanza_Titulo", base = true },
    { id = "horario", icono = "turnolibre", texto = "Horario_Titulo" }, { id = "turnos", icono = "asignar", texto = "Seccion_asignacion" },
    { id = "avisos", icono = "aviso", texto = "Avisos_Titulo" },
}

--- datos: respuesta de "base". r: respuesta de "panel" para la selección. cerradas: { [sección] = true }.
-- h: { ordenar(orden, estado, ids), actualizar(), decir(texto, color), valores }.
function Filas.crear(datos, r, cerradas, h)
    local t = {}
    h.cerradas = cerradas
    if not datos.base or not datos.almacen then t[1] = { dibujar = Comun.nota, nombre = LN.T(datos.base and "Base_SinAlmacen" or "Base_SinBase") } end
    for _, s in ipairs(ORDEN) do
        if datos.base or not s.base then
            t[#t + 1] = {
                dibujar = Comun.seccion, icono = s.icono, nombre = LN.T(s.texto), abierta = not cerradas[s.id],
                pulsar = function()
                    cerradas[s.id] = not cerradas[s.id]
                    h.actualizar()
                end,
            }
            if not cerradas[s.id] then SECCION[s.id](t, datos, r, h) end
        end
    end
    t[#t + 1] = { dibujar = Comun.titulo, icono = "explorar", nombre = LN.T("Salida_Fuera") }
    local antes = #t
    Busqueda.salidas(t, datos.salidas, "reserva")
    if #t == antes then t[#t] = nil end
    Busqueda.informe(t, datos.informes, "reserva")
    return t
end

return Filas
