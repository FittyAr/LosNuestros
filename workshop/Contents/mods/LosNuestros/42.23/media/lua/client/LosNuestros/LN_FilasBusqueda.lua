-- Página de búsqueda: la lista de lo que hace falta, quién está fuera y qué se puede pedir.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Buscador"
require "LosNuestros/LN_Categorias"

local C = LN.Tema.COLOR
local Comun, Buscador = LN.UI.Filas, LN.UI.Buscador
local Filas = {}
LN.UI.FilasBusqueda = Filas

-- Cantidades que recorre el - y el +. 0 es "todo lo que puedan".
local PASOS = { 0, 1, 2, 3, 5, 10, 15, 20, 30, 50, 100, 200, 500 }

function Filas.paso(cantidad, sentido)
    local i = 1
    for n, v in ipairs(PASOS) do if v <= cantidad then i = n end end
    return PASOS[math.max(1, math.min(#PASOS, i + sentido))]
end

local FASE = { yendo = "patrullar", buscando = "buscar", volviendo = "volver", encoche = "coche", refugiado = "hora", perdido = "perdido" }

local function pedir(clave, cantidad) LN.Canal.pedir("pedir", { clave = clave, cantidad = cantidad }) end

--- "3 de 10" o "3", con color según lo que falte.
function Filas.progreso(p)
    if p.cantidad == 0 then return tostring(p.hechos), p.hechos > 0 and C.bien or C.tenue end
    return LN.T("Salida_Progreso", tostring(p.hechos), tostring(p.cantidad)), p.hechos >= p.cantidad and C.bien or C.regular
end

--- Filas con el contenido de una salida o de un informe.
function Filas.contenido(t, lista)
    for _, p in ipairs(lista) do
        local nombre, textura, icono = Buscador.pedido(p.clave)
        local texto, color = Filas.progreso(p)
        t[#t + 1] = { dibujar = Comun.detalle, icono = icono, textura = textura, nombre = nombre, detalle = texto, colorDetalle = color }
    end
end

function Filas.salidas(t, salidas, origen)
    for _, s in ipairs(salidas) do
        if s.origen == origen then
            for _, p in ipairs(s.gente) do
                t[#t + 1] = {
                    dibujar = Comun.detalle, icono = FASE[p.fase], color = p.fase == "perdido" and C.mal or C.radio,
                    nombre = p.nombre, detalle = LN.T("Fase_" .. p.fase), ayuda = LN.T("FaseAyuda_" .. p.fase),
                }
            end
            Filas.contenido(t, s.lista)
            if #s.lista == 0 then
                t[#t + 1] = { dibujar = Comun.detalle, icono = "objeto", nombre = LN.T("Salida_Cosas"), detalle = tostring(s.total), colorDetalle = C.bien }
            end
        end
    end
end

function Filas.informe(t, informes, origen)
    for _, i in ipairs(informes) do
        if i.origen == origen then
            t[#t + 1] = { dibujar = Comun.titulo, icono = "informe", nombre = LN.T("Salida_Ultima", tostring(math.max(1, math.floor(i.horas + 0.5)))) }
            t[#t + 1] = {
                dibujar = Comun.detalle, icono = i.completa and "marcada" or "integrantes", color = i.completa and C.bien or C.tenue,
                nombre = #i.nombres > 0 and table.concat(i.nombres, ", ") or LN.T("Salida_Nadie"), detalle = LN.T("Salida_Total", tostring(i.total)), parte = 0.7,
            }
            if i.coche then
                t[#t + 1] = { dibujar = Comun.detalle, icono = "coche", nombre = i.coche, detalle = LN.T("Salida_Maletero", tostring(i.maletero or 0)), parte = 0.7 }
            end
            if #i.perdidos > 0 then
                t[#t + 1] = { dibujar = Comun.detalle, icono = "perdido", color = C.mal, nombre = table.concat(i.perdidos, ", "), detalle = LN.T("Salida_Perdidos"), parte = 0.7 }
            end
            Filas.contenido(t, i.lista)
            return
        end
    end
end

--- Añade a una casilla lo que ya hay en la base de eso.
local function conGuardado(fila, l)
    if not l then return fila end
    local pulsar = fila.pulsar
    fila.guardado, fila.textoGuardado, fila.ayuda = l, LN.T("Guardado_En", tostring(l.n), tostring(l.distancia)), LN.T("Guardado_ayuda", l.nombre)
    fila.pulsar = function(d, x, ancho)
        if Comun.enGuardado(d, x, ancho) then Comun.senalar(l) else pulsar(d, x, ancho) end
    end
    return fila
end

-- Primero lo que ya está en la base, sin cambiar el orden del resto.
local function encontrados(texto)
    local claves, hay, resto = {}, {}, {}
    local lista = Buscador.buscar(texto)
    for i, e in ipairs(lista) do claves[i] = "t:" .. e.tipo end
    local guardados = LN.Canal.pedir("guardados", { claves = claves }) or {}
    for i, e in ipairs(lista) do table.insert(guardados[claves[i]] and hay or resto, e) end
    for _, e in ipairs(resto) do hay[#hay + 1] = e end
    return hay, guardados
end

local function objetos(texto, enLista, alCambiar)
    local t = {}
    local lista, guardados = encontrados(texto)
    for _, e in ipairs(lista) do
        local clave = "t:" .. e.tipo
        local _, textura = Buscador.objeto(e.tipo)
        t[#t + 1] = conGuardado({
            dibujar = Comun.casilla, icono = "objeto", textura = textura, nombre = e.nombre, valor = enLista[clave] ~= nil,
            ayuda = LN.T("Busqueda_Anadir", e.nombre),
            pulsar = function()
                pedir(clave, enLista[clave] == nil and 1 or nil)
                alCambiar()
            end,
        }, guardados[clave])
    end
    if #t == 0 then t[1] = { dibujar = Comun.nota, nombre = LN.T("Busqueda_SinResultados") } end
    return t
end

local function lista(t, datos, h)
    if #datos.lista == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Busqueda_Vacia") } end
    for _, p in ipairs(datos.lista) do
        local nombre, textura, icono = Buscador.pedido(p.clave)
        t[#t + 1] = {
            dibujar = Comun.numero, icono = icono, textura = textura, nombre = nombre, quitar = true,
            textoValor = p.cantidad == 0 and LN.T("Busqueda_Todo") or tostring(p.cantidad),
            colorValor = p.rareza and (p.rareza == "raro" and C.regular or C.mal) or nil,
            ayuda = p.rareza and LN.T("Busqueda_" .. p.rareza) or LN.T("Busqueda_Cantidad"),
            pulsar = function(d, x, ancho)
                local que = Comun.parteNumero(d, x, ancho)
                if not que then return end
                pedir(p.clave, que ~= "quitar" and Filas.paso(p.cantidad, que) or nil)
                h.actualizar()
            end,
        }
    end
    if #datos.lista > 1 then
        t[#t + 1] = {
            dibujar = Comun.accion, mal = true, icono = "quitar", nombre = LN.T("Busqueda_Vaciar"), ayuda = LN.T("Busqueda_Vaciar_ayuda"),
            pulsar = function()
                LN.Canal.pedir("vaciarlista")
                h.actualizar()
            end,
        }
    end
end

local function categorias(enLista, h)
    local t, claves = {}, {}
    for i, c in ipairs(LN.Categorias.LISTA) do claves[i] = c.clave end
    local guardados = LN.Canal.pedir("guardados", { claves = claves }) or {}
    for _, c in ipairs(LN.Categorias.LISTA) do
        t[#t + 1] = conGuardado({
            dibujar = Comun.casilla, icono = c.icono, nombre = LN.T("Categoria_" .. c.id), valor = enLista[c.clave] ~= nil, ayuda = LN.T("CategoriaAyuda_" .. c.id),
            pulsar = function()
                pedir(c.clave, enLista[c.clave] == nil and 0 or nil)
                h.actualizar()
            end,
        }, guardados[c.clave])
    end
    return t
end

--- datos: respuesta de "busqueda". estado: el de la orden buscarlista. h: { actualizar, ordenar(orden, estado), irA }.
-- «lista» manda a los elegidos; «anadir» pone a un lado qué hay para elegir y al otro la lista; «fuera», quién ha salido.
function Filas.crear(datos, sub, estado, texto, motivo, h)
    local t, enLista = {}, {}
    for _, p in ipairs(datos.lista) do enLista[p.clave] = p end
    if sub == "anadir" then
        t[1] = { dibujar = Comun.titulo, icono = "informe", nombre = LN.T("Busqueda_Lista") }
        lista(t, datos, h)
        t[#t + 1] = { dibujar = Comun.accion, icono = "integrantes", nombre = LN.T("Busqueda_Elegir"), ayuda = LN.T("Busqueda_Elegir_ayuda"), pulsar = function() h.irA("busqueda/lista") end }
        return string.find(texto, "%S") and objetos(texto, enLista, h.actualizar) or categorias(enLista, h), t
    elseif sub == "fuera" then
        Filas.salidas(t, datos.salidas, "lista")
        if #t == 0 then t[1] = { dibujar = Comun.nota, nombre = LN.T("Busqueda_NadieFuera") } end
        local informe = {}
        Filas.informe(informe, datos.informes, "lista")
        return t, informe
    end
    t[1] = {
        dibujar = Comun.accion, principal = true, icono = "buscarlista", nombre = LN.T("Orden_buscarlista"), apagada = not estado.ok,
        detalle = not estado.ok and motivo(estado.motivo) or nil, ayuda = LN.T("Ayuda_buscarlista"),
        pulsar = function() h.ordenar("buscarlista", estado) end,
    }
    lista(t, datos, h)
    t[#t + 1] = { dibujar = Comun.accion, icono = "mas", nombre = LN.T("Busqueda_Mas"), ayuda = LN.T("Busqueda_Mas_ayuda"), pulsar = function() h.irA("busqueda/anadir") end }
    return t
end

return Filas
