-- Ánimo: una fila por persona, de peor a mejor; al abrirla, por qué está así y qué lo arregla.

require "LosNuestros/LN_Filas"

local C = LN.Tema.COLOR
local Comun = LN.UI.Filas
local Filas = {}
LN.UI.FilasAnimo = Filas

local ASPECTO = { bien = { "animobien", C.bien }, regular = { "animoregular", C.regular }, mal = { "animomal", C.mal }, critico = { "animomal", C.mal } }

local function hacer(p, accion, h)
    local ok = LN.Canal.pedir("animar", { id = p.id, accion = accion }) == true
    h.decir(LN.T(ok and "Animo_Hecho" or "Animo_NoAhora", p.nombre), ok and C.bien or C.mal)
    h.actualizar()
end

-- Lo que ayuda, a un clic: { texto del botón, qué hace }. Lo que no está aquí no se arregla con un botón.
local PAGINA = { comida = "base/reservas", agua = "base/estado", camas = "base/estado", curar = "base/estado" }
local function arreglo(p, h)
    local r = p.remedio
    if (r == "libre" or r == "amigo" and not p.amigo) and not p.libre then return LN.T("Animo_Dar"), function() hacer(p, "libre", h) end end
    if r == "amigo" and not p.libre then return LN.T("Animo_Dar"), function() hacer(p, "amigo", h) end end
    if PAGINA[r] and h.irA then return LN.T("Animo_Ver"), function() h.irA(PAGINA[r]) end end
    return nil
end

local function boton(t, p, accion, icono, h)
    local puede = p.presente or accion == "libre" and p.enBase
    t[#t + 1] = {
        dibujar = Comun.accion, hondo = true, icono = icono, nombre = LN.T("Animo_" .. accion, p.amigo or ""), ayuda = LN.T("Animo_" .. accion .. "_ayuda"),
        apagada = not puede, detalle = not puede and LN.T("Motivo_lejos") or nil,
        pulsar = function() hacer(p, accion, h) end,
    }
end

local function detalle(p)
    if p.libre then return LN.T("Animo_EstaLibre", tostring(p.libre)) end
    if p.quedan then return LN.T(p.promesa and "Animo_Promesa" or "Animo_Quedan", tostring(p.quedan)) end
    return LN.T("Animo_" .. p.nivel)
end

local function abierta(t, p, h)
    if p.causa then
        t[#t + 1] = { dibujar = Comun.detalle, hondo = true, parte = 0.3, icono = "aviso", color = C.regular, nombre = LN.T("Animo_Porque"), detalle = LN.TO("Animo_Causa_" .. p.causa, p.porQuien or "") or LN.T("Animo_Causa_low") }
        local que, fn = arreglo(p, h)
        t[#t + 1] = { boton = que, pulsar = fn, dibujar = Comun.detalle, hondo = true, parte = 0.3, icono = "ayuda", color = C.texto, nombre = LN.T("Animo_Ayuda"), detalle = LN.T("Animo_Remedio_" .. p.remedio), ayuda = LN.T("Animo_Remedio_" .. p.remedio) }
    end
    if p.amigo then
        t[#t + 1] = { dibujar = Comun.detalle, hondo = true, parte = 0.3, icono = "comunidad", color = C.tenue, nombre = LN.T("Animo_MejorAmigo"), detalle = LN.T("Animo_Vinculo", p.amigo, LN.TO("Vinculo_" .. tostring(p.vinculo)) or LN.T("Vinculo_friend")) }
    end
    if p.puedePrometer then boton(t, p, "prometer", "trato", h) end
    boton(t, p, "hablar", "saludar", h)
    if not p.libre then
        boton(t, p, "libre", "relajarse", h)
        if p.amigo then boton(t, p, "amigo", "comunidad", h) end
    end
end

--- h: { abiertas, actualizar, decir }.
function Filas.seccion(t, datos, h)
    if not datos then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } return end
    if #datos.gente == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Panel_Vacio") } return end
    table.sort(datos.gente, function(a, b)
        if a.valor ~= b.valor then return a.valor < b.valor end
        return a.id < b.id
    end)
    for _, p in ipairs(datos.gente) do
        local como, clave = ASPECTO[p.nivel], "a" .. tostring(p.id)
        t[#t + 1] = {
            dibujar = Comun.padre, icono = como[1], color = como[2], nombre = p.nombre, detalle = detalle(p), colorDetalle = p.libre and C.radio or como[2], abierta = h.abiertas.animo == clave,
            ayuda = LN.T("Animo_Fila", p.nombre, tostring(p.valor)),
            pulsar = function()
                h.abiertas.animo = h.abiertas.animo ~= clave and clave or nil
                h.actualizar()
            end,
        }
        if h.abiertas.animo == clave then abierta(t, p, h) end
    end
    t[#t + 1] = {
        dibujar = Comun.accion, icono = "servir", nombre = LN.T("Animo_Cena"), ayuda = LN.T("Animo_Cena_ayuda"), apagada = datos.cena ~= nil, detalle = datos.cena and LN.T("Animo_Cena_" .. datos.cena) or nil,
        pulsar = function()
            if datos.cena then return end
            LN.Canal.pedir("cenar")
            h.actualizar()
        end,
    }
end

return Filas
