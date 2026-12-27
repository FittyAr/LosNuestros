-- Funciones de los mods base que usa LN.Puente, agrupadas por la parte que dejaría
-- de funcionar sin ellas. Rutas relativas a LastOnesStanding ("Auto" es Enhanced).
-- Lo comprueban LN.Puente al empezar y tools/ln.py contrato con los mods instalados.

LN = LN or {}

LN.CONTRATO = {
    -- Sin esto no hay panel.
    nucleo = {
        "Orders.playerFaction", "Orders.of", "Orders.give", "Orders.cantTake",
        "Records.get", "Auto.canContact", "hp",
    },
    radio = { "Radio.order", "Radio.hear" },
    darRadio = { "Radio.radioToGive", "Radio.giveRadio" },
    base = { "Auto.sendAllToBase", "Auto.hasBase", "Auto.baseAnchor" },
    casa = { "Orders.houseHere" },
    combate = { "Commands.give" },
    descanso = { "Leisure.giveBreak" },
    informe = { "Orders.status" },
    zona = { "MapPick.open", "MapPick.can" },
    distraer = { "DistractMenu.open", "MapPick.can" },
    fabricar = { "CraftMenu.open" },
    intercambiar = { "Share.open" },
    oficio = { "Background.tradeOf" },
    actividad = { "OrderKinds.doing", "StateNames.of", "T" },
    ruedas = { "Keys.talkButton", "Keys.commands" },
}

return LN.CONTRATO
