-- Adaptador, parte de lo que se encarga desde el menú de construcción del juego: cualquier estructura que tenga receta,
-- sin estar en el catálogo. Lo que pide, si cabe en un sitio, quién conoce el plano y qué revista lo enseña.
--   ficha = { que, materiales = { { tipo, n, vale } }, utiles = { { tipo, n, vale, i, usos, cada, saco, gas } } }
-- Los materiales se dejan en la obra. Los útiles los lleva quien construye: herramientas y lo que se gasta por usos,
-- como el soplete o el alambre; lo que sobra vuelve al almacén. i: su entrada en la receta
-- del juego; cada: los usos de uno lleno; saco y gas: que se puede mezclar o recargar (LN_PuenteMezcla).

require "LosNuestros/LN_PuenteObras"
require "LosNuestros/LN_PuenteLevantar"
require "LosNuestros/LN_PuenteMezcla"

local Puente = LN.Puente
local function los() return LastOnesStanding end

-- De los tipos que valen, el que se nombra y se busca.
local CONOCIDO = {}
for t in string.gmatch("Hammer Saw Axe Shovel MasonsTrowel HandDrill Garbagebag BucketConcreteFull Torch LongStick RippedSheets TreeBranch2 MetalBar", "%w+") do CONOCIDO["Base." .. t] = true end

local fichas, capas, cursores, revistas = {}, {}, {}, nil

local function anotar(lista, m)
    for _, x in ipairs(lista) do
        if x[1] == m[1] and not m.i then
            x[2] = x[2] + m[2]
            return
        end
    end
    lista[#lista + 1] = m
end

local function leer(que)
    local r = Puente.recetaObra(que)
    if not r then return false end
    local f, entradas = { que = que, materiales = {}, utiles = {} }, r:getInputs()
    for i = 0, entradas:size() - 1 do
        local e = entradas:get(i)
        if e:getResourceType() ~= ResourceType.Item then return false end
        local cosas, vale, tipo, usos = e:getPossibleInputItems(), {}, nil, nil
        for k = 0, cosas:size() - 1 do
            local s = cosas:get(k)
            vale[#vale + 1] = s:getFullName()
            if CONOCIDO[vale[#vale]] then tipo = tipo or vale[#vale] end
            if s:isItemType(ItemType.DRAINABLE) and not e:isItemCount() then usos = math.max(usos or 1, math.floor(1 / math.max(s:getUseDelta(), 0.01) + 0.5)) end
        end
        if #vale == 0 then return false end
        local m = { tipo or vale[1], math.max(1, e:getIntAmount()), vale = #vale > 1 and vale or nil }
        if e:isKeep() or e:isDestroy() or usos then
            m.i = i
            if usos and not e:isKeep() then m.usos, m.cada, m[2] = m[2], usos, math.ceil(m[2] / usos) end
            m.saco, m.gas = m[1] == "Base.BucketConcreteFull" and Puente.SACO or nil, m[1] == "Base.BlowTorch" and Puente.TANQUE or nil
            anotar(f.utiles, m)
        else anotar(f.materiales, m) end
    end
    return f
end

--- Lo que pide una estructura cualquiera, o nil si no se puede encargar.
function Puente.fichaLibre(que)
    if fichas[que] == nil then fichas[que] = leer(que) end
    return fichas[que] or nil
end

--- Cómo se llama en el juego.
function Puente.nombreEstructura(que)
    local r = Puente.recetaObra(que)
    return r and r:getTranslationName() or que
end

--- Cuántas posturas distintas tiene: dos o cuatro.
function Puente.giros(que)
    local info, n, otras = SpriteConfigManager.GetObjectInfo(que), 0, false
    for i = 0, 3 do if info and info:getFace(i) then n, otras = n + 1, otras or i > 1 end end
    return n > 1 and otras and 4 or 2
end

-- Los útiles --------------------------------------------------------------------------------------------------------

--- Una función que dice si un objeto sirve de ese útil. El juego mira el filo, si está lleno y lo demás.
function Puente.valeUtil(que, u, npc)
    local e, tipos = Puente.recetaObra(que):getInputs():get(u.i), {}
    for _, t in ipairs(u.vale or { u[1] }) do tipos[t] = true end
    return function(it)
        if not tipos[it:getFullType()] or it:isBroken() or not e:canUseItem(it, npc) then return false end
        return not u.usos or not instanceof(it, "DrainableComboItem") or it:getCurrentUses() > 0
    end
end

--- Lo que aporta un objeto a un útil: sus usos o uno.
function Puente.cuentaUtil(u, it) return u.usos and instanceof(it, "DrainableComboItem") and it:getCurrentUses() or 1 end

--- Si alguien de los cercanos lleva encima alguno de esos tipos.
function Puente.llevaAlguien(vale)
    for _, id in ipairs(Puente.miembros()) do
        local npc = los().Bodies.byId[id]
        for _, tipo in ipairs(npc and vale or {}) do if npc:getInventory():containsTypeRecurse(tipo) then return true end end
    end
    return false
end

-- El sitio ----------------------------------------------------------------------------------------------------------

local BORDE = {
    n = { "WallN", "WallNTrans", "WindowN", "windowN", "DoorWallN", "doorN", "HoppableN", "TallHoppableN" },
    w = { "WallW", "WallWTrans", "WindowW", "windowW", "DoorWallW", "doorW", "HoppableW", "TallHoppableW" },
}

--- Qué parte de la casilla ocupa: "n" o "w", un borde; "s", el suelo; "", entera. En una casilla caben varias distintas.
function Puente.capa(que, lado)
    local clave = que .. (lado or 1)
    if capas[clave] then return capas[clave] end
    local info, cara, capa = SpriteConfigManager.GetObjectInfo(que), nil, ""
    for _, n in ipairs(LN.CARAS[lado or 1]) do cara = cara or info and info:getFace(n) end
    local p = cara and cara:getTileInfo(0, 0, 0)
    local sprite = p and p:getSpriteName() and getSprite(p:getSpriteName())
    local props = sprite and sprite:getProperties()
    if props and props:has(IsoFlagType.solidfloor) then capa = "s"
    elseif props and not props:has(IsoFlagType.WallNW) then
        for borde, banderas in pairs(BORDE) do for _, b in ipairs(banderas) do if props:has(IsoFlagType[b]) then capa = borde end end end
    end
    capas[clave] = capa
    return capa
end

--- Una casilla, aunque arriba aún no exista: el juego la crea al construir.
function Puente.casillaObra(x, y, z)
    local sq = getCell():getGridSquare(x, y, z)
    if sq or z == 0 or not getCell():getGridSquare(x, y, 0) then return sq end
    return getCell():createNewGridSquare(x, y, z, true)
end

-- El cursor del juego con sus reglas, sin pedir materiales ni plano.
local function cursor(que, jugador)
    local b = cursores[que]
    if not b or b.character ~= jugador then
        b = ISBuildIsoEntity:new(jugador, SpriteConfigManager.GetObjectInfo(que), 1, ArrayList.new(), nil)
        b.player, b.haveMaterial = 0, function() return true end
        cursores[que] = b
    end
    return b
end

--- Por qué no se puede poner ahí, o nil: lo mismo que mira el juego.
function Puente.falloLibre(x, y, z, que, lado, jugador)
    for _, c in ipairs(Puente.ocupa(que, lado)) do if not Puente.enTerreno(x + c.x, y + c.y) then return "fueraDeBase" end end
    local sq = Puente.casillaObra(x, y, z)
    if not sq then return "lejos" end
    local b = cursor(que, jugador)
    b.nSprite, b.nSpriteCache = lado, -1
    b:getFace()
    b:getSprite()
    b:ensureSquaresExist(x, y, z)
    if b:isValid(sq) then return nil end
    if b.previousStages and b.previousStages:size() > 0 and not b.previousStageObject then return "faltaEtapa" end
    return b.needToBeAgainstWall and "sinPared" or b.needWindowFrame and "sinHuecoVentana" or "estorba"
end

-- El plano ----------------------------------------------------------------------------------------------------------

--- Si conoce el plano o no hace falta aprenderlo.
function Puente.conocePlano(id, que)
    local npc, r = los().Bodies.byId[id], Puente.recetaObra(que)
    return npc ~= nil and r ~= nil and (not r:needToBeLearn() or npc:isRecipeActuallyKnown(r))
end

--- Si tiene la habilidad que pide, sepa o no el plano.
function Puente.tieneOficio(id, que)
    local npc, r = los().Bodies.byId[id], Puente.recetaObra(que)
    if not npc or not r then return false end
    for i = 0, r:getRequiredSkillCount() - 1 do
        local q = r:getRequiredSkill(i)
        if npc:getPerkLevel(q:getPerk()) < q:getLevel() then return false end
    end
    return true
end

--- Quien conoce una receta se la explica a los demás que estén en la base con esa persona. Devuelve a cuántos.
function Puente.explicarReceta(que, r, jugador)
    local n = 0
    if not Puente.tiene("recetas") or not r or not r:needToBeLearn() or not jugador:isRecipeActuallyKnown(r) or not Puente.enBase(jugador, 0) then return 0 end
    for _, id in ipairs(Puente.miembros()) do
        local npc = los().Bodies.byId[id]
        if npc and not npc:isRecipeActuallyKnown(r) and los().Auto.isNearBase(npc:getX(), npc:getY(), 0) then
            npc:learnRecipe(que)
            if not npc:isRecipeActuallyKnown(r) then npc:learnRecipe(r:getName()) end
            local rec = los().Records.get(id)
            if rec then los().Skills.noteRecipes(npc, rec) end
            n = n + 1
        end
    end
    return n
end

function Puente.explicarPlano(que, jugador) return Puente.explicarReceta(que, Puente.recetaObra(que), jugador) end

--- La revista que enseña una receta, o nil. Se miran todas una sola vez.
function Puente.revistaDe(nombre)
    if not revistas then
        revistas = {}
        local todas = getScriptManager():getAllItems()
        for i = 0, todas:size() - 1 do
            local it = todas:get(i)
            local ensena = it:isItemType(ItemType.LITERATURE) and it:getLearnedRecipes()
            for k = 0, ensena and ensena:size() - 1 or -1 do revistas[ensena:get(k)] = revistas[ensena:get(k)] or it:getFullName() end
        end
    end
    return revistas[nombre]
end

return Puente
