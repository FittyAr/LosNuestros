-- Página de la base: quién trabaja, qué hacer ante el peligro, sitios, vehículos, turnos y reservas.
-- Cada subpestaña lleva una o dos columnas.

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
require "LosNuestros/LN_FilasCocina"

local C = LN.Tema.COLOR
local Comun, Busqueda, Comunidad = LN.UI.Filas, LN.UI.FilasBusqueda, LN.UI.FilasComunidad
local Filas = {}
LN.UI.FilasBase = Filas

-- Estado de cada uno -> icono y color. Quien no trabaja lleva un botón para asignarlo a la base.
local ESTADO = {
    trabaja = { "oficio", C.bien }, alDia = { "relajarse", C.bien }, defiende = { "conductadefender", C.bien }, guardia = { "puesto", C.bien }, duerme = { "duerme", C.radio },
    necesidades = { "hambre", C.regular }, sinMaterial = { "aviso", C.regular }, sinAlmacen = { "aviso", C.mal }, sinTareas = { "aviso", C.mal },
    ocio = { "relajarse", C.radio }, ejercicio = { "ejercicio", C.bien },
    alarma = { "alerta", C.mal }, contigo = { "seguir", C.radio }, otra = { "mover", C.tenue },
}
local PENDIENTE = { alarma = true, contigo = true, otra = true }

local SECCION = {}

-- Lo que falta: icono de cada línea. Las que tienen solución la aplican con un clic; el resto dice qué hacer.
local FALTA = { comida = "catcomida", agua = "agua", camas = "sincama", camaslibres = "cama", sitio = "almacen", cubo = "basura", cubolleno = "basura", fuera = "ordenar", cura = "catmedicina", curapedida = "catmedicina", compost = "podrida", hervir = "agua", lluvia = "agua", abrelatas = "catcomida", gasolina = "gasolina", abono = "cultivar", secadero = "obras", molino = "obras" }

local function estadoGenerador(g, toda)
    if g.encendido then return toda and "toda" or "encendido", C.bien end
    if g.roto then return "roto", C.mal end
    if g.techo then return "techo", C.regular end
    if g.reserva and g.parte > 0 then return "reserva", C.tenue end
    if not g.conectado then return "suelto", C.tenue end
    return g.parte == 0 and "vacio" or "apagado", C.regular
end

-- Encarga una estructura del menú del juego: el sitio se señala sobre el escenario.
local function construir(que, h)
    local e = LN.Canal.pedir("encargable", { que = que })
    if not e or not e.ok then return h.decir(LN.T("Motivo_" .. (e and e.motivo or "noDisponible")), C.mal) end
    LN.UI.Marcador.empezar({ cual = "obra", id = e.id, que = e.que, giros = e.giros, nombre = e.nombre })
end

function SECCION.falta(t, datos, h)
    local o = datos.orden
    for _, x in ipairs(o.faltas) do
        t[#t + 1] = x.id == "acceso" and {
            dibujar = Comun.detalle, parte = 0.42, icono = "acceso", color = C.regular, nombre = LN.T("Falta_acceso", x.dato), detalle = LN.T("Acceso_" .. x.causa),
            boton = LN.T("Falta_acceso_boton"), ayuda = LN.T("Acceso_" .. x.causa .. "_ayuda") .. (x.espera and " " .. LN.T("Acceso_Descansa", tostring(x.espera)) or ""), pulsar = function() Comun.senalar(x.lugar) end,
        } or {
            dibujar = Comun.detalle, parte = 0.68, icono = FALTA[x.id], color = x.nivel == "mal" and C.mal or C.regular, nombre = LN.T("Falta_" .. x.id, x.dato or ""),
            boton = LN.T(x.construir and "Falta_Construir" or (x.puede or x.id == "curapedida") and "Falta_" .. x.id .. "_boton" or "Falta_Como"), ayuda = x.causa and LN.T("Quema_" .. x.causa) or LN.T("Falta_" .. x.id .. "_ayuda", x.explica and x.explica[1] or x.quienes or "", x.explica and x.explica[2] or ""),
            pulsar = x.construir and function() construir(x.construir, h) end or x.id == "curapedida" and function() h.irA("busqueda") end or function() Comun.pedirYDecir("resolver", { id = x.id, cual = x.cual }, h) end,
        }
    end
    if #o.faltas == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T(o.mirado and "Falta_Nada" or "Falta_SinMirar") } end
    if o.agua and o.agua.estado ~= "pronto" then
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.5, icono = "agua", color = o.agua.estado == "bien" and C.bien or C.tenue, nombre = LN.T("Agua_Titulo"),
            detalle = LN.T("Agua_" .. o.agua.estado, tostring(o.agua.dias or "")), ayuda = LN.T("Agua_ayuda"),
        }
    end
    for i, g in ipairs(o.generador and o.generador.lista or {}) do
        local estado, color = estadoGenerador(g, o.generador.toda)
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.36, icono = "generador", color = color, nombre = LN.T("Generador_Titulo") .. (#o.generador.lista > 1 and " " .. i or ""),
            detalle = LN.T("Generador_" .. estado, tostring(g.parte)), ayuda = LN.T("Generador_" .. estado .. "_ayuda") .. " " .. LN.T("Generador_Litros", tostring(o.generador.litros)),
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

function SECCION.trabajo(t, datos, h)
    t[#t + 1] = {
        dibujar = Comun.casilla, icono = "automatico", nombre = LN.T("Base_Automatico"), valor = datos.automatico, ayuda = LN.T("Base_Automatico_ayuda"),
        pulsar = function()
            LN.Canal.pedir("automatico", { valor = not datos.automatico })
            h.actualizar()
        end,
    }
    if datos.alarma then Comun.boton(t, "alerta", "Trabajo_FinAlarma", "finalarma", h.actualizar) end
    for _, q in ipairs(datos.trabajo) do
        local e = ESTADO[q.estado]
        if q.nombre then
            local propio = q.estado ~= "trabaja" and q.estado ~= "otra" and LN.T("Trabajo_" .. q.estado)
            t[#t + 1] = {
                dibujar = Comun.detalle, parte = 0.45, icono = e[1], color = e[2], nombre = q.nombre, detalle = propio or q.actividad,
                boton = PENDIENTE[q.estado] and LN.T("Trabajo_Boton") or nil,
                ayuda = LN.T(PENDIENTE[q.estado] and "Trabajo_Asignar" or "Trabajo_" .. q.estado .. "_ayuda"),
                pulsar = PENDIENTE[q.estado] and function() h.ordenar("asignar", { ok = true }, { q.id }) end or nil,
            }
        end
    end
    t[#t + 1] = LN.UI.FilasEquipo.linternas(datos)
end

-- Los mismos ajustes que en su página, donde hacen falta.
function SECCION.peligro(t, datos, h)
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

function SECCION.lugares(t, datos, h)
    local l = datos.lugares
    for _, q in ipairs(LUGARES) do
        local puestos = l[q.id] or {}
        if q.uno then puestos = l[q.id] and { l[q.id] } or {} end
        local mal = false
        for _, x in ipairs(puestos) do
            local _, falla = q.detalle(x)
            mal = mal or falla
        end
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.5, icono = q.icono, color = mal and C.mal or #puestos > 0 and C.bien or C.apagado, nombre = LN.T("Lugar_Tipo_" .. q.id), boton = LN.T("Marcar_Boton"),
            detalle = #puestos == 0 and LN.T("Lugar_Ninguno") or tostring(#puestos), colorDetalle = mal and C.mal or nil, ayuda = LN.T("Lugar_Aqui_" .. q.id .. "_ayuda"),
            pulsar = function() LN.UI.Marcador.empezar({ cual = q.id }) end,
        }
        for i, x in ipairs(puestos) do
            local detalle, falla = q.detalle(x)
            sitio(t, q.icono, x.nombre or LN.T("Lugar_Uno_" .. q.id, tostring(i)), detalle, falla, { cual = q.id, n = not q.uno and i or nil }, h, x)
        end
        if q.id == "quema" and l.para and not (l.para.gasolina and l.para.mechero) then
            t[#t + 1] = { dibujar = Comun.nota, hondo = true, nombre = LN.T(l.para.gasolina and "Lugar_SinMechero" or l.para.mechero and "Lugar_SinGasolina" or "Lugar_SinNada") }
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

function SECCION.coches(t, datos, h)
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

function SECCION.fuera(t, datos)
    local antes = #t
    Busqueda.salidas(t, datos.salidas, "reserva")
    if #t == antes then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Reserva_" .. datos.motivo) } end
    Busqueda.informe(t, datos.informes, "reserva")
end

function SECCION.reservas(t, datos, h) LN.UI.FilasExistencias.seccion(t, datos, h) end
function SECCION.cocina(t, datos, h) LN.UI.FilasCocina.cocina(t, datos, h) end
function SECCION.platos(t, datos, h) LN.UI.FilasCocina.platos(t, datos, h) end
function SECCION.horario(t, _, h) LN.UI.FilasHorario.seccion(t, h) end
function SECCION.ejercicio(t, _, h) LN.UI.FilasHorario.ejercicio(t, h) end
function SECCION.obras(t, datos, h) LN.UI.FilasObras.seccion(t, datos, h) end
function SECCION.obradetalle(t, datos, h) LN.UI.FilasObras.detalle(t, datos, h) end
function SECCION.mudanza(t, datos, h) LN.UI.FilasMudanza.lista(t, datos.mudanza, h) end
function SECCION.mudanzadetalle(t, datos, h) LN.UI.FilasMudanza.detalle(t, datos, h) end
function SECCION.radio(t, datos, h) if datos.radio then LN.UI.FilasRadio.radio(t, datos.radio, h) end end
function SECCION.avisos(t, datos, h) LN.UI.FilasRadio.avisos(t, datos.avisos, h) end

-- Subpestañas: qué secciones lleva cada columna. icono y título, solo donde hay más de una.
Filas.SUBS = {
    { id = "estado", icono = "falta", sola = true, { "falta" }, { "fuera" } },
    { id = "gente", icono = "integrantes", sola = true, { "trabajo", "ejercicio" }, { "horario" } },
    { id = "cocina", icono = "cocinar", sola = true, { "cocina" }, { "platos" } },
    { id = "reservas", icono = "reserva", sola = true, { "reservas" } },
    { id = "lugares", icono = "zona", sola = true, { "lugares" }, { "coches" } },
    { id = "plano", icono = "plano", sola = true, plano = true },
    { id = "obras", icono = "obras", sola = true, { "obras" }, { "obradetalle" } },
    { id = "mudanza", icono = "mudanza", sola = true, { "mudanza" }, { "mudanzadetalle" } },
    { id = "peligro", icono = "horda", sola = true, { "peligro" } },
    { id = "radio", icono = "radio", sola = true, { "radio" }, { "avisos" } },
}
local TITULO = {
    falta = { "falta", "Falta_Titulo" }, fuera = { "explorar", "Salida_Fuera" }, trabajo = { "integrantes", "Trabajo_Titulo" }, horario = { "turnolibre", "Horario_Titulo" }, ejercicio = { "ejercicio", "Ejercicio" }, cocina = { "catcomida", "Comida" }, platos = { "quema", "Plato_AlFuego" },
    lugares = { "zona", "Lugar_Titulo" }, coches = { "maletero", "CocheBase_Titulo" },
    radio = { "radio", "Radio_Titulo" }, avisos = { "aviso", "Avisos_Titulo" },
}
local SIN_BASE = { reservas = true, radio = true, avisos = true, horario = true, fuera = true } -- Las que valen también sin base.

--- datos: respuesta de "base" para esa parte. h: { ordenar(orden, estado, ids), actualizar(), decir(texto, color), valores, cerradas }.
function Filas.crear(datos, sub, h)
    local columnas = {}
    for _, s in ipairs(Filas.SUBS) do
        for i, secciones in ipairs(s.id == sub and s or {}) do
            local t = {}
            if i == 1 and (not datos.base or not datos.almacen) then
                t[1] = {
                    dibujar = Comun.detalle, parte = 1, icono = "base", color = C.regular, nombre = LN.T(datos.base and "Base_SinAlmacen" or "Base_SinBase"), boton = LN.T("Asistente_Boton"),
                    ayuda = LN.T("Asistente_Boton_ayuda"), pulsar = function() h.irA("asistente") end,
                }
            end
            for _, id in ipairs(secciones) do
                if datos.base or SIN_BASE[id] then
                    if TITULO[id] then t[#t + 1] = { dibujar = Comun.titulo, icono = TITULO[id][1], nombre = LN.T(TITULO[id][2]) } end
                    SECCION[id](t, datos, h)
                end
            end
            columnas[i] = t
        end
    end
    return columnas[1], columnas[2]
end

return Filas
