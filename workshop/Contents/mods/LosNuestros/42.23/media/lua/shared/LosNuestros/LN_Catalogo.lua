-- Catálogo de órdenes: solo datos. El panel las lista y LN.Ordenes las ejecuta.
-- Añadir una orden es añadir una fila, su icono y su texto.
--   via      cómo se ejecuta (ver LN.Ordenes)
--   kind     nombre de la orden en LOS
--   resulta  nombre con el que queda anotada, si es distinto
--   parte    grupo de LN.CONTRATO que necesita
--   cuantos  "varios" (por defecto), "uno", "unoOTodos" o "todos"
--   categoria  tipo de trabajo de Enhanced que pasa a ser lo primero (via "foco")
--   cerca    exige que la persona esté presente

require "LosNuestros/LN_Nucleo"

local Catalogo = {}
LN.Catalogo = Catalogo

Catalogo.SECCIONES = {
    { id = "mover", icono = "mover" },
    { id = "conducta", icono = "conducta" },
    { id = "rol", icono = "rol" },
    { id = "buscar", icono = "buscar" },
    { id = "asignacion", icono = "asignar" },
    { id = "base", icono = "base" },
    { id = "oficio", icono = "oficio" },
    { id = "combate", icono = "combate" },
    { id = "trato", icono = "trato" },
}

Catalogo.ORDENES = {
    { id = "seguir", seccion = "mover", via = "orden", kind = "follow" },
    { id = "esperar", seccion = "mover", via = "orden", kind = "wait" },
    { id = "vigilar", seccion = "mover", via = "orden", kind = "keep" },
    { id = "patrullar", seccion = "mover", via = "orden", kind = "patrol" },
    { id = "volver", seccion = "mover", via = "base", kind = "chores", parte = "base" },
    { id = "descansar", seccion = "mover", via = "descanso", parte = "descanso" },
    { id = "carro", seccion = "mover", via = "carro", parte = "carros" },

    -- Qué hacen ante los zombis quienes te acompañan (ver LN_Conductas).
    { id = "conductapasiva", seccion = "conducta", via = "conducta", kind = "pasiva", parte = "conducta" },
    { id = "conductadefender", seccion = "conducta", via = "conducta", kind = "defender", parte = "conducta" },
    { id = "conductalibre", seccion = "conducta", via = "conducta", kind = "libre", parte = "conducta" },

    -- El rol reparte el trabajo de la base; se puede cambiar sin contacto.
    { id = "rolmedico", seccion = "rol", via = "rol", kind = "medico", parte = "roles" },
    { id = "rolcocinero", seccion = "rol", via = "rol", kind = "cocinero", parte = "roles" },
    { id = "rolcarpintero", seccion = "rol", via = "rol", kind = "carpintero", parte = "roles" },
    { id = "rolmecanico", seccion = "rol", via = "rol", kind = "mecanico", parte = "roles" },
    { id = "rolgranjero", seccion = "rol", via = "rol", kind = "granjero", parte = "roles" },
    { id = "rolsastre", seccion = "rol", via = "rol", kind = "sastre", parte = "roles" },
    { id = "roltrampero", seccion = "rol", via = "rol", kind = "trampero", parte = "roles" },
    { id = "rolguardia", seccion = "rol", via = "rol", kind = "guardia", parte = "roles" },
    { id = "rolsaqueador", seccion = "rol", via = "rol", kind = "saqueador", parte = "roles" },
    { id = "rolayudante", seccion = "rol", via = "rol", kind = "ayudante", parte = "roles" },

    { id = "registrar", seccion = "buscar", via = "orden", kind = "house", parte = "casa", cerca = true },
    { id = "buscarlista", seccion = "buscar", via = "salida", kind = "explore", parte = "salidas" },
    { id = "explorar", seccion = "buscar", via = "orden", kind = "explore", resulta = "scavenge" },
    { id = "mision", seccion = "buscar", via = "mapa", kind = "area", parte = "misiones" },
    { id = "regresar", seccion = "buscar", via = "regresar", parte = "salidas" },
    { id = "zona", seccion = "buscar", via = "ventana", kind = "area", resulta = "expedition", parte = "zona", cuantos = "uno" },
    { id = "distraer", seccion = "buscar", via = "ventana", kind = "distract", parte = "distraer", cuantos = "uno" },

    -- Quién vive en la base y a qué horas trabaja. Solo quien está asignado sale a por las reservas.
    { id = "asignar", seccion = "asignacion", via = "asignar", kind = "chores", parte = "base" },
    { id = "liberar", seccion = "asignacion", via = "liberar", parte = "base" },
    { id = "turnolibre", seccion = "asignacion", via = "turno", kind = "any", parte = "turnos" },
    { id = "turnodia", seccion = "asignacion", via = "turno", kind = "day", parte = "turnos" },
    { id = "turnonoche", seccion = "asignacion", via = "turno", kind = "night", parte = "turnos" },

    -- Lo primero de cada uno en la base. No es exclusivo: cuando no queda nada de eso, hace el resto.
    { id = "focoordenar", seccion = "base", via = "foco", categoria = "logistics", icono = "ordenar", parte = "roles" },
    { id = "focolimpiar", seccion = "base", via = "foco", categoria = "cleanup", icono = "limpiar", parte = "roles" },
    { id = "focococinar", seccion = "base", via = "foco", categoria = "food", icono = "cocinar", parte = "roles" },
    { id = "fococultivar", seccion = "base", via = "foco", categoria = "farming", icono = "cultivar", parte = "roles" },
    { id = "focolena", seccion = "base", via = "foco", categoria = "woodwork", icono = "lena", parte = "roles" },
    { id = "focotapiar", seccion = "base", via = "foco", categoria = "defense", icono = "tapiar", parte = "roles" },
    { id = "focogenerador", seccion = "base", via = "foco", categoria = "utilities", icono = "generador", parte = "roles" },
    { id = "focotaller", seccion = "base", via = "foco", categoria = "crafts", icono = "vehiculos", parte = "roles" },
    { id = "focotrampas", seccion = "base", via = "foco", categoria = "outdoors", icono = "trampas", parte = "roles" },
    { id = "focorecolectar", seccion = "base", via = "foco", categoria = "forage", icono = "recolectar", parte = "roles" },
    { id = "focosaquear", seccion = "base", via = "foco", categoria = "scavenge", icono = "rolsaqueador", parte = "roles" },
    { id = "fococurar", seccion = "base", via = "foco", categoria = "medical", icono = "rolmedico", parte = "roles" },
    { id = "focovigilar", seccion = "base", via = "foco", categoria = "patrol", icono = "patrullar", parte = "roles" },

    -- Solo una tarea: deja todo lo demás hasta que le des otra orden.
    { id = "ordenar", seccion = "oficio", via = "orden", kind = "tidy" },
    { id = "cocinar", seccion = "oficio", via = "orden", kind = "cook" },
    { id = "agua", seccion = "oficio", via = "orden", kind = "water" },
    { id = "lena", seccion = "oficio", via = "orden", kind = "wood" },
    { id = "tablas", seccion = "oficio", via = "orden", kind = "planks" },
    { id = "tapiar", seccion = "oficio", via = "orden", kind = "barricade" },
    { id = "limpiar", seccion = "oficio", via = "orden", kind = "clean" },
    { id = "cuerpos", seccion = "oficio", via = "orden", kind = "bodies" },
    { id = "enterrar", seccion = "oficio", via = "orden", kind = "bury" },
    { id = "cesped", seccion = "oficio", via = "orden", kind = "grass" },
    { id = "generador", seccion = "oficio", via = "orden", kind = "upkeep" },
    { id = "fregaderos", seccion = "oficio", via = "orden", kind = "plumb" },

    { id = "cultivar", seccion = "oficio", via = "orden", kind = "farm" },
    { id = "animales", seccion = "oficio", via = "orden", kind = "animals" },
    { id = "vehiculos", seccion = "oficio", via = "orden", kind = "mechanic" },
    { id = "coser", seccion = "oficio", via = "orden", kind = "tailor" },
    { id = "trampas", seccion = "oficio", via = "orden", kind = "trapper" },
    { id = "pescar", seccion = "oficio", via = "orden", kind = "fish" },
    { id = "fabricar", seccion = "oficio", via = "ventana", kind = "craft", parte = "fabricar", cuantos = "uno" },

    { id = "retirada", seccion = "combate", via = "grito", kind = "fallback", parte = "combate", cuantos = "unoOTodos" },
    { id = "conmigo", seccion = "combate", via = "grito", kind = "onme", parte = "combate", cuantos = "unoOTodos" },
    { id = "fuego", seccion = "combate", via = "grito", kind = "fire", parte = "combate", cuantos = "unoOTodos" },
    { id = "altofuego", seccion = "combate", via = "grito", kind = "hold", parte = "combate", cuantos = "unoOTodos" },
    { id = "objetivo", seccion = "combate", via = "grito", kind = "help", parte = "combate", cuantos = "unoOTodos" },
    { id = "despejar", seccion = "combate", via = "grito", kind = "clear", parte = "combate", cuantos = "unoOTodos" },
    { id = "retaguardia", seccion = "combate", via = "grito", kind = "backs", parte = "combate", cuantos = "unoOTodos" },
    { id = "agacharse", seccion = "combate", via = "grito", kind = "down", parte = "combate", cuantos = "unoOTodos" },
    { id = "levantarse", seccion = "combate", via = "grito", kind = "up", parte = "combate", cuantos = "unoOTodos" },
    { id = "formar", seccion = "combate", via = "grito", kind = "formup", parte = "combate", cuantos = "todos" },
    { id = "linea", seccion = "combate", via = "grito", kind = "line", parte = "combate", cuantos = "todos" },
    { id = "alerta", seccion = "combate", via = "grito", kind = "ready", parte = "combate", cuantos = "todos" },
    { id = "sigilo", seccion = "combate", via = "grito", kind = "quiet", parte = "combate", cuantos = "todos" },
    { id = "relajarse", seccion = "combate", via = "grito", kind = "ease", parte = "combate", cuantos = "todos" },

    { id = "informe", seccion = "trato", via = "informe", parte = "informe" },
    { id = "intercambiar", seccion = "trato", via = "ventana", parte = "intercambiar", cuantos = "uno", cerca = true },
    { id = "ficha", seccion = "trato", via = "ventana", parte = "ficha", cuantos = "uno" },
    { id = "darradio", seccion = "trato", via = "radio", parte = "darRadio", cuantos = "uno", cerca = true },
}

Catalogo.porId = {}
-- Tareas de LOS que ocupan a alguien por completo: { cook = true }.
Catalogo.EXCLUSIVAS = {}
for _, o in ipairs(Catalogo.ORDENES) do
    if o.seccion == "oficio" and o.via == "orden" then Catalogo.EXCLUSIVAS[o.kind] = true end
    o.cuantos = o.cuantos or "varios"
    o.icono = o.icono or o.id
    Catalogo.porId[o.id] = o
end

return Catalogo
