-- Reservas: la sección de la página de la base y la página para elegir objetos concretos.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Buscador"
require "LosNuestros/LN_FilasBusqueda"

local C = LN.Tema.COLOR
local Comun, Buscador, Busqueda = LN.UI.Filas, LN.UI.Buscador, LN.UI.FilasBusqueda
local Filas = {}
LN.UI.FilasExistencias = Filas

local DE_ENTRADA = 5
-- Lo que más se gasta en una base, para no tener que escribir.
local SUGERENCIAS = {
    "Base.Bandage", "Base.AlcoholBandage", "Base.RippedSheets", "Base.Splint", "Base.Nails", "Base.Plank", "Base.Rope", "Base.SheetRope",
    "Base.SpearCrafted", "Base.Molotov", "Base.Charcoal", "Base.Candle", "Base.Battery", "Base.PetrolCan",
}
local COLOR = { bien = C.bien, haciendo = C.radio, buscando = C.radio, sinContar = C.tenue, apagadas = C.tenue }

local function pedir(tipo, minimo) return LN.Canal.pedir("existencia", { tipo = tipo, minimo = minimo }) == true end

-- Un tipo de cosas: cuenta cualquiera que sirva.
local function general(r, datos, h)
    local c = LN.Categorias.porId[r.id]
    local hay = datos.contado and tostring(r.hay) or "?"
    local color = r.minimo == 0 and C.tenue or not datos.contado and C.regular or r.hay >= r.minimo and C.bien or r.hay * 2 >= r.minimo and C.regular or C.mal
    return {
        dibujar = Comun.numero, icono = c.icono, nombre = LN.T("Categoria_" .. r.id), colorValor = color, ayuda = LN.T(r.minimo == 0 and "Reserva_Ninguna_ayuda" or r.recomendada and "Reserva_Recomendada_ayuda" or "Reserva_Ayuda"),
        textoValor = r.minimo == 0 and hay or LN.T("Salida_Progreso", hay, tostring(r.minimo)),
        pulsar = function(d, x, ancho)
            local sentido = Comun.parteNumero(d, x, ancho)
            if not sentido then return end
            LN.Canal.pedir("reserva", { id = r.id, cantidad = Busqueda.paso(r.minimo, sentido) })
            h.actualizar()
        end,
    }
end

-- Un objeto concreto, dentro de su tipo.
local function concreto(p, h)
    local nombre, textura = Buscador.objeto(p.tipo)
    local texto = LN.T("Existencia_" .. p.estado, p.quien or "")
    return {
        dibujar = Comun.numero, hondo = true, icono = "objeto", textura = textura, quitar = true, nombre = p.estado == "bien" and nombre or LN.T("Existencia_Nombre", nombre, texto),
        textoValor = LN.T("Salida_Progreso", p.estado == "sinContar" and "?" or tostring(p.hay), tostring(p.minimo)), colorValor = COLOR[p.estado] or C.regular,
        ayuda = LN.T("Existencia_" .. p.estado .. "_ayuda"),
        pulsar = function(d, x, ancho)
            local que = Comun.parteNumero(d, x, ancho)
            if not que then return end
            pedir(p.tipo, que ~= "quitar" and math.max(1, Busqueda.paso(p.minimo, que)) or nil)
            h.actualizar()
        end,
    }
end

--- Reservas: cada tipo con lo que debe haber y, dentro, los objetos concretos que no deben faltar.
function Filas.seccion(t, datos, h)
    t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Reserva_Explica") }
    t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Reserva_" .. datos.motivo) }
    local de, sin, sueltos = {}, {}, {}
    for _, p in ipairs(datos.existencias) do
        local g = p.categoria and (de[p.categoria] or {}) or sueltos
        if p.categoria then de[p.categoria] = g end
        g[#g + 1] = p
    end
    for _, r in ipairs(datos.reservas) do
        if r.minimo == 0 and not de[r.id] then sin[#sin + 1] = r
        else
            t[#t + 1] = general(r, datos, h)
            for _, p in ipairs(de[r.id] or {}) do t[#t + 1] = concreto(p, h) end
        end
    end
    for _, p in ipairs(sueltos) do
        t[#t + 1] = concreto(p, h)
        t[#t].hondo = nil
    end
    t[#t + 1] = {
        dibujar = Comun.accion, icono = "mas", nombre = LN.T("Existencia_Anadir"), ayuda = LN.T("Existencia_Anadir_ayuda"),
        pulsar = function() h.irA("existencias") end,
    }
    if #sin > 0 then
        local abierta = h.cerradas.reservasin == false
        t[#t + 1] = {
            dibujar = Comun.padre, icono = "reserva", color = C.tenue, nombre = LN.T("Reserva_Sin"), detalle = tostring(#sin), abierta = abierta, ayuda = LN.T("Reserva_Sin_ayuda"),
            pulsar = function()
                h.cerradas.reservasin = abierta
                h.actualizar()
            end,
        }
        for _, r in ipairs(abierta and sin or {}) do
            t[#t + 1] = general(r, datos, h)
            t[#t].hondo = true
        end
    end
    Comun.boton(t, "refresco", "Reserva_Restablecer", "recomendadas", h.actualizar)
end

--- Página para elegir. h: { volver, actualizar, decir } y, para otra lista, { poner(tipo, n), sugerencias, deEntrada, icono, vuelta }.
function Filas.elegir(lista, texto, h)
    local t, en = {}, {}
    for _, p in ipairs(lista or {}) do en[p.tipo] = true end
    t[1] = { dibujar = Comun.accion, icono = h.icono or "base", nombre = h.vuelta or LN.T("Existencia_Volver"), ayuda = LN.T("Existencia_Volver_ayuda"), pulsar = h.volver }
    local tipos = {}
    if string.find(texto, "%S") then for _, e in ipairs(Buscador.buscar(texto)) do tipos[#tipos + 1] = e.tipo end
    else
        t[2] = { dibujar = Comun.titulo, icono = "existencias", nombre = LN.T("Existencia_Sugerencias") }
        for _, tipo in ipairs(h.sugerencias or SUGERENCIAS) do if Buscador.objeto(tipo) ~= tipo then tipos[#tipos + 1] = tipo end end
    end
    for _, tipo in ipairs(tipos) do
        local nombre, textura = Buscador.objeto(tipo)
        t[#t + 1] = {
            dibujar = Comun.casilla, icono = "objeto", textura = textura, nombre = nombre, valor = en[tipo] == true, ayuda = LN.T("Existencia_Elegir", nombre),
            pulsar = function()
                if not (h.poner or pedir)(tipo, not en[tipo] and (h.deEntrada or DE_ENTRADA) or nil) then h.decir(LN.T("Existencia_Tope"), C.mal) end
                h.actualizar()
            end,
        }
    end
    if #tipos == 0 then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Busqueda_SinResultados") } end
    return t
end

return Filas
