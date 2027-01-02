-- Attachments UI y Gunsmith, reducidos a lo que usa LN_Accesorios y con sus mismas respuestas.
return function(J)
local M = {}

local function caja(t) return { size = function() return #t end, get = function(_, i) return t[i + 1] end } end

local function poner()
    local m = { mesa = true, inv = {}, cerca = {}, cola = {}, puesto = {}, avisa = {}, preguntas = 0 }
    local huecos = { { id = "grip", partType = "GSGL_Grip", tools = {} }, { id = "sights", partType = "GS_Sights", tools = { "destornillador" } },
        { id = "muzzle", partType = "GSGL_Muzzle", tools = { "llave" } }, { id = "pistolcan", partType = "GS_Can", parent = "muzzle", tools = {} } }
    local defs = { Funda = { slot = "grip" }, Funda2 = { slot = "grip" }, Mira = { slot = "sights", consumes = { Tornillo = 2 } }, Silenciador = { slot = "pistolcan" },
        Calibre = { slot = "grip", setsCaliber = true }, Larga = { slot = "grip", swapOnInstall = "Otra" } }
    local function hueco(id) for _, s in ipairs(huecos) do if s.id == id then return s end end end
    local function tiene(lista, que) local n = 0 for _, x in ipairs(lista) do if x == que then n = n + 1 end end return n end
    m.arma = { gs = true, getFullType = function() return "Glock" end, getWeaponPart = function(_, tipo) return m.puesto[tipo] end }
    m.ajena = { getFullType = function() return "M9" end, getWeaponPart = function() end }
    function m.pieza(que) return { que = que, getPartType = function() return defs[que] and hueco(defs[que].slot).partType or "Canon" end, getID = function() return 7 end } end
    m.j = { getPlayerNum = function() return 0 end, getX = function() return m.x or 1 end, getY = function() return 1 end }
    local G = {}
    G.IsGun = function(a) return a.gs == true end
    G.PartDef = function(p) return p and defs[p.que] end
    G.Slots = function() return huecos end
    G.Slot = function(_, id) return hueco(id) end
    G.SlotPart = function(a, s) return a:getWeaponPart(s.partType) end
    G.Installed = function(a, id) return a:getWeaponPart(hueco(id).partType) end
    G.FindSurface = function() m.preguntas = m.preguntas + 1 return m.mesa and {} or nil end
    G.LoadedBlocker = function() return m.cargada and "Descarga el arma" or nil end
    G.SwapBlocker = function() return m.enMano and "Guarda el arma" or nil end
    G.RemoveBlocker = function(_, id) if id == "muzzle" and m.puesto.GS_Can then return "Quita antes: Silenciador" end end
    G.CandidateBlocker = function(a, id) if m.rompe then error("otra version") end local s = hueco(id) if s.parent and not G.Installed(a, s.parent) then return "Pon antes: Boca" end end
    G.ToolStatus = function(_, a, id)
        local t = {}
        for _, u in ipairs(hueco(id).tools) do t[#t + 1] = { name = u, have = tiene(m.inv, u) + tiene(m.cerca, u) > 0, item = u, nearby = tiene(m.inv, u) == 0 and tiene(m.cerca, u) > 0 } end
        return t
    end
    G.MissingTools = function(j, a, id, p, sitios) assert(sitios == m.sitios, "sin mirar lo de alrededor") local t = {} for _, u in ipairs(G.ToolStatus(j, a, id)) do if not u.have then t[#t + 1] = u.name end end return t end
    G.ConsumableStatus = function(_, p)
        local t = {}
        for que, n in pairs(defs[p.que].consumes or {}) do
            local c = { name = que, need = n, have = tiene(m.inv, que) + tiene(m.cerca, que), nearItems = {} }
            for _, x in ipairs(m.cerca) do if x == que then c.nearItems[#c.nearItems + 1] = x end end
            t[1] = c
        end
        return t
    end
    G.MissingConsumables = function(j, p) local t = {} for _, c in ipairs(G.ConsumableStatus(j, p)) do if c.have < c.need then t[#t + 1] = c.need .. " " .. c.name end end return t end
    Gunsmith = G
    GS_FitPartAction = { new = function(_, _, _, id, p) return { que = (p and "pone " or "quita ") .. id .. (p and " " .. p.que or "") } end }

    local BA = {}
    BA.text = function(k) return "UI_BA_" .. k end
    BA.outcomeFor = function() end
    -- Como la suya: primero sus propias razones y al final lo que responda la pieza, que en Gunsmith siempre es no.
    BA.replacementReason = function(_, a, p) return p.rota and "BrokenPart" or (a.gs or p.terca) and "Blocked" or nil end
    BA.removeReason = function(_, a, tipo) return not a:getWeaponPart(tipo) and "Empty" or a.gs and "Blocked" or nil end
    AttachmentsUI = BA
    BAWorkbench = { lnAccesorios = nil }
    BAWorkbench.__index = BAWorkbench
    function BAWorkbench:isBusy() return #m.cola > 0 end
    function BAWorkbench:refresh() m.refresco = true end
    function BAWorkbench:updateButtons() end
    function BAWorkbench:baEquipAfter() m.cola[#m.cola + 1] = "empuna" end
    function BAWorkbench:installPart() m.cola[#m.cola + 1] = "suya: pone" end
    function BAWorkbench:removePart() m.cola[#m.cola + 1] = "suya: quita" end
    m.v = setmetatable({ character = m.j, weapon = m.arma }, BAWorkbench)
    m.sitios = caja({})
    ISInventoryPaneContextMenu = { getContainers = function() return m.sitios end, transferIfNeeded = function(_, it) m.cola[#m.cola + 1] = "trae " .. tostring(type(it) == "table" and (it.que or "arma") or it) end }
    ISTimedActionQueue = { add = function(a) m.cola[#m.cola + 1] = a.que end }
    return m
end

function M.pruebas(P)
    local prueba, igual = P.prueba, P.igual
    local function con(fn)
        local antes = { Gunsmith, GS_FitPartAction, AttachmentsUI, BAWorkbench, ISInventoryPaneContextMenu, ISTimedActionQueue }
        local m = poner()
        local ok, e = pcall(fn, m)
        Gunsmith, GS_FitPartAction, AttachmentsUI, BAWorkbench, ISInventoryPaneContextMenu, ISTimedActionQueue = antes[1], antes[2], antes[3], antes[4], antes[5], antes[6]
        J.reloj = J.reloj + 1000
        if not ok then error(e, 0) end
    end
    --- Lo que lee el jugador al pasar por la pieza, o nil si se puede poner.
    local function dice(m, p, arma) J.reloj = J.reloj + 1000 local r = AttachmentsUI.replacementReason(m.j, arma or m.arma, p) return r and string.gsub(AttachmentsUI.text(r), " <LINE> %- ", " | ") or nil end
    local function hizo(m) local s = table.concat(m.cola, ", ") m.cola = {} return s end
    local F = "Para poder hacerlo falta: | "
    local MESA = "Acercarse a una mesa, un mostrador, un banco de trabajo o el capó cerrado de un vehículo"

    prueba("accesorios: sin los dos mods no se engancha nada", function() con(function(m)
        local suya = AttachmentsUI.replacementReason
        local g = Gunsmith Gunsmith = nil LN.Accesorios.enganchar() igual(BAWorkbench.lnAccesorios, nil) Gunsmith = g
        local f = g.FindSurface g.FindSurface = nil LN.Accesorios.enganchar() igual(AttachmentsUI.replacementReason, suya, "si falta una función, como si no estuviera") g.FindSurface = f
        local b = AttachmentsUI AttachmentsUI = nil LN.Accesorios.enganchar() igual(b.replacementReason, suya) AttachmentsUI = b
        LN.Accesorios.enganchar() igual(AttachmentsUI.replacementReason ~= suya, true) local una = AttachmentsUI.replacementReason LN.Accesorios.enganchar() igual(AttachmentsUI.replacementReason, una, "una sola vez")
    end) end)

    prueba("accesorios: dice todo lo que falta para poner la pieza", function() con(function(m)
        LN.Accesorios.enganchar() igual(dice(m, m.pieza("Funda")), nil, "junto a una mesa se puede")
        m.mesa = false igual(dice(m, m.pieza("Funda")), F .. MESA)
        igual(dice(m, m.pieza("Mira")), F .. MESA .. " | Tener a mano: destornillador, 2 Tornillo", "todo de una vez")
        m.mesa = true m.cerca = { "destornillador", "Tornillo" } m.inv = { "Tornillo" } igual(dice(m, m.pieza("Mira")), nil, "vale lo de alrededor")
        igual(dice(m, m.pieza("Silenciador")), F .. "Pon antes: Boca")
        m.cargada, m.enMano = true, true igual(dice(m, m.pieza("Calibre")), F .. "Descarga el arma") igual(dice(m, m.pieza("Larga")), F .. "Guarda el arma") igual(dice(m, m.pieza("Funda")), nil)
        -- Lo que ya explica Attachments UI, y las armas y piezas que no son de Gunsmith, no cambian.
        local rota = m.pieza("Funda") rota.rota = true igual(dice(m, rota), "UI_BA_BrokenPart")
        local terca = m.pieza("Otra") terca.terca = true igual(dice(m, terca, m.ajena), "UI_BA_Blocked") igual(dice(m, terca), "UI_BA_Blocked")
        local n = #J.registro m.rompe = true igual(dice(m, m.pieza("Funda")), "UI_BA_Blocked", "si Gunsmith cambia y falla, queda el aviso de antes")
        assert(#J.registro > n, "queda escrito") for i = #J.registro, n + 1, -1 do table.remove(J.registro, i) end
    end) end)

    prueba("accesorios: si no falta nada, se pone y se quita con la acción de Gunsmith", function() con(function(m)
        LN.Accesorios.enganchar() local v = m.v v.selectedSlot, v.selectedPart = "GSGL_Grip", m.pieza("Funda")
        m.mesa = false v:installPart() igual(hizo(m), "") igual(m.refresco, true) J.reloj = J.reloj + 1000 m.mesa = true
        v:installPart() igual(table.concat(m.cola, ", "), "trae arma, trae Funda, pone grip Funda, empuna") v:installPart() igual(hizo(m), "trae arma, trae Funda, pone grip Funda, empuna", "ocupado, no encarga otra")
        m.puesto.GSGL_Grip = m.pieza("Funda") v.selectedPart = m.pieza("Funda2") v:installPart() igual(hizo(m), "trae arma, quita grip, trae arma, trae Funda2, pone grip Funda2, empuna")
        v.selectedSlot, v.selectedPart, m.cerca = "GS_Sights", m.pieza("Mira"), { "destornillador", "Tornillo", "Tornillo" } J.reloj = J.reloj + 1000
        v:installPart() igual(hizo(m), "trae arma, trae destornillador, trae Tornillo, trae Tornillo, trae Mira, pone sights Mira, empuna")
        v.selectedSlot = "GSGL_Grip" v:removePart() igual(hizo(m), "trae arma, quita grip, empuna")
        m.puesto.GSGL_Muzzle, m.puesto.GS_Can, v.selectedSlot, m.cerca = m.pieza("Boca"), m.pieza("Silenciador"), "GSGL_Muzzle", { "llave" } J.reloj = J.reloj + 1000
        v:removePart() igual(hizo(m), "") igual(string.find(AttachmentsUI.removeReason(m.j, m.arma, "GSGL_Muzzle", nil, false), "Quita antes: Silenciador", 1, true) ~= nil, true)
        -- El cargador y las armas de otros mods, por su camino.
        v.selectedSlot = "@Magazine" v:installPart() v:removePart() igual(hizo(m), "suya: pone, suya: quita") v.weapon, v.selectedSlot, v.selectedPart = m.ajena, "Canon", m.pieza("Otra") v:installPart() igual(hizo(m), "suya: pone") v:removePart() igual(hizo(m), "suya: quita")
    end) end)

    prueba("accesorios: las acciones del juego siguen sin poder tocar un arma de Gunsmith", function() con(function(m)
        LN.Accesorios.enganchar() m.puesto.GSGL_Grip = m.pieza("Funda")
        igual(AttachmentsUI.removeReason(m.j, m.arma, "GSGL_Grip", nil, false), nil, "la ventana sí") igual(AttachmentsUI.removeReason(m.j, m.arma, "GSGL_Grip", 7, false), "Blocked") igual(AttachmentsUI.removeReason(m.j, m.arma, "GSGL_Grip", nil, true), "Blocked")
        igual(AttachmentsUI.removeReason(m.j, m.arma, "GS_Sights", nil, false), "Empty")
        J.reloj = J.reloj + 1000 m.preguntas = 0 for _ = 1, 40 do AttachmentsUI.replacementReason(m.j, m.arma, m.pieza("Funda")) end igual(m.preguntas, 1, "alrededor se mira una vez cada medio segundo")
        m.x = 2 m.mesa = false igual(AttachmentsUI.replacementReason(m.j, m.arma, m.pieza("Funda2")) ~= nil, true, "al moverse se vuelve a mirar")
    end) end)
end

return M
end
