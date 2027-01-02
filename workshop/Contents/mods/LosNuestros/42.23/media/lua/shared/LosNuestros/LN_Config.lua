-- Ajustes del mod. El valor sale, por orden, de: lo cambiado durante la partida,
-- las opciones de sandbox y el valor por defecto de esta tabla.
-- sandbox-options.txt debe declarar lo mismo; tests/run.py lo comprueba.

require "LosNuestros/LN_Nucleo"
require "LosNuestros/LN_Estado"
require "LosNuestros/LN_Medidor"

local Config = {}
LN.Config = Config

-- mod: el ajuste solo se muestra con ese mod activo.
Config.LISTA = {
    { id = "ExigirContacto", tipo = "boolean", defecto = true, icono = "radio", grupo = "Ordenes" },
    { id = "UnaVoz", tipo = "boolean", defecto = true, icono = "voz", grupo = "Ordenes" },
    { id = "HoraRegreso", tipo = "enum", opciones = 6, defecto = 1, icono = "hora", grupo = "Ordenes" },
    { id = "RolAutomatico", tipo = "boolean", defecto = true, icono = "rol", grupo = "Ordenes" },
    { id = "OrdenesEnBase", tipo = "boolean", defecto = true, icono = "base", grupo = "Ordenes" },
    { id = "RepartoEquilibrado", tipo = "boolean", defecto = true, icono = "rol", grupo = "Ordenes" },
    { id = "SoloLista", tipo = "boolean", defecto = true, icono = "buscarlista", grupo = "Salidas" },
    { id = "SuerteLejana", tipo = "integer", min = 0, max = 100, paso = 10, defecto = 70, icono = "posibilidad", grupo = "Salidas" },
    { id = "AvisarSalidas", tipo = "boolean", defecto = true, icono = "informe", grupo = "Salidas" },
    { id = "PeligroMision", tipo = "enum", opciones = 3, defecto = 2, icono = "peligro", grupo = "Salidas" },
    { id = "MisionesEnMapa", tipo = "boolean", defecto = true, icono = "mision", grupo = "Salidas" },
    { id = "RespetarPuestos", tipo = "boolean", defecto = true, icono = "region", grupo = "Salidas" },
    { id = "VolverEnCoche", tipo = "boolean", defecto = true, icono = "volver", grupo = "Salidas" },
    { id = "VelocidadViaje", tipo = "integer", min = 50, max = 120, paso = 10, defecto = 80, icono = "velocidad", grupo = "Salidas" },
    { id = "SalirSinConducir", tipo = "boolean", defecto = true, icono = "coche", grupo = "Salidas" },
    { id = "AparcarEn", tipo = "enum", opciones = 2, defecto = 1, icono = "aparcar", grupo = "Salidas" },
    { id = "LlevarRemolque", tipo = "boolean", defecto = true, icono = "coche", grupo = "Salidas" },
    { id = "CarroAlSalir", tipo = "boolean", defecto = false, icono = "carro", grupo = "Salidas" },
    { id = "UsarSinMarcar", tipo = "boolean", defecto = false, icono = "llave", grupo = "Salidas" },
    { id = "RadioCoche", tipo = "integer", min = 10, max = 60, paso = 10, defecto = 30, icono = "coche", grupo = "Salidas" },
    { id = "EsperaSubir", tipo = "integer", min = 15, max = 120, paso = 15, defecto = 45, icono = "hora", grupo = "Salidas" },
    { id = "CargarMaletero", tipo = "boolean", defecto = true, icono = "maletero", grupo = "Salidas" },
    { id = "ConvoyConDistancia", tipo = "boolean", defecto = true, icono = "convoy", grupo = "Salidas" },
    { id = "PlanHorda", tipo = "enum", opciones = 3, defecto = 1, icono = "horda", grupo = "Peligro" },
    { id = "HordaDesde", tipo = "integer", min = 5, max = 60, paso = 5, defecto = 15, icono = "zombi", grupo = "Peligro" },
    { id = "HordaRadio", tipo = "integer", min = 10, max = 60, paso = 5, defecto = 30, icono = "objetivo", grupo = "Peligro" },
    { id = "PlanHelicoptero", tipo = "enum", opciones = 3, defecto = 1, icono = "helicoptero", grupo = "Peligro" },
    { id = "CalmaRefugio", tipo = "integer", min = 10, max = 120, paso = 10, defecto = 30, icono = "hora", grupo = "Peligro" },
    { id = "Linternas", tipo = "boolean", defecto = true, icono = "linterna", grupo = "Noche" },
    { id = "GastoPilas", tipo = "boolean", defecto = true, icono = "pila", grupo = "Noche" },
    { id = "VistaNocturna", tipo = "boolean", defecto = true, icono = "vigilar", grupo = "Noche" },
    { id = "PrudenciaNoche", tipo = "boolean", defecto = true, icono = "linternasin", grupo = "Noche" },
    { id = "BuscarLuz", tipo = "boolean", defecto = true, icono = "turnonoche", grupo = "Noche" },
    { id = "Guardias", tipo = "enum", opciones = 3, defecto = 3, icono = "puesto", grupo = "Noche" },
    { id = "LucesBase", tipo = "enum", opciones = 3, defecto = 1, icono = "luz", grupo = "Noche" },
    { id = "Microondas", tipo = "boolean", defecto = true, icono = "cocinar", grupo = "Comida" },
    { id = "AvisarComida", tipo = "boolean", defecto = true, icono = "catcomida", grupo = "Comida" },
    { id = "ServirEnMesa", tipo = "boolean", defecto = true, icono = "servir", grupo = "Comida" },
    { id = "ServidaHoras", tipo = "integer", min = 1, max = 24, paso = 1, defecto = 6, icono = "hora", grupo = "Comida" },
    { id = "ComerJuntos", tipo = "boolean", defecto = true, icono = "integrantes", grupo = "Comida" },
    { id = "CaducaDias", tipo = "integer", min = 0, max = 7, paso = 1, defecto = 2, icono = "caduca", grupo = "Comida" },
    { id = "CrudaFuera", tipo = "integer", min = 0, max = 40, paso = 5, defecto = 10, icono = "congelar", grupo = "Comida" },
    { id = "UsarPodrida", tipo = "boolean", defecto = true, icono = "podrida", grupo = "Comida" },
    { id = "Conservas", tipo = "boolean", defecto = true, icono = "catcomida", grupo = "Comida" },
    { id = "AguaLluvia", tipo = "boolean", defecto = true, icono = "agua", grupo = "Comida" },
    { id = "SacarRecipientes", tipo = "boolean", defecto = true, icono = "agua", grupo = "Comida" },
    { id = "Platos", tipo = "boolean", defecto = true, icono = "cocinar", grupo = "Comida" },
    { id = "IngredientesPlato", tipo = "integer", min = 2, max = 6, paso = 1, defecto = 4, icono = "catcomida", grupo = "Comida" },
    { id = "AprenderRecetas", tipo = "boolean", defecto = true, icono = "formar", grupo = "Comida" },
    { id = "CuidarHuerta", tipo = "boolean", defecto = true, icono = "cultivar", grupo = "Comida" },
    { id = "AlmacenOrdenado", tipo = "boolean", defecto = true, icono = "almacen", grupo = "Almacen" },
    { id = "AmpliarAlmacen", tipo = "boolean", defecto = true, icono = "ordenar", grupo = "Almacen" },
    { id = "BasuraSola", tipo = "boolean", defecto = true, icono = "basura", grupo = "Almacen" },
    { id = "QuemarBasura", tipo = "boolean", defecto = true, icono = "quema", grupo = "Almacen" },
    { id = "BotellasMinimo", tipo = "integer", min = 0, max = 40, paso = 5, defecto = 10, icono = "agua", grupo = "Almacen" },
    { id = "DesecharResto", tipo = "boolean", defecto = true, icono = "sinarma", grupo = "Almacen" },
    { id = "TopeRopa", tipo = "integer", min = 0, max = 40, paso = 5, defecto = 10, icono = "catropa", grupo = "Almacen" },
    { id = "TopeArmas", tipo = "integer", min = 0, max = 40, paso = 5, defecto = 10, icono = "catarmas", grupo = "Almacen" },
    { id = "TopeTrapos", tipo = "integer", min = 0, max = 100, paso = 10, defecto = 40, icono = "trapos", grupo = "Almacen" },
    { id = "AvisarAcceso", tipo = "boolean", defecto = true, icono = "acceso", grupo = "Almacen" },
    { id = "DescansoAcceso", tipo = "integer", min = 0, max = 24, paso = 1, defecto = 4, icono = "hora", grupo = "Almacen" },
    { id = "CamasSolas", tipo = "boolean", defecto = true, icono = "cama", grupo = "Almacen" },
    { id = "CamasCompartidas", tipo = "boolean", defecto = true, icono = "cama", grupo = "Almacen" },
    { id = "AvisarCama", tipo = "boolean", defecto = true, icono = "sincama", grupo = "Almacen" },
    { id = "AguaCorte", tipo = "enum", opciones = 3, defecto = 1, icono = "agua", grupo = "Almacen" },
    { id = "Existencias", tipo = "boolean", defecto = true, icono = "existencias", grupo = "Almacen" },
    { id = "BuscarExistencias", tipo = "boolean", defecto = true, icono = "buscar", grupo = "Almacen" },
    { id = "SacarDeBolsas", tipo = "boolean", defecto = true, icono = "catmochilas", grupo = "Almacen" },
    { id = "VaciarCoches", tipo = "boolean", defecto = true, icono = "maletero", grupo = "Base" },
    { id = "LimpiarSuciedad", tipo = "boolean", defecto = true, icono = "limpiar", grupo = "Base", mod = "RiotAftermath" },
    { id = "PedirConcreto", tipo = "boolean", defecto = true, icono = "catmedicina", grupo = "Base" },
    { id = "RolAlTrabajo", tipo = "boolean", defecto = true, icono = "rol", grupo = "Base" },
    { id = "RadioSola", tipo = "boolean", defecto = true, icono = "radio", grupo = "Base" },
    { id = "ReservasAuto", tipo = "boolean", defecto = true, icono = "reserva", grupo = "Base" },
    { id = "SalidaDesde", tipo = "integer", min = 5, max = 12, paso = 1, defecto = 7, icono = "turnodia", grupo = "Base" },
    { id = "SalidaHasta", tipo = "integer", min = 12, max = 20, paso = 1, defecto = 15, icono = "turnonoche", grupo = "Base" },
    { id = "SalidasMaximo", tipo = "integer", min = 1, max = 4, paso = 1, defecto = 1, icono = "explorar", grupo = "Base" },
    { id = "MinimoEnBase", tipo = "integer", min = 0, max = 5, paso = 1, defecto = 1, icono = "integrantes", grupo = "Base" },
    { id = "SaludSalida", tipo = "integer", min = 40, max = 100, paso = 10, defecto = 80, icono = "salud", grupo = "Base" },
    { id = "DescansoSalida", tipo = "integer", min = 0, max = 24, paso = 2, defecto = 6, icono = "descansar", grupo = "Base" },
    { id = "ReservasRecomendadas", tipo = "boolean", defecto = true, icono = "reserva", grupo = "Base" },
    { id = "EmisoraNexo", tipo = "boolean", defecto = true, icono = "frecuencia", grupo = "Base" },
    { id = "EmisoraEnchufada", tipo = "boolean", defecto = true, icono = "pila", grupo = "Base" },
    { id = "LuzTodaBase", tipo = "boolean", defecto = true, icono = "luz", grupo = "Base" },
    { id = "GeneradorGasolina", tipo = "enum", opciones = 3, defecto = 2, icono = "gasolina", grupo = "Base" },
    { id = "GeneradorEncender", tipo = "boolean", defecto = true, icono = "generador", grupo = "Base" },
    { id = "TallerRepuestos", tipo = "boolean", defecto = true, icono = "vehiculos", grupo = "Base" },
    { id = "UnSoloGenerador", tipo = "boolean", defecto = true, icono = "generador", grupo = "Base" },
    { id = "ConductaInicial", tipo = "enum", opciones = 3, defecto = 2, icono = "conducta", grupo = "Combate" },
    { id = "AvisarAgotado", tipo = "boolean", defecto = true, icono = "cansancio", grupo = "Combate" },
    { id = "DormirSolos", tipo = "boolean", defecto = true, icono = "duerme", grupo = "Combate" },
    { id = "DistanciaDefensa", tipo = "integer", min = 3, max = 15, paso = 1, defecto = 6, icono = "objetivo", grupo = "Combate" },
    { id = "DefensaCallada", tipo = "boolean", defecto = true, icono = "altofuego", grupo = "Combate" },
    { id = "AyudaPunteria", tipo = "boolean", defecto = true, icono = "objetivo", grupo = "Combate", mod = "Gunsmith1993" },
    { id = "FuerzaPunteria", tipo = "integer", min = 10, max = 100, paso = 10, defecto = 100, icono = "posibilidad", grupo = "Combate", mod = "Gunsmith1993" },
    { id = "DuracionTregua", tipo = "integer", min = 30, max = 300, paso = 15, defecto = 90, icono = "hora", grupo = "Encuentros" },
    { id = "Traiciones", tipo = "boolean", defecto = true, icono = "traicion", grupo = "Encuentros" },
    { id = "MostrarPosibilidades", tipo = "boolean", defecto = true, icono = "posibilidad", grupo = "Encuentros" },
    { id = "Pestana", tipo = "boolean", defecto = true, icono = "encuentro", grupo = "Pestana" },
    { id = "PestanaZombis", tipo = "boolean", defecto = true, icono = "zombi", grupo = "Pestana" },
    { id = "PestanaPulso", tipo = "boolean", defecto = true, icono = "alerta", grupo = "Pestana" },
    { id = "OpacidadPestana", tipo = "integer", min = 20, max = 100, paso = 5, defecto = 70, icono = "opacidad", grupo = "Pestana" },
    { id = "OpacidadRapidas", tipo = "integer", min = 20, max = 100, paso = 5, defecto = 65, icono = "opacidad", grupo = "Pestana" },
    { id = "Iconos", tipo = "boolean", defecto = true, icono = "salud", grupo = "Iconos" },
    { id = "IconosHeridas", tipo = "boolean", defecto = true, icono = "herida", grupo = "Iconos" },
    { id = "IconosNecesidades", tipo = "boolean", defecto = true, icono = "hambre", grupo = "Iconos" },
    { id = "IconosUmbral", tipo = "integer", min = 20, max = 90, paso = 5, defecto = 45, icono = "posibilidad", grupo = "Iconos" },
    { id = "IconosArmas", tipo = "boolean", defecto = true, icono = "sinarma", grupo = "Iconos" },
    { id = "IconosConducta", tipo = "boolean", defecto = true, icono = "conducta", grupo = "Iconos" },
    { id = "IconosTamano", tipo = "integer", min = 60, max = 200, paso = 10, defecto = 100, icono = "mas", grupo = "Iconos" },
    { id = "FantasmasObras", tipo = "boolean", defecto = true, icono = "obras", grupo = "Escenario" },
    { id = "SitiosEscenario", tipo = "enum", opciones = 3, defecto = 1, icono = "puesto", grupo = "Escenario" },
    { id = "CamaraAlMarcar", tipo = "boolean", defecto = true, icono = "camara", grupo = "Escenario" },
    { id = "CamaraPeligro", tipo = "boolean", defecto = true, icono = "peligro", grupo = "Escenario" },
    { id = "CamaraVelocidad", tipo = "integer", min = 40, max = 300, paso = 20, defecto = 100, icono = "hora", grupo = "Escenario" },
    { id = "CamaraBordes", tipo = "boolean", defecto = false, icono = "zona", grupo = "Escenario" },
    { id = "TomasDebajo", tipo = "boolean", defecto = true, icono = "agua", grupo = "Escenario" },
    { id = "OcultarRuedas", tipo = "boolean", defecto = false, icono = "rueda", grupo = "Interfaz" },
    { id = "BotonPantalla", tipo = "boolean", defecto = true, icono = "integrantes", grupo = "Interfaz" },
    { id = "Opacidad", tipo = "integer", min = 40, max = 100, paso = 5, defecto = 90, icono = "opacidad", grupo = "Interfaz" },
    { id = "Refresco", tipo = "integer", min = 1, max = 10, paso = 1, defecto = 2, icono = "refresco", grupo = "Interfaz" },
    { id = "AvisosRepetir", tipo = "integer", min = 0, max = 24, paso = 1, defecto = 3, icono = "aviso", grupo = "Avisos" },
    { id = "VentanaAvisos", tipo = "boolean", defecto = true, icono = "aviso", grupo = "Avisos" },
    { id = "AvisosOpacidad", tipo = "integer", min = 0, max = 100, paso = 5, defecto = 35, icono = "opacidad", grupo = "Avisos" },
    { id = "AvisosAncho", tipo = "enum", opciones = 3, defecto = 2, icono = "linea", grupo = "Avisos" },
    { id = "AvisosCuantos", tipo = "integer", min = 1, max = 15, paso = 1, defecto = 6, icono = "mas", grupo = "Avisos" },
    { id = "AvisosHoras", tipo = "integer", min = 0, max = 72, paso = 6, defecto = 24, icono = "hora", grupo = "Avisos" },
    { id = "AvisosFijar", tipo = "boolean", defecto = false, icono = "fijar", grupo = "Avisos" },
    { id = "AvisosSobre", tipo = "enum", opciones = 3, defecto = 2, icono = "integrantes", grupo = "Avisos" },
    { id = "AvisosBotones", tipo = "boolean", defecto = true, icono = "senal", grupo = "Avisos" },
    { id = "AvisarDependencias", tipo = "boolean", defecto = true, icono = "aviso", grupo = "Interfaz" },
    { id = "Asistente", tipo = "boolean", defecto = true, icono = "base", grupo = "Interfaz" },
    { id = "BuscarLibros", tipo = "boolean", defecto = true, icono = "buscar", grupo = "Formacion" },
    { id = "Clases", tipo = "boolean", defecto = true, icono = "formacion", grupo = "Formacion" },
    { id = "ClasesAvance", tipo = "integer", min = 2, max = 50, paso = 2, defecto = 10, icono = "formacion", grupo = "Formacion" },
    { id = "Practica", tipo = "boolean", defecto = true, icono = "formacion", grupo = "Formacion" },
    { id = "PracticaAvance", tipo = "integer", min = 1, max = 30, paso = 1, defecto = 4, icono = "formacion", grupo = "Formacion" },
    { id = "MetasPorObras", tipo = "boolean", defecto = true, icono = "obras", grupo = "Formacion" },
    { id = "AvisarCarencias", tipo = "boolean", defecto = true, icono = "falta", grupo = "Formacion" },
    { id = "EjercicioLibre", tipo = "boolean", defecto = false, icono = "ejercicio", grupo = "Formacion" },
    { id = "DiasLibres", tipo = "boolean", defecto = true, icono = "relajarse", grupo = "Animo" },
    { id = "Ocio", tipo = "boolean", defecto = true, icono = "ocio", grupo = "Animo" },
    { id = "OcioEfecto", tipo = "integer", min = 50, max = 200, paso = 25, defecto = 100, icono = "animobien", grupo = "Animo" },
    { id = "RocolaDiscos", tipo = "boolean", defecto = true, icono = "disco", grupo = "Animo" },
    { id = "RocolaNoche", tipo = "boolean", defecto = false, icono = "duerme", grupo = "Animo" },
    { id = "RocolaAtrae", tipo = "boolean", defecto = true, icono = "horda", grupo = "Animo" },
    { id = "RocolaMusica", tipo = "integer", min = 0, max = 100, paso = 10, defecto = 70, icono = "volumen", grupo = "Animo" },
    { id = "Obras", tipo = "boolean", defecto = true, icono = "obras", grupo = "Obras" },
    { id = "BuscarMateriales", tipo = "boolean", defecto = true, icono = "buscar", grupo = "Obras" },
    { id = "PersonasPlano", tipo = "integer", min = 1, max = 6, paso = 1, defecto = 3, icono = "integrantes", grupo = "Obras" },
    { id = "ObrasMaximo", tipo = "integer", min = 5, max = 60, paso = 5, defecto = 30, icono = "obras", grupo = "Obras" },
    { id = "EncargarDesdeMenu", tipo = "boolean", defecto = true, icono = "obras", grupo = "Obras" },
    { id = "AprenderPlanos", tipo = "boolean", defecto = true, icono = "catlibros", grupo = "Obras" },
    { id = "AvisosDiplomacia", tipo = "boolean", defecto = true, icono = "vecinos", grupo = "Diplomacia" },
    { id = "EquipoMision", tipo = "boolean", defecto = true, icono = "conjunto", grupo = "Equipo" },
    { id = "Diario", tipo = "boolean", defecto = true, icono = "diario", grupo = "Diario" },
    { id = "MudanzaMuebles", tipo = "boolean", defecto = true, icono = "mudanza", grupo = "Mudanza" },
    { id = "MudanzaGente", tipo = "integer", min = 1, max = 4, paso = 1, defecto = 2, icono = "integrantes", grupo = "Mudanza" },
    { id = "MudanzaCarga", tipo = "integer", min = 1, max = 10, paso = 1, defecto = 1, icono = "maletero", grupo = "Mudanza" },
    { id = "Relevo", tipo = "boolean", defecto = true, icono = "relevo", grupo = "Relevo" },
    { id = "AutonomiaCuando", tipo = "enum", opciones = 3, defecto = 3, icono = "piloto", grupo = "Autonomia" },
    { id = "AutonomiaEspera", tipo = "integer", min = 10, max = 600, paso = 10, defecto = 30, icono = "hora", grupo = "Autonomia" },
    { id = "AutonomiaDecir", tipo = "boolean", defecto = true, icono = "voz", grupo = "Autonomia" },
    { id = "AutonomiaCuidarse", tipo = "boolean", defecto = true, icono = "salud", grupo = "Autonomia" },
    { id = "AutonomiaDormir", tipo = "boolean", defecto = true, icono = "duerme", grupo = "Autonomia" },
    { id = "AutonomiaBotellas", tipo = "boolean", defecto = true, icono = "agua", grupo = "Autonomia" },
    { id = "AutonomiaPilas", tipo = "boolean", defecto = true, icono = "pila", grupo = "Autonomia" },
    { id = "AutonomiaGenerador", tipo = "boolean", defecto = true, icono = "generador", grupo = "Autonomia" },
    { id = "AutonomiaAseo", tipo = "boolean", defecto = true, icono = "limpiar", grupo = "Autonomia" },
    { id = "AutonomiaOrden", tipo = "boolean", defecto = true, icono = "almacen", grupo = "Autonomia" },
    { id = "AutonomiaVideos", tipo = "boolean", defecto = true, icono = "video", grupo = "Autonomia" },
    { id = "AutonomiaLeer", tipo = "boolean", defecto = true, icono = "catlibros", grupo = "Autonomia" },
    { id = "AutonomiaOcio", tipo = "boolean", defecto = true, icono = "maquina", grupo = "Autonomia" },
    { id = "ConducirKmh", tipo = "integer", min = 30, max = 90, paso = 10, defecto = 50, icono = "velocidad", grupo = "Autonomia" },
    { id = "PorCarretera", tipo = "boolean", defecto = true, icono = "velocidad", grupo = "Autonomia" },
    { id = "ReunirCosas", tipo = "boolean", defecto = true, icono = "maletero", grupo = "Autonomia" },
    { id = "DevolverCosas", tipo = "boolean", defecto = true, icono = "almacen", grupo = "Autonomia" },
    { id = "AutonomiaMecanica", tipo = "boolean", defecto = true, icono = "formacion", grupo = "Autonomia" },
    { id = "NotasMapa", tipo = "boolean", defecto = true, icono = "nota", grupo = "Mapa" },
    { id = "NotasGente", tipo = "boolean", defecto = true, icono = "integrantes", grupo = "Mapa" },
    { id = "NotasZombis", tipo = "integer", min = 5, max = 50, paso = 5, defecto = 10, icono = "zombi", grupo = "Mapa" },
    { id = "NotasDias", tipo = "integer", min = 0, max = 30, paso = 1, defecto = 5, icono = "hora", grupo = "Mapa" },
    { id = "NotasEvitar", tipo = "boolean", defecto = true, icono = "mover", grupo = "Mapa" },
    { id = "NotasAviso", tipo = "boolean", defecto = true, icono = "aviso", grupo = "Mapa" },
    { id = "NotasMinimapa", tipo = "boolean", defecto = true, icono = "zona", grupo = "Mapa" },
    { id = "Medidor", tipo = "boolean", defecto = false, icono = "velocidad", grupo = "Depuracion" },
    { id = "RegistroDetallado", tipo = "boolean", defecto = false, icono = "informe", grupo = "Depuracion" },
    { id = "ErroresEnAvisos", tipo = "boolean", defecto = false, icono = "informe", grupo = "Depuracion" },
    { id = "RegistroViajes", tipo = "boolean", defecto = true, icono = "viajes", grupo = "Depuracion" },
}

Config.porId = {}
for _, d in ipairs(Config.LISTA) do Config.porId[d.id] = d end

-- Valor de HoraRegreso -> hora que entiende LOS. nil: la de LOS. false: sin límite.
local HORAS = { [2] = false, [3] = 18, [4] = 19, [5] = 20, [6] = 21 }

local function valido(d, v)
    if d.tipo == "boolean" then return type(v) == "boolean" end
    if type(v) ~= "number" or v ~= math.floor(v) then return false end
    if d.tipo == "enum" then return v >= 1 and v <= d.opciones end
    return v >= d.min and v <= d.max
end

local NADA = {}
-- Lo cambiado en esta partida, si no lo de su configuración y si no el valor de fábrica.
local function leer(d, partida, inicial)
    local v = partida[d.id]
    if v ~= nil and valido(d, v) then return v end
    v = inicial[d.id]
    if v ~= nil and valido(d, v) then return v end
    return d.defecto
end

function Config.valor(id)
    local d = Config.porId[id]
    if not d then error("ajuste desconocido: " .. tostring(id)) end
    return leer(d, LN.Estado.datos().ajustes, SandboxVars and SandboxVars.LosNuestros or NADA)
end

--- Pone en marcha o apaga lo que es solo para depurar, según los ajustes.
function Config.depurar()
    LN.detalla = Config.valor("RegistroDetallado")
    LN.alFallar = Config.valor("ErroresEnAvisos") and function(texto) LN.Avisos.anotar(texto, nil, "fallo") end or nil
    LN.Medidor.activar(Config.valor("Medidor"))
end

--- Cambia un ajuste en esta partida. Devuelve false si el valor no es válido.
function Config.fijar(id, valor)
    local d = Config.porId[id]
    if not d or not valido(d, valor) then return false end
    LN.Estado.datos().ajustes[id] = valor
    Config.depurar()
    LN.info("Ajuste %s = %s", id, tostring(valor))
    return true
end

--- Vuelve a los valores elegidos en el sandbox.
function Config.restablecer()
    LN.Estado.datos().ajustes = {}
    Config.depurar()
    LN.info("Ajustes restablecidos")
    return true
end

function Config.todos()
    local t, partida, inicial = {}, LN.Estado.datos().ajustes, SandboxVars and SandboxVars.LosNuestros or NADA
    for _, d in ipairs(Config.LISTA) do t[d.id] = leer(d, partida, inicial) end
    return t
end

function Config.horaRegreso()
    return HORAS[Config.valor("HoraRegreso")]
end

return Config
