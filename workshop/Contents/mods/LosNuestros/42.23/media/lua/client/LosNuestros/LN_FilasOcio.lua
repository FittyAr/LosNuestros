-- Ocio: la rocola y las máquinas de la base, tus gustos y los de cada uno.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Discos"

local C = LN.Tema.COLOR
local Comun = LN.UI.Filas
local Filas = {}
LN.UI.FilasOcio = Filas

local COLOR = { gusta = C.bien, normal = C.tenue, no = C.mal }
local SUENA = { suena = C.bien, apagada = C.tenue, sinluz = C.mal, noche = C.regular, alarma = C.regular }

--- Lo que está pasando con una rocola, en pocas palabras.
function Filas.estado(r)
    if r.estado == "suena" then return LN.T("Ocio_Suena", LN.T("Ocio_Genero_" .. r.genero)) end
    return LN.T("Ocio_" .. r.estado)
end

--- Manda a tu personaje a usar un mueble. m: el mueble; accion y disco, como en LN_Ocio.
function Filas.usar(m, accion, disco)
    local va = LN.Canal.pedir("usarocio", { x = m.x, y = m.y, z = m.z, accion = accion, disco = disco }) == true
    local yo, texto = getSpecificPlayer(0), LN.T(va and "Ocio_Va" or "Ocio_NoVa")
    if va then HaloTextHelper.addGoodText(yo, texto) else HaloTextHelper.addBadText(yo, texto) end
    return va
end

local function nombres(lista)
    local s = {}
    for _, g in ipairs(lista) do s[#s + 1] = LN.T("Ocio_Genero_" .. g) end
    return #s > 0 and table.concat(s, ", ") or LN.T("Ocio_Nada")
end

local function alternar(t, h, clave, d)
    d.dibujar, d.abierta = Comun.padre, h.abiertas.ocio == clave
    d.pulsar = function()
        h.abiertas.ocio = h.abiertas.ocio ~= clave and clave or nil
        h.actualizar()
    end
    t[#t + 1] = d
    return d.abierta
end

local function rocola(t, r, h, n)
    local abierta = alternar(t, h, "r" .. n, {
        icono = "rocola", color = SUENA[r.estado], nombre = LN.T("Ocio_Rocola", tostring(r.nivel)), detalle = Filas.estado(r), colorDetalle = SUENA[r.estado], ayuda = LN.T("Ocio_Rocola_ayuda"),
    })
    if not abierta then return end
    local function boton(accion, icono, clave, apagada)
        return { icono = icono, nombre = LN.T(clave), ayuda = LN.T("Ocio_" .. accion .. "_ayuda"), apagada = apagada, pulsar = function() Filas.usar(r, accion) h.actualizar() end }
    end
    t[#t + 1] = { dibujar = Comun.botones, hondo = true, pulsar = Comun.pulsarBotones, botones = {
        boton("alternar", r.encendida and "callar" or "ocio", r.encendida and "Ocio_Apagar" or "Ocio_Encender"),
        boton("siguiente", "saltar", "Ocio_Siguiente", #r.discos == 0),
        boton("volumen", "volumen", "Ocio_Volumen_" .. r.volumen),
    } }
    t[#t + 1] = {
        dibujar = Comun.detalle, hondo = true, icono = "disco", nombre = LN.T("Ocio_Discos"), ayuda = LN.T("Ocio_Discos_ayuda"),
        detalle = r.faltan and LN.T("Ocio_Faltan", tostring(#r.discos), tostring(r.faltan), tostring(r.nivel + 1)) or LN.T("Ocio_Completa", tostring(#r.discos)),
    }
    if #r.nuevos > 0 then
        t[#t + 1] = { dibujar = Comun.accion, hondo = true, icono = "disco", nombre = LN.T("Ocio_Poner", tostring(#r.nuevos)), ayuda = LN.T("Ocio_poner_ayuda"), pulsar = function() Filas.usar(r, "poner") h.actualizar() end }
    end
    for _, d in ipairs(r.discos) do
        t[#t + 1] = {
            dibujar = Comun.detalle, hondo = true, parte = 0.7, icono = "disco", color = d.suena and C.acento or C.tenue, nombre = d.titulo, detalle = LN.T("Ocio_Genero_" .. d.genero), ayuda = d.titulo,
            boton = LN.T("Ocio_Sacar"), pulsar = function() Filas.usar(r, "sacar", d.id) h.actualizar() end,
        }
    end
end

--- El récord de una máquina.
function Filas.record(m)
    if not m.luz then return LN.T("Ocio_sinluz") end
    if not m.puntos then return LN.T("Ocio_SinRecord") end
    return m.tuyo and LN.T("Ocio_RecordTuyo", tostring(m.puntos)) or LN.T("Ocio_RecordDe", tostring(m.puntos), m.quien or "?")
end

local function maquina(t, m, h)
    local puede = m.luz and m.libre
    t[#t + 1] = {
        dibujar = Comun.detalle, icono = "maquina", color = m.luz and C.bien or C.mal, nombre = LN.T("Ocio_Juego_" .. m.juego), detalle = Filas.record(m), ayuda = LN.T("Ocio_Maquina_ayuda"),
        boton = puede and LN.T("Ocio_Jugar") or nil, pulsar = puede and function() Filas.usar(m, "jugar") h.actualizar() end or nil,
    }
end

local ICONO = { juegos = "maquina" }
for _, g in ipairs(LN.Discos.MUSICA) do ICONO[g] = "ocio" end
for _, g in ipairs(LN.Discos.CINE) do ICONO[g] = "cine" end

--- h: { abiertas, actualizar }.
function Filas.seccion(t, datos, h)
    if not datos then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Ocio_Apagado") } return end
    t[#t + 1] = { dibujar = Comun.titulo, icono = "ocio", nombre = LN.T("Ocio_EnBase") }
    if #datos.muebles == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Ocio_SinMuebles") } end
    for n, m in ipairs(datos.muebles) do
        if m.tipo == "rocola" then rocola(t, m, h, n) else maquina(t, m, h) end
    end
    t[#t + 1] = { dibujar = Comun.titulo, icono = "animobien", nombre = LN.T("Ocio_Gustos") }
    if alternar(t, h, "yo", { icono = "piloto", nombre = LN.T("Ocio_Mios"), detalle = "", ayuda = LN.T("Ocio_Mios_ayuda") }) then
        for _, g in ipairs(datos.yo) do
            t[#t + 1] = {
                dibujar = Comun.detalle, hondo = true, icono = ICONO[g.que], color = COLOR[g.gusto], nombre = LN.T("Ocio_Genero_" .. g.que), detalle = LN.T("Ocio_Gusto_" .. g.gusto), ayuda = LN.T("Ocio_Mios_ayuda"),
                pulsar = function() LN.Canal.pedir("gustoocio", { que = g.que }) h.actualizar() end,
            }
        end
    end
    for _, p in ipairs(datos.gente) do
        local musica = nombres(p.musica.gusta)
        if alternar(t, h, "g" .. tostring(p.id), { icono = "integrantes", nombre = p.nombre, detalle = musica, ayuda = LN.T("Ocio_Gente_ayuda") }) then
            t[#t + 1] = { dibujar = Comun.detalle, hondo = true, parte = 0.35, icono = "ocio", color = C.bien, nombre = LN.T("Ocio_LeGusta"), detalle = musica }
            t[#t + 1] = { dibujar = Comun.detalle, hondo = true, parte = 0.35, icono = "cine", color = C.bien, nombre = LN.T("Ocio_LeGusta"), detalle = nombres(p.cine.gusta) }
            t[#t + 1] = { dibujar = Comun.detalle, hondo = true, parte = 0.35, icono = "maquina", color = COLOR[p.juegos], nombre = LN.T("Ocio_Genero_juegos"), detalle = LN.T("Ocio_Gusto_" .. p.juegos) }
            t[#t + 1] = { dibujar = Comun.detalle, hondo = true, parte = 0.35, icono = "callar", color = C.mal, nombre = LN.T("Ocio_NoSoporta"), detalle = nombres(p.musica.no) .. ", " .. nombres(p.cine.no) }
        end
    end
end

return Filas
