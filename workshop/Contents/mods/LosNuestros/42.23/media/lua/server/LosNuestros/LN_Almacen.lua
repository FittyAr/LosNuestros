-- El almacén de la base: dar sitio a lo que no cabe, marcar los cubos de basura, repartir las camas y avisar del
-- agua corriente. Guarda qué contenedores eligió el mod, para poder deshacerlo.

require "LosNuestros/LN_Config"
require "LosNuestros/LN_Estado"
require "LosNuestros/LN_PuenteAlmacen"
require "LosNuestros/LN_PuenteCamas"
require "LosNuestros/LN_PuenteSacos"
require "LosNuestros/LN_PuentePlanes"
require "LosNuestros/LN_PuenteSitios"
require "LosNuestros/LN_PuenteDespensa"
require "LosNuestros/LN_PuenteRefugio"
require "LosNuestros/LN_PuenteRoles"
require "LosNuestros/LN_PuenteMesa"
require "LosNuestros/LN_Pedidos"
require "LosNuestros/LN_PuenteTrapos"
require "LosNuestros/LN_PuenteConservas"
require "LosNuestros/LN_PuenteLluvia"
require "LosNuestros/LN_Accesos"
require "LosNuestros/LN_PuenteQuema"
require "LosNuestros/LN_Lugares"

local Almacen = {}
LN.Almacen = Almacen

local CERCA = 40               -- Casillas a las que la base está cargada y se puede mirar.
local CADA, AL_DIA = 1, 24     -- Horas entre repasos y entre avisos iguales.
local POR_VEZ, DE_GOLPE = 2, 8 -- Contenedores que se dedican en un repaso y al pedirlo tú.
local AGUA_PRONTO = 3
local POR_FOTOGRAMA = 3        -- Milisegundos del repaso en cada fotograma.

local function datos() return LN.Estado.datos().almacen end
local function hora() return getGameTime():getWorldAgeHours() end
local function valor(id) return LN.Config.valor(id) end

local proxima, gente = 0, 0
local foto = nil -- Lo último que se vio: { fuera, basura, cubos, cubosLlenos, sinSitio = { nombres }, libres }.

--- Un aviso del mismo asunto, como mucho una vez al día.
local function avisar(asunto, texto, accion)
    local avisos = datos().avisos
    if hora() - (avisos[asunto] or -AL_DIA) < AL_DIA then return end
    avisos[asunto] = hora()
    LN.Puente.anunciar("base", texto, nil, accion or { va = "pagina", pagina = "base/estado" })
end

-- Sitio ------------------------------------------------------------------------------------------

--- Olvida las que cambió el jugador o ya no están: desde entonces son suyas.
local function conciliar()
    for clave, p in pairs(datos().puestas) do if LN.Puente.sigueNuestra(p) == false then datos().puestas[clave] = nil end end
end

local function darSitio(f, cuantos)
    local d, dados, quedan = datos(), 0, {}
    for _, s in ipairs(f.sinSitio) do
        local nombre = LN.Puente.nombreTipo(s.tipo)
        local nueva = valor("AmpliarAlmacen") and dados < cuantos and LN.Puente.ampliar(s.tipo, d.puestas)
        if nueva then
            dados = dados + 1
            local antes = d.puestas[nueva.clave]
            nueva.nombre = antes and antes.nombre or nueva.nombre
            d.puestas[nueva.clave] = nueva
            LN.info("Almacen: %s guarda ahora %s", nueva.clave, s.tipo)
            avisar("sitio" .. s.tipo, LN.T("Almacen_Nuevo", nombre, nueva.nombre), LN.Avisos.lugar(nueva))
        else quedan[#quedan + 1] = nombre end
    end
    f.sinSitio = quedan
    if #quedan > 0 and not (valor("AmpliarAlmacen") and dados >= cuantos) then avisar("lleno", LN.T("Almacen_Lleno", quedan[1])) end
    return dados
end

--- Deshace lo que eligió el mod para un contenedor. No lo vuelve a usar por su cuenta. Lo que cambiaste tú no se toca.
function Almacen.deshacer(clave)
    local p = datos().puestas[clave]
    if not p then return false end
    LN.Puente.desmarcar(p)
    datos().puestas[clave] = nil
    return true
end

-- Basura -------------------------------------------------------------------------------------------

-- Los cubos. Devuelve el paso que cuenta lo que sobra.
local function basura(todas)
    if not valor("BasuraSola") then return LN.Puente.contador(1000000, nil, todas) end
    return LN.Puente.contador(valor("BotellasMinimo"), valor("DesecharResto") and { ropa = valor("TopeRopa"), armas = valor("TopeArmas"), trapos = valor("TopeTrapos") } or nil, todas)
end

-- Devuelve el paso que los marca.
local function cubos()
    if not valor("BasuraSola") then return end
    local d = datos()
    if not d.basura then d.basura = LN.Puente.ponerBasura() end
    return LN.Puente.marcarCubos(d.cubos, function(n) if n > 0 then avisar("cubos", LN.T("Almacen_Cubos")) end end)
end

-- Camas ----------------------------------------------------------------------------------------------

local function camas(todas)
    if not LN.Puente.tiene("camas") then return nil end
    local dadas, libres = LN.Puente.repartirCamas(valor("CamasSolas"))
    local sin = LN.Puente.sinCama()
    if dadas > 0 then LN.Puente.anunciar("base", LN.T("Camas_Repartidas", tostring(dadas))) end
    LN.Puente.pedirSacos(valor("CamasSolas") and libres == 0 and sin or {}, todas)
    if #sin > 0 and libres == 0 and valor("AvisarCama") then avisar("camas", LN.T("Camas_Faltan", tostring(#sin)), { va = "marcar", cual = "obra", id = "cama" }) end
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
    if a.estado == "pronto" or d.agua == "pronto" then LN.Puente.anunciar("base", LN.T("Agua_Aviso_" .. a.estado), nil, { va = "pagina", pagina = "base/estado" }) end
    d.agua = a.estado
end

-- Repaso ---------------------------------------------------------------------------------------------------

-- Mirarlo todo de una vez son unas décimas de segundo, que se notan, y al dormir pasa una hora de juego cada pocos
-- segundos. Por eso son pasos: cada uno devuelve false si le queda trabajo, y se reparten entre fotogramas.
local pendiente = nil -- El repaso a medias: { pasos, i, dados }.

local function preparar(cuantos, jugador)
    local r, f, todas = { i = 1, dados = 0 }, {}, nil
    -- Un paso que se crea al llegarle el turno, porque necesita lo que hicieron los anteriores.
    local function despues(crear)
        local paso = nil
        return function(hasta)
            paso = paso or crear()
            return not paso or paso(hasta)
        end
    end
    local puede = LN.Puente.tiene("almacen") and LN.Puente.hayBase()
    r.pasos = {
        conciliar, despues(cubos),
        despues(function()
            todas = {}
            return puede and LN.Puente.juntarCajas(function(t) todas = t end)
        end),
        despues(function() return LN.Puente.tiene("basura") and puede and basura(todas) end),
        despues(function() return puede and LN.Puente.revisor(f, todas) end),
        function() if puede then r.dados = darSitio(f, cuantos) end end,
        function()
            if puede and valor("QuemarBasura") and valor("BasuraSola") then f.quema = LN.Puente.encargarQuema(todas) end
            if puede and f.cubos > 0 and f.cubosLlenos == f.cubos and f.quema ~= "pronto" and valor("BasuraSola") then avisar("cubolleno", LN.T("Almacen_CuboLleno"), #LN.Lugares.quema() == 0 and { va = "marcar", cual = "quema" } or nil) end
        end,
        despues(function() return LN.Accesos.mirador(todas) end),
        function() f.libres = camas(todas) end,
        despues(function() return LN.Puente.contarDespensa(jugador) end),
        function()
            local comida = LN.Puente.comidaHecha(jugador)
            f.podrida = comida and comida.podrida and comida.podrida.total or 0
            foto = f
            if r.dados > 0 then LN.Puente.ordenarYa() end
        end,
    }
    return r
end

local function seguir(r, hasta)
    while r.pasos[r.i] do
        if r.pasos[r.i](hasta) ~= false then r.i = r.i + 1 end
        if hasta and getTimestampMs() >= hasta then break end
    end
end

--- En cada fotograma: un trozo del repaso pendiente. Si falla, se deja para la hora siguiente. Devuelve si queda algo.
function Almacen.avanzar()
    local r = pendiente
    if not r then return false end
    pendiente = nil
    LN.Puente.recordando(seguir, r, getTimestampMs() + POR_FOTOGRAMA)
    if r.pasos[r.i] then pendiente = r end
    return pendiente ~= nil
end

--- Cada diez minutos del juego; mira la base una vez por hora, o antes si cambió el grupo.
function Almacen.repasar(jugador)
    vigilarAgua()
    if pendiente or not jugador or not LN.Puente.enBase(jugador, CERCA) then return end
    local somos = #LN.Puente.miembros()
    if hora() < proxima and somos == gente then return end
    proxima, gente = hora() + CADA, somos
    pendiente = preparar(POR_VEZ, jugador)
end

--- A petición: da sitio a todo lo que pueda y hace que ordenen ya. Devuelve si pudo y el texto que lo explica.
function Almacen.reordenar(jugador)
    if not LN.Puente.tiene("almacen") or not LN.Puente.hayBase() then return false, LN.T("Motivo_sinBase") end
    if not LN.Puente.enBase(jugador, CERCA) then return false, LN.T("Almacen_Lejos") end
    LN.Accesos.reintentar()
    pendiente = nil
    local r = preparar(DE_GOLPE, jugador)
    LN.Puente.recordando(seguir, r)
    local dados = r.dados
    LN.Puente.ordenarYa()
    local trabajan = 0
    for _, id in ipairs(LN.Puente.miembros()) do if LN.Puente.trabajaEnBase(id) then trabajan = trabajan + 1 end end
    if trabajan == 0 then return false, LN.T("Almacen_Nadie") end
    if foto.fuera == 0 and dados == 0 then return true, LN.T("Almacen_EnOrden") end
    return true, LN.T("Almacen_Reordenar_Hecho", tostring(foto.fuera), tostring(dados))
end

-- Lo que falta -------------------------------------------------------------------------------------------------

--- De lo más urgente a lo menos: { { id, nivel, dato, puede, cual, quienes, causa, espera, lugar } }. puede: hay un botón que lo resuelve o lleva a donde se resuelve.
function Almacen.faltas()
    local t, f = {}, foto or {}
    local function pon(id, nivel, dato, puede) t[#t + 1] = { id = id, nivel = nivel, dato = dato and tostring(dato) or nil, puede = puede == true } end
    local agua = Almacen.agua()
    if agua and agua.estado == "pronto" then pon("agua", "mal", agua.dias) end
    local lluvia = agua and agua.estado == "cortada" and LN.Puente.aguaDeLluvia()
    if lluvia and lluvia.litros > 0 and not lluvia.hierve then pon("hervir", "regular", lluvia.litros) end
    if lluvia and not lluvia.colector and lluvia.recipientes == 0 then pon("lluvia", "regular") end
    local g = LN.Generador.ver()
    if g and g.poca and g.litros == 0 then pon("gasolina", "mal", g.poca) end
    local queda = LN.Base.escasea("comida")
    if queda then
        local h = LN.Huerta.ver()
        pon("comida", "mal", queda, true)
        t[#t].explica = { tostring(f.podrida or 0), tostring(h and h.plantas or 0) }
    end
    if LN.Puente.faltaAbrelatas() then pon("abrelatas", "mal", nil, true) end
    for _, c in ipairs(LN.Pedidos.ver()) do
        t[#t + 1] = { id = c.enLista and "curapedida" or "cura", cual = c.id, nivel = "mal", dato = LN.T("Cura_" .. c.id), quienes = c.quienes, puede = not c.enLista }
    end
    local sin = #LN.Puente.sinCama()
    if sin > 0 then pon((f.libres or 0) > 0 and "camaslibres" or "camas", "mal", sin, (f.libres or 0) > 0) end
    if f.sinSitio and #f.sinSitio > 0 then pon("sitio", "mal", table.concat(f.sinSitio, ", ")) end
    for _, a in ipairs(LN.Accesos.ver()) do t[#t + 1] = { id = "acceso", nivel = "regular", dato = a.nombre, causa = a.causa, espera = a.espera, lugar = LN.copiar(a.lugar), puede = true } end
    if f.cubos == 0 then pon("cubo", "regular", f.basura) elseif f.cubos and f.cubosLlenos == f.cubos then
        pon("cubolleno", "regular")
        t[#t].causa = f.quema
    end
    if (f.podrida or 0) > 0 and valor("UsarPodrida") and LN.Puente.hayCompost() == false then pon("compost", "regular", f.podrida) end
    for _, x in ipairs(LN.Huerta.falta()) do
        pon(x.id, "regular", x.dato)
        t[#t].construir = x.construir
    end
    if (f.fuera or 0) > 0 then pon("fuera", "regular", f.fuera, true) end
    return t
end

--- Resuelve una línea de la lista. Devuelve si pudo y el texto.
function Almacen.resolver(id, jugador, cual)
    if id == "cura" then
        local si = LN.Pedidos.buscar(cual)
        return si, LN.T(si and "Falta_cura_hecho" or "Falta_cura_no")
    end
    if id == "comida" then
        local va, motivo = LN.Base.salir(jugador)
        return va or motivo == "completas", LN.T("Reserva_" .. (va and "saldran" or motivo))
    end
    if id == "abrelatas" then
        local si = LN.Busqueda.poner("t:Base.TinOpener", 1)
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
    local t = { faltas = Almacen.faltas(), puestas = {}, agua = Almacen.agua(), generador = LN.Generador.ver(), mirado = foto ~= nil }
    conciliar()
    for clave, p in pairs(datos().puestas) do
        local tipos = {}
        for tipo in pairs(p.puso) do tipos[#tipos + 1] = LN.Puente.nombreTipo(tipo) end
        table.sort(tipos)
        t.puestas[#t.puestas + 1] = { clave = clave, nombre = p.nombre, tipos = table.concat(tipos, ", "), x = p.x, y = p.y, z = p.z }
    end
    table.sort(t.puestas, function(a, b) return a.clave < b.clave end)
    return t
end

function Almacen.empezar()
    proxima, gente, foto, pendiente = 0, 0, nil, nil
    LN.Puente.olvidarCamas()
    LN.Puente.acelerarMarcas()
    LN.Puente.acelerarPensar()
    LN.Puente.acelerarSitios() -- Antes que los repasos, que usan lo suyo.
    LN.Puente.repartirPlanes() -- Antes que Accesos, que envuelve lo mismo.
    LN.Puente.guardarCargas()
    LN.Puente.vigilarBotellas()
    LN.Puente.vigilarTrapos()
    LN.Puente.vigilarConservas()
    LN.Puente.vigilarLluvia()
    LN.Puente.vigilarBasura(LN.Lugares.quema)
    LN.Puente.vigilarSacos(function()
        local libres = camas()
        if foto then foto.libres = libres end
    end)
    LN.Accesos.empezar()
end

return Almacen
