-- Morir y seguir como uno de los tuyos: lo que hacen el juego y LOS, y las pruebas.
return function(J)
local M = {}

function M.mods(L)
    local function nada() end
    L.Bodies.capture = function(id) J.llamadas[#J.llamadas + 1] = { "captura", id } end
    L.Bodies.delete = function(id)
        J.llamadas[#J.llamadas + 1] = { "borra", id }
        L.Bodies.byId[id], L.fichas[id] = nil, nil
        for i = #L.grupo, 1, -1 do if L.grupo[i] == id then table.remove(L.grupo, i) end end
    end
    L.Bodies.applyFace = function(desc, rec) desc.pelo = rec.hair end
    L.Background.apply = function(p, rec) p.habilidades = rec.skills end
    L.Items.make = L.Items.make or nada
    L.Items.fillContainer = function(bolsa, lista) for _, e in ipairs(lista or {}) do bolsa:AddItem(L.Items.make(e)) end return #(lista or {}) end
    L.Health = L.Health or {}
    L.Health.restore = function(p, h) p.salud = h end
    CharacterProfession = { UNEMPLOYED = "sinOficio" }
    SurvivorFactory = { CreateSurvivor = function()
        local d = {}
        for campo, fn in pairs({ mujer = "setFemale", nombre = "setForename", apellido = "setSurname", voz = "setVoicePrefix", tono = "setVoiceType", oficio = "setCharacterProfession" }) do d[fn] = function(_, v) d[campo] = v end end
        d.getWornItems = function() return { clear = function() d.desnudo = true end } end
        return d
    end }
end

--- Un personaje de jugador con lo que usa el relevo.
local function personaje(x, y)
    local p, md, bolsa = { x = x, y = y, puesto = {} }, {}, J.bolsa()
    bolsa.clear, bolsa.setDrawDirty = function() for i = #bolsa.t, 1, -1 do bolsa.t[i] = nil end end, function() end
    for k, v in pairs(J.jugador) do p[k] = v end
    p.muerto, p.infectado = nil, nil
    p.getX, p.getY, p.getZ, p.isDead = function() return p.x end, function() return p.y end, function() return 0 end, function() return p.muerto == true end
    p.getModData, p.getInventory, p.getPlayerNum = function() return md end, function() return bolsa end, function() return 0 end
    p.getCurrentSquare = function() return J.casilla(p.x, p.y) end
    p.setPrimaryHandItem, p.setSecondaryHandItem = function(_, it) p.mano = it end, function(_, it) p.otra = it end
    p.clearWornItems, p.setWornItem = function() p.puesto = {} end, function(_, donde, it) p.puesto[donde] = it end
    p.resetModel = function() p.rehecho = true end
    p.getDescriptor = function() return { getForename = function() return "Leo" end, getSurname = function() return "Paz" end } end
    p.getBodyDamage = function() return { IsInfected = function() return p.infectado == true end } end
    p.getHoursSurvived, p.getZombieKills = function() return 250 end, function() return 31 end
    return p, md, bolsa
end

function M.pruebas(P)
    local prueba, igual, L, llamadas = P.prueba, P.igual, P.L, P.llamadas

    local function morir()
        P.grupo() local l = L() LN.Puente.revisarContrato() LN.Diario.repasar() LN.Relevo.empezar()
        local antes = J.jugador
        local viejo, md = personaje(3, 4) md.LOS_CharId = 1 l.datos.nextChar, l.datos.lastChar = 1, 1
        J.jugador, viejo.muerto, viejo.infectado = viejo, true, true
        local mundo = getWorld J.nace = {}
        getWorld = function()
            local w = mundo()
            for campo, fn in pairs({ x = "setLuaPosX", y = "setLuaPosY", z = "setLuaPosZ", desc = "setLuaPlayerDesc" }) do w[fn] = function(_, v) J.nace[campo] = v end end
            w.getLuaTraits = function() return { clear = function() J.nace.rasgos = 0 end } end
            return w
        end
        local r = l.fichas[2]
        r.x, r.y, r.z, r.hair, r.female, r.skills, r.health, r.voiceType = 500, 600, 1, "Rizado", true, { Aiming = 4 }, { parts = {} }, 2
        r.worn, r.carried, r.weapon = { { type = "Base.Bag_Schoolbag" } }, { { type = "Base.Nails" }, { type = "Base.Nails" } }, { type = "Base.Hammer" }
        l.Items.make = function(e)
            local it = J.cosa(e.type, "tools", 1, e.type == "Base.Bag_Schoolbag" and { es = "InventoryContainer" } or nil)
            it.getBodyLocation, it.canBeEquipped, it.isTwoHandWeapon = function() end, function() return "espalda" end, function() return true end
            return it
        end
        return l, function() J.jugador, getWorld, J.nace = antes, mundo, nil LN.Estado.datos().relevo = nil LN.Relevo.empezar() end
    end
    local function nace()
        local p, md, bolsa = personaje(J.nace.x, J.nace.y) bolsa:AddItem(J.cosa("Base.Belt2")) J.jugador = p
        LN.Relevo.alNacer(p) return p, md, bolsa
    end
    local function espera(n) for _ = 1, n or 12 do LN.Relevo.avanzar() end end

    prueba("relevo: seguir como uno de los tuyos", function()
        local l, dejar = morir() local r = LN.Canal.pedir("relevo") igual(#r.gente, #l.grupo) assert(LN.Canal.esSimple(r))
        J.jugador.muerto = false igual(LN.Canal.pedir("relevo"), nil, "solo al morir") igual(LN.Canal.pedir("relevar", { id = 2 }).ok, false) J.jugador.muerto = true
        l.datos.losAutoHeirRespawn = { pending = true } local eran, nombre = #l.grupo, LN.Puente.nombre(2)
        igual(LN.Canal.pedir("relevar", { id = 99 }).ok, false) igual(LN.Canal.pedir("relevar", { id = 2 }).ok, true)
        igual(J.nace.x, 500) igual(J.nace.y, 600) igual(J.nace.z, 1) igual(J.nace.rasgos, 0) igual(J.nace.desc.pelo, "Rizado") igual(J.nace.desc.mujer, true) igual(J.nace.desc.voz, "VoiceFemale") igual(J.nace.desc.desnudo, true)
        igual(l.datos.losAutoHeirRespawn, nil) igual(l.fichas[2] ~= nil, true, "no se quita hasta que nace el nuevo") LN.Relevo.alNacer(J.jugador) espera() igual(l.fichas[2] ~= nil, true, "el muerto no cuenta")
        local s = LN.Salidas.nueva("base", {}) LN.Salidas.enviar(s, 2, function() return true end, true) igual(LN.Salidas.deQuien(2), s)
        local p, md, bolsa = nace() igual(md.LOS_CharId, 2) igual(l.datos.lastChar, 2, "LOS no lo toma por un extraño") espera(5) igual(p.habilidades, nil, "espera a que acaben los demas") espera()
        igual(p.habilidades.Aiming, 4) igual(#bolsa.t, 4, "mochila, martillo y clavos; nada de lo que da el juego") igual(p.puesto.espalda.tipo, "Base.Bag_Schoolbag") igual(p.mano.tipo, "Base.Hammer") igual(p.otra, p.mano) igual(p.salud ~= nil, true) igual(p.rehecho, true)
        igual(l.fichas[2], nil) igual(#l.grupo, eran - 1) igual(LN.Salidas.deQuien(2), nil) igual(LN.Estado.datos().relevo, nil)
        local d = LN.Diario.ver() igual(d.caidos[1].nombre, "Leo Paz") igual(d.caidos[1].dias, 10) igual(d.caidos[1].zombis, 31) igual(d.caidos[1].causa, "infeccion") igual(d.notas[1].tipo, "relevo") igual(d.notas[1].texto, LN.T("Diario_relevo", nombre, "Leo Paz")) igual(#llamadas("borra"), 1)
        espera() igual(#llamadas("borra"), 1, "una sola vez") dejar()
    end)

    prueba("relevo: a medias, tarde o apagado", function()
        local l, dejar = morir() LN.Canal.pedir("relevar", { id = 2 }) local p, md = nace() espera(3)
        LN.Relevo.empezar() espera() igual(p.habilidades.Aiming, 4, "si se cierra la partida a mitad, sigue al cargarla") igual(md.LOS_CharId, 2) dejar()
        l, dejar = morir() LN.Canal.pedir("relevar", { id = 2 }) l.fichas[2].dead = true p = nace() espera() igual(p.habilidades, nil) igual(l.fichas[2] ~= nil, true) igual(LN.Estado.datos().relevo, nil) igual(l.datos.lastChar, 2, "aun asi conserva el grupo") dejar()
        l, dejar = morir() for _, id in ipairs(l.grupo) do l.fichas[id].lost = true end igual(LN.Canal.pedir("relevo"), nil, "nadie da señales") for _, id in ipairs(l.grupo) do l.fichas[id].lost = nil end
        LN.Config.fijar("Relevo", false) igual(LN.Canal.pedir("relevo"), nil) LN.Config.fijar("Relevo", true) dejar()
        -- Si se empieza con un personaje nuevo de los del juego, no se toca nada.
        l, dejar = morir() J.nace.x, J.nace.y = 1, 1 p, md = nace() espera() igual(md.LOS_CharId, nil) igual(p.habilidades, nil) dejar()
    end)

    prueba("relevo: la ventana al morir", function()
        local _, dejar = morir() local V, creado = LN.VentanaRelevo, 0
        ISPostDeathUI, CoopCharacterCreation = { instance = {} }, {} setGameSpeed, setPlayerMouse = function() end, function() creado = creado + 1 end
        local segundos = getTimestamp getTimestamp = function() return math.floor(J.reloj / 1000) end
        local quitada = false ISPostDeathUI.instance[0] = { getY = function() return 500 end, removeFromUIManager = function() quitada = true end }
        J.emitir("OnPlayerDeath", J.jugador) local v = V.instancia assert(v) igual(v:getIsVisible(), false) V.vigilar() igual(v:getIsVisible(), false, "a la vez que los botones del juego") J.reloj = J.reloj + 5000 V.vigilar() igual(v:getIsVisible(), true)
        v.abrir.alPulsar() igual(v.abierta, true) assert(#v.lista.dataSource >= 2) v:prerender() v:render() v.lista.dataSource[2].pulsar(v.lista.dataSource[2], 99) igual(v.elegida, v.gente[2].id)
        v.volver.alPulsar() igual(v.abierta, false) v.abrir.alPulsar() L().fichas[v.elegida].dead = true v.seguir.alPulsar() igual(creado, 0) igual(v.mensaje, LN.T("Relevo_No")) v.seguir.alPulsar() igual(creado, 1) igual(quitada, true) igual(V.instancia, nil) igual(LN.Estado.datos().relevo ~= nil, true)
        J.emitir("OnPlayerDeath", J.jugador) assert(V.instancia) CoopCharacterCreation.instance = {} J.reloj = J.reloj + 5000 V.vigilar() igual(V.instancia:getIsVisible(), false) V.quitar()
        J.jugador.muerto = nil J.emitir("OnPlayerDeath", J.jugador) igual(V.instancia, nil) getTimestamp = segundos dejar()
    end)
end

--- Para la captura.
function M.escena()
    getTimestamp = function() return 0 end
    ISPostDeathUI = { instance = { [0] = { getY = function() return 640 end } } } CoopCharacterCreation = {}
    local isDead = J.jugador.isDead J.jugador.isDead = function() return true end
    local v = LN.VentanaRelevo:new() v:initialise() v:addToUIManager() v:desplegar(true) J.jugador.isDead = isDead
    return v
end

return M
end
