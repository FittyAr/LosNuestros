# Los Nuestros

@AGENTS.md

Mod de Project Zomboid (solo Build 42.23 o posterior, un jugador). Una comunidad de aliados que se
dirige desde un panel. Se apoya en *Last Ones Standing* (LOS) y *Last Ones Standing: Enhanced*,
que ponen la inteligencia de los personajes. Aquí van el panel, las órdenes, los roles, la
búsqueda por tipo, las misiones, los vehículos y la guía dentro del juego.

## Comandos

| Comando | Para qué |
|---|---|
| `python3 tests/run.py` | Todas las pruebas. Obligatorio antes de cada commit |
| `python3 tools/ln.py contrato` | Comprueba que los mods instalados conservan las funciones que usamos y que no les damos argumentos de menos |
| `python3 tools/ln.py build` | Copia los textos ES a los idiomas sin traducir. Tras tocar `Translate/ES` |
| `python3 tools/ln.py install` | Copia el mod a `Zomboid/Workshop/LosNuestros` para probarlo. Con el juego cerrado |
| `python3 tools/musica.py` | Regenera la música de la rocola y el sonido de las recreativas (Python, numpy y ffmpeg) |
| `python3 tools/sonidos.py` | Regenera los sonidos de las ruedas (Python y ffmpeg) |
| `python3 tools/art.py` | Regenera iconos y póster (Pillow, fontTools y una Nerd Font) |
| `python3 tools/captura.py salida.png [vista] [variante]` | Dibuja el panel sin abrir el juego |
| `python3 tools/publish.py` | Ensayo de publicación en el Workshop. Solo publica con `--confirmar` |
| `python3 tools/ln.py novedades [--notas] [--detalle] [--visto]` | Qué cambió en los mods base desde la última revisión, sus notas y qué arreglos nuestros pueden sobrar |
| `python3 tools/entrega.py X.Y.Z notas.md "resumen"` | Cierra una versión: número, notas, pruebas, commit, etiqueta, push e instalación |

`tools/piezas.py` reúne las ediciones que tocan varios archivos (textos, iconos, ajustes, contrato, migraciones y servicios).
`tools/firma.py Clase método…` dice si un método de Java es público y qué recibe.

## Al empezar cada sesión

Los mods base cambian a diario y Enhanced publica varias veces al día sin subir su número de versión. Antes de cualquier tarea:

1. `python3 tools/ln.py novedades --notas` y `python3 tools/ln.py contrato`.
2. Leer lo nuevo y decidir qué hacer con cada cambio:
   - **Ya hacen algo nuestro:** usar lo suyo y quitar lo nuestro. Nunca dos sistemas para lo mismo ni dos tablas de datos.
   - **Han corregido un defecto que rodeábamos** («Puede sobrar»): comprobarlo en su código, retirar el arreglo, su contrato y su prueba, y la entrada de `tools/arreglos.json`.
   - **Función nueva:** ver cómo encaja con la nuestra (como el Horario o los puestos de guardia) y proponerlo.
   - **Función que usamos y ha cambiado:** leerla entera con `--detalle`; el contrato solo comprueba que exista.
3. Contar al usuario lo relevante y, cuando esté revisado, `python3 tools/ln.py novedades --visto`.

Todo arreglo nuevo de un defecto ajeno se apunta en `tools/arreglos.json` con la señal del código que lo delata.

## Reglas de trabajo

- Todo en español: interfaz, documentación, comentarios, commits e identificadores propios. Español
  neutro; nada de «vosotros», «vos» ni «coger».
- Commit y push a `main` con cada cambio terminado y probado.
- **No publicar en el Workshop** salvo petición expresa.
- No copiar código ni texturas de otros mods. Se usan sus funciones con el mod instalado.
- No tocar las partidas ni la lista de mods del usuario.
- Decir con claridad qué no se ha probado dentro del juego.

## Arquitectura

```
workshop/Contents/mods/LosNuestros/42.23/media/lua/
  shared/LosNuestros/  LN_Nucleo (registro, LN.intentar, LN.T)   LN_Version   LN_Estado (datos guardados)
                       LN_Config (ajustes)   LN_Esc (cerrar con Esc)   LN_Dependencias   LN_Contrato   LN_Canal   LN_Medidor (FPS y tiempos)
                       datos: LN_Catalogo (órdenes)   LN_Roles   LN_Tratos (acciones con ajenos)   LN_Conductas
                              LN_Categorias (tipos de objeto)
  server/LosNuestros/  LN_Puente, LN_PuenteRoles, LN_PuenteTrato, LN_PuenteCombate, LN_PuenteInvulnerable, LN_PuenteSalidas,
                       LN_PuenteBase, LN_PuenteTrabajo, LN_PuenteMisiones, LN_PuenteCoches, LN_PuentePiezas, LN_PuenteRuta, LN_PuenteCultivos, LN_PuentePlanes, LN_PuenteSitios, LN_PuenteTrayecto, LN_PuenteConductor, LN_PuenteAparcar, LN_PuenteSuciedad, LN_PuenteCocina, LN_PuenteDespensa, LN_PuenteOcio, LN_PuenteAlmacen, LN_PuenteCamas, LN_PuenteMesa, LN_PuentePedidos, LN_PuenteRadio, LN_PuenteTrapos, LN_PuenteQuema, LN_PuenteMuro, LN_PuenteAccesos, LN_PuenteMedidor, LN_PuenteFabricar, LN_PuenteFormacion, LN_PuenteAnimo, LN_PuenteObras, LN_PuenteDiplomacia, LN_PuenteTareas, LN_PuenteEquipo, LN_PuenteDiario, LN_PuenteMudanza, LN_PuenteTraslado, LN_PuenteRelevo, LN_PuenteFundar, LN_PuenteYo, LN_PuenteConservas, LN_PuenteLluvia, LN_PuenteLevantar, LN_PuentePractica, LN_PuenteLibres, LN_PuenteMezcla, LN_PuenteRecetas, LN_PuenteGenerador, LN_PuentePlatos, LN_PuenteNotas, LN_PuenteBitacora, LN_PuenteDestino, LN_PuenteConvoy, LN_PuentePaquetes, LN_PuenteDesguace, LN_PuenteHuerta, LN_PuenteAlcance (reunir lo que pide una receta o una obra), LN_PuenteTaller, LN_PuenteSacos,
                       LN_PuenteRefugio, LN_PuenteLugares, LN_PuenteLuz, LN_PuenteGuardia, LN_PuenteHorario, LN_PuenteAvanzado, LN_PuenteCarros, LN_PuenteInventario, LN_PuenteKnox (adaptador)
                       LN_Arranque (servicios)   LN_Conducta (ante los zombis)   LN_Vigilancia (iconos)
                       LN_Ordenes (validar y ejecutar)   LN_Comunidad (roles)   LN_Encuentros   LN_Tregua
                       LN_Busqueda (lista)   LN_Salidas (quién está fuera y qué lleva)   LN_Base (reservas)
                       LN_Refugio (horda y helicóptero)   LN_Lugares (quema, guardia, aparcamiento, mesas y refugio)   LN_Reparto (qué tarea lleva cada uno)   LN_Luz (la noche)   LN_Guardia (turnos)   LN_Planta (lo que enseña el plano; el escenario lo lee LN_PuentePlano)
                       LN_Misiones (zona, peligro y grupos)   LN_Viajes (coche de un viaje)   LN_Vehiculos (de quién es cada uno)   LN_Regresos (volver en coche)   LN_Carros (quién lleva uno)
                       LN_Almacen (sitio, basura, camas, agua y qué falta en la base)   LN_Pedidos (qué cura le falta a cada herido)   LN_Radio (diagnóstico y emisora)   LN_Avisos (historial)   LN_Accesos (a qué no llegan y por qué)   LN_Existencias (reservas de un objeto concreto; las de un tipo, en LN_Base; las recomendadas, en LN_Categorias)   LN_Asistente (montar la base en cinco pasos)   LN_Formacion (quién aprende qué y clases)   LN_Animo (por qué está mal cada uno y qué lo arregla)   LN_Obras (qué construir y dónde)   LN_Diplomacia (grupos vecinos)   LN_Equipo (qué llevan en cada ocasión)   LN_Diario (llegadas, misiones y caídos)   LN_Mudanza (cambiar de base y traer lo que quedó)   LN_Relevo (seguir como uno de los tuyos)   LN_Trazas (lo pendiente y los sitios, para el escenario)   LN_Autonomia (qué hace tu personaje por su cuenta en la base)   LN_Planos (calcula las piezas de un plano)   LN_PlanosSencillos y LN_PlanosDibujados (los planos, como datos)   LN_ObrasPlano (reparto de un plano)   LN_Generador (gasolina, encendido y luz en toda la base)   LN_Platos (qué plato conviene, encargos y recetas de cocina)   LN_PlatosLista (los platos, sus pasos previos y las latas)   LN_Ocio (rocola, recreativas, cine y CD según gustos)   LN_Conductor (tu personaje conduce solo hasta la base o a un punto del mapa)   LN_Notas (lo que se anota solo en el mapa)   LN_Bitacora (registro de viajes en vehículo)   LN_Red (el camino por la red de carreteras)   LN_Paquetes (qué trae cada caja)   LN_Huerta (abono, secadero y molino que faltan)   LN_Ejercicio (días de deporte)   LN_Bultos (lo que se lleva en una mudanza: peso, orden, qué es esencial)   LN_PlanMudanza (lo que falta para mudarse y el sitio de cada mueble)   LN_Taller (entrenar mecánica y pasar repuestos)
  client/LosNuestros/  LN_Tema   LN_Componentes   LN_Panel (páginas, subpestañas y columnas)   LN_Filas (comunes)
                       LN_FilasEquipo (tabla: primera página)   LN_FilasComunidad   LN_FilasBusqueda   LN_FilasBase   LN_FilasExistencias   LN_FilasRadio   LN_FilasMisiones   LN_FilasInventario   LN_FilasAjustes
                       LN_PaginaComunidad (subpestañas, una por archivo)   LN_FilasFormacion
                       LN_FilasAnimo   LN_FilasOcio, LN_MenuOcio (rocola, máquinas y gustos)
                       LN_FilasObras
                       LN_FilasDiplomacia
                       LN_FilasConjuntos
                       LN_FilasDiario
                       LN_FilasMudanza
                       LN_FilasHorario
                       LN_VentanaRelevo
                       LN_FilasAsistente (página «Montar la base»: los pasos, como datos)
                       LN_Fantasmas (obras, muro y sitios sobre el escenario)
                       LN_Camara (vista libre de la base)
                       LN_Piloto (si tocas algo o mueves al personaje, para la autonomía)
                       LN_FilasCocina (platos)
                       LN_Mapa (misiones, notas y rutas en el mapa y el minimapa)   LN_FilasViajes (notas y viajes, en Misiones)
                       LN_Menu (opciones del clic derecho, con icono)   LN_Rueda (ruedas propias)   LN_RuedaCoche (lo de los vehículos, al mantener V)   LN_MenuDesguace (cortar elevadores y autos)
                       LN_FilasGuia (página Ayuda: temas y primeros pasos, como datos)
                       LN_Buscador (objetos)   LN_Mapa (zonas en el mapa del juego)   LN_MenuSuelo (clic derecho)   LN_MenuObras (botón en el menú de construcción del juego)   LN_Marcador (sitios sobre el escenario)   LN_VentanaAvisos (lo último, flotante)   LN_Atender (el botón de cada aviso)   LN_Plano (el plano de la base)   LN_Muestra (dibujo de lo que se va a construir)   LN_CanalBase (el canal de la base en las radios del juego)   LN_Accesorios (Attachments UI con armas de Gunsmith)
                       LN_VentanaTrato   LN_Pestana (riesgo, en un borde)   LN_Marcas (iconos sobre ellos)
                       LN_Aviso   LN_Entrada (teclas y vigilancia)
```

- **Adaptador.** Solo los `LN_Puente*.lua` tocan LOS, Enhanced o Knox Dominion. Toda función suya que
  se use va también en `LN_Contrato.lua`; si falta, se desactiva solo esa parte.
- **Comando.** La interfaz pide por `LN.Canal.pedir(nombre, datos simples)` y recibe copias. No lee
  ni escribe estado. Es lo que permitiría un multijugador: `tests/run.py` falla si se incumple.
- **Catálogo como datos.** Añadir una orden es añadir una fila en `LN_Catalogo.lua`, su icono en
  `art/iconos.json` y sus textos `Orden_` y `Ayuda_`.
- **Trato.** `LN_Tratos.lua` dice en qué situación aparece cada acción; `LN_Encuentros` la valida y ejecuta.
  Máximo 10 por situación, una por tecla. Textos `Trato_` y `TratoAyuda_`, icono en `art/iconos.json`.
- **Tregua.** Máquina de estados propia. El alto el fuego real lo da el punto de extensión `spares` de LOS,
  que se consulta antes de cada disparo: tiene que ser rápido y, si falla una vez, LOS deja de llamarlo.
- **Conducta.** LOS decide en una lista ordenada (`Behaviours.of("danger")`). `LN_PuenteCombate` envuelve
  `target` para descartar zombis y `stayBack` para que no se alejen; huir o curarse van antes y no se
  tocan. Corre en cada pensamiento de cada integrante: rápido y sin crear más tablas de las necesarias.
- **Atasco.** Con `holdFire`, un arma de fuego y nada para golpear, la conducta `holdFire` de LOS mira al zombi caído
  sin fin. Knox Dominion pone `holdFire` a todos. `rematar` va antes que ella y `noAtascarse` pone un límite de
  tiempo a toda la situación, no a cada zombi: con dos que se alternan, un reloj por zombi no acabaría nunca.
- **Sueño.** `Stamina.blowMult` de LOS reduce el daño según el cansancio, hasta casi nada. Quien sigue al jugador no se
  acuesta solo: `Sleep.rest` lo manda a dormir; `Leisure.giveBreak` es solo ocio y no quita cansancio.
- **Salidas.** Todo el que busca algo pertenece a una salida (`LN_Salidas`), sea por la lista, la base o
  una misión. LOS mueve y registra; `LN_PuenteSalidas` cambia el `haul` de `Scavenge.pick/find` por
  nuestra lista. Lo contado se marca en el `modData` del objeto (`lnSalida`), que LOS conserva.
- **Base.** El trabajo diario es de LOS y Enhanced. `LN_Base` solo decide quién sale por las reservas; cada
  motivo para no salir tiene su texto `Reserva_`. El almacén solo se puede contar si está cargado.
- **Existencias.** Fabrica LOS (`Craft.start`), que al terminar repone la orden anterior. `Craft.look` tiene un único resultado global, que
  comparte su ventana: `Puente.puedeHacer` no lo toca si está a medias, y le pasa solo las recetas que interesan. Una persona cada vez.
- **Filas del panel.** `Filas.agrupar` escribe en cada fila `nivel`, `sigue` y `sigueUno` (la sangría del árbol): una fila no puede usar esos nombres para sus datos.
- **Nombres del juego.** La traducción `AR` de 42.23 perdió las tildes en `IG_UI.json` (salen tres signos raros). Si usamos un nombre de ahí, hace falta uno propio (`Habilidad_Tailoring`).
- **Formación.** La meta es `rec.studyFor` de LOS, sin copia propia: con ella buscan el libro en la base y lo leen (`Leisure.study`), y LOS la
  borra al alcanzarla. Los libros solo multiplican la experiencia; la que dan las clases se añade con `Skills.addXp` sin multiplicador.
- **Ánimo.** Lo lleva LOS (`Morale`): por debajo de 25 pide hablar y a las 24 horas se marcha. Un día libre es `Leisure.giveBreak` renovado en cada
  repaso, porque dura una hora. Cualquier orden lo corta (`soltar`). `Morale.bump` solo se llama al terminar, para que no se pueda repetir sin fin.
- **Obras.** El catálogo son datos (`Obras.LISTA`, con el nombre de la entidad del juego). Lo llevado al sitio se cuenta en `obra.puesto`, no se deja en el
  suelo; `Camps.buildThing` de LOS crea sus propios materiales y retira los que sobran, así que el coste lo pone nuestra cuenta. El muro es de LOS.
- **Aprender.** La meta es siempre `rec.studyFor` de LOS. `LN_Formacion` decide clases, ensayos (`GASTA`: con qué se ensaya cada habilidad) y las metas que
  piden las obras; una habilidad nueva para ensayar es una fila en `GASTA`.
- **Planos.** `Planos.LISTA` reúne los de medidas (`LN_PlanosSencillos`) y los de dibujo (`LN_PlanosDibujados`: una letra por casilla); las piezas y su fase se
  calculan (`Planos.piezas(id, lado, acabado)`). Una obra empezada recuerda sus piezas por número: no se cambia ni se reordena un plano ya publicado, se añade otro.
  `acabado` elige el nivel de las piezas; una puerta o un mueble se hace con lo que sepa quien lo levanta, una pared no. Un plano es una sola obra con
  `plano = true`: `LN_ObrasPlano` reparte piezas y material, `Puente.estadoPieza` mira si ya está y `Puente.levantar` la construye. Un plano nuevo pasa la
  prueba de `tests/planos.lua` (caben, no se pisan y se llega a todo) antes de publicarse.
- **Avisos.** Todo pasa por `Puente.anunciar(tipo, texto, siempre, accion)`: `tipo` elige icono y color en `LN_VentanaAvisos` y `siempre` es solo para lo urgente, lo
  único que además sale sobre el personaje. La ventana no define `onMouseDown`: así el ratón la atraviesa. Los clics los recibe su barra, que es otra ventana.
- **Plano.** `Puente.planta` lee el escenario por trozos y junta lo igual en rectángulos: dibujar casilla a casilla en cada fotograma no es viable. Mover es
  poner con `d.mueve = n` («lugar», «obra»), con las mismas comprobaciones. Un archivo de `client` no puede llamarse como uno de `server`: `require` solo carga uno.
- **Marcar en el escenario.** `LN.UI.Marcador.empezar({ cual })` usa el cursor de construcción del juego (`ISBuildingObject`). Un tipo nuevo es una línea en
  `Marcador.TIPO`, sus textos `Marcar_<cual>` y `Marcar_Hecho_<cual>` y un servicio que admita `d.probar`: dice si se puede sin guardar nada. La clase se
  crea al usarla porque el juego carga `BuildingObjects` después de `client`. No hay que definirle `close`.
- **Diplomacia.** Todo pasa por `RadioDesk` de LOS (`groups`, `send`, `answer`), que sintoniza la radio y apunta la conversación. Los asuntos salen de
  `Yours.open`; sus horas y nombres, de `Records.data().yours`, solo para leer. `Board.sheet` paga al mirarla: no la uses para enseñar encargos.
- **Tareas propias.** `LN_PuenteTareas` reúne lo común: ir, buscar en el almacén, tomar y registrarse en la capa `life`. Una tarea nueva se escribe con eso.
- **Equipo.** La ropa y las armas son los conjuntos de Enhanced (`GearBarricade`), sin copia: solo se guarda el hueco. `applyOutfit` avisa al terminar con
  `setHaloNote` del jugador que recibe; `vestir` le pasa uno falso para enterarse. Los objetos llevan `LOS_Given` (LOS no los guarda) y `lnEquipo`; al volver,
  `recoger` los convierte en carga. `Equipo.preparar(ids, ocasion, fin)` llama siempre a `fin`, también si no hay nada que preparar.
- **Diario.** Se compara el grupo con el del último repaso: quien falta murió si LOS lo tiene en `fallen` o se vio su muerte, y si no, se marchó.
  Una muerte que nadie ha descubierto (`rec.lost`) se apunta solo como «sin noticias»: no reveles su causa. Las notas se guardan ya escritas.
- **Mudanza.** El flujo entero está en `docs/MUDANZA.md`; si cambia uno, cambia el otro. Hay dos bases hasta el relevo (`relevo`), que llega solo con lo último esencial: hasta entonces
  `Storage` sigue siendo la vieja, y la nueva es solo `datos().mudanza.nueva`. Un paso nuevo del plan es una fila de `Plan.pasos` con sus textos `Mudanza_Paso_*`.
- **Mudanza, las cuentas.** Con la base vieja descargada se trabaja con la cuenta (`bultos`). Lo llevado se apunta en `quitar`, con el identificador de cada objeto, y se retira del mundo
  en cuanto su sitio se carga; con el sitio a la vista se vuelve a mirar antes de cargar (`Bultos.recoger`). Un bulto con `fantasma` ya no está en el mundo: si no se entrega, vuelve a
  `bultos` o va a `entregas`, nunca se descarta. Fuera de la base, `Storage.set` borra los principales: se aplazan a `principales`.
  Lo que LOS no conserva de un objeto va en `ln`; si una clase de objeto perdería datos, `noSePuede` la deja donde está.
- **Relevo.** El personaje lo crea el juego (`setLuaPlayerDesc`, `setLuaPos*` y `setPlayerMouse`, como en `CoopCharacterCreation:accept`). La persona solo se
  quita de LOS cuando el nuevo ya existe, así que un fallo antes no la pierde. `numerarPersonaje` va en OnCreatePlayer: si LOS ve un
  personaje sin `LOS_CharId`, llama a `leaveBehind` y a `cleanSlate`, que disuelven el grupo y borran la confianza de todos.
- **Asistente.** «Base» lo abre mientras no haya base (`Panel:sinBase`); si está hecho cada paso lo dice `Asistente.ver`, no una marca guardada. La casa, las zonas y el
  almacén los guarda LOS (`Storage.setBase`, `addArea`, `set`). `Puente.fundar` es para la primera base y para ampliarla; cambiar de casa es siempre `Mudanza`.
- **Fantasmas.** `LN_Trazas` reúne lo encargado y `LN_Fantasmas` lo dibuja en `OnPreUIDraw`, sobre el mundo y bajo las ventanas. Dentro del mundo
  (`RenderGhostTileColor`) el juego apaga la profundidad y la gente que se dibuja después se vería a través de las paredes. `drawTextureScaledUniform` cuenta
  el recorte de cada baldosa; su esquina está a 32 y 96 puntos de la casilla, por `Core.getTileScale()`.
- **Vista libre.** Al empezar cada dibujo, `Core.StartFrame` → `MultiTextureFBO2.update` → `setCameraToCentre` centra la cámara en el personaje, después de cualquier evento de Lua:
  `setOffX/Y` solo no sirve. La cámara, los techos y la planta (`FrameState.set`) salen de la posición del personaje, así que `LN_Camara` se la cambia
  entre `OnTick` (en pausa, `OnTickEvenPaused`) y `OnPostRender`, invisible, y la devuelve antes de que nadie la mire. `J.dibujar` lo imita en las pruebas.
  `setBlockMovement` cede las teclas a la vista y hay que quitarlo siempre, también si algo falla, con `teclasDe`: con una tecla de andar pulsada
  espera a que se suelte, para que nadie caiga de un techo. Por eso
  `enMarcha` se vuelve a poner el último de `OnTick` en cada fotograma. No lo dejes prestado más tiempo: las ventanas creerían que está allí.
  `OnPlayerUpdate` repite `setBlockMovement`, porque CheatMenu Reborn lo quita en cada instante.
- **Autonomía.** Tu personaje solo actúa con la cola de `ISTimedActionQueue` vacía: lo que ponga el usuario va primero. Lo que
  añade el mod va firmado (`lnYo`) y solo eso se corta. `luautils.walkToContainer` y `walkAdj` vacían la cola: cada viaje es un
  paso aparte (`traer` devuelve `true, true` y se vuelve a llamar). Lo que sale del almacén se apunta en `prestado` y vuelve.
  Se usan las acciones del juego, nunca atajos que cambien objetos o necesidades por detrás.
- **Conservas y lluvia.** Son tareas propias (`Tareas.registrar`): `lnConserva` solo trae la lata y con qué abrirla, y LOS la abre y la come;
  `lnLluvia` recoge, hierve y guarda. El juego da por contaminada la lluvia. Solo se llenan envases de las categorías de `PARA_BEBER`: un bidón de gasolina vacío también admite agua.
- **Cola de obras.** El tope es `ObrasMaximo` y lo da `Obras.cupo()`; quien ofrezca una obra pasa por `FilasObras.marcar`, que avisa si no cabe.
- **Acabados de oficio.** Piedra, ladrillo y metal (`Planos.conUtiles`) se levantan con los útiles de su receta, no con el martillo. Lo que se gasta por usos y no se
  encuentra hecho se prepara en `LN_PuenteMezcla`: hormigón (saco, cubo y 10 litros) y soplete (bombona). Si falta algo para prepararlo, `o.sinUtil` lo dice. Un plano pide un
  nivel por oficio (`Plano.requisitos`). Tejas y suelo de chapa quedan fuera: las tejas solo salen de un horno y el suelo gasta un soplete cada diez casillas.
- **Radios.** `LN_CanalBase` añade su opción a `RWMChannel`, que también usa la ventana de Neat Rocco. No se guarda como canal de la radio: se pide al abrir y al sintonizar.
- **Puntería contra personas.** Gunsmith multiplica `HitChance` por 0,25 (pistolas) o 0,42 (`G.ACCURACY.baseScale`). `LN_PuentePunteria` lo devuelve en
  `OnWeaponSwingHitPoint`, justo antes de que el juego recalcule el tiro (`CombatManager.attackCollisionCheck`), y lo quita dos fotogramas después. No tocar la tabla de
  Gunsmith: la usan también las armas de los enemigos. Con «Solo zombis», un tiro fallado a un zombi cuenta como impacto; a una persona, no.
- **Modo dios.** `LOS.BulletHit.npcShot` resta la bala a la salud y mira en el acto si has muerto; CheatMenuSP cura una vez por fotograma y en la 42.23 `isGodMod()`
  vuelve a falso en un jugador normal, así que ni él ni la protección de Knox llegan a tiempo. `LN_PuenteInvulnerable` mira también `modData.CheatMenu.toggle_god` y
  `CMR.state.godMode`, y da el tiro por resuelto (`true`; con `false`, LOS pega por el camino del juego). Los golpes cuerpo a cuerpo avisan por el juego y ahí sí curan.
- **Accesorios de armas.** `LN_Accesorios` se engancha al empezar la partida, solo si están Attachments UI y Gunsmith y tienen todo `LN.CONTRATO_ARMAS`. Las piezas de
  Gunsmith se niegan siempre (`G.CanAttach`) fuera de su acción: se cambia el motivo por lo que falta y se monta con `GS_FitPartAction`. La respuesta que reciben las acciones del
  juego y los conjuntos guardados no se toca. No están en `LN_Dependencias`: `tools/ln.py` los lleva aparte (`APARTE`).
- **Ventana de construcción.** Neat Building sustituye la del juego (`NB_BuildingPanel`, `NB_BuildingInfoPanel`): lo que se añada a `LN_MenuObras` va en las dos. No es una dependencia: si no está, no se engancha.
- **Obras libres.** Lo encargado desde el menú del juego lleva `id = "libre"` y su `que`. Su fila sale de la receta (`Puente.fichaLibre`), así que no se guarda;
  el nombre, siempre con `Obras.nombre(o)`, nunca con `"Obra_" .. o.id`. Si cabe lo decide el cursor del juego (`falloLibre`), y los útiles los lleva quien construye.
- **Generador.** LOS solo busca gasolina en contenedores marcados y solo deja encender a quien sabe de electricidad. `Puente.vigilarGenerador` envuelve `Base.upkeepStep` (va antes a por un bidón del suelo, de una caja sin marcar o de un maletero; con él encima, LOS lo vierte) y `Power.plan` (enciende el que se quedó seco).
- **Luz en toda la base.** Cada trozo de 8x8 (`IsoChunk`) guarda desde qué casillas le llega corriente: `repartirCorriente` apunta una suya con `addGeneratorPos`, nunca la de un generador de verdad, y la renueva cada dos segundos. Tiene que ser una casilla que exista: así el juego la borra solo si se quita el mod. Lo que gastan los aparatos fuera del alcance normal lo cobra `Generador.cobrar`.
- **Platos.** `LN_PuentePlatos` prepara un `br.cookJob` de LOS con `lnPlato` y envuelve `Cook.step`: entre etapa y etapa decide el siguiente paso (`siguiente`) según lo que haya encima, así que un plato es una cadena de recetas y no una sola. Andar, recoger, cocinar y servir es de LOS. `lnPlato.cosas` es lo recogido o fabricado: al acabar, lo que quede encima vuelve al almacén con `LOS_Haul`.
- **Platos: datos.** Un plato nuevo se añade en `LN_PlatosLista`; sus ingredientes salen de la receta evolutiva del juego. Las tortitas no: `ReplaceOnCooked` hace que LOS pierda el objeto. El recuento va por partes (`recorrerCajas`), cada veinte segundos, y los platos se revisan una vez por recuento.
- **Recetas por leer.** `Puente.vigilarRecetas(nombre, cual, fin)` admite varias fuentes (obras y cocina), cada una con su descanso.
- **Ocio.** En el juego la rocola (`recreational_01_0/1`) y las recreativas (`_16` a `_27`) son muebles sin función: el sonido, la corriente y el uso los pone `LN_PuenteOcio`. Los géneros están en `LN_Discos` por el principio del identificador; un género de música nuevo necesita su tema en `tools/musica.py` y en `ln_sonidos.txt`. LOS sienta a la gente a ver la tele: nosotros solo elegimos la cinta. El ánimo se acumula y se entrega de punto en punto, porque cada `Morale.bump` avisa a todos.
- **Siempre por caminos.** `LN_PuenteRuta` envuelve `Roads.plan` y pone metatablas en las tablas de la búsqueda (`cells`, `open`, `costs`, `opts`): LOS sigue buscando, pero el campo le cuesta 40, junto al camino 8 y la calle de 1 a 3. Depende de su `KEY = 100000` y `CELL = 3`, y de que solo pregunte `opts.town` en cuatro sitios: míralo si cambia `LOS_Roads.lua`. Los tramos salen de una guía con el camino entero (`Puente.guiar`). A más de 300 casillas la da `LN_Red`, que salta de una zona `Nav` a otra y tarda milisegundos; más cerca, o si la red no llega, el buscador de LOS. **No le pidas a LOS un viaje largo**: para 6000 casillas mira 300000 cuadros, son minutos con el vehículo parado y en silencio. Al mapa del juego le faltan trozos de `Nav` (Riverside entero, el sur de Louisville, entre West Point y Muldraugh): `LN_Red` salta hasta 900 casillas entre dos carreteras cortadas, solo si no hay otra manera. `vistos` recuerda en la sesión los caminos que no están en el mapa.
- **Reparto de tareas.** El «Auto» de Enhanced es `Auto.computeAutoMatrix`: `Puente.equilibrarReparto` lo sustituye por `LN_Reparto`, que es una cuenta sin tocar el juego. Lo fijado a mano (tabla de Enhanced) manda siempre. Con el reparto activado no se dan roles automáticos, porque un rol fija todas las tareas. La fuerza y el estado físico no cuentan como saber hacer algo.
- **Tu personaje al volante.** Conduce `LOS.Drive`, que busca a su conductor en `Bodies.byId`: `LN_PuenteConductor` le presta tu personaje por el `__index` de esa tabla, así que `pairs` no lo ve. Mientras LOS lo lleva, el vehículo figura como remolcado y el juego no lee el teclado; por eso se le cede solo con los mandos sueltos (lo pulsado se quedaría pulsado) y se le quita en cuanto tocas uno. Sin gasolina hay que soltarlo antes de que LOS mande a su conductor a buscar un bidón.
- **Notas del mapa.** `LN_Notas` guarda en `datos().mapa`; no usa las marcas del juego, que son del jugador, piden lápiz y no se podrían corregir solas. Solo se apunta lo que se ve: para el jugador `sq:isCanSee(0)`, para los suyos `LOS.canSee`. Cada tarea va en un instante distinto y la misma persona mira la vuelta entera. Las notas con `de` son de alguien sin contacto: no se enseñan ni cuentan hasta que lo recupera. Las rutas las evitan porque `Puente.celdasCaras` se suma en `ruta.costs`.
- **Ventanas del mapa de LOS.** Sus botones se crean con la función de la clase original (`self, P.onSend`): al derivar de ellas hay que cambiar también `bSend.onclick` o `bGo.onclick`, o la nuestra no se llama nunca.
- **Convoy.** Seguir a otro vehículo lo hace `LOS.Drive` (`d.follow`), que escribe la velocidad en `follow.kmh`. `LN_PuenteConvoy` guarda ese campo en una metatabla y lo corrige al escribirlo, nunca por encima de lo que pide LOS. La fila entera no pasa de 55 casillas: más lejos el juego descarga el terreno y LOS mueve el vehículo de golpe.
- **Bolsas y cajas.** LOS y Enhanced solo usan lo que está suelto en un mueble. Cuando de algo no queda nada suelto, `LN_PuentePaquetes` mira si lo hay dentro de una bolsa o de una caja cerrada
  (`LN_Paquetes` dice qué trae cada una) y manda a alguien a sacar un puñado o a abrirla con la receta del juego. Latas, botiquines y cartones ya los abre Enhanced (`LOSAuto_Unpack`), y munición y semillas, LOS: no los repitas.
- **Desguace.** `LN_PuenteDesguace` deriva su acción de `ISRemoveBurntVehicle`, así que tiempo, gasto y materiales son los del juego. Los autos quemados y chocados siguen con la opción del juego.
  AdminOptions sustituye el menú exterior del vehículo y su «Desmantelar» no hace nada en uno entero: por eso se quita ahí.
- **Orden de las obras.** `Obras.mover(n, antes)`. El muro es de LOS y no está en la lista: su sitio se guarda aparte (`datos().muro`) y `ordenarMuro` envuelve `Walls.mayWork` para que espere a las obras que van delante.
- **Menús.** Toda opción del clic derecho se añade con `LN.UI.Menu`, que exige su icono. `tests/run.py` falla con un `addOption` suelto en `client`.
- **Ventanas.** Toda ventana que se pueda cerrar usa `LN.conEsc(ventana, cerrar)`: Esc la cierra antes de que el juego abra su menú. Lo fijo de la pantalla (pestaña, avisos, botón) no lo lleva.
- **Diseño del panel.** Lo que se puede pulsar va en tarjeta; lo que solo informa, sin ella. Una acción lleva contorno; `principal`, relleno, una por página como mucho; `mal`, icono rojo, si borra algo. Un texto largo pasa a otra fila, nunca se corta.
- **Reunir las cosas.** `LN_PuenteAlcance` amplía `getContainers` solo mientras corre una función de las ventanas de `PIDEN`. Nunca
  de forma global: un «romper todo» de otro mod alcanzaría lo guardado. Una ventana nueva de fabricar es una entrada en esa tabla.
  Los viajes se ponen delante de la acción del juego al envolver `ISTimedActionQueue.add`; `ir` usa `sumar`, la cola sin envolver.
- **Taller.** Un vehículo con uso `taller` no viaja (`Vehiculos.viaja`) y el mecánico de LOS no lo ve. Nuestro `lnTaller` saca la
  pieza y la guarda; ponerla es de LOS. Una pieza tapada por otra en el vehículo que la recibe no se cambia: LOS tampoco lo hace.
- **Buscar sitio.** `LN_PuenteSitios` recuerda qué marcas sirven para cada tipo de objeto y hace que el repaso de LOS descanse también dentro de una caja.
  El sitio elegido tiene que ser el mismo que elegiría LOS: `tests/sitios.lua` compara los dos.
- **Vehículos.** Lo que se hace con un vehículo va en la rueda de la V (`LN_RuedaCoche`), no en el clic derecho.
- **Elegir tarea.** `LN_PuentePlanes` envuelve `Auto.Jobs.step`: Enhanced sigue eligiendo, pero se le da la lista por trozos (`JOB_ORDER`)
  y, mientras solo mira, no empieza nada. Ordenar y desembalar se miran de fondo con una corrutina (`pensarDeFondo`): dentro no puede
  haber un `pcall` entre la corrutina y la pausa, y solo se detiene en `eachSquare` y `Storage.typeOf`. Para saber si falta ordenar
  usa `Puente.faltaOrdenar`, nunca `BaseSort.hasWork` en bucle.
- **Cultivos.** `LN_PuenteCultivos` da a las rutas el coste de las parcelas y surcos (`rodearCultivos`) y dice si una casilla está
  sembrada (`sembrado`). Lo que ponga un vehículo o una obra en el suelo debe preguntarlo.
- **Sacos de dormir.** Extenderlos es de LOS (`Furnish`). `LN_PuenteSacos` solo le alarga `Beds.people` mientras corre su `update`,
  si alguien no tiene plaza: él cuenta como libres la enfermería y la cama del jugador. Uno cada vez, y se vuelve a repartir.
- **Lista de cajas.** `Storage.containers` y `looseBoxes` de LOS se rehacen en cada llamada. Dentro de `Brain.tick` y `Supply.count`
  se recuerdan (`Puente.acelerarPensar`): no cambies los elementos de esas listas, y lo que marque o quite cajas debe pasar por
  `St.mark`, `setPrivate` o `clearMark`, que las invalidan.
- **Trabajo.** Solo se trabaja con la orden `chores`; el rol y «Trabajo automático» no la dan por sí solos.
  La alarma de Enhanced guarda la orden anterior en `losAutoPreRally` y la repone al acabar: quien dé una
  orden nueva llama antes a `Puente.dejarAlarma`. `LucesBase` escribe en `Auto.cfg()` de la partida.
- **Prioridades.** La única tabla es la de Enhanced (`Auto.prioritiesTable`): se lee y se escribe con `LN_PuenteRoles` y no se
  guarda copia. Un rol es una plantilla que la rellena; `Comunidad.rolDe` deduce de la tabla si sigue valiendo. Las órdenes con
  `via = "foco"` son una categoría cada una. Calcular lo automático es caro: `reparto()` lo guarda 1,5 segundos.
- **Árbol.** `Filas.agrupar` da nivel a cada fila; `hondo = true` la mete dentro de la anterior sin él (`Filas.padre`).
- **Refugio.** `losAutoAvoid` y `losAutoRallyRole = "shelter"` hacen que Enhanced no mande a nadie a pelear. La
  orden anterior se guarda en el estado y solo se repone si la actual sigue llevando `lnRefugio`. Quien dé una
  orden nueva pasa por `soltar` (LN_Ordenes), que saca de la alarma y del refugio.
- **Quema.** LOS solo mira `bodySpot`. Con varios puntos se envuelven `Corpses.spot`, `spotNear` y `step`; antes
  de cada `step` se pone la pila lista más cercana y se marcan en `corpseSkip` los cuerpos ya colocados.
- **Vehículos de la base.** `Storage.cars` se sustituye solo mientras `Auto.Trunk` elige cuál vaciar. Si se
  cambia siempre, el menú de LOS deja de ofrecer marcar uno.
- **Microondas.** Se prepara `br.cookJob` y LOS lo termina, pero al limpiar no lo reconoce: por eso lleva
  temporizador. Nada de metal dentro: arde.
- **Comida olvidada.** Si el cocinero se va, Enhanced apaga el microondas y lo crudo se queda dentro.
  `Puente.recogerOlvidado` solo toca los aparatos apuntados en `Records.data().cookLeft`: lo que caliente el
  jugador es suyo. `arreglarServir` evita que lo cocinado acabe en un congelador.
- **Noche.** Solo alumbra la linterna que va en la mano o colgada: Enhanced sustituye `Looks.torch`, y `colgarLinterna` la pone en el cinturón. LOS ve a los zombis igual a
  oscuras y guarda la linterna al vaciar la mochila. `LN_PuenteLuz` envuelve `canSee`, `Storage.needs`,
  `resupplyPicks`, `resupplySource` y `Tidy.kitKind`. Enhanced manda a dos personas contra cualquier zombi de la
  base aunque nadie lo vea: `LN_Luz` pone su `losAutoAvoid` a quien no lleva linterna, con `lnPrudente` como
  marca propia para no quitar el que haya elegido el jugador.
- **Despensa.** Un solo recorrido del almacén cada tres segundos (`mirarTodo`) sirve para la comida, la búsqueda y
  los avisos: no añadas otro. Congelar es el `cookJob.thaw` de LOS al revés: recoge de la nevera y deja en el
  congelador, sin cocina de por medio. Dónde va la comida hecha es la marca `usefirst` de LOS.
- **Mesa.** LOS solo sirve en contenedores: `aLaMesa` cambia `cookJob.dest` por una tabla con `hasRoomFor`, `AddItem` y
  `contains` que pone la comida sobre el mueble. `LOS_Placed` evita que la ordenen; `lnServido` es la hora. Las casillas con
  platos se guardan en `despensa.mesas`: no se recorre la base para buscarlas.
- **Pedidos.** `callarPedidos` tapa `Trade.shortOf` solo mientras corre `Mind.step`; al comerciar cuenta como siempre.
- **Radio.** Todo contacto de LOS y Enhanced pasa por `Radio.companionRadio(id)`: se envuelve para que quien está en la base
  o junto a una mesa de Knox tenga la emisora, en el canal del grupo. No se enciende la emisora sola: hace ruido.
- **Acciones de los avisos.** `accion` son datos simples, porque se guardan con la partida: un lugar, una página, una orden o algo que marcar (`LN_Avisos`).
  Lo que hace cada una está en `LN_Atender`, para la ventana y para el panel. Si un aviso nuevo se puede atender, dale la suya.
- **Sobrantes.** `Puente.contador` marca en `sobran` lo que `Auto.isTrashItem` dará por basura. Cuenta primero lo que está fuera del cubo y en
  orden fijo, o lo que sobra iría y vendría sin fin. Va al cubo; solo se destruye al quemarla. Lo
  marcado como "trapos" no es basura: lo rasga la conducta `lnTrapos`. La receta elige sola la prenda entre las que lleva
  sueltas, así que `llevaOtra` lo impide si tiene otra que se pueda rasgar.
- **Quemar basura.** `lnQuemar`: material, cubo, punto y apartarse. El fuego se prende antes de retirar los objetos, para no perder nada
  si falla. `seQuema` decide qué se destruye: no lo amplíes sin pensar en lo que el jugador guarde en un cubo. Quien espera sin
  acción en cola llama a `Behaviours.waiting`, o LOS lo da por atascado a los 40 segundos.
- **Accesos.** LOS solo apunta que no llegó (`Steps.noReach`, `resupplyAvoid`); `porQueNoLlega` recorre las casillas desde el
  contenedor hasta dar con la puerta cerrada. Es caro: solo tras un fallo, y cada diez minutos con lo que sigue pendiente.
  Tras tres fallos `Puente.apartar` lo deja descansar para todos: se envuelve `Steps.resting` y se oculta a `BaseSort` como si fuera privado.
- **Pesos.** En la capa `life` de LOS los pesos van de 0 a 1. Uno mayor taparía comer y dormir.
- **Camas.** LOS no admite más gente que plazas: para los turnos se escribe en `playerFaction().beds[clave].ids`, y `separar` lo
  deshace si dejan de ser opuestos.
- **Capturas.** `tools/captura.py` no ejecuta las pruebas, así que la escena de `prueba.lua` prepara todo lo que enseña.
- **Almacén.** Enhanced ordena bien (`BaseSort`), pero al guardar equipo o cargas acaba en cualquier contenedor con hueco. Sus tareas
  de equipo son locales: `prepararEquipo` borra `GearBarricade._intervalAdded` antes de OnGameStart para que las registre otra
  vez, ya envueltas. Los filtros de `Storage` solo duran lo que dura esa función: `resupply` de LOS usa las mismas.
  `BaseSort` solo mueve si el destino tiene hueco; por eso `ampliar` va antes de `ordenarYa`.
- **Marcas.** `Storage.markOf` de LOS recorre todas las marcas por cada mueble sin marcar, y su ventana lo hace en cada fotograma.
  `acelerarMarcas` descarta antes las casillas sin marca; `recordando` guarda las respuestas mientras corre una función. Todo lo nuestro
  que recorra muebles va dentro de `Puente.recordando`. No envuelvas ahí `mark`: Enhanced lo envuelve también y perdería su aviso.
  LOS las guarda por casilla y puesto en la pila: `quitarVieja` retira la de un mueble que ya no está, o la caja nueva no se deja marcar.
- **Contenedores del jugador.** `Puente.sigueNuestra(p)` dice si uno que eligió el mod sigue como lo dejó (`puso`). Si no, es del jugador: ni
  se amplía, ni se desmarca, ni se guarda en `puestas`. La clave lleva el puesto en la pila.
- **Repaso del almacén.** `Almacen.repasar` solo lo deja pendiente; `Almacen.avanzar` hace unos 3 ms por fotograma (`Puente.recorrerCajas`).
  Kahlua se usa sin corrutinas: cada tarea es una función `paso(hasta)` que devuelve si acabó. Los resultados se cambian al terminar, no a medias.
- **Maletero.** Enhanced recalcula el destino de cada objeto en cada pensamiento, también de camino; `sinRepetir` lo espacia.
- **Guardias.** La lista de puestos es la de Enhanced (`Auto.guardPosts`), sin copia. El puesto con `assignedId` lo lleva
  Enhanced; los demás los cubre `LN_Guardia` de noche con la orden `keep` y `lnGuardia`, sin tocar `assignedId`, porque
  Enhanced suelta a quien no cuadra con el suyo. LOS acuesta a quien no tenga turno de noche: se envuelve `Sleep.wants`.
- **Horario.** Una letra por hora en `rec.losAutoSchedule`, de Enhanced. `Puente.turno` sale de ahí cuando existe. En las horas
  de dormir, ocio o ejercicio no se encarga nada (`Puente.ocupadoPorHorario`).
- **Avanzado.** No se incrusta la ventana de LOS: dibuja en el mundo, y Enhanced la cambia casi a diario.
- **Misiones.** Una misión es una salida con `zona`, `hora` y `peligro`; `Salidas.alRevisar` aplica la
  conducta en cada repaso. La zona se marca con una capa que deriva de `LOSMapPick`. Para hacer volver a
  alguien, el motivo de `endRun` tiene que estar en el `NO_RESTART` de LOS o saldrá solo al día siguiente.
  Enhanced anula `Mind.quitWhy` (mordedura, sin balas) en toda orden `scavenge` que no venga del trabajo automático, y una `expedition` pasa a serlo al llegar:
  `Puente.debeVolver` lo mira por su cuenta, según `PeligroMision`.
- **Enhanced apagado.** Si LOS cambia de versión y Enhanced no, se apaga solo (`Auto.BASE_UPDATE_DISABLED`): casi todos sus archivos no se cargan y el
  contrato desactiva esas partes. `LN_Dependencias` lo muestra como `apagado`.
- **Coches.** Cerca de ti conduce LOS (`Drive.takeWheel/go`); mientras van sentados su orden es «sígueme» y
  la de verdad espera en `persona.orden`. Al perderse de vista, el coche es una tabla de `Cars.capture` en
  `viaje.datos`; `convoyAway` y `convoyCar` hacen que LOS los mueva deprisa y lo reponga. Un coche está en
  el mundo o guardado, nunca en los dos sitios: cualquier cambio aquí tiene que respetarlo.
- **Permisos de vehículos.** La clave es llave y modelo, lo único que se conserva al guardar un coche y reponerlo.
  `Vehiculos.puede(clave, id, solo)`: `solo` es que elige el mod, y entonces hace falta que esté marcado. El convoy de
  LOS se frena en `seatDoorSpot(v, 0)`: es lo único público que mira antes de tomar un coche.
- **Remolques.** LOS no los contempla: empuja con la masa de un solo coche. El de atrás se guarda al arrancar en
  `viaje.remolque` y pasa a `datos().coches`, la lista de los que esperan sitio, en cuanto el viaje termina de
  cualquier manera (`dejarRemolque`). Toda salida nueva de un viaje tiene que pasar por ahí o se pierde.
- **Piezas.** `Cars.makeCar` crea un coche nuevo; `LN_PuentePiezas` guarda en `coche.ln` lo que LOS no conserva. Sin nadie
  al volante el juego no pone la llave en el contacto (va a la guantera), y `setEngineFeature` rebaja el ruido.
- **Trayecto.** `Drive.go` calcula la ruta entera antes de arrancar: se le pide un tramo de unas 110 casillas hasta una zona `Nav` del mapa y,
  a 50 del final, el siguiente. `Conductor` siempre dice qué espera y por qué se detiene (`Conductor_Espera_*`, `Conductor_Fin_*`): si añades un motivo para no salir, ponle su texto. Si no se mueven, `salirSinConducir` los despide como si se hubieran alejado. LOS mueve a
  todos a 14 casillas por segundo (`TILES_S`, global: no lo cambies); `Puente.adelantar` añade el resto lejos del jugador.
- **Vehículo descargado.** Con la zona descargada ya no sale en `LOS.vehicles()`, pero `permanentlyRemove` sobre el
  objeto lo borra también de la partida. Por eso `enUso` guarda la referencia mientras dura el viaje.
- **Aparcar.** `Cars.spotNear` mira una casilla. Se envuelve `Cars.makeCar`, por donde pasan LOS y nosotros: con `ours` y sin
  `car.key`, elige el sitio `LN_PuenteAparcar`; si devuelve nil, quien llama vuelve a intentarlo.
- **Aftermath.** Opcional, con `LN.CONTRATO_AFTERMATH`. Enhanced puntúa «clean» con 0 si el grupo echa en falta lejía o
  fregona: se quitan de `groupWants` solo mientras decide `Jobs.step`. Buscar la basura es caro: pocas casillas por paso.
- **Carros.** `workshop/Contents/mods/LosNuestrosCarros` es otro mod del mismo artículo: tabla `LNC`, sobre Unified Carts, sin
  nada de Los Nuestros. Su versión va aparte (`mod.info`, `LNC.VERSION` y `LN_Dependencias.lua`). Solo `LN_PuenteCarros` lo toca.
- **Carros ligeros.** Unified Carts los lleva solo en la mano izquierda (`isLight`), pero ese gesto lo dibuja solo para los jugadores: a los supervivientes se les apunta en `bothHands`. Quién lleva un carro lo dice `heldCart`.
- **Carros de los supervivientes.** El carro va en ambas manos o en el suelo, nunca a medias, y el arma, guardada con
  `Looks.putAway`. `Bodies.equip` se envuelve para soltarlo antes de empuñar. Para LOS es un bolso más (`Scavenge.bags`).
  `Movers.claimed` y `Storage.typeOf` evitan que lo guarden en un armario. LOS no usa el correr del juego: el ruido mide velocidad.
- **Regresos.** La orden sigue siendo `chores` (Enhanced mueve a quien está lejos); solo mientras van sentados es
  `follow` con `lnViaje`. Si la orden pierde esa marca, el jugador dio otra: no se repone la anterior.
- **Knox Dominion.** Opcional: `LN_PuenteKnox` responde nil si falta, si le falta una función de
  `LN.CONTRATO_KNOX` o si la partida no usa su comienzo (`FactionWar.on()`). Nada más debe depender de él.
- **Rareza.** `Puente.medirRareza` suma al entrar los pesos de `ProceduralDistributions.list`, mods incluidos.
  Solo afecta a los objetos concretos que se buscan lejos; las categorías traen cosas corrientes.
- **Rendimiento.** La prueba «coste con doce personas» cuenta instrucciones de Lua. Si salta, abarata el
  código; sube el límite solo con una razón. Lo que se dibuja en cada fotograma no crea textos ni recorre mapas.
- **Depuración.** Todo lo que solo sirva para depurar lleva su ajuste en el grupo «Depuracion», apagado por defecto, y apagado no mide ni
  escribe: `LN.info` y `LN.aviso` dependen de `LN.detalla`, y `LN_Medidor`, de `LN.mide`. Solo `LN.error` sale siempre. El medidor cuenta el
  tiempo propio de cada parte, sin repetir lo de dentro, y devuelve a los otros mods sus funciones al apagarse.
- **Estado.** Solo `LN_Estado.lua` toca `ModData`. Un cambio de formato sube `ESQUEMA` y añade su migración.
- **Ajustes.** `LN_Config.lua`, `sandbox-options.txt` y `Sandbox.json` declaran lo mismo. Prioridad:
  partida, sandbox, valor por defecto.

### Tirones: qué corre y cuándo

Un tirón es un fotograma largo, y el contador de FPS no lo enseña. Lo que el mod hace solo se reparte:

- **`LN_Turnos`** es el único que se engancha a `EveryTenMinutes`. Un repaso nuevo se registra con `LN.Turnos.repaso(nombre, fn)` y pasa en su
  fotograma, de uno en uno. Lo que corre seguido va con `LN.Turnos.seguido(nombre, fn, cada)`: comparte tres milisegundos por fotograma con los
  demás. Solo va directo a `OnTick` lo que se ve moverse o responde al jugador (conducir, guías, treguas).
- **Mirar las casillas de la base**: nunca con `eachSquare` propio. Se registra con `Puente.ronda(id, …)` (`LN_PuenteRonda`), que hace una sola
  pasada, fila a fila, para todas las partes, y se lee con `Puente.deRonda(id)`. Da `nil` hasta que se mira: quien pregunta lo trata como «aún no
  se sabe», no como «no hay». Para una pasada suelta, `Puente.recorrerBase` da un paso como los de `Puente.recorrerCajas`.
- **Mirar lo guardado**: `Puente.despensa(jugador)` da la última cuenta, que se hace de fondo; `Puente.contarTambien(nombre, fn)` añade algo que
  contar. Abrir todos los contenedores en el momento son unas décimas de segundo en una base hecha. Lejos de la base vale la última cuenta.
- **En combate**: mientras el jugador apunta, y cinco segundos después, los repasos de `LN_Turnos` esperan (tres minutos como mucho).
- **La radio del jugador** (`Radio.playerRadio`) obliga a LOS a mirar todo lo que lleva, y se pregunta por cada integrante. `LN_PuenteRadio` la
  recuerda medio segundo mientras siga encendida y en su poder. No la busques por otro camino.
- **Nada de `error()` para salir de un bucle ajeno**: en modo debug abre el depurador y detiene la partida, y dentro de una corrutina Kahlua lo
  convierte en un fallo suyo («coroutine changed in pcall»). Una corrutina que ya no vale se deja parada (`LN_PuenteSitios`).
- **El modo debug (`-debug`) falsea las medidas**: el Medidor lo dice en su línea. No compares con sesiones sin él.
- En las pruebas no hay fotogramas, así que al preguntar se mira en el momento; `tests/turnos.lua` prueba el reparto.
- **Dibujar muchas piezas**: `isoToScreenX/Y` es lineal. Se pregunta una vez por eje y se suma (`ejes` en `LN_Fantasmas`); el eje se mide a 64 casillas, porque el juego redondea.
- **El mapa** tarda de 5 a 9 s en abrirse en partidas largas. El Medidor lo nombra («Mapa: abrir, preparar, ajustes, fondo, dibujar, cerrar»); se envuelve en el primer fotograma, tras los demás mods.
- El ajuste **Medidor** apunta cada tirón con lo que corrió en él («Tiron de 120 ms: …»): es lo primero que hay que mirar si el juego se detiene.

## Trampas del juego

- **Nada que no sea ASCII en un literal `.lua`**: el compilador del juego lo daña. Los textos van en
  `Translate/ES/*.json`. En los comentarios sí se puede.
- Lua es Kahlua (5.1 recortado): sin `next`, `io`, `os.execute`, `debug`, `xpcall` ni `load*`. La
  simulación quita todo lo que no está en el juego; la lista sale de `projectzomboid.jar`.
- Un error capturado con `pcall` también se escribe en `console.txt`. Lo que corre a cada instante va
  con `LN.cada`, que se espacia al fallar; lo demás, con `LN.intentar`.
- Al copiar un uso de una función del juego, que sea de una línea activa: hay ejemplos comentados y
  obsoletos, y la simulación de `tests/juego.lua` no conoce las firmas de Java.
- **Un argumento de tipo equivocado a una función con varias firmas** (`DistTo` con un mueble) no solo falla: rompe la llamada
  siguiente de cualquier mod, con `"callFrame" because "a" is null`. Si sale ese error, la causa es la excepción de justo antes.
- `getModStorage()` se pide al cargar el archivo, no después.
- Orden de carga: `shared`, `client` y, al entrar en la partida, `server`. Un archivo de `client` no
  puede usar NeatUI ni `LN.Puente` mientras se carga, solo dentro de funciones.
- `common/` no puede estar vacía.
- El segundo parámetro de `setDataSource` de NeatUI es «rehacer las filas», no «conservar el sitio»: siempre
  `true`. Para volver arriba, `setYScroll(0)`.
- LOS apenas cambia su `modversion`: la versión real es `LastOnesStanding.VERSION`.
- LOS se apaga en multijugador (`LOS.mpOff`); este mod también.
- `Bandits2` es incompatible: LOS usa otro sistema de personajes.

## Versiones

Semántico: MAYOR rompe partidas, MENOR añade, PARCHE corrige. Al cambiarla: `mod.info`,
`LN.VERSION`, `CHANGELOG.md` y etiqueta `vX.Y.Z`. De los mods base se exige un mínimo, nunca un
máximo; al comprobar una versión nueva se sube `probado` en `LN_Dependencias.lua`.

## Hoja de ruta

| Versión | Contenido |
|---|---|
| 0.2.0 | Base del proyecto, panel, órdenes, voz y radio |
| 0.3.0 | Roles reasignables sobre las prioridades de Enhanced (`A.setPriority`) y trato con otros supervivientes |
| 0.4.0 | Conducta ante los zombis, pestaña con el riesgo e iconos de estado |
| 0.5.0 | Búsqueda por categorías, objetos concretos y cantidades |
| 0.6.0 | Base autónoma: asignación, turnos y reservas mínimas |
| 0.7.0 | Misiones de grupo desde el mapa |
| 0.8.0 | Vehículos en las misiones. Empieza con una prueba técnica |
| 0.9.0 | Integración opcional con Knox Dominion |
| 1.0.0 | Equilibrio, rendimiento, guía en el juego y ficha del Workshop |
| 1.1.0 | Quién trabaja y por qué no, luces, alarma, cocina y vehículos de la base |
| 1.2.0 | Tabla del equipo, lo primero de cada uno, refugio, puntos de quema, microondas y modo avanzado |
| 1.2.1 | Corrige la ventana de comercio (error de Enhanced) |
| 1.3.0 | Linternas, prudencia a oscuras, comida hecha, microondas vigilado y grupos en las listas |
| 1.4.0 | Guardias de noche, zonas a oscuras, despensa y señalar lo guardado |
| 1.4.1 | Nadie se queda parado mirando a un zombi caído |
| 1.4.2 | Se defienden si los agarran, y aviso de agotamiento |
| 1.5.0 | De quién es cada vehículo y volver a la base en él |
| 1.5.1 | Dice por qué un vehículo no sirve para volver |
| 1.6.0 | Se llevan también lo que el vehículo remolque |
| 1.7.0 | Viajes por tramos, aparcamientos, cerraduras y basura de Aftermath |
| 1.8.0 | Carros de carga para ti y para ellos (mod aparte sobre Unified Carts) |
| 1.8.1 | Corrige el error de la cocina que hacía fallar a otros mods |
| 1.8.2 | Rodea un error de Enhanced al coser |
| 1.9.0 | Cada cosa en su sitio, basura, camas repartidas y qué falta en la base |
| 1.10.0 | Una sola tabla de prioridades, inventario, árbol, ventana plegable y panel rápido translúcido |
| 1.11.0 | Comida servida en la mesa, compostador y medicina pedida por su nombre |
| 1.12.0 | Radio diagnosticada, emisora de la base, avisos con historial, sobrantes y camas compartidas |
| 1.13.0 | Ropa a trapos y por qué no llegan a algo |
| 1.14.0 | Queman la basura cuando el cubo se llena |
| 1.14.1 | Muchas cajas y maleteros llenos ya no frenan el juego |
| 1.14.2 | La primera caja de una pila ya se puede configurar |
| 1.15.0 | No toca lo que configuras, sin vaivenes en la base, y medidor de rendimiento |
| 1.16.0 | Existencias mínimas: fabrican lo que falta o salen a buscarlo |
| 1.17.0 | Formación: qué sabe la comunidad y quién aprende qué |
| 1.18.0 | Ánimo y convivencia |
| 1.19.0 | Obras de la base |
| 1.20.0 | Diplomacia con los grupos vecinos |
| 1.21.0 | Equipo por misión |
| 1.22.0 | Diario de la comunidad |
| 1.23.0 | Mudanza a otra base |
| 1.24.0 | Relevo: seguir como uno de los tuyos |
| 1.25.0 | Horario y puestos de guardia unidos a los de Enhanced, linternas colgadas y vigilancia de los mods base |
| 1.26.0 | Reservas unidas y ya configuradas; subpestañas y dos columnas en el panel |
| 1.27.0 | Marcar los lugares, las obras y el muro sobre el escenario |
| 1.28.0 | Ventana flotante de avisos |
| 1.28.1 | Guardias en su puesto y armas cambiadas a su sitio |
| 1.29.0 | Avisos que llevan al sitio, abren la página o dan la orden |
| 1.30.0 | Plano de la base: ver y mover sitios, obras y muro |
| 1.31.0 | Asistente para montar la base en cinco pasos |
| 1.32.0 | Siluetas de lo que está por construir e iconos en los sitios |
| 1.33.0 | Vista libre para gestionar toda la base |
| 1.34.0 | Tu personaje se cuida y hace tareas por su cuenta en la base |
| 1.35.0 | Pisos en la vista libre y arreglo del error de calma |
| 1.36.0 | Órdenes en toda la base, emisora que repite y ánimo a un clic |
| 1.37.0 | Conservas, agua de lluvia y qué falta para usarlas |
| 1.38.0 | Mesa de radio de Knox Dominion en las obras |
| 1.39.0 | Planos: ambientes, casas, torres con escalera y corrales |
| 1.40.0 | Practican en los ratos libres y aprenden lo que piden las obras |
| 1.41.0 | la vista libre se mueve de verdad y tiene botón para llevar al personaje |
| 1.42.0 | cola de obras ajustable y pestaña de obras rehecha |
| 1.43.0 | encargar cualquier estructura desde el menú de construcción del juego |
| 1.44.0 | Generador: gasolina de cualquier bidón, encendido y luz en toda la base |
| 1.45.0 | platos completos paso a paso, recetas de cocina y página Cocina |
| 1.45.1 | misiones que respetan a los heridos y aviso si Enhanced se apaga |
| 1.46.0 | Ocio: rocola que mejora con discos, recreativas, cine y gustos de cada persona |
| 1.47.0 | Tu personaje conduce solo hasta la base con clic derecho en el vehículo |
| 1.48.0 | Conducir siempre por caminos y reparto equilibrado de tareas |
| 1.49.0 | Notas en el mapa, viajes, destino en el mapa, convoy y carencias del grupo |
| 1.49.1 | Conducir solo: viajes largos por la red de carreteras, y dice qué espera |
| 1.49.2 | Encargar obras desde la ventana de Neat Building |
| 1.50.0 | Formación rehecha: se elige quién aprende y hasta qué nivel |
| 1.51.0 | Interfaz rediseñada, orden de las obras, desguace de elevadores y autos, y uso de lo guardado en bolsas y cajas |
| 1.52.0 | Sin tirones: repasos por turnos, una sola ronda por la base y recuentos de fondo |
| 1.53.0 | Huerta: abono, secadero y molino; ejercicio por días, apagado por defecto |
| 1.54.0 | Mudanza con asistente, caja por caja y relevo automático |
| 1.54.1 | El Medidor nombra la conducta que causa cada tirón |
| 1.55.0 | Tu personaje reúne solo lo que necesita; taller para entrenar mecánica y sacar repuestos |
| 1.56.0 | Sacos de dormir y catres para quien no tiene cama |
| 1.56.1 | Menos tirones: LOS no rehace la lista de cajas en cada pregunta |
| 1.57.0 | Sin tirones al elegir tarea y sin pisar el huerto |
| 1.58.0 | 45 planos nuevos con acabados y vista previa, rueda de la V, generador de sobra, hambre y tirones |
| 1.59.0 | Planos de piedra, ladrillo y metal, y el canal de la base en todas las radios |
| 1.60.0 | Attachments UI dice qué falta para montar una pieza de Gunsmith, y la monta |
| 1.61.0 | Mejor puntería contra personas con Gunsmith, opcional |
| 1.61.1 | Menos gasto en combate y sin errores al ordenar la base |
| 1.61.2 | El modo dios aguanta los disparos y las obras cuestan menos de dibujar |
| Después | Otros idiomas |

Para trabajar en la interfaz, usa la skill `pz-neatui`.
