-- El canal de la base en la ventana de cualquier radio del juego: una opción más al final del desplegable, con su nombre.
-- No se guarda en la radio, así que siempre es el canal de ahora. Neat Rocco cambia el aspecto de la ventana, pero usa el
-- mismo desplegable.

require "RadioCom/RadioWindowModules/RWMChannel"
require "LosNuestros/LN_Canal"

local CanalBase = {}
LN.CanalBase = CanalBase

local FLECHA = 45 -- Lo que deja el juego a la derecha para la flecha del desplegable.

local function mhz(n) return string.format("%.1f", n / 1000) end

-- El canal de la base visto desde esa radio: { canal, nombre, falta = nil | "Sin" | "Lejos" }, o nil si no hay base.
local function mirar(dd)
    local r = LN.Canal.pedir("canalbase")
    if not r or not dd then return nil end
    local falta = not r.canal and "Sin" or (r.canal < dd:getMinChannelRange() or r.canal > dd:getMaxChannelRange()) and "Lejos" or nil
    return { canal = r.canal, nombre = r.nombre, falta = falta }
end

local function texto(b) return LN.T("Canal_" .. (b.falta or "En"), b.nombre, b.canal and mhz(b.canal) or "") end

--- Añade la opción al desplegable. Si la radio no está en ningún canal guardado, queda ya elegida.
function CanalBase.anadir(panel)
    panel.lnBase = nil
    local b, lista = mirar(panel.deviceData), panel.comboBox
    if not b then return end
    lista:addOption(NeatTool.truncateText(texto(b), lista:getWidth() - FLECHA, UIFont.Small))
    panel.lnBase = #lista.options
    if lista.selected == 0 then lista.selected = panel.lnBase end
end

function CanalBase.elegido(panel) return panel.lnBase ~= nil and panel.comboBox.selected == panel.lnBase end

--- Sintoniza el canal de la base, igual que el juego cualquier otro. Si no se puede, dice por qué.
function CanalBase.sintonizar(panel)
    local b, dd, j = mirar(panel.deviceData), panel.deviceData, panel.player
    if not b or not j or not panel.device then return end
    if b.falta then return HaloTextHelper.addBadText(j, LN.T("Canal_" .. b.falta .. "_ayuda")) end
    if dd:canPlayerRemoteInteract(j) or panel:doWalkTo() then ISTimedActionQueue.add(ISRadioAction:new("SetChannel", j, panel.device, b.canal)) end
end

local P = RWMChannel
if P and not P.lnCanalBase then
    P.lnCanalBase = true
    local leer, sintonizar, actualizar = P.readPresets, P.doTuneInButton, P.update
    function P:readPresets(...)
        leer(self, ...)
        LN.intentar("Canal de la base", CanalBase.anadir, self)
    end
    function P:doTuneInButton()
        if CanalBase.elegido(self) then return LN.intentar("Canal de la base", CanalBase.sintonizar, self) end
        return sintonizar(self)
    end
    -- El de la base no se edita ni se borra desde la radio.
    function P:update()
        actualizar(self)
        if CanalBase.elegido(self) then
            self.editPresetButton:setEnable(false)
            self.deletePresetButton:setEnable(false)
        end
    end
end

return CanalBase
