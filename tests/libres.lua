-- Lo que se encarga desde el menú de construcción del juego: cualquier estructura, su plano y la revista que lo enseña.
return function(J)
local M = {}

-- { entradas, plano por aprender, nivel, caras, bandera del dibujo }
local TODO = {
    MetalWallLvl1 = { plano = true, nivel = 3, caras = { 0, 1 }, bandera = "WallW", entradas = {
        { { "Base.BallPeenHammer", "Base.Hammer" }, 1, queda = true }, { { "Base.SheetMetal" }, 2 }, { { "Base.ScrapMetal" }, 1 }, { { "Base.BlowTorch" }, 4, usos = 0.1 } } },
    WoodFloorLvl1 = { nivel = 0, caras = { 0 }, bandera = "solidfloor", entradas = { { { "Base.LongStick", "Base.Sapling" }, 1 } } },
    Wood_Bar = { nivel = 0, caras = { 0, 1, 2, 3 }, entradas = {} },
    FluidThing = { nivel = 0, caras = { 0 }, entradas = { { { "Base.X" }, 1, fluido = true } } },
}

function M.mods()
    ItemType = { DRAINABLE = "usos", LITERATURE = "libro" }
    getSprite = function(n) for que, d in pairs(TODO) do if n:find(que, 1, true) == 1 then return { getProperties = function() return { has = function(_, b) return d.bandera == b end } end } end end end
    local antes = SpriteConfigManager.GetObjectInfo
    SpriteConfigManager.GetObjectInfo = function(que)
        local d = TODO[que]
        if not d then return antes(que) end
        d.receta = d.receta or {
            nombre = que, nivel = function() return d.nivel end, sabida = function(npc) return not d.plano or (npc.recetas or {})[que] == true end,
            getName = function() return que end, getTranslationName = function() return "Nombre de " .. que end, needToBeLearn = function() return d.plano == true end, getTime = function() return 200 end, getIconTexture = function() return { ruta = que } end,
            getTimedActionScript = function() return { getActionAnim = function() return "Soldar" end, getAnimVarKey = function() end, getSound = function() end } end,
            getRequiredSkillCount = function() return d.nivel > 0 and 1 or 0 end, getRequiredSkill = function() return { getPerk = function() return "MetalWelding" end, getLevel = function() return d.nivel end } end,
            getInputs = function()
                local t = {}
                for i, e in ipairs(d.entradas) do t[i] = {
                    getResourceType = function() return e.fluido and "fluido" or ResourceType.Item end, isItemCount = function() return false end, isKeep = function() return e.queda == true end, isDestroy = function() return false end, getIntAmount = function() return e[2] end,
                    canUseItem = function(_, it) return it.sucio ~= true end,
                    getPossibleInputItems = function() local s = {} for k, tipo in ipairs(e[1]) do s[k] = { getFullName = function() return tipo end, isItemType = function(_, x) return x == "usos" and e.usos ~= nil end, getUseDelta = function() return e.usos end } end return J.lista(s) end,
                } end
                return J.lista(t)
            end,
        }
        local caras = {} for _, n in ipairs(d.caras) do caras[n] = true end
        return { getName = function() return que end, getRecipe = function() return { getCraftRecipe = function() return d.receta end } end, getFace = function(_, n)
            return caras[n] and { getzLayers = function() return 1 end, getWidth = function() return 1 end, getHeight = function() return 1 end, getTileInfo = function() return { getSpriteName = function() return que .. n end } end } or nil
        end }
    end
    -- El cursor del juego: J.noVale(que, lado, x) dice si ahí no se puede; con J.etapa le falta la anterior.
    local nuevo = ISBuildIsoEntity.new
    ISBuildIsoEntity.new = function(clase, npc, info, lado, ...)
        if not info or not TODO[info:getName()] then return nuevo(clase, npc, info, lado, ...) end
        local b = { character = npc, nSprite = lado, info = info, previousStages = J.lista(J.etapa and { "x" } or {}) }
        b.getFace, b.getSprite, b.ensureSquaresExist, b.onActionComplete = function() end, function() end, function() end, function() end
        b.isValid = function(_, sq) return (npc == J.jugador or b.haveMaterial == nil) and not (J.noVale and J.noVale(info:getName(), b.nSprite, sq:getX())) end
        b.getOccupiedTiles = function(_, sq) return { sq } end
        b.buildPanelLogic = { setManualSelectInputs = function() end, updateFloorContainer = function() end, startCraftAction = function() end, canPerformCurrentRecipe = function() return J.recetaNo ~= true end }
        b.create = function(_, x, y)
            local inv, llevaba = npc:getInventory(), {}
            for _, it in ipairs(inv.t) do llevaba[#llevaba + 1] = it.tipo end
            for i = #inv.t, 1, -1 do local it = inv.t[i] if it.tipo == "Base.SheetMetal" or it.tipo == "Base.ScrapMetal" then inv:Remove(it) elseif it.usosQ then it.usosQ = it.usosQ - 4 end end
            J.obras[#J.obras + 1] = { que = info:getName(), x = x, lado = b.nSprite, llevaba = table.concat(llevaba, " ") }
            LastOnesStanding.objetos = LastOnesStanding.objetos or {} LastOnesStanding.objetos[x .. "," .. y] = { { getSpriteName = function() return "nuevo" end } }
        end
        return b
    end
    LastOnesStanding.quietBuild, LastOnesStanding.Skills.noteRecipes = function() end, function() end
    ISReadABook = { new = function(_, npc, it) local a = { que = "lee", a = it.tipo } a.hacer = function() if J.leeMal then return end for _, r in ipairs(it.ensena) do npc.recetas[r] = true end end return a end }
    -- El menú del juego, con su botón. Se amplía una sola vez.
    if ISWidgetBuildControl then return end
    local function boton(alto) local b = { h = alto, x = 6, y = 6, w = 0, enable = false } for k, c in pairs({ X = "x", Y = "y", Width = "w" }) do b["get" .. k], b["set" .. k] = function() return b[c] end, function(_, v) b[c] = v end end b.getHeight = function() return b.h end b.setVisible = function(_, si) b.visible = si end return b end
    ISWidgetBuildControl, ISBuildPanel = {}, { onDoubleClick = function(yo) yo.original = true end }
    function ISWidgetBuildControl:createChildren() self.buttonCraft = boton(20) end
    function ISWidgetBuildControl:calculateLayout(ancho, alto) self.h = math.max(self.minimumHeight or 0, alto or 0, 32) self.buttonCraft.w = ancho - 12 end
    function ISWidgetBuildControl:prerender() self.buttonCraft.enable = self.puede == true end
    function ISWidgetBuildControl:insertNewLineOfButtons(b) self.mando = b end
    function ISWidgetBuildControl:addChild(b) self.hijo = b end
    J.botonMenu = boton
end

function M.pruebas(P)
    local prueba, igual, L = P.prueba, P.igual, P.L
    local function pide(que, x, d) d = d or {} d.id, d.que, d.x, d.y, d.z = "libre", que, x, 9, 0 return LN.Canal.pedir("obra", d) end
    local function preparar()
        P.base() local l = L() l.Auto.isNearBase, J.hora, J.obras, l.niveles = function() return true end, 300, {}, {} LN.Estado.datos().obras.lista = {}
        J.jugador.recetas, J.jugador.isRecipeActuallyKnown = {}, function(yo, r) return r.sabida(yo) end
        for id, n in pairs(l.Bodies.byId) do
            n.nivel, n.recetas = id == 2 and 3 or 0, {} n.getPerkLevel = function() return n.nivel end n.isRecipeActuallyKnown = function(yo, r) return r.sabida(yo) end n.learnRecipe = function(yo, r) yo.recetas[r] = true end
            n.getKnownRecipes = function(yo) return { contains = function(_, r) return yo.recetas[r] == true end } end n.hasTrait, n.tooDarkToRead = function() return false end, function() return J.oscuro == true end
        end
        local able, level = l.Craft.able, l.Skills.level l.Craft.able = function(npc, r) if r.sabida then return npc.nivel >= r.nivel() and r.sabida(npc) end return able(npc, r) end l.Skills.level = function(npc) return npc.nivel end
        local nota = l.Skills.noteRecipes l.Skills.noteRecipes = function(npc, rec) rec.recipes = LN.copiar(npc.recetas) end
        local caja = J.mueble("crate", 3, 0, 999) J.deposito(l, { caja }) l.Storage.mark(caja, 0, "tools", true)
        local npc, br = l.Bodies.byId[2], {} l.Brain.state[2], l.fichas[2].order = br, { kind = "chores" } local inv = npc:getInventory() for i = #inv.t, 1, -1 do inv:Remove(inv.t[i]) end
        for _, n in pairs(l.Bodies.byId) do local c = n:getInventory() c.getAllEvalRecurse = function(_, f) local t = {} for _, it in ipairs(c.t) do if f(it) then t[#t + 1] = it end end return J.lista(t) end c.containsTypeRecurse = function(_, tipo) for _, it in ipairs(c.t) do if it.tipo == tipo then return true end end return false end end
        local mete = inv.AddItem inv.AddItem = function(yo, it) if type(it) == "string" then it = J.cosa(it, "materials", 1) end mete(yo, it) return it end
        LN.Obras.empezar()
        local function hace(cual) local k, n = l.propias[cual or "obra"], 0 J.reloj = J.reloj + 700000 local x = { id = 2, npc = npc, br = br, rec = l.fichas[2], role = "companion", now = J.reloj }
            while k.wants(x) and n < 60 do k.run(x) J.reloj, x.now, n = J.reloj + 3000, J.reloj + 3000, n + 1 end return #J.obras end
        local function ver() J.reloj = J.reloj + 11000 local d = LN.Canal.pedir("base", { parte = "obras" }) assert(LN.Canal.esSimple(d)) return d.obras.lista[1], d end
        return l, npc, caja, hace, ver, function() l.Craft.able, l.Skills.level, l.Skills.noteRecipes, inv.AddItem, l.Brain.state[2], l.objetos = able, level, nota, mete, nil, nil LN.Estado.datos().obras.lista = {} P.fueraBase() end
    end

    prueba("encargar: cualquier estructura, sin plano ni materiales", function()
        local l, npc, caja, hace, ver, fin = preparar()
        igual(LN.Canal.pedir("encargable", { que = "FluidThing" }).motivo, "noEncargable") igual(LN.Canal.pedir("encargable", { que = "Wood_Bar" }).giros, 4) local e = LN.Canal.pedir("encargable", { que = "MetalWallLvl1" }) igual(e.id, "libre") igual(e.giros, 2) igual(e.nombre, "Nombre de MetalWallLvl1")
        igual(LN.Canal.pedir("encargable", { que = "Wood_Chair_Lvl1" }).id, "silla", "la del catalogo sigue siendo la del catalogo")
        J.noVale = function(_, _, x) return x == 4 end igual(pide("MetalWallLvl1", 4, { probar = true }).motivo, "estorba") J.noVale = nil igual(pide("MetalWallLvl1", 9, { probar = true }).ok, true) igual(#LN.Estado.datos().obras.lista, 0)
        igual(pide("MetalWallLvl1", 9, { lado = 2 }).cupo.van, 1) igual(pide("MetalWallLvl1", 9, { lado = 2 }).motivo, "estorba") igual(pide("WoodFloorLvl1", 9).ok, true, "el suelo y la pared caben juntos") igual(pide("WoodFloorLvl1", 9).motivo, "estorba")
        local o, d = ver() igual(o.estado, "sinPlano") igual(o.plano.revista, "Base.MetalMag") igual(o.plano.hay, 0) igual(#o.materiales, 2) igual(#o.utiles, 2) igual(o.utiles[1].tipo, "Base.Hammer") igual(o.utiles[2].usos, 4) igual(o.utiles[2].n, 1) igual(d.obras.lista[2].materiales[1].similar, true)
        local t = {} LN.UI.FilasObras.seccion(t, d, { abiertas = {}, actualizar = function() end }) t = {} LN.UI.FilasObras.detalle(t, d, { abiertas = {}, actualizar = function() end }) igual(t[1].nombre, "Nombre de MetalWallLvl1") igual(t[4].nombre, "Plano")
        local falta = {} for _, f in ipairs(LN.Obras.faltan()) do falta[f.clave] = f.cantidad end igual(falta["t:Base.MetalMag"], 1) igual(falta["t:Base.Hammer"], 1) igual(falta["t:Base.BlowTorch"], 1) igual(falta["t:Base.SheetMetal"], 2)
        igual(LN.Obras.trazas()[1].nombre, "Nombre de MetalWallLvl1") igual(LN.Obras.trazas()[1].lado, 2) igual(LN.Obras.sitios()[1].nombre, "Nombre de MetalWallLvl1") igual(#LN.Obras.sinSaber(), 0, "oficio tiene; le falta el plano") npc.nivel = 0 igual(#LN.Obras.sinSaber(), 1) igual(ver().estado, "sinSaber") fin()
    end)

    prueba("encargar: leen la revista y lo construyen con sus herramientas", function()
        local l, npc, caja, hace, ver, fin = preparar() igual(pide("MetalWallLvl1", 9, { lado = 2 }).ok, true) igual(hace(), 0, "sin plano no") igual(hace("lnReceta"), 0) igual(npc.recetas.MetalWallLvl1, nil)
        local revista = J.cosa("Base.MetalMag", "books", 0.1, { es = "Literature", ensena = { "MetalWallLvl1" }, getLearnedRecipes = function() return J.lista({ "MetalWallLvl1" }) end, getDisplayName = function() return "Revista" end }) caja.c:AddItem(revista) igual(ver().plano.hay, 1)
        LN.Config.fijar("AprenderPlanos", false) hace("lnReceta") igual(npc.recetas.MetalWallLvl1, nil) LN.Config.fijar("AprenderPlanos", true) J.oscuro = true hace("lnReceta") igual(npc.recetas.MetalWallLvl1, nil, "a oscuras no") J.oscuro = nil
        npc.nivel = 1 l.Bodies.byId[1].nivel = 2 hace("lnReceta") igual(npc.recetas.MetalWallLvl1, nil, "le toca a quien mas sabe") npc.nivel = 3
        J.leeMal = true hace("lnReceta") J.leeMal = nil igual(revista:getModData().LOS_Haul, true, "sin leerla, la devuelve") npc:getInventory():Remove(revista) caja.c:AddItem(revista)
        hace("lnReceta") igual(npc.recetas.MetalWallLvl1, true) igual(l.fichas[2].recipes.MetalWallLvl1, true, "queda guardado") igual(ver().plano, nil) igual(ver().estado, "sinMaterial") npc:getInventory():Remove(revista)
        for _, m in ipairs({ { "Base.SheetMetal", 2 }, { "Base.ScrapMetal", 1 } }) do for _ = 1, m[2] do caja.c:AddItem(J.cosa(m[1], "materials", 1)) end end igual(hace(), 0, "sin soplete no") igual(#caja.c.t, 0, "los materiales ya estan en el sitio") igual(ver().estado, "sinMaterial")
        local function soplete(n) local it = J.cosa("Base.BlowTorch", "tools", 1, { es = "DrainableComboItem", canBeActivated = function() return false end, usosQ = n }) it.getCurrentUses = function() return it.usosQ end return it end
        local s1, s2 = soplete(3), soplete(9) caja.c:AddItem(s1) caja.c:AddItem(s2) caja.c:AddItem(J.cosa("Base.BallPeenHammer", "tools", 1)) igual(ver().estado, "espera")
        J.recetaNo = true igual(hace(), 0) igual(ver().fallo, "receta") J.recetaNo = nil igual(LN.Canal.pedir("insistirobra", { n = ver().n }), true)
        igual(hace(), 1) igual(J.obras[1].lado, 2) igual(J.obras[1].x, 9) assert(J.obras[1].llevaba:find("BlowTorch.*BlowTorch"), "junta los usos de dos: " .. J.obras[1].llevaba) assert(J.obras[1].llevaba:find("SheetMetal Base.SheetMetal")) igual(ver(), nil)
        for _, it in ipairs(npc:getInventory().t) do assert(it:getModData().LOS_Haul, "se queda con " .. it.tipo) end fin()
    end)

    prueba("encargar: lo que sabes construir lo explicas en la base", function()
        local l, npc, _, _, ver, fin = preparar() J.jugador.recetas.MetalWallLvl1 = true LN.Config.fijar("AprenderPlanos", false) igual(pide("MetalWallLvl1", 9).ok, true) igual(npc.recetas.MetalWallLvl1, nil) LN.Config.fijar("AprenderPlanos", true)
        LN.Obras.explicar(J.jugador) igual(npc.recetas.MetalWallLvl1, true) igual(ver().estado, "sinMaterial") igual(LN.Canal.pedir("girarobra", { n = ver().n }), true) igual(LN.Estado.datos().obras.lista[1].lado, 2)
        J.noVale = function(_, lado) return lado == 1 end igual(LN.Canal.pedir("girarobra", { n = ver().n }), false) J.noVale = nil igual(LN.Canal.pedir("obra", { mueve = ver().n, x = 12, y = 9, z = 0 }).ok, true) J.etapa = true ISBuildIsoEntity:new(J.jugador, SpriteConfigManager.GetObjectInfo("Wood_Bar"), 1) J.noVale = function() return true end igual(pide("Wood_Bar", 20).motivo, "faltaEtapa") J.noVale, J.etapa = nil, nil fin()
    end)

    prueba("encargar: el boton en el menu de construccion del juego", function()
        local l, _, _, _, ver, fin = preparar() getCore().isKey = getCore().isKey or function() return false end
        LN.MenuObras.vigilar({ EncargarDesdeMenu = true }) local que = "MetalWallLvl1" local logica = { getSelectedBuildObject = function() return que and SpriteConfigManager.GetObjectInfo(que) end, getRecipe = function() return {} end }
        local c = setmetatable({ logic = logica }, { __index = ISWidgetBuildControl }) c:createChildren() c:calculateLayout(200, 0) local alto = c.h c:calculateLayout(200, alto) igual(c.h, alto, "no crece solo") igual(c.lnEncargar, c.hijo) assert(c.lnEncargar:getY() >= 26 and c.lnEncargar:getY() + c.lnEncargar:getHeight() <= alto, "dentro del cuadro")
        c:prerender() igual(c.lnEncargar.enable, true) igual(c.buttonCraft.enable, false, "el del juego no cambia") igual(LN.MenuObras.encargar(logica), true) J.fantasmas = {} J.raton(9, 9) igual(#J.fantasmas, 2, "suelo y fantasma") igual(J.fantasmas[2][1], "MetalWallLvl11") J.cursor:rotateKey("girar") J.raton(9, 9, true) J.raton(9, 9) igual(ver().nombre, "Nombre de MetalWallLvl1") igual(ver().estado, "sinPlano") LN.UI.Marcador.terminar()
        local panel = { logic = logica, craftRecipePanel = { craftControl = c } } ISBuildPanel.onDoubleClick(panel) igual(panel.original, nil) assert(J.cursor) LN.UI.Marcador.terminar() c.buttonCraft.enable = true ISBuildPanel.onDoubleClick(panel) igual(panel.original, true) que = nil igual(LN.MenuObras.encargar(logica), false) c:prerender() igual(c.lnEncargar.enable, false, "pintura y papel no")
        LN.MenuObras.vigilar({ EncargarDesdeMenu = false }) c:calculateLayout(200, 0) igual(c.lnEncargar.visible, false) igual(c.h, 32) fin()
    end)

    prueba("encargar: con la ventana de Neat Building", function()
        local l, _, _, _, ver, fin = preparar() getCore().isKey = getCore().isKey or function() return false end local suyo, puede, tramposo = 0, false, false
        NB_BuildingPanel = { startBuild = function() suyo = suyo + 1 return true end }
        NB_BuildingInfoPanel = { createChildren = function(i) i.mainColumn = { index = function() return 0 end } end, calculateLayout = function(i) i.medido = i.lnFila.visible end, prerender = function() end,
            addRow = function() return { index = function() return 3 end } end, setElement = function(i, x, y, b) i.puesto = { x, y, b } end }
        LN.MenuObras.vigilar({ EncargarDesdeMenu = true }) local que = "MetalWallLvl1" local antes = J.jugador.isBuildCheat J.jugador.isBuildCheat = function() return tramposo end
        local logica = { getSelectedBuildObject = function() return que and SpriteConfigManager.GetObjectInfo(que) end, getRecipe = function() return {} end, canPerformCurrentRecipe = function() return puede end, isCraftActionInProgress = function() return false end }
        local panel, info = { logic = logica, player = J.jugador }, setmetatable({ logic = logica }, { __index = NB_BuildingInfoPanel })
        NB_BuildingPanel.startBuild(panel) igual(suyo, 0) assert(J.cursor, "sin materiales sale nuestro fantasma") J.raton(9, 9) J.raton(9, 9, true) J.raton(9, 9) igual(ver().nombre, "Nombre de MetalWallLvl1", "y queda en la cola") LN.UI.Marcador.terminar()
        puede = true NB_BuildingPanel.startBuild(panel) igual(suyo, 1, "con materiales construyes tu") puede, tramposo = false, true NB_BuildingPanel.startBuild(panel) igual(suyo, 2) tramposo = false
        l.Auto.isNearBase = function() return false end NB_BuildingPanel.startBuild(panel) igual(suyo, 3, "lejos de la base, el suyo") l.Auto.isNearBase = function() return true end
        info:createChildren() igual(info.puesto[1], 0) igual(info.puesto[2], 3) info:calculateLayout() igual(info.medido, true) info:prerender() igual(info.lnEncargar.enable, true) info.lnEncargar.pulsarlo() assert(J.cursor, "el boton") LN.UI.Marcador.terminar()
        que = nil info:prerender() igual(info.lnEncargar.enable, false, "pintura y papel no") NB_BuildingPanel.startBuild(panel) igual(suyo, 4)
        que = "MetalWallLvl1" LN.MenuObras.vigilar({ EncargarDesdeMenu = false }) info:calculateLayout() igual(info.medido, false) NB_BuildingPanel.startBuild(panel) igual(suyo, 5) J.jugador.isBuildCheat = antes NB_BuildingPanel, NB_BuildingInfoPanel = nil, nil fin()
    end)
end

return M
end
