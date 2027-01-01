-- Aviso de dependencias. Usa solo ventanas del juego: NeatUI puede ser lo que falta.

require "ISUI/ISModalRichText"
require "LosNuestros/LN_Canal"
require "LosNuestros/LN_Esc"

local Aviso = {}
LN.Aviso = Aviso

local function enlace(taller) return "steamcommunity.com/sharedfiles/filedetails/?id=" .. taller end

--- Texto del aviso, o nil si no hay nada que contar.
function Aviso.texto(r)
    local t = {}
    if not r.unJugador then t[#t + 1] = LN.T("Aviso_Multijugador") end
    for _, m in ipairs(r.lista) do
        if m.grave then
            t[#t + 1] = LN.T("Aviso_" .. m.estado, m.nombre, m.version or "?", m.minimo or "?") .. (m.taller ~= "" and " <LINE> " .. enlace(m.taller) or "")
        end
    end
    if #r.rotas > 0 and not r.grave then t[#t + 1] = LN.T("Aviso_Partes", table.concat(r.rotas, ", ")) end
    if #t == 0 then return nil end
    return LN.T("Aviso_Titulo") .. " <LINE> <LINE> " .. table.concat(t, " <LINE> <LINE> ")
end

function Aviso.mostrar(forzado)
    local r = LN.Canal.pedir("dependencias")
    local ajustes = LN.Canal.pedir("ajustes")
    if not r or Aviso.ventana and Aviso.ventana:isReallyVisible() then return end
    if not forzado and ajustes and ajustes.AvisarDependencias == false then return end
    local texto = Aviso.texto(r)
    if not texto then return end
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    local w, h = math.min(560, sw - 40), 260
    local v = ISModalRichText:new((sw - w) / 2, (sh - h) / 2, w, h, texto, false)
    v:initialise()
    v:addToUIManager()
    v:setAlwaysOnTop(true)
    LN.conEsc(v, v.destroy)
    Aviso.ventana = v
end

return Aviso
