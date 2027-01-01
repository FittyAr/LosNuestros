-- La cocina de la base: con qué se cocina, la comida hecha y cada plato, con lo que le falta y un botón para encargarlo.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_Buscador"
require "LosNuestros/LN_FilasEquipo"

local C = LN.Tema.COLOR
local Comun, Equipo = LN.UI.Filas, LN.UI.FilasEquipo
local Filas = {}
LN.UI.FilasCocina = Filas

local COLOR = { haciendo = C.radio, listo = C.bien, mirando = C.tenue, recipiente = C.tenue, ingredientes = C.tenue }

local function plato(t, p, activo, h)
    local _, textura = LN.UI.Buscador.objeto(p.tipo)
    local dato = p.quien or p.falta and LN.UI.Buscador.objeto(p.falta) or ""
    local ayuda = LN.T("Plato_" .. p.estado .. "_ayuda", dato)
    if p.hace then ayuda = ayuda .. " " .. LN.T("Plato_Hace", tostring(p.hace)) end
    t[#t + 1] = {
        dibujar = Comun.detalle, parte = 0.42, icono = "cocinar", textura = textura, color = activo and (COLOR[p.estado] or C.regular) or C.apagado, nombre = LN.T("Plato_" .. p.id), elegida = p.encargado,
        detalle = LN.T("Plato_" .. p.estado, dato), boton = activo and LN.T(p.encargado and "Plato_Quitar" or "Plato_Encargar") or nil, ayuda = ayuda,
        pulsar = activo and function()
            local si = LN.Canal.pedir("encargarplato", { id = p.id })
            h.decir(LN.T(si and "Plato_Encargado" or "Plato_Quitado", LN.T("Plato_" .. p.id)), C.bien)
            h.actualizar()
        end or nil,
    }
end

local function platos(t, datos, fuego, h)
    if not datos.platos then return end
    for _, p in ipairs(datos.platos.lista) do if p.fuego == fuego then plato(t, p, datos.platos.activo, h) end end
end

-- Lo que da y lo que pide la huerta. La cosecha entra en los platos como cualquier otro ingrediente.
local function huerta(t, v)
    if not v then return end
    local estado, color = "bien", C.bien
    if v.cereal and v.mirado and not (v.secadero and v.molino) then estado, color = "cereal", C.regular
    elseif v.sinAbonar > 0 then estado, color = v.abono > 0 and "abonando" or "sinabono", v.abono > 0 and C.radio or C.regular end
    t[#t + 1] = {
        dibujar = Comun.detalle, parte = 0.3, icono = "cultivar", color = color, nombre = LN.T("Huerta"),
        detalle = LN.T("Huerta_" .. estado, tostring(v.plantas), tostring(v.sinAbonar)), ayuda = LN.T("Huerta_ayuda", tostring(v.parcelas), tostring(v.abono)),
    }
end

--- La primera columna: cocina, comida y lo que se come frío.
function Filas.cocina(t, datos, h)
    if datos.cocina then
        t[#t + 1] = {
            dibujar = Comun.detalle, parte = 0.3, icono = "cocinar", color = datos.cocina == "lista" and C.bien or C.regular, nombre = LN.T("Cocina"),
            detalle = Equipo.cocina(datos), ayuda = LN.T("Cocina_" .. datos.cocina .. "_ayuda"),
        }
    end
    t[#t + 1] = Equipo.comida(datos)
    Equipo.caducidad(t, datos)
    huerta(t, datos.huerta)
    if datos.platos and not datos.platos.activo then t[#t + 1] = { dibujar = Comun.nota, icono = "aviso", nombre = LN.T("Plato_Apagado") } end
    if datos.platos then t[#t + 1] = { dibujar = Comun.titulo, icono = "servir", nombre = LN.T("Plato_Frios") } end
    platos(t, datos, false, h)
end

--- La segunda: lo que se hace al fuego.
function Filas.platos(t, datos, h)
    if not datos.platos then t[#t + 1] = { dibujar = Comun.nota, nombre = LN.T("Motivo_noDisponible") } end
    platos(t, datos, true, h)
end

return Filas
