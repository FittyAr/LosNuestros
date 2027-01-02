-- Página de misiones: preparar una, grupos guardados, seguimiento e informe.

require "LosNuestros/LN_Filas"
require "LosNuestros/LN_FilasBusqueda"
require "LosNuestros/LN_FilasComunidad"
require "LosNuestros/LN_Config"
require "LosNuestros/LN_FilasViajes"

local Tema = LN.Tema
local C = Tema.COLOR
local Comun, Busqueda, Comunidad = LN.UI.Filas, LN.UI.FilasBusqueda, LN.UI.FilasComunidad
local Filas = {}
LN.UI.FilasMisiones = Filas

local TRATO = { tuya = C.bien, guerra = C.mal, otra = C.radio, libre = C.tenue }
local PELIGRO = "PeligroMision"

local function dibujarGrupo(f, d, encima)
    local x, y = Comun.base(f, d, encima)
    local lado = Tema.icono
    Tema.dibujarIcono(f, "asignargrupo", f.width - Tema.margen - lado, (f.height - lado) / 2, lado, encima and C.acento or C.tenue)
    local w = Tema.texto(f, d.nombre, x, y, (f.width - x) * 0.45, C.texto)
    Tema.texto(f, d.detalle, x + w + Tema.margen * 2, y, f.width - x - w - lado - Tema.margen * 4, C.tenue)
end

-- Con - y + se elige de quién es; con un clic en el nombre se señala dónde está.
local USOS = { "nadie", "grupo", "mio", "taller", "gente" }
local COLOR_USO = { nadie = C.tenue, grupo = C.bien, mio = C.regular, gente = C.radio, taller = C.acento }

local function vehiculo(v, elegidos, p)
    local uso = v.uso or "nadie"
    local donde = LN.T("Panel_Distancia", tostring(v.distancia))
    return {
        dibujar = Comun.numero, icono = "coche", color = COLOR_USO[uso], nombre = v.nombre, textoValor = v.gente or LN.T("Vehiculo_Es_" .. uso), colorValor = COLOR_USO[uso],
        ayuda = v.minutos and LN.T("Vehiculo_LlevaTiempo", v.lleva, tostring(v.minutos)) or v.lleva and LN.T("Vehiculo_Lleva", v.lleva) or LN.T("Vehiculo_Ayuda_" .. uso, donde),
        pulsar = function(fila, x, ancho)
            local sentido = Comun.parteNumero(fila, x, ancho)
            if not sentido then
                if v.cerca then Comun.senalar({ x = v.x, y = v.y, z = 0, nombre = v.nombre }) end
                return
            end
            local cuantos, i = #elegidos > 0 and 5 or 4, 1
            for n, u in ipairs(USOS) do if u == uso then i = n end end
            i = (math.min(i, cuantos) - 1 + sentido) % cuantos + 1
            LN.Canal.pedir("marcarvehiculo", { clave = v.clave, uso = i > 1 and USOS[i] or nil, ids = elegidos })
            p.actualizar()
        end,
    }
end

local function enCurso(datos, p)
    local t, informe = {}, {}
    for _, s in ipairs(datos.salidas) do
        if s.origen == "mision" then
            t[#t + 1] = { dibujar = Comun.titulo, icono = "mision", nombre = LN.T(s.hora and "Mision_Hasta" or "Mision_EnCurso", tostring(s.n), tostring(s.hora or "")) }
            if s.coche then t[#t + 1] = { dibujar = Comun.detalle, icono = "coche", nombre = s.coche, detalle = "" } end
            Busqueda.salidas(t, { s }, "mision")
            local ids = {}
            for _, g in ipairs(s.gente) do ids[#ids + 1] = g.id end
            t[#t + 1] = {
                dibujar = Comun.accion, icono = "regresar", nombre = LN.T(s.volver and "Mision_Volviendo" or "Mision_QueVuelvan"), apagada = s.volver,
                ayuda = LN.T("Mision_QueVuelvan_ayuda"), pulsar = function() if not s.volver then p.ordenar("regresar", { ok = true }, ids) end end,
            }
        end
    end
    if #t == 0 then t[1] = { dibujar = Comun.nota, nombre = LN.T("Mision_Ninguna") } end
    Busqueda.informe(informe, datos.informes, "mision")
    return t, informe
end

local function vehiculos(datos, elegidos, p)
    local t = {}
    if #(datos.vehiculos or {}) == 0 then t[1] = { dibujar = Comun.nota, nombre = LN.T("Vehiculo_Ninguno") } end
    for _, v in ipairs(datos.vehiculos or {}) do t[#t + 1] = vehiculo(v, elegidos, p) end
    return t
end

--- p: acciones del panel { ordenar(orden, estado, ids), elegir(ids), irA(pagina), actualizar() }.
-- r: respuesta de "panel". elegidos: ids elegidos.
function Filas.crear(datos, sub, r, elegidos, valores, p)
    if sub == "curso" then return enCurso(datos, p) elseif sub == "vehiculos" then return vehiculos(datos, elegidos, p) end
    if sub == "viajes" or sub == "notas" then return LN.UI.FilasViajes[sub](p) end
    local t, nombres = {}, {}
    for _, i in ipairs(r.integrantes) do nombres[i.id] = i.nombre end
    local estado = r.ordenes.mision
    t[1] = {
        dibujar = Comun.accion, principal = true, icono = "mision", nombre = LN.T("Orden_mision"), apagada = not estado.ok, ayuda = LN.T("Ayuda_mision"),
        detalle = not estado.ok and Comunidad.motivo(estado.motivo) or nil, pulsar = function() p.ordenar("mision", estado) end,
    }
    t[2] = {
        dibujar = Comun.detalle, icono = "buscarlista", nombre = LN.T("Mision_Buscan"), ayuda = LN.T("Mision_Buscan_ayuda"),
        detalle = datos.lista > 0 and LN.T("Mision_DeLaLista", tostring(datos.lista)) or LN.T("Mision_SinLista"), pulsar = function() p.irA("busqueda") end,
    }
    local d, v = LN.Config.porId[PELIGRO], valores[PELIGRO]
    t[3] = {
        dibujar = Comun.numero, icono = d.icono, nombre = LN.T("Mision_Peligro"), textoValor = getText("Sandbox_LosNuestros_PeligroMision_option" .. v),
        ayuda = LN.T("Mision_Peligro" .. v),
        pulsar = function(fila, x, ancho)
            local sentido = Comun.parteNumero(fila, x, ancho)
            if not sentido then return end
            LN.Canal.pedir("ajuste", { id = PELIGRO, valor = (v - 1 + sentido + d.opciones) % d.opciones + 1 })
            p.actualizar()
        end,
    }
    local coche = datos.coche
    t[4] = {
        dibujar = Comun.numero, icono = "coche", nombre = LN.T("Mision_Coche"), textoValor = coche.nombre or LN.T("Mision_APie"),
        ayuda = coche.nombre and (coche.motivo and LN.T("Motivo_" .. coche.motivo) or coche.conduce and LN.T("Mision_Conduce", coche.conduce, tostring(coche.suben), tostring(coche.plazas))
            or LN.T("Mision_Plazas", tostring(coche.plazas))) or LN.T(coche.hay > 0 and "Mision_HayCoches" or "Mision_SinCoches", tostring(coche.hay)),
        pulsar = function(fila, x, ancho)
            local sentido = Comun.parteNumero(fila, x, ancho)
            if not sentido then return end
            LN.Canal.pedir("coche", { sentido = sentido })
            p.actualizar()
        end,
    }
    if coche.nombre then
        t[5] = { dibujar = Comun.detalle, icono = "gasolina", nombre = LN.T("Mision_Deposito"), detalle = LN.T("Mision_PorCiento", tostring(math.floor(coche.gasolina * 100 + 0.5))) }
    end
    if datos.equipo then
        t[#t + 1] = {
            dibujar = Comun.numero, icono = "conjunto", nombre = LN.T("Mision_Equipo"), textoValor = LN.T("EquipoMision_" .. datos.equipo), ayuda = LN.T("Mision_Equipo_ayuda"),
            pulsar = function(fila, x, ancho)
                local sentido = Comun.parteNumero(fila, x, ancho)
                if not sentido then return end
                LN.Canal.pedir("equipomision", { sentido = sentido })
                p.actualizar()
            end,
        }
    end
    local region = datos.region
    if region then
        t[#t + 1] = {
            dibujar = Comun.detalle, icono = "region", color = TRATO[region.trato], nombre = region.nombre, detalle = region.dueno or LN.T("Region_libre"),
            colorDetalle = TRATO[region.trato], ayuda = LN.T("Region_Ayuda"),
        }
    end
    t[#t + 1] = { dibujar = Comun.titulo, icono = "integrantes", nombre = LN.T("Mision_Grupos") }
    for _, g in ipairs(datos.grupos) do
        local gente = {}
        for _, id in ipairs(g.ids) do gente[#gente + 1] = nombres[id] end
        t[#t + 1] = {
            dibujar = dibujarGrupo, icono = "grupo", nombre = g.nombre, detalle = #gente > 0 and table.concat(gente, ", ") or LN.T("Mision_GrupoVacio"), ayuda = LN.T("Mision_Grupo_ayuda"),
            pulsar = function(_, x, ancho)
                if x >= ancho - Tema.icono - Tema.margen * 2 then
                    LN.Canal.pedir("agrupar", { nombre = g.nombre, ids = elegidos })
                    p.actualizar()
                elseif #g.ids > 0 then
                    p.elegir(g.ids)
                end
            end,
        }
    end
    t[#t + 1] = {
        dibujar = Comun.detalle, icono = "mas", nombre = LN.T("Mision_NuevoGrupo"), detalle = "", ayuda = LN.T("Mision_NuevoGrupo_ayuda"),
        pulsar = function()
            LN.Canal.pedir("nuevogrupo", { ids = elegidos })
            p.actualizar()
        end,
    }
    return t
end

return Filas
