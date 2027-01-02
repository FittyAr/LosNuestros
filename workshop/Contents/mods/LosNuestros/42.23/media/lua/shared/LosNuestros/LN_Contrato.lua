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
    salidas = {
        "Scavenge.pick", "Scavenge.find", "Scavenge.remember", "Scavenge.haulItems", "Scavenge.haulKind", "Scavenge.focusHaul",
        "Scavenge.haulWeight", "Scavenge.haulLoad", "Storage.typeOf", "Storage.hauling", "Orders.endRun", "Orders.kept", "Records.data", "idOf",
    },
    turnos = { "Auto.Squad.setShift", "Auto.Squad.getShift" },
    reservas = {
        "Auto.isEnabled", "Auto.setEnabled", "Auto.hasBase", "Auto.baseAnchor", "Storage.anyStore", "Storage.eachStore", "Storage.typeOf",
        "Expedition.explore", "Mind.quitWhy",
    },
    trabajo = { "Auto.isNearBase", "Auto.getIdleReason", "eachSquare", "Storage.base", "Storage.containers" },
    refugio = { "Auto.isNearBase", "Auto.hasBase", "Auto.baseAnchor", "Auto.Jobs.release", "Orders.of", "notOneOfTheDead" },
    microondas = {
        "Auto.getPriority", "Auto.isNearBase", "Brain.calm", "Cook.fetchSkip", "Cook.step", "Cook.noteLeft", "Cook.switchOff", "Sleep.wants",
        "Storage.containers", "Storage.placeFor", "Storage.targetFor", "Records.data", "eachSquare",
    },
    despensa = {
        "Storage.containers", "Storage.coldPlaces", "Storage.targetFor", "Storage.inBase", "Storage.cooksIn", "Storage.isPrivate", "Storage.markOf", "Storage.mark",
        "Storage.isAnimalFeed", "Auto.hasBase", "Needs.foodProblem", "Needs.trivial", "Needs.vermin",
    },
    almacen = {
        "Storage.containers", "Storage.coldPlaces", "Storage.looseBoxes", "Storage.markedNearest", "Storage.mains", "Storage.mainOf", "Storage.placeFor",
        "Storage.typeOf", "Storage.typeLabel", "Storage.markOf", "Storage.boxOfMark", "Storage.marks", "Storage.mark", "Storage.setPrivate", "Storage.clearMark", "Auto.isTrashItem", "Auto.hasBase",
        "Auto.BaseSort.invalidate", "Auto.registerInterval", "Auto.Trunk.step", "Auto.Trunk.checkAuto",
    },
    basura = { "Auto.isTrashItem", "Auto.setTrashItemType", "Storage.markOf", "Storage.mark", "Storage.isPrivate", "Storage.base", "eachSquare", "Auto.hasBase" },
    camas = { "Beds.scan", "Beds.fill", "Beds.sleepers", "Beds.isSickBed", "Beds.bedOf", "Beds.assign", "Beds.unassign", "Orders.playerFaction", "Records.get", "Auto.hasBase" },
    mesa = {
        "Cook.step", "Objectives.resupply", "Objectives.walkTo", "Needs.isHungry", "Needs.readyFood", "Needs.foodProblem", "Needs.trivial", "Take.fromFloor",
        "Behaviours.add", "Brain.standUp", "Scavenge.standingSquare", "Storage.inBase", "Storage.placeFor", "Storage.typeOf", "Compost.list", "Compost.placeFor",
        "Compost.compostable", "Orders.of", "Auto.isNearBase",
    },
    trapos = { "handcraft", "Behaviours.add", "Objectives.walkTo", "Scavenge.standingSquare", "Orders.of", "Auto.isNearBase" },
    accesos = { "Steps.noReach", "Steps.resting", "Auto.BaseSort.step", "Auto.BaseSort.hasWork", "Storage.isPrivate", "Objectives.resupply", "Scavenge.standingSquare", "Storage.inBase", "Storage.containers", "Storage.coldPlaces", "Storage.looseBoxes", "Auto.hasBase", "idOf" },
    pedidos = {
        "Mind.step", "Trade.shortOf", "SelfCare.kit", "Storage.resupplySource", "sayRaw", "Auto.hasBase", "Auto.isNearBase",
    },
    radios = {
        "Radio.companionRadio", "Radio.carriedRadio", "Radio.playerRadio", "Radio.groupChannel", "Radio.setGroupChannel", "Radio.inContact", "Records.kitFind", "Records.get",
        "Auto.canContact", "Auto.hasBase", "Auto.isNearBase", "Storage.inBase", "Storage.base", "eachSquare",
    },
    congelar = { "Storage.coldPlaces", "Storage.containers", "Cook.fetchSkip", "Cook.thawBatch", "Auto.getPriority", "Brain.calm", "Sleep.wants" },
    guardias = { "Sleep.wants", "Sleep.wake", "Auto.Jobs.release", "Auto.isNearBase", "Orders.of", "isDark" },
    zonas = { "lightAt", "isDark", "eachSquare", "Storage.base", "Auto.hasBase" },
    linternas = {
        "Looks.torch", "Storage.needs", "Storage.resupplyPicks", "Storage.resupplySource", "Storage.carryRoom", "Storage.containers", "Tidy.kitKind",
        "groupWant", "idOf", "isDark",
    },
    vista = { "canSee", "sightReach", "lightAt", "targetOf", "idOf", "isDark", "Auto.isNearBase", "Auto.hasBase", "notOneOfTheDead", "Records.get" },
    buscarLuz = { "Behaviours.add", "Brain.standUp", "lightAt", "Storage.inBase", "Orders.of", "Auto.isNearBase" },
    quema = {
        "Corpses.setSpot", "Corpses.clearSpot", "Corpses.spotSet", "Corpses.spot", "Corpses.spotNear", "Corpses.step", "Burn.ground", "Burn.pile",
        "Records.data", "Storage.containers", "wantTests.lighter",
    },
    quemabasura = {
        "Burn.ground", "Burn.safe", "Auto.isTrashItem", "Behaviours.add", "Behaviours.waiting", "Objectives.walkTo", "Scavenge.standingSquare", "Scavenge.weightRoom", "Storage.containers",
        "wantTests.lighter", "walkableSquare", "isNight", "Orders.of", "Auto.isNearBase",
    },
    pendiente = { "Clean.need", "Auto.BaseSort.hasWork", "Storage.containers", "wantTests.bleach", "wantTests.scrubber" },
    suciedad = {
        "Clean.need", "Clean.step", "Steps.start", "Steps.step", "Steps.current", "Scavenge.standingSquare", "Storage.base", "Storage.containers",
        "eachSquare", "groupWants", "Bodies.equip", "Auto.Jobs.step", "Auto.hasBase",
    },
    avanzado = { "StoragePlan.open", "Auto.hasBase" },
    alarma = { "Auto.Alert.isRallied", "Auto.Alert.allClear" },
    luces = { "Auto.cfg" },
    cochebase = { "Storage.cars", "Auto.Trunk.checkAuto", "Auto.Trunk.findDesignatedCar", "Storage.setCar", "Storage.clearCar", "Storage.isCar", "Storage.trunkPart", "vehicles", "Auto.isNearBase", "Auto.cfg" },
    misiones = { "Expedition.send", "MapPick.open", "MapPick.can" },
    coches = {
        "vehicles", "inView", "Drive.takeWheel", "Drive.go", "Drive.isDriver", "Drive.endNow", "Convoy.rideFor", "Cars.capture", "Cars.makeCar", "Cars.spotNear",
        "Ages.mayDrive", "Drive.driverOf", "Auto.hasBase", "Auto.baseAnchor", "Auto.isNearBase",
    },
    carros = {
        "Scavenge.bags", "Scavenge.haulLoad", "Scavenge.haulItems", "Scavenge.haulWeight", "Scavenge.standingSquare", "Bodies.equip", "Movers.claimed",
        "Storage.typeOf", "Behaviours.of", "Behaviours.add", "Brain.calm", "Brain.standUp", "Looks.putAway", "Orders.of", "Auto.isNearBase", "Auto.hasBase", "idOf",
    },
    aparcar = { "Cars.makeCar", "Cars.standsOn", "Roads.isStreet", "inView" },
    salir = { "Bodies.despawn", "Records.moved", "inView" },
    piezas = { "Cars.capture", "Cars.makeCar", "Items.save" },
    permisos = { "seatDoorSpot", "Drive.driverOf", "Drive.isDriver" },
    grupos = { "Auto.Squad.listSquads", "Auto.Squad.squadOf", "Auto.Squad.setSquadOf", "Auto.Squad.createSquad" },
    casa = { "Orders.houseHere" },
    combate = { "Commands.give" },
    conducta = { "Behaviours.of", "Commands.stayBack", "targetOf", "idOf", "Orders.of" },
    rematar = { "isDown", "deadOnLevel", "notOneOfTheDead", "Loadout.backupMelee", "Bodies.equip" },
    armas = { "weaponOf", "Ammo.status" },
    retirada = { "Mind.bitten", "weaponOf", "Ammo.status", "Loadout.backupMelee" },
    descanso = { "Leisure.giveBreak" },
    dormir = { "Sleep.rest" },
    informe = { "Orders.status" },
    zona = { "MapPick.open", "MapPick.can" },
    distraer = { "DistractMenu.open", "MapPick.can" },
    fabricar = { "CraftMenu.open" },
    intercambiar = { "Share.open" },
    inventario = { "TradeWindow.open", "Records.get", "weaponOf" },
    ficha = { "Auto.Dossier.open" },
    oficio = { "Background.tradeOf" },
    actividad = { "OrderKinds.doing", "StateNames.of", "T" },
    roles = { "Auto.setPriority", "Auto.getPriority", "Auto.computeAutoMatrix", "Auto.autoAssignAll", "Auto.clearMemberPriorities", "Auto.prioritiesTable", "Auto.categoryAllowedFor", "Background.tradeOf" },
    -- Trato con gente ajena al grupo.
    encuentros = {
        "Relations.hostileToPlayer", "Standing.ownerOf", "Standing.keyOf", "Standing.nameOf", "Standing.level",
        "Standing.isFaction", "Background.personalityOf", "canSee", "idOf", "weaponOf", "sayRaw",
    },
    tregua = { "Hooks.onWeigh", "Hooks.on", "Robbery.spares", "Standing.addFor", "Ways.remember" },
    paz = { "Standing.askTruce" },
    rendicion = { "Surrender.heard", "Surrender.isHeld", "Surrender.letGo" },
    rendirme = { "Emotes.on", "Robbery.anyoneToGiveUpTo" },
    saludo = { "Emotes.on" },
    reclutar = { "Orders.askToJoin", "Orders.askAllToJoin", "Orders.canAskAll", "Orders.joinChance", "Orders.groupJoinChance", "Meet.hold" },
    obligar = { "Yours.canPress", "Yours.press" },
    comercio = { "Trade.canTrade", "Trade.askNeeds", "TradeWindow.barterWith" },
    presentarse = { "Factions.introduce" },
    frecuencia = { "Hail.tellFrequency" },
    suGrupo = { "Member.canAsk", "Member.ask" },
    marchar = { "Trespass.shoo", "Trespass.canShoo" },
    radioAjena = { "Hail.listening", "Hail.call", "Hail.ask", "Radio.playerRadio" },
    fabricarsolo = { "Craft.recipes", "Craft.able", "Craft.look", "Craft.work", "Craft.start", "Brain.calm", "Records.get" },
    formacion = { "Skills.level", "Skills.nameOf", "Skills.addXp", "Records.get", "sayRaw", "Leisure.study" },
    animo = { "Morale.of", "Morale.ask", "Morale.canPromise", "Morale.promise", "Morale.bump", "Bonds.closest", "Bonds.kindOf", "Bonds.add", "Leisure.giveBreak", "Leisure.endBreak", "Records.get" },
    obras = { "Camps.buildThing", "Craft.able", "Behaviours.add", "Objectives.walkTo", "Scavenge.standingSquare", "Scavenge.weightRoom", "Storage.containers", "Orders.of", "Auto.isNearBase", "isNight" },
    mezcla = { "Water.findSource", "Water.useSource" },
    muro = { "Walls.get", "Walls.mayWork", "Walls.need", "Walls.report", "Walls.setPaused", "Walls.setOn", "Walls.setLine", "Walls.box", "Walls.segments", "Walls.keyOf", "Walls.toggleGate", "StoragePlan.open" },
    diplomacia = { "RadioDesk.groups", "RadioDesk.send", "RadioDesk.answer", "Yours.open", "Yours.canDemand", "Board.taken", "Standing.byKey", "Standing.nameOf", "Standing.homeOf", "Radio.playerRadio", "Records.data" },
    equipo = { "Auto.GearBarricade.getOutfits", "Auto.GearBarricade.saveCurrentOutfit", "Auto.GearBarricade.deleteOutfit", "Auto.GearBarricade.applyOutfit", "Auto.isNearBase", "Behaviours.add", "Objectives.walkTo", "Scavenge.standingSquare", "Scavenge.weightRoom", "Storage.containers" },
    diario = { "Auto.DossierData.get", "Auto.DossierData.sortedWeapons", "Records.get", "Records.data" },
    mudanza = { "Storage.base", "Storage.setBase", "Storage.markOf", "Storage.mainOf", "Storage.clear", "Storage.clearMark", "Storage.setPrivate", "Storage.mark", "Storage.set", "Storage.placeFor", "Storage.typeOf", "Storage.trunkPart", "Items.save", "Items.make", "Items.copyPlain", "Movers.piece", "Beds.isBed", "Storage.inBase", "eachTile", "vehicles", "Expedition.send" },
    relevo = { "Records.get", "Records.data", "Bodies.capture", "Bodies.despawn", "Bodies.delete", "Bodies.applyFace", "Background.apply", "Items.make", "Items.fillContainer", "Health.restore" },
    horario = { "Auto.Schedule.effectiveSchedule", "Auto.Schedule.hasCustomSchedule", "Auto.Schedule.getHourBlock", "Auto.Schedule.setSchedule", "Auto.Schedule.applyPreset" },
    puestos = { "Auto.guardPosts", "Auto.addGuardPost", "Auto.removeGuardPost", "Auto.setGuardPostMode", "Auto.setGuardPostDir", "Auto.assignGuardPost", "Auto.nearestGuardDir", "Auto.baseAnchor" },
    fundar = { "Storage.base", "Storage.setBase", "Storage.addArea", "Storage.inBase", "Storage.list", "Storage.set", "Storage.mainOf", "Storage.cooksIn" },
    tramos = { "Walls.stateOf", "Walls.gateOf" },
    autonomia = { "Water.isCleanSource", "Water.whyNotFillable", "Needs.foodProblem", "Needs.trivial", "Needs.vermin", "Needs.eatenBefore", "Needs.waterProblem", "Beds.isBed", "Beds.of", "Beds.sleepers", "Beds.isSickBed", "Storage.base", "Storage.containers", "Storage.coldPlaces", "Storage.placeFor", "Storage.typeOf", "Auto.isTrashItem", "Auto.hasBase", "Auto.isNearBase" },
    conservas = { "Needs.foodProblem", "Needs.trivial", "Needs.vermin", "Needs.allOn", "Needs.openerFor", "Needs.isHungry", "Needs.carries", "Behaviours.add", "Objectives.walkTo", "Scavenge.standingSquare", "Auto.isNearBase" },
    lluvia = { "eachSquare", "Storage.base", "Storage.containers", "Behaviours.add", "Objectives.walkTo", "Scavenge.standingSquare", "Scavenge.weightRoom", "Orders.of", "Auto.hasBase", "Auto.isNearBase", "isNight" },
    practica = { "Skills.addXp", "Skills.level", "Behaviours.add", "Objectives.walkTo", "Scavenge.standingSquare", "Storage.containers", "Orders.of", "Auto.isNearBase", "isNight" },
    recetas = { "Skills.noteRecipes", "Records.get", "Behaviours.add", "Objectives.walkTo", "Scavenge.standingSquare", "Storage.containers", "Orders.of", "Auto.isNearBase" },
    generador = { "Base.upkeepStep", "Power.plan", "Power.need", "Storage.base", "Storage.inBase", "Storage.containers", "Storage.looseBoxes", "Storage.trunkPart", "Steps.resting", "Steps.noReach", "Scavenge.standingSquare", "Objectives.walkTo", "Auto.hasBase" },
    platos = { "Cook.step", "Cook.fireGets", "Cook.fetchSkip", "Kitchen.plan", "Kitchen.pour", "Kitchen.release", "Kitchen.sortOut", "Kitchen.action", "Water.findSource", "Storage.containers", "Storage.coldPlaces", "Storage.cooksIn", "Needs.vermin", "Auto.isPoisonousItem", "Skills.addXp", "Scavenge.standingSquare", "Sleep.wants", "Brain.calm", "Auto.getPriority" },
    ocio = { "Behaviours.add", "Objectives.walkTo", "Scavenge.standingSquare", "Storage.containers", "Storage.placeFor", "Storage.base", "Orders.of", "Auto.isNearBase", "isNight", "Morale.bump", "Morale.of", "Leisure.request", "Records.get" },
    conductor = { "vehicles", "Drive.takeWheel", "Drive.get", "Drive.go", "Drive.isDriver", "Drive.endNow", "Drive.driverOf", "Records.get", "Auto.hasBase", "Auto.baseAnchor", "Auto.isNearBase" },
    ruta = { "Roads.plan", "Roads.step", "Roads.isStreet" },
    reparto = { "Auto.computeAutoMatrix", "Auto.categoryAllowedFor", "Background.tradeOf", "Ways.mindOf", "Orders.of", "Records.get" },
    bitacora = { "Drive.get", "Orders.playerFaction" },
    notas = { "canSee", "notOneOfTheDead", "Relations.hostileToPlayer", "Standing.ownerOf", "Standing.keyOf", "Standing.byKey", "Standing.nameOf", "Standing.level", "Roads.isStreet", "Records.get", "Auto.isNearBase" },
    destino = { "MapPick.open", "MapPick.can", "Roads.plan", "Roads.isStreet" },
    convoy = { "Drive.get", "Convoy.ask", "Convoy.park", "Convoy.any", "Orders.of", "Records.get" },
    paquetes = { "handcraft", "eachSquare", "Behaviours.add", "Objectives.walkTo", "Scavenge.standingSquare", "Scavenge.weightRoom", "Storage.base", "Storage.containers", "Storage.coldPlaces", "Orders.of", "Auto.hasBase", "Auto.isNearBase" },
    ejercicio = { "Workout.weight", "Workout.able", "Auto.Schedule.canExerciseNow", "Auto.Schedule.getHourBlock" },
    huerta = { "Farm.plots", "Farm.plotReport", "Farm.careOn", "Auto.hasBase" },
    traslado = { "Livestock.pens", "Livestock.penAt", "Livestock.addPen", "Movers.turned", "Movers.blocked", "Records.get", "notOneOfTheDead", "Scavenge.standingSquare", "Objectives.walkTo", "Behaviours.add" },
    alcance = { "Storage.typeOf", "Storage.placeFor", "Storage.containers", "Storage.coldPlaces", "Storage.looseBoxes", "Storage.marks", "Storage.boxOfMark", "Storage.inBase", "Storage.cooksIn", "Auto.hasBase", "Auto.isNearBase" },
    taller = { "Trades.mechanic", "vehicles", "Skills.gain", "Behaviours.add", "Objectives.walkTo", "Scavenge.standingSquare", "Storage.containers", "Orders.of", "Auto.isNearBase", "isNight" },
    sacos = { "Furnish.update", "Beds.people", "placeMoveable", "Storage.inBase" },
    pensar = { "Brain.tick", "Supply.count", "Storage.containers", "Storage.looseBoxes", "Storage.markOf", "Storage.boxOfMark" },
    sitios = { "Storage.placeFor", "Storage.marks", "Storage.inBase", "Storage.boxOfMark", "Storage.cooksIn", "Storage.perishable", "Storage.coldPlaces", "Storage.nearestCold", "Storage.coldFirst", "Storage.typeOf", "Tidy.need", "Tidy.step", "Auto.isIdCard", "Auto.Medic.findPatient", "Auto.Medic.isInjured" },
    planes = { "Auto.Jobs.step", "Auto.getPriority", "Auto.computeAutoMatrix", "Auto.isIdCard", "Auto.cfg", "Auto.BaseSort.hasWork", "Auto.BaseSort.step", "Auto.BaseSort.invalidate", "Auto.Unpack.hasWork", "Auto.Unpack.step", "Auto.Unpack.invalidate", "Storage.base", "Storage.typeOf", "eachSquare", "Leisure.study" },
    ruedas = { "Keys.talkButton", "Keys.commands" },
    punteria = { "IsHostileNPC" },
    invulnerable = { "BulletHit.npcShot" },
}

-- Knox Dominion es opcional: sin alguna de estas funciones, el mod sigue como si no estuviera.
LN.CONTRATO_KNOX = {
    "FactionWar.on", "FactionWar.state", "FactionWar.zoneAt", "FactionWar.zone", "FactionWar.zoneName", "FactionWar.ownerOf", "FactionWar.ownerName",
    "FactionWar.isRebel", "FactionWar.hostileToPlayer", "FactionWar.releasePerson", "FactionWar.unread", "FactionWar.openRadio", "FactionWar.placeGenerator",
}

-- Aftermath también: la basura que reparte por el mundo.
LN.CONTRATO_AFTERMATH = { "RiotAftermath.Tidy.trash", "RiotAftermath.Tidy.cleanUp" }

-- Attachments UI y Gunsmith: LN_Accesorios necesita los dos y todo esto.
LN.CONTRATO_ARMAS = {
    "AttachmentsUI.text", "AttachmentsUI.replacementReason", "AttachmentsUI.removeReason", "AttachmentsUI.outcomeFor",
    "Gunsmith.IsGun", "Gunsmith.PartDef", "Gunsmith.Slot", "Gunsmith.Slots", "Gunsmith.SlotPart", "Gunsmith.Installed", "Gunsmith.FindSurface",
    "Gunsmith.CandidateBlocker", "Gunsmith.RemoveBlocker", "Gunsmith.LoadedBlocker", "Gunsmith.SwapBlocker",
    "Gunsmith.MissingTools", "Gunsmith.MissingConsumables", "Gunsmith.ToolStatus", "Gunsmith.ConsumableStatus",
}

-- Para la ayuda contra personas (LN_PuentePunteria).
LN.CONTRATO_PUNTERIA = { "Gunsmith.IsGun", "Gunsmith.GunDef", "Gunsmith.GunClass" }

return LN.CONTRATO
