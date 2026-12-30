-- Equipo por ocasión: qué lleva puesto cada uno y qué objetos toman antes de salir.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Buscador"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_FilasExistencias"

local C = LN.Tema.COLOR
local Comun, Buscador = LN.UI.Filas, LN.UI.Buscador
local Filas = {}
LN.UI.FilasConjuntos = Filas

local ICONO = { saqueo = "catmochilas", combate = "combate", noche = "turnonoche", base = "base" }
local SUGERENCIAS = {
    "Base.HandTorch", "Base.Battery", "Base.Bandage", "Base.AlcoholBandage", "Base.Disinfectant", "Base.Pills", "Base.WaterBottle", "Base.Crowbar", "Base.Screwdriver",
    "Base.Rope", "Base.Molotov", "Base.Lighter", "Base.Garbagebag",
}

local function persona(o, p, h)
    local tiene = p.prendas ~= nil
    return {
        dibujar = Comun.detalle, hondo = true, icono = "integrantes", color = p.puesto and C.radio or tiene and C.bien or C.tenue, parte = 0.4, nombre = p.nombre,
        detalle = tiene and LN.T(p.arma and "Equipo_RopaArma" or "Equipo_Ropa", tostring(p.prendas), p.arma or "") or LN.T("Equipo_SinRopa"),
        boton = LN.T(tiene and "Equipo_Quitar" or "Equipo_Guardar"), ayuda = LN.T(tiene and "Equipo_Quitar_ayuda" or "Equipo_Guardar_ayuda", p.nombre),
        pulsar = function(d, x, ancho)
            if not Comun.enBoton(d, x, ancho) then return end
            if tiene then LN.Canal.pedir("olvidarequipo", { id = p.id, ocasion = o.id })
            else
                local r = LN.Canal.pedir("guardarequipo", { id = p.id, ocasion = o.id }) or { motivo = "noDisponible" }
                h.decir(r.ok and LN.T("Equipo_Guardado", p.nombre, LN.T("Ocasion_" .. o.id)) or LN.T("Vecino_No", p.nombre, LN.UI.FilasComunidad.motivo(r.motivo)), r.ok and C.bien or C.mal)
            end
            h.actualizar()
        end,
    }
end

local function objeto(o, x, h)
    local nombre, textura = Buscador.objeto(x.tipo)
    return {
        dibujar = Comun.numero, hondo = true, icono = "objeto", textura = textura, quitar = true, nombre = nombre, textoValor = LN.T("Equipo_CadaUno", tostring(x.n)), colorValor = x.hay >= x.n and C.bien or C.regular,
        ayuda = LN.T("Equipo_Objeto_ayuda", tostring(x.hay)),
        pulsar = function(d, px, ancho)
            local que = Comun.parteNumero(d, px, ancho)
            if not que then return end
            LN.Canal.pedir("llevarequipo", { ocasion = o.id, tipo = x.tipo, n = que ~= "quitar" and math.max(1, x.n + que) or nil })
            h.actualizar()
        end,
    }
end

--- h: { abiertas, actualizar, decir, elegirObjeto(ocasion) }.
function Filas.seccion(t, datos, h)
    if not datos then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } return end
    for _, o in ipairs(datos) do
        local abierta, vestidos = h.abiertas.equipo == o.id, 0
        for _, p in ipairs(o.gente) do if p.prendas then vestidos = vestidos + 1 end end
        t[#t + 1] = {
            dibujar = Comun.padre, icono = ICONO[o.id], nombre = LN.T("Ocasion_" .. o.id), abierta = abierta, ayuda = LN.T("Ocasion_" .. o.id .. "_ayuda"),
            detalle = o.id == "base" and LN.T("Equipo_ResumenBase", tostring(vestidos)) or LN.T("Equipo_Resumen", tostring(vestidos), tostring(#o.llevar)), colorDetalle = vestidos + #o.llevar > 0 and C.bien or C.tenue,
            pulsar = function()
                h.abiertas.equipo = not abierta and o.id or nil
                h.actualizar()
            end,
        }
        if abierta then
            for _, x in ipairs(o.llevar) do t[#t + 1] = objeto(o, x, h) end
            if o.id ~= "base" then t[#t + 1] = { dibujar = Comun.accion, hondo = true, icono = "mas", nombre = LN.T("Equipo_Anadir"), ayuda = LN.T("Equipo_Anadir_ayuda"), pulsar = function() h.elegirObjeto(o.id) end } end
            for _, p in ipairs(o.gente) do t[#t + 1] = persona(o, p, h) end
            t[#t + 1] = {
                dibujar = Comun.accion, hondo = true, icono = "conjunto", nombre = LN.T("Equipo_Ahora"), ayuda = LN.T("Equipo_Ahora_ayuda"),
                pulsar = function()
                    local n = LN.Canal.pedir("ponerequipo", { ocasion = o.id }) or 0
                    h.decir(n > 0 and LN.T("Equipo_Preparan", tostring(n)) or LN.T("Equipo_Nadie"), n > 0 and C.bien or C.regular)
                    h.actualizar()
                end,
            }
        end
    end
end

--- Página para elegir objetos. h: { ocasion, volver, actualizar, decir }.
function Filas.elegir(texto, h)
    local lista = {}
    for _, o in ipairs(LN.Canal.pedir("equipos") or {}) do if o.id == h.ocasion then lista = o.llevar end end
    return LN.UI.FilasExistencias.elegir(lista, texto, {
        volver = h.volver, actualizar = h.actualizar, decir = h.decir, icono = ICONO[h.ocasion], vuelta = LN.T("Equipo_Volver", LN.T("Ocasion_" .. h.ocasion)), sugerencias = SUGERENCIAS, deEntrada = 1,
        poner = function(tipo, n) return LN.Canal.pedir("llevarequipo", { ocasion = h.ocasion, tipo = tipo, n = n }) == true end,
    })
end

return Filas
