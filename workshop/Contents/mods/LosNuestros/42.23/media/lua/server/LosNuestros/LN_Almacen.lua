-- El almacén de la base: dar sitio a lo que no cabe, marcar los cubos de basura, repartir las camas y avisar del
-- agua corriente. Guarda qué contenedores eligió el mod, para poder deshacerlo.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Estado"
require "LosNuestros/LN_PuenteAlmacen"
require "LosNuestros/LN_PuenteCamas"
require "LosNuestros/LN_PuenteDespensa"
require "LosNuestros/LN_PuenteRefugio"
require "LosNuestros/LN_PuenteRoles"
require "LosNuestros/LN_PuenteMesa"
require "LosNuestros/LN_Pedidos"
require "LosNuestros/LN_PuenteTrapos"
require "LosNuestros/LN_Accesos"
require "LosNuestros/LN_PuenteQuema"
require "LosNuestros/LN_Lugares"

local Almacen = {}
LN.Almacen = Almacen

local CERCA = 40               -- Casillas a las que la base está cargada y se puede mirar.
local CADA, AL_DIA = 1, 24     -- Horas entre repasos y entre avisos iguales.
local POR_VEZ, DE_GOLPE = 2, 8 -- Contenedores que se dedican en un repaso y al pedirlo tú.
local AGUA_PRONTO = 3

local function datos() return LN.Estado.datos().almacen end
local function hora() return getGameTime():getWorldAgeHours() end
local function valor(id) return LN.Config.valor(id) end

local proxima, gente = 0, 0
local foto = nil -- Lo último que se vio: { fuera, basura, cubos, cubosLlenos, sinSitio = { nombres }, libres }.

--- Un aviso del mismo asunto, como mucho una vez al día.
local function avisar(asunto, texto)
    local avisos = datos().avisos
    if hora() - (avisos[asunto] or -AL_DIA) < AL_DIA then return end
    avisos[asunto] = hora()
    LN.Puente.anunciar(texto)
end

-- Sitio ------------------------------------------------------------------------------------------

local function darSitio(f, cuantos)
    local d, dados, quedan = datos(), 0, {}
    for _, s in ipairs(f.sinSitio) do
        local nombre = LN.Puente.nombreTipo(s.tipo)
        local nueva = valor("AmpliarAlmacen") and dados < cuantos and LN.Puente.ampliar(s.tipo, d.puestas)
        if nueva then
            dados = dados + 1
            local antes = d.puestas[nueva.clave]
            nueva.tipos = antes and antes.tipos or {}
            nueva.nombre = antes and antes.nombre or nueva.nombre
            nueva.tipos[#nueva.tipos + 1] = nombre
            d.puestas[nueva.clave] = nueva
            LN.info("Almacen: %s guarda ahora %s", nueva.clave, s.tipo)
            avisar("sitio" .. s.tipo, LN.T("Almacen_Nuevo", nombre, nueva.nombre))
        else quedan[#quedan + 1] = nombre end
    end
    f.sinSitio = quedan
    if #quedan > 0 and not (valor("AmpliarAlmacen") and dados >= cuantos) then avisar("lleno", LN.T("Almacen_Lleno", quedan[1])) end
    return dados
end

--- Deshace lo que eligió el mod para un contenedor. No lo vuelve a usar por su cuenta.
function Almacen.deshacer(clave)
    local p = datos().puestas[clave]
    if not p then return false end
    LN.Puente.desmarcar(p)
    datos().puestas[clave] = nil
    return true
end

-- Basura -------------------------------------------------------------------------------------------

local function basura()
    if not valor("BasuraSola") then return LN.Puente.contarBotellas(1000000) end
    local d = datos()
    if not d.basura then d.basura = LN.Puente.ponerBasura() end
    if LN.Puente.marcarCubos(d.cubos) > 0 then avisar("cubos", LN.T("Almacen_Cubos")) end
    LN.Puente.contarBotellas(valor("BotellasMinimo"), valor("DesecharResto") and { ropa = valor("TopeRopa"), armas = valor("TopeArmas"), trapos = valor("TopeTrapos") } or nil)
end

-- Camas ----------------------------------------------------------------------------------------------

local function camas()
    if not LN.Puente.tiene("camas") then return nil end
    local dadas, libres = LN.Puente.repartirCamas(valor("CamasSolas"))
    local sin = LN.Puente.sinCama()
    if dadas > 0 then LN.Puente.anunciar(LN.T("Camas_Repartidas", tostring(dadas))) end
    if #sin > 0 and libres == 0 and valor("AvisarCama") then avisar("camas", LN.T("Camas_Faltan", tostring(#sin))) end
    return libres
end

-- Agua --------------------------------------------------------------------------------------------------

--- Lo que se puede contar del agua corriente según el ajuste: { estado, dias } o nil.
function Almacen.agua()
    local modo, dias = valor("AguaCorte"), LN.Puente.diasDeAgua()
    if modo == 3 or not dias then return nil end
    if dias == 0 then return { estado = "cortada" } end
    if dias <= AGUA_PRONTO then return { estado = "pronto", dias = modo == 1 and math.ceil(dias) or nil } end
    return modo == 1 and { estado = "bien", dias = math.ceil(dias) } or nil
end

local function vigilarAgua()
    local a, d = Almacen.agua(), datos()
    if not a or a.estado == "bien" or d.agua == a.estado then return end
    -- Quien ya la tenía cortada al instalar el mod no necesita saberlo.
    if a.estado == "pronto" or d.agua == "pronto" then LN.Puente.anunciar(LN.T("Agua_Aviso_" .. a.estado)) end
    d.agua = a.estado
end

-- Repaso ---------------------------------------------------------------------------------------------------

local function revisar(cuantos, jugador)
    basura()
    local f = LN.Puente.revisarAlmacen()
    local dados = f and darSitio(f, cuantos) or 0
    local quema = f and valor("QuemarBasura") and valor("BasuraSola") and LN.Puente.encargarQuema() or nil
    if f and f.cubos > 0 and f.cubosLlenos == f.cubos and quema ~= "pronto" and valor("BasuraSola") then avisar("cubolleno", LN.T("Almacen_CuboLleno")) end
    LN.Accesos.mirar()
    foto = f or {}
    foto.quema = quema
    foto.libres = camas()
    local comida = LN.Puente.comidaHecha(jugador)
    foto.podrida = comida and comida.podrida and comida.podrida.total or 0
    if dados > 0 then LN.Puente.ordenarYa() end
    return dados
end

local function mirar(...) return LN.Puente.recordando(revisar, ...) end

--- Cada diez minutos del juego; mira la base una vez por hora, o antes si cambió el grupo.
function Almacen.repasar(jugador)
    vigilarAgua()
    if not jugador or not LN.Puente.enBase(jugador, CERCA) then return end
    local somos = #LN.Puente.miembros()
    if hora() < proxima and somos == gente then return end
    proxima, gente = hora() + CADA, somos
    mirar(POR_VEZ, jugador)
end

--- A petición: da sitio a todo lo que pueda y hace que ordenen ya. Devuelve si pudo y el texto que lo explica.
function Almacen.reordenar(jugador)
    if not LN.Puente.tiene("almacen") or not LN.Puente.hayBase() then return false, LN.T("Motivo_sinBase") end
    if not LN.Puente.enBase(jugador, CERCA) then return false, LN.T("Almacen_Lejos") end
    local dados = mirar(DE_GOLPE, jugador)
    LN.Puente.ordenarYa()
    local trabajan = 0
    for _, id in ipairs(LN.Puente.miembros()) do if LN.Puente.trabajaEnBase(id) then trabajan = trabajan + 1 end end
    if trabajan == 0 then return false, LN.T("Almacen_Nadie") end
    if foto.fuera == 0 and dados == 0 then return true, LN.T("Almacen_EnOrden") end
    return true, LN.T("Almacen_Reordenar_Hecho", tostring(foto.fuera), tostring(dados))
end

-- Lo que falta -------------------------------------------------------------------------------------------------

--- De lo más urgente a lo menos: { { id, nivel, dato, puede, cual, quienes, causa, lugar } }. puede: hay un botón que lo resuelve o lleva a donde se resuelve.
function Almacen.faltas()
    local t, f = {}, foto or {}
    local function pon(id, nivel, dato, puede) t[#t + 1] = { id = id, nivel = nivel, dato = dato and tostring(dato) or nil, puede = puede == true } end
    local agua = Almacen.agua()
    if agua and agua.estado == "pronto" then pon("agua", "mal", agua.dias) end
    for _, c in ipairs(LN.Pedidos.ver()) do
        t[#t + 1] = { id = c.enLista and "curapedida" or "cura", cual = c.id, nivel = "mal", dato = LN.T("Cura_" .. c.id), quienes = c.quienes, puede = not c.enLista }
    end
    local sin = #LN.Puente.sinCama()
    if sin > 0 then pon((f.libres or 0) > 0 and "camaslibres" or "camas", "mal", sin, (f.libres or 0) > 0) end
    if f.sinSitio and #f.sinSitio > 0 then pon("sitio", "mal", table.concat(f.sinSitio, ", ")) end
    for _, a in ipairs(LN.Accesos.ver()) do t[#t + 1] = { id = "acceso", nivel = "regular", dato = a.nombre, causa = a.causa, lugar = LN.copiar(a.lugar), puede = true } end
    if f.cubos == 0 then pon("cubo", "regular", f.basura) elseif f.cubos and f.cubosLlenos == f.cubos then
        pon("cubolleno", "regular")
        t[#t].causa = f.quema
    end
    if (f.podrida or 0) > 0 and valor("UsarPodrida") and LN.Puente.hayCompost() == false then pon("compost", "regular", f.podrida) end
    if (f.fuera or 0) > 0 then pon("fuera", "regular", f.fuera, true) end
    return t
end

--- Resuelve una línea de la lista. Devuelve si pudo y el texto.
function Almacen.resolver(id, jugador, cual)
    if id == "cura" then
        local si = LN.Pedidos.buscar(cual)
        return si, LN.T(si and "Falta_cura_hecho" or "Falta_cura_no")
    end
    if id == "fuera" then return Almacen.reordenar(jugador) end
    if id == "camaslibres" then
        if not LN.Puente.enBase(jugador, CERCA) then return false, LN.T("Almacen_Lejos") end
        local dadas, libres = LN.Puente.repartirCamas(true)
        foto = foto or {}
        foto.libres = libres
        return dadas > 0, LN.T("Camas_Repartidas", tostring(dadas))
    end
    if id == "cubolleno" and foto and foto.quema then return foto.quema == "pronto", LN.T("Quema_" .. foto.quema) end
    return false, LN.T("Falta_" .. tostring(id) .. "_ayuda")
end

--- Para la página de la base: { faltas, puestas, agua, mirado }.
function Almacen.ver()
    local t = { faltas = Almacen.faltas(), puestas = {}, agua = Almacen.agua(), mirado = foto ~= nil }
    for clave, p in pairs(datos().puestas) do t.puestas[#t.puestas + 1] = { clave = clave, nombre = p.nombre, tipos = table.concat(p.tipos, ", "), x = p.x, y = p.y, z = p.z } end
    table.sort(t.puestas, function(a, b) return a.clave < b.clave end)
    return t
end

function Almacen.empezar()
    proxima, gente, foto = 0, 0, nil
    LN.Puente.olvidarCamas()
    LN.Puente.acelerarMarcas()
    LN.Puente.guardarCargas()
    LN.Puente.vigilarBotellas()
    LN.Puente.vigilarTrapos()
    LN.Puente.vigilarBasura(LN.Lugares.quema)
    LN.Accesos.empezar()
end

return Almacen
