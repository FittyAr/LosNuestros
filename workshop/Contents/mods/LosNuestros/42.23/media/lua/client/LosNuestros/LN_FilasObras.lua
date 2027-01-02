-- Obras: la cola, que se ordena, a la izquierda y, a la derecha, lo de la fila elegida (una obra o el muro). También la página
-- para elegir qué construir, con los grupos a la izquierda y lo de cada uno a la derecha.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Buscador"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_FilasBusqueda"

local C = LN.Tema.COLOR
local Comun, Buscador = LN.UI.Filas, LN.UI.Buscador
local Filas = {}
LN.UI.FilasObras = Filas

local COLOR = { enMarcha = C.radio, espera = C.bien, sinMaterial = C.regular, sinUtil = C.regular, sinSaber = C.mal, sinPlano = C.mal, fallo = C.mal, apagadas = C.tenue }
local GRUPO = { agua = "agua", huerto = "cultivar", almacen = "almacen", dormitorio = "cama", comedor = "servir", mando = "radio", estructura = "tablas", libre = "obras", patios = "fuego", ambientes = "puerta", bases = "base", corrales = "animales" }

-- { tipo, nombre }: un objeto, o "una radio cualquiera".
local function material(m)
    local que, textura = Buscador.objeto(m.tipo)
    return m.nombre and LN.T("Vale_" .. m.nombre) or m.similar and LN.T("Vale_similar", que) or que, textura
end

-- El dibujo que usa el juego en su menú, para lo que se encarga desde allí.
local function dibujo(o)
    local r = o.id == "libre" and SpriteConfigManager.GetObjectInfo(o.que):getRecipe()
    return r and r:getCraftRecipe():getIconTexture() or nil
end

local function motivo(clave) return LN.UI.FilasComunidad.motivo(clave) end

local function titulo(icono, nombre) return { dibujar = Comun.titulo, icono = icono, nombre = nombre } end

local function cuantas(cupo) return LN.T("Obra_Cupo", tostring(cupo.van), tostring(cupo.caben)) end

--- El aviso de que no cabe ninguna más, o nil.
local function llena(cupo) return cupo and cupo.van >= cupo.caben and LN.T("Obra_Llena", tostring(cupo.van), tostring(cupo.caben)) or nil end

-- La cola ------------------------------------------------------------------------------------------------------------

-- Con varias iguales, cada una lleva su número: { [n] = nombre }.
local function nombres(lista)
    local hay, van, t = {}, {}, {}
    for _, o in ipairs(lista) do hay[o.nombre] = (hay[o.nombre] or 0) + 1 end
    for _, o in ipairs(lista) do
        van[o.nombre] = (van[o.nombre] or 0) + 1
        t[o.n] = hay[o.nombre] > 1 and o.nombre .. " " .. van[o.nombre] or o.nombre
    end
    return t
end

-- Lo que se ve a la derecha: "muro" o una obra. Si la elegida ya no está, la primera.
local function elegida(datos, h)
    local que = h.abiertas.obras
    if que == "muro" then return que end
    for _, o in ipairs(datos.lista) do if o.n == que then return o end end
    return datos.lista[1] or "muro"
end

local function estado(o)
    return o.estado == "fallo" and motivo(o.fallo) or LN.T("Obra_Estado_" .. o.estado, o.quien or "", o.habilidad or "", tostring(o.nivel or 0))
end

local function estadoMuro(m)
    local hecho = m.activo and LN.T("Obra_Muro_Va", tostring(m.hecho), tostring(m.total)) or LN.T(m.propio and "Obra_Muro_Trazado" or "Obra_Muro_No")
    return m.parado and LN.T("Obra_Muro_Parado", hecho) or hecho, m.activo and not m.parado and C.radio or C.tenue
end

-- El orden: cola es la lista de números de obra con "muro" en su sitio. Cada fila sube, baja o se arrastra.
local function ordenable(d, cola, i, h)
    local function mover(n, antes)
        LN.Canal.pedir("moverobra", { n = n, antes = antes })
        h.actualizar()
    end
    d.arrastra = cola[i]
    d.soltar = function(n, sobre, detras)
        local resto = {}
        for _, x in ipairs(cola) do if x ~= n then resto[#resto + 1] = x end end
        for k, x in ipairs(resto) do if x == sobre then return mover(n, detras and resto[k + 1] or not detras and x or nil) end end
    end
    d.orden = { subir = i > 1, bajar = i < #cola, ayuda = d.ayuda, ayudas = { subir = LN.T("Obra_Subir_ayuda"), bajar = LN.T("Obra_Bajar_ayuda"), agarre = LN.T("Obra_Arrastrar_ayuda") } }
    local ver = d.pulsar
    d.pulsar = function(_, x, ancho)
        local parte = Comun.parteOrden(d, x, ancho)
        if not parte or parte == "agarre" then return ver() end
        if d.orden[parte] then mover(cola[i], parte == "subir" and cola[i - 1] or parte == "bajar" and cola[i + 2] or nil) end
    end
    return d
end

--- datos: "base" con la parte obras. h: { abiertas, irA, decir, actualizar, avanzado }.
function Filas.seccion(t, datos, h)
    local obras = datos.obras
    if not obras then
        t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") }
        return
    end
    local vista = elegida(obras, h)
    local function elegir(que)
        return function()
            h.abiertas.obras = que
            h.actualizar()
        end
    end
    local lleno = llena(obras.cupo)
    t[#t + 1] = titulo("obras", LN.T("Existencia_Nombre", LN.T("Obra_Titulo"), cuantas(obras.cupo)))
    t[#t + 1] = {
        dibujar = Comun.accion, principal = true, icono = "mas", nombre = LN.T("Obra_Anadir"), detalle = lleno and LN.T("Obra_ColaLlena") or nil, apagada = lleno ~= nil, ayuda = lleno or LN.T("Obra_Anadir_ayuda"),
        pulsar = function() if lleno then h.decir(lleno, C.mal) else h.irA("obras") end end,
    }
    local nombre, cola = nombres(obras.lista), {}
    for _, o in ipairs(obras.lista) do cola[#cola + 1] = o.n end
    if obras.muro then table.insert(cola, obras.delante + 1, "muro") end
    local puestas = 0
    local function poner(fila)
        puestas = puestas + 1
        t[#t + 1] = ordenable(fila, cola, puestas, h)
    end
    local function ponerMuro()
        if cola[puestas + 1] ~= "muro" then return end
        local texto, color = estadoMuro(obras.muro)
        poner({ dibujar = Comun.detalle, parte = 0.5, icono = "tapiar", color = color, nombre = LN.T("Obra_Muro"), detalle = texto, elegida = vista == "muro", ayuda = LN.T("Obra_Muro_ayuda"), pulsar = elegir("muro") })
    end
    for _, o in ipairs(obras.lista) do
        ponerMuro()
        poner({
            dibujar = Comun.detalle, parte = 0.5, icono = GRUPO[o.grupo] or "obras", textura = dibujo(o), color = COLOR[o.estado], nombre = nombre[o.n], elegida = vista == o,
            detalle = o.son and o.estado == "enMarcha" and LN.T("Plano_Avance_Van", tostring(o.van), tostring(o.son)) or estado(o), ayuda = LN.T("Obra_Estado_" .. o.estado .. "_ayuda"), pulsar = elegir(o.n),
        })
    end
    ponerMuro()
    if #obras.lista == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Obra_Ninguna") } end
    t[#t + 1] = titulo("base", LN.T("Obra_Otras"))
    local m = datos.mudanza
    t[#t + 1] = {
        dibujar = Comun.detalle, parte = 0.5, icono = "mudanza", color = m and m.fase and C.radio or C.tenue, nombre = LN.T("Mudanza_Titulo"),
        detalle = LN.T(m and m.fase and (m.fase == "viajes" and "Mudanza_EnMarcha" or "Mudanza_Preparada") or "Obra_Muro_No"), ayuda = LN.T("Mudanza_Explica"), pulsar = function() h.irA("base/mudanza") end,
    }
end

-- El detalle ---------------------------------------------------------------------------------------------------------

local function verObra(t, o, lista, h)
    local nombre = nombres(lista)[o.n]
    local function dicho(ok, si, no)
        h.decir(LN.T(ok and si or no, nombre), ok and C.bien or C.mal)
        h.actualizar()
    end
    local function boton(id, icono, apagada, fn, ayuda) return { icono = icono, mal = id == "Quitar", nombre = LN.T("Obra_" .. id), ayuda = LN.T(ayuda or "Obra_" .. id .. "_ayuda"), apagada = apagada, pulsar = fn } end
    t[#t + 1] = titulo(GRUPO[o.grupo] or "obras", nombre)
    t[#t + 1] = {
        dibujar = Comun.detalle, parte = 0.4, icono = o.estado == "fallo" and "aviso" or "obras", color = COLOR[o.estado], nombre = LN.T("Obra_Muro_Estado"), detalle = estado(o), ayuda = LN.T("Obra_Estado_" .. o.estado .. "_ayuda"),
        boton = o.estado == "fallo" and LN.T("Obra_Insistir") or nil,
        pulsar = o.estado == "fallo" and function()
            LN.Canal.pedir("insistirobra", { n = o.n })
            h.actualizar()
        end or nil,
    }
    -- Un plano empezado ya no se gira.
    local fijo = o.son ~= nil and o.van > 0
    t[#t + 1] = { dibujar = Comun.botones, pulsar = Comun.pulsarBotones, botones = {
        boton("Senalar", "senal", false, function() Comun.senalar({ x = o.x, y = o.y, z = o.z, nombre = nombre }) end),
        boton("Girar", "rueda", fijo, function() dicho(LN.Canal.pedir("girarobra", { n = o.n }) == true, "Obra_Girada", "Plano_NoGira") end, fijo and "Plano_YaEmpezado" or nil),
        boton("Quitar", "quitar", false, function() dicho(LN.Canal.pedir("quitarobra", { n = o.n }) == true, "Obra_Quitada", "Obra_NoQuitada") end),
    } }
    if o.son then t[#t + 1] = { dibujar = Comun.detalle, icono = "tablas", nombre = LN.T("Plano_Avance"), detalle = LN.T("Plano_Avance_Van", tostring(o.van), tostring(o.son)), ayuda = LN.T("Plano_Avance_ayuda") } end
    if o.plano then
        local que = o.plano.revista and Buscador.objeto(o.plano.revista)
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.4, icono = "plano", color = o.plano.hay > 0 and C.regular or C.mal, nombre = LN.T("Obra_Plano"),
            detalle = not que and LN.T("Obra_Plano_Nadie") or LN.T(o.plano.hay > 0 and "Obra_Plano_Hay" or "Obra_Plano_Falta", que), ayuda = LN.T("Obra_Plano_ayuda"),
        }
    end
    -- Primero lo que falta en la base, luego lo que hay que llevar y al final lo que ya está.
    local orden = { {}, {}, {} }
    for _, m in ipairs(o.materiales) do table.insert(orden[m.puesto >= m.n and 3 or m.hay >= m.n - m.puesto and 2 or 1], m) end
    for i, ms in ipairs(orden) do
        for _, m in ipairs(ms) do
            local que, textura = material(m)
            t[#t + 1] = {
                dibujar = Comun.detalle, parte = 0.4, icono = "objeto", textura = textura, nombre = que, color = i == 3 and C.bien or i == 2 and C.texto or C.regular,
                detalle = i == 3 and LN.T("Obra_Listo", tostring(m.n)) or LN.T("Obra_Material", tostring(m.puesto), tostring(m.n), tostring(m.hay)), ayuda = LN.T("Obra_Material_ayuda"),
            }
        end
    end
    for _, u in ipairs(o.utiles or {}) do
        local que, textura = material(u)
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.4, icono = "objeto", textura = textura, nombre = que, color = u.hay >= u.n and C.texto or C.regular,
            detalle = u.usos and LN.T("Obra_Usos", tostring(u.usos), tostring(u.hay)) or LN.T("Obra_Util", tostring(u.n), tostring(u.hay)), ayuda = LN.T("Obra_Util_ayuda"),
        }
    end
end

local function verMuro(t, m, h)
    t[#t + 1] = titulo("tapiar", LN.T("Obra_Muro"))
    if not m then
        t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") }
        return
    end
    local que = not m.activo and "empezar" or m.parado and "seguir" or "parar"
    local texto, color = estadoMuro(m)
    t[#t + 1] = {
        dibujar = Comun.detalle, icono = "tapiar", color = color, parte = 0.4, nombre = LN.T("Obra_Muro_Estado"),
        detalle = texto, boton = m.trazado and LN.T("Obra_Muro_" .. que) or nil, ayuda = LN.T("Obra_Muro_ayuda"),
        pulsar = m.trazado and function()
            LN.Canal.pedir("muro", { que = que })
            h.actualizar()
        end or nil,
    }
    local function marcar(cual, icono) t[#t + 1] = { dibujar = Comun.accion, icono = icono, nombre = LN.T("Marcar_" .. cual), ayuda = LN.T("Marcar_" .. cual .. "_ayuda"), pulsar = function() LN.UI.Marcador.empezar({ cual = cual }) end } end
    marcar("muro", "tapiar")
    if m.propio then marcar("ampliar", "mas") end
    if m.trazado then marcar("puerta", "puerta") end
    t[#t + 1] = { dibujar = Comun.detalle, icono = "ajustes", nombre = LN.T("Obra_Muro_Mas"), detalle = "", ayuda = LN.T("Obra_Muro_Mas_ayuda"), pulsar = function() h.avanzado("muro") end }
end

--- Lo de la fila elegida.
function Filas.detalle(t, datos, h)
    if not datos.obras then return end
    local vista = elegida(datos.obras, h)
    if vista == "muro" then return verMuro(t, datos.obras.muro, h) end
    return verObra(t, vista, datos.obras.lista, h)
end

-- Elegir qué construir -----------------------------------------------------------------------------------------------

--- o: { id, que, plano, acabado, giros, nombre }, como en "obras". Con la cola llena no saca el cursor: lo dice en el panel o sobre el personaje.
function Filas.marcar(o)
    local lleno = llena(LN.Canal.pedir("cupoobras"))
    if not lleno then return LN.UI.Marcador.empezar({ cual = "obra", id = o.id, que = o.que, plano = o.plano, acabado = o.acabado, giros = o.giros, nombre = o.nombre or LN.T("Obra_" .. o.id) }) end
    local p = LN.Panel and LN.Panel.instancia
    if p and p:getIsVisible() then p:decir(lleno, C.mal) else HaloTextHelper.addBadText(getSpecificPlayer(0), lleno) end
    return false
end

--- La lista de "obras" por grupos, en su orden: { { id, icono, nombre, lista } }.
function Filas.grupos(lista)
    local t, por = {}, {}
    for _, o in ipairs(lista) do
        local g = por[o.grupo]
        if not g then
            g = { id = o.grupo, icono = GRUPO[o.grupo], nombre = LN.T("ObraGrupo_" .. o.grupo), lista = {} }
            por[o.grupo], t[#t + 1] = g, g
        end
        g.lista[#g.lista + 1] = o
    end
    return t
end

-- El acabado con el que se va a encargar un plano: el elegido o, mientras no se elija, el que se propone.
local function acabadoDe(o, h)
    local propuesto = o.acabados[1]
    for _, a in ipairs(o.acabados) do
        if a.n == h.abiertas.acabado then return a end
        if a.n == o.acabado then propuesto = a end
    end
    return propuesto
end

-- Lo que hay que saber, con todos los oficios de un plano.
local function pide(q)
    local t = {}
    for _, x in ipairs(q.pide or { q }) do if x.nivel > 0 then t[#t + 1] = LN.T("Obra_Pide", x.habilidad, tostring(x.nivel)) end end
    return table.concat(t, ", ")
end

local function materiales(t, lista)
    for _, m in ipairs(lista) do
        if m.tipo ~= "Base.Hammer" then
            local que, textura = material(m)
            t[#t + 1] = { dibujar = Comun.detalle, hondo = true, icono = "objeto", textura = textura, nombre = que, detalle = m.usos and LN.T("Plano_Usos", tostring(m.usos)) or tostring(m.n), ayuda = LN.T(m.usos and "Plano_Usos_ayuda" or "Obra_Pide_ayuda") }
        end
    end
end

-- Un plano abierto: cómo verlo, los acabados y lo que pide con el elegido.
local function abrirPlano(t, o, h)
    local m, elegido = h.muestra, acabadoDe(o, h)
    m:poner(o, elegido.n)
    local d = m:datos()
    if not d then return end
    local botones = { { icono = "rueda", nombre = LN.T("Muestra_Girar"), ayuda = LN.T("Muestra_Girar_ayuda"), pulsar = function() m:girar() end } }
    botones[2] = {
        icono = "camara", nombre = LN.T(not m.planta and "Muestra_Fuera" or d.plantas == 1 and "Muestra_Dentro" or "Muestra_Planta", tostring((m.planta or 0) + 1)), ayuda = LN.T("Muestra_Ver_ayuda"),
        pulsar = function()
            m:otraPlanta()
            h.actualizar()
        end,
    }
    t[#t + 1] = { dibujar = Comun.botones, nivel = 1, pulsar = Comun.pulsarBotones, botones = botones }
    for _, a in ipairs(o.acabados) do
        t[#t + 1] = {
            dibujar = Comun.detalle, hondo = true, icono = a.n == elegido.n and "marcada" or "sinmarcar", color = a.sabe and C.bien or C.regular, elegida = a.n == elegido.n, nombre = LN.T("Acabado_" .. a.n),
            detalle = pide(a), ayuda = LN.T("Acabado_" .. a.n .. "_ayuda") .. " " .. LN.T("Plano_Pieza_ayuda", a.sabe or LN.T("Formacion_Nadie")),
            pulsar = function()
                h.abiertas.acabado = a.n
                h.actualizar()
            end,
        }
    end
    materiales(t, d.materiales)
end

-- Una obra del catálogo. El botón la marca; el resto de la fila enseña lo que pide.
local function opcion(t, o, icono, h)
    local q = o.plano and acabadoDe(o, h) or o
    local abierta = h.abiertas.catalogo == o.id
    t[#t + 1] = {
        dibujar = Comun.detalle, icono = icono, color = q.sabe and C.bien or C.regular, parte = 0.55, nombre = LN.T("Obra_" .. o.id), boton = LN.T("Marcar_Boton"), elegida = abierta,
        detalle = o.plano and LN.T(q.nivel > 0 and "Plano_Medida" or "Plano_Tamano", tostring(o.ancho), tostring(o.alto), LN.T("Plano_Nivel", tostring(q.nivel))) or pide(q),
        ayuda = LN.T(o.plano and "Plano_Pieza_ayuda" or "Obra_Pieza_ayuda", q.sabe or LN.T("Formacion_Nadie")),
        pulsar = function(d, x, ancho)
            if Comun.enBoton(d, x, ancho) then return Filas.marcar(o.plano and { id = o.id, plano = true, giros = o.giros, acabado = q.n } or o) end
            h.abiertas.catalogo = not abierta and o.id or nil
            h.actualizar()
        end,
    }
    if abierta then if o.plano then abrirPlano(t, o, h) else materiales(t, o.materiales) end end
end

--- Página para elegir. h: { volver, abiertas, actualizar, muestra }. Devuelve los grupos y lo del elegido.
function Filas.elegir(lista, h)
    local cupo = LN.Canal.pedir("cupoobras")
    local lleno = llena(cupo)
    local t, otra = { { dibujar = Comun.volver, nombre = LN.T("Obra_Volver"), detalle = cupo and cuantas(cupo) or nil, ayuda = LN.T("Obra_Volver_ayuda"), pulsar = h.volver } }, {}
    if lleno then t[#t + 1] = { dibujar = Comun.nota, icono = "aviso", color = C.mal, nombre = lleno } end
    local grupos, visto = Filas.grupos(lista), nil
    for _, g in ipairs(grupos) do if g.id == h.abiertas.catalogogrupo then visto = g end end
    visto = visto or grupos[1]
    for _, g in ipairs(grupos) do
        t[#t + 1] = {
            dibujar = Comun.detalle, icono = g.icono, nombre = g.nombre, detalle = tostring(#g.lista), color = g == visto and C.acento or C.tenue, elegida = g == visto, ayuda = LN.T("ObraGrupo_" .. g.id .. "_ayuda"),
            pulsar = function()
                h.abiertas.catalogogrupo, h.abiertas.catalogo = g.id, nil
                h.actualizar()
            end,
        }
    end
    if not visto then return { t[1], { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } }, otra end
    otra[1] = titulo(visto.icono, visto.nombre)
    h.muestra:poner(nil)
    for _, o in ipairs(visto.lista) do opcion(otra, o, visto.icono, h) end
    otra[#otra + 1] = { dibujar = Comun.nota, nombre = LN.T("Obra_Donde") }
    return t, otra
end

return Filas
