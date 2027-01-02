# Cambios

Formato de [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y versionado semántico.

## 1.61.2 (2027-01-02)

- **Corregido: los disparos de otras personas te mataban con el modo dios encendido.** Last Ones Standing resta la bala y comprueba la muerte en el mismo instante, antes de que el menú de trucos pueda curarte. Ahora, con el modo dios del juego, de Cheat Menu o de Cheat Menu Reborn, esas balas no quitan salud.
- **Las siluetas de las obras cuestan menos.** La cámara se consulta una vez por fotograma y no dos veces por pieza, y las piezas solo se eligen de nuevo si te mueves o algo cambia.
- **La ventana de la base de Last Ones Standing ya no se detiene cada cinco segundos en bases grandes.** Espera más entre repasos según lo que tardó el último; al pulsar algo se actualiza al momento.
- El Medidor nombra lo que tarda el mapa en abrirse, prepararse y dibujarse.

## 1.61.1 (2027-01-02)

- **Menos gasto en combate.** Tu radio se buscaba entre todo lo que llevas una vez por cada integrante, varias veces por segundo. Ahora se busca una vez cada medio segundo para todos. De quien no está contigo ya no se lee el estado para los iconos.
- **Mientras apuntas, los repasos de la base esperan.** Siguen cinco segundos después de la pelea, y nunca esperan más de tres minutos.
- **Corregido: el juego se detenía al ordenar la base.** Si alguien sacaba algo de una caja que se estaba repasando, el mod cortaba el repaso con un error; en modo debug, eso abría el depurador.
- **Corregido: errores de Enhanced al alejarse de golpe de la base.** Ya no intenta ordenar una base que no está cargada.
- La ventana de encuentros pregunta cada tres segundos qué grupos escuchan tu radio, y no en cada refresco.
- El Medidor avisa si el juego está en modo debug, porque va mucho más lento.

## 1.61.0 (2027-01-02)

### Añadido

- «Mejor puntería contra personas», en «Ajustes», «Combate»: con Gunsmith instalado, tu arma recupera el acierto que ese mod le quita, solo en tus tiros contra gente hostil. Los enemigos, tus supervivientes y los tiros a zombis no cambian. Se puede apagar.
- «Acierto que se recupera»: de 10 a 100. Con 100, el arma acierta como en el juego normal; la distancia, moverse, el casco, el clima y el cañón caliente siguen contando.

### Compatibilidad

- Gunsmith: The 1993 Arsenal (28 de diciembre de 2026), opcional.

## 1.60.0 (2027-01-02)

### Añadido

- Con Attachments UI y Gunsmith instalados, la ventana de accesorios dice qué falta para montar o quitar una pieza: superficie de trabajo, herramientas, consumibles, descargar el arma o la pieza que va antes. Lo enumera todo de una vez.
- Si no falta nada, la pieza se monta o se quita desde esa misma ventana. Antes, con armas de Gunsmith, salía «Ahora no se puede» siempre, aunque se cumpliera todo.

### Cambiado

- Se retira un arreglo de la ventana de comercio: Last Ones Standing: Enhanced ya lo corrigió.

### Compatibilidad

- Attachments UI 1.0.11 y Gunsmith: The 1993 Arsenal (28 de diciembre de 2026), opcionales.
- Revisada la última actualización de Last Ones Standing: Enhanced 1.13.0.

## 1.59.0 (2027-01-02)

### Añadido

- **Planos de piedra, ladrillo y metal.** Cinco acabados más en todos los planos con paredes: piedra, ladrillo tosco, ladrillo fino, chapa y metal. Los de piedra y ladrillo piden albañilería y los de metal, soldadura; las puertas, los pisos y los muebles siguen pidiendo carpintería. Lo pueden hacer entre varias personas, cada una con su oficio.
- **Hormigón.** Si no queda mezclado, quien construye toma un saco y un cubo del almacén, lo llena de agua y lo mezcla junto a la obra.
- **Soplete.** Cuando se vacía, quien suelda lo recarga en una bombona de gas guardada, con lo mismo que gasta el juego.
- **Revistas.** Las paredes de metal piden su revista: las salidas la buscan y alguien la lee, como ya pasaba con lo encargado desde el menú del juego.
- **El canal de tu base en todas las radios.** El desplegable de canales de cualquier radio termina con «Mi base» y su canal, para elegirlo y sintonizar sin recordar el número. Siempre es el actual, y lleva el nombre de tu facción si le pusiste uno en Knox Dominion.

### Cambiado

- Un plano dice todos los oficios que pide y cuenta como sabido cuando entre todos los cubren.
- Las salidas buscan también las herramientas, los sacos, el cubo y la bombona que piden los planos.
- Una obra que no avanza porque falta con qué preparar el hormigón o el soplete dice qué falta.

### Corregido

- Al cargar otra partida sin salir del juego, un plano podía usar por un momento lo calculado para la anterior.

### Compatibilidad

- Las partidas y los planos ya encargados siguen igual. Neat Rocco: el canal de la base sale también en su ventana de radio.

## 1.58.0 (2027-01-02)

### Añadido

- **Cuarenta y cinco planos nuevos.** Casas en L, en U, con patio interior, con galería, con balcón y para dos familias; una casona, una torre y una granja; taberna, biblioteca, hospital, barracón y gimnasio; patios con fogata, escenario, mercado y huerto vallado; establos y corrales con techo.
- **Cuatro acabados para cada plano:** rústico, cuidado, fino y de troncos. Cuidado y fino gastan lo mismo que el rústico y piden más carpintería. Se propone el mejor que alguien del grupo sepa hacer.
- **El plano se ve antes de encargarlo.** Al pulsarlo se dibuja en la ventana con los gráficos del juego, por fuera o por dentro de cada planta, y se gira.
- **Mejorar lo construido.** Encargar el mismo plano encima con un acabado mejor cambia las paredes viejas por las nuevas.
- **La comida que queda, en «Qué falta».** Dice cuánta hay de verdad, cuánta está podrida y cuántas plantas crecen en el huerto, con un botón para salir a buscar.
- Ajuste «Un solo generador»: con luz en toda la base, los que sobran se apagan y quedan de reserva. Si el encendido se para, se enciende otro.

### Cambiado

- **Lo de los vehículos pasa a la rueda de la tecla V.** Conducir solo, convoy, de quién es, taller, repuestos y desguace están en «Los Nuestros», dentro de la rueda del juego. Ya no salen en el clic derecho.
- **Desguazar solo pregunta si el vehículo está marcado** como del grupo o de alguien. Si no, se hace al momento.

### Corregido

- **Tirones en la base con cajas muy llenas.** Al ordenar, Last Ones Standing recorría cajas de cientos de objetos sin descansar y comparaba cada uno con todas las marcas de la base. Ahora descansa también dentro de cada caja y cada tipo de objeto se compara una sola vez.
- **Pasaban hambre con la despensa «llena».** La hierba, las semillas, la sal y lo podrido contaban como comida, así que nadie salía a buscar. Ahora solo cuenta lo que alimenta, y con poca comida se sale antes que nada, también quien tiene hambre.
- **El segundo generador.** Knox Dominion ponía uno encendido en tu base aunque ya hubiera otro. Ya no lo hace.
- «Quitar este punto de quema» solo sale encima del punto y en su misma planta. Algo más lejos se ofrece traerlo ahí.

### Compatibilidad

- Las obras y los planos empezados con una versión anterior siguen igual.

## 1.57.0 (2027-01-01)

### Corregido

- **Los tirones de casi un segundo en la base.** Cuando un superviviente en automático buscaba tarea, Enhanced repasaba de una vez todo lo guardado en la base y las 26 tareas posibles, con el juego parado. Ahora se hace por trozos de unos milisegundos, y el repaso de lo guardado cuesta la mitad. Eligen lo mismo que antes y con las mismas prioridades; empezar a ordenar puede tardar unos segundos más.
- **Al conducir solo ya no se pisa el huerto.** La ruta de tu personaje y la de los supervivientes rodea las parcelas que marcaste y cualquier surco, y al volver nadie aparca encima. Solo se cruza si no hay otra forma de llegar.
- Repasar la valla para dibujar lo que falta también se hace por trozos: daba un tirón pequeño cada dos segundos y medio.

### Añadido

- El Medidor nombra en el registro la tarea concreta que causa un tirón, en lugar de «Hacer order».

## 1.56.1 (2027-01-01)

### Corregido

- **Menos trabajo cuando los supervivientes deciden qué hacer.** Last Ones Standing rehacía la lista completa de cajas de la base en cada pregunta, decenas de veces en el mismo fotograma si había mucha gente libre. Ahora se hace una vez por fotograma. También al contar las existencias.
- La pestaña del borde pregunta la situación la mitad de veces cuando no hay nadie cerca.

## 1.56.0 (2027-01-01)

### Añadido

- **Sacos de dormir y catres para quien no tiene cama.** Si faltan plazas en la base, extienden uno de los guardados y se le asigna en el momento. Sirven también los que están dentro de una mochila guardada y los que lleva encima quien no tiene cama. Va con el ajuste «Repartir las camas».

### Corregido

- Last Ones Standing contaba la cama de la enfermería y la tuya como libres, y por eso a veces nadie extendía un saco aunque hubiera gente sin cama.

## 1.55.0 (2027-01-01)

### Añadido

- **Tu personaje reúne solo lo que necesita.** En la base, las ventanas de fabricar, construir y cocinar (las del juego, Neat Crafting, Neat Building y Project Cook) cuentan todos los almacenes, también los que marcaste como tuyos. Al empezar va por lo que falta, vuelve a la mesa y trabaja. Al terminar devuelve las herramientas. Si una obra pide más de lo que puede cargar, hace varios viajes. Se apaga en «Ajustes», «Tu personaje».
- **Taller.** Un vehículo marcado como «Taller» no se usa para viajar y lleva un icono encima. Puedes marcar los que quieras.
- **Entrenar mecánica.** Con Better Auto Mechanics, tu personaje reúne las herramientas, entrena con un vehículo del taller y las guarda. Lo hace por su cuenta o con clic derecho.
- **Los supervivientes ensayan mecánica** con esos vehículos en sus ratos libres, si tienen la meta de aprenderla.
- **Repuestos.** A un vehículo de la base que le falte una pieza, o la tenga muy gastada, se le pone la de uno del taller. Lo hacen ellos, o tú con clic derecho.

### Corregido

- El mecánico del grupo ya no gasta piezas ni tiempo en los vehículos del taller.
- Las tareas de este mod tienen nombre en las ventanas de Last Ones Standing. Antes no salía ninguno y quedaba un fallo en el registro.

## 1.54.1 (2027-01-01)

### Añadido

- **El Medidor dice qué conducta causa cada tirón.** Antes todo lo que piensan los supervivientes salía como un solo bloque («Brain.tick»); ahora se nombra cada conducta de Last Ones Standing («Hacer» y «Pensar»), lo que se gasta en recorrer los almacenes y las dos partes de la luz. Como antes, apagado no mide nada.
- El peor fotograma del minuto se apunta siempre, aunque ya haya muchos tirones apuntados.

### Corregido

- **Error al leer el nombre de una bolsa** usada como almacén: el juego falla si se le pide, y cortaba el repaso de las reservas y el de las existencias.
- Buscar la suciedad de Aftermath ya no pasa de un par de milisegundos por fotograma: tomaba hasta 33 de una vez.

### Compatibilidad

- **Classic Bows** escribía tres líneas de depuración por cada objeto que el juego comparaba con un carcaj, cientos en un fotograma. Responde lo mismo, pero sin escribir.

## 1.54.0 (2027-01-01)

### Añadido

- **Mudanza con asistente.** La página «Mudanza», en «Base», dice qué falta para empezar y trae el botón que lo resuelve: elegir la base nueva, limpiarla de zombis, marcar dónde aparcar, colocar la silueta de cada caja, cada cama, cada colector y el compostador, y tener radio en las dos bases. Las siluetas se colocan una a una o todas de golpe con «Repartir los que faltan». Con todo hecho, los viajes empiezan solos.
- Cargan caja por caja, con lo que tiene dentro, y usan el maletero y los asientos libres. Cada mueble aparece en el sitio que marcaste.
- La base vieja sigue siéndolo hasta que lo esencial está en la nueva. Entonces cambia sola y los viajes continúan hasta vaciarla.
- Quien lleva el huerto y los animales se queda en la base nueva.
- Los animales también se mudan cuando hay un corral terminado en la nueva. El asistente lo pide si tienes animales y deja encargarlo.
- Los muebles que se rompen al levantarlos viajan solo si alguien tiene nivel 3 o más del oficio que piden. Si no, viaja lo de dentro.

### Corregido

- Dejar una mudanza a medias perdía lo que ya estaba cargado y sin entregar. Ahora vuelve a su sitio o se descarga en la base nueva.
- Sin base, la lectura de sus zonas podía fallar.

### Compatibilidad

- Una mudanza empezada con una versión anterior sigue donde estaba: la base nueva ya es la del grupo y continúan trayendo lo que falta.
- El ajuste «Carga por viaje» ahora multiplica lo que de verdad cabe, y vuelve a 1 si tenías el valor de antes.

## 1.53.0 (2027-01-01)

### Añadido

- **Huerta.** La página «Cocina» dice cuántas plantas hay, cuántas siguen sin abonar y si hay con qué. «Qué falta» avisa de lo que impide aprovecharla y lo resuelve: sin abono, lo buscan en las salidas; si cultivas trigo, centeno o cebada, pide el secadero y el molino de mano, sin los que el grano se guarda y nadie lo puede comer. «Elegir sitio» los encarga a la base.
- **Ejercicio por días.** En «Base», «Gente», cada persona tiene sus días de la semana. Al encender uno se añade a su horario una hora de deporte al levantarse, que se puede mover; los demás días esa hora queda libre. También hay planes para todo el grupo.

### Corregido

- Los supervivientes se ponían a entrenar por su cuenta en los ratos libres y llegaban cansados a las tareas. Ahora solo entrena quien lo tiene en su plan o a quien se lo pides. Se puede volver a lo de antes en «Ajustes», Formación.

## 1.52.0 (2027-01-01)

### Corregido

- **Tirones.** Cada diez minutos del juego corrían unos veinte repasos en el mismo fotograma, y varias partes recorrían toda la base de una vez cada 20, 30 o 60 segundos: la cocina, las tomas de agua, la emisora, la lluvia, los bultos del suelo. Ahora esperan en fila, de uno en uno, y la base se mira en una sola pasada para todos, repartida entre fotogramas.
- Abrir la página «Base» detenía el juego cerca de medio segundo: contaba todo lo guardado en ese momento. Ahora se cuenta de fondo y la página enseña la última cuenta. Lo mismo vale para las reservas, las existencias, las obras, las linternas, la gasolina y la comida que se congela.
- Al alejarte de la base ya no parece que falte todo: vale la última cuenta.
- La gasolina de las cajas sin configurar se contaba dos veces.

### Añadido

- El medidor (Ajustes → Sistema, apagado de fábrica) apunta en el registro cada tirón con lo que corría en ese instante: lo de este mod, lo de Last Ones Standing y lo de Enhanced.

## 1.51.0 (2027-01-01)

### Añadido

- **Interfaz rediseñada en todas las páginas.** Lo que se puede pulsar va en tarjeta y lo que solo informa, sin ella. Cada página destaca como mucho una acción, y las que borran algo llevan el icono en rojo.
- Las subpestañas tienen siempre su nombre, los textos largos pasan a otra línea en vez de cortarse y la ayuda del pie usa dos líneas si hace falta. «Gente» y «Obras» ya no comparten icono.
- **Orden de las obras.** Se cambia con las flechas de cada fila o arrastrándola. El muro de la base está en la misma lista: si va detrás de una obra, nadie trabaja en él hasta que le toca.
- **Lo guardado en bolsas y cajas se usa.** Si de algo no queda nada suelto en los muebles, alguien de la base saca un puñado de la bolsa o de la caja de cosecha donde lo haya, o abre una caja de clavos, tornillos, clips, anzuelos, tiritas o depresores. Las cajas cerradas también cuentan como reserva. Se apaga con «Usar lo que hay en bolsas y cajas».
- **Desmontar elevadores de taller** con clic derecho, máscara de soldar y soplete, para sacar metal según tu metalistería.
- **Desguazar autos sin quemar** del mismo modo, con confirmación. Lo guardado dentro queda en el suelo. No se puede con los marcados como del grupo, en marcha, remolcados o con alguien dentro.
- **Esc cierra las ventanas del mod** antes de abrir el menú del juego. La pestaña, los avisos y el botón se quedan.
- Todas las opciones del clic derecho llevan su icono.

### Corregido

- **Carros ligeros de Unified Carts.** Desde su versión 0.93 se llevan con una mano: la tecla de interactuar no los soltaba, el freno en la tierra salía mal y un superviviente podía tomar y dejar el mismo una y otra vez.
- El porcentaje de varios textos (generador, pilas, materiales) escribía una excepción en el registro del juego cada vez que se mostraba.

### Compatibilidad

- Unified Carts 0.93.0 o posterior (probado con 0.95.2) y «Los Nuestros: carros» 1.0.1.
- Con AdminOptions, su opción «Desmantelar vehículo» no hace nada en un auto sin quemar: en esos se quita y queda la nuestra.

## 1.50.0 (2027-01-01)

### Añadido

- **Formación, rehecha.** A la izquierda, las habilidades en tres grupos: lo que falta en el grupo, lo que se está aprendiendo y las demás. A la derecha, quién puede aprender la elegida.
- Cada persona tiene su nombre, en qué está, su nivel en diez cuadros y su botón. Se ve a quién se recomienda y por qué, quién ya aprende otra cosa y quién es menor.
- Un cuadro de la escala fija hasta qué nivel aprende, sin ir de uno en uno.
- Al entrar se ve todo lo que se está aprendiendo, para revisarlo o quitarlo.

### Corregido

- El botón «Que aprenda» no dejaba claro quién iba a aprender. Ahora se elige a la persona, y el pie lo confirma con su nombre.
- El resumen contaba como «con una sola persona» habilidades que no sabía nadie.
- «Sastrería» salía con signos raros con el juego en español de Argentina: el texto del juego viene sin tildes.

## 1.49.2 (2027-01-01)

### Corregido

- **Encargar desde la ventana de construcción con Neat Building.** Ese mod sustituye la ventana del juego y «Encargar a la base» no aparecía. Ahora el botón está bajo los materiales de la estructura elegida.
- En la base, el doble clic en algo que no puedes construir saca el fantasma que lo pone en la cola de obras. Con los materiales, o lejos de la base, hace lo de siempre.

## 1.49.1 (2027-01-01)

### Corregido

- **Conducir solo no arrancaba, o se detenía a mitad, en los viajes largos.** El camino se buscaba cuadro a cuadro. En un viaje de 6000 casillas la búsqueda se cortaba antes de acabar y el vehículo se quedaba quieto sin decir nada. Ahora el camino se busca por la red de carreteras del mapa y sale casi al instante. Vale también para los supervivientes que vuelven en vehículo.
- Si el vehículo se queda parado, vuelve a empezar solo, hasta tres veces desde la última vez que avanzó.
- Elegir un destino lejano en el mapa enseña la ruta al momento.

### Añadido

- Tu personaje dice qué está esperando para salir: que sueltes los mandos, que termine lo que hace, que suba alguien o que encuentre el camino.
- Cuando deja de conducir dice por qué, en un aviso y en «Viajes».
- Si no conoce un camino, lo dice en lugar de salir a ciegas. Al mapa del juego le faltan carreteras en algunas zonas, como Riverside.

### Compatibilidad

- Revisado Last Ones Standing: Enhanced del 1 de enero. Sin cambios necesarios.

## 1.49.0 (2026-12-31)

### Añadido
- **Notas en el mapa.** Lo que tú y los tuyos ven fuera de la base se anota solo: grupos de zombis, hordas, gente hostil, bases ajenas, caminos cortados, atascos y dónde cayó alguien. Se ven en el mapa, en el minimapa y en «Misiones», «En el mapa».
- Las notas se corrigen solas: se borran al ver el sitio despejado y caducan con los días. Quien no tiene voz ni radio lo cuenta al recuperar el contacto.
- Las rutas evitan lo anotado si hay otro camino, y las misiones avisan si la zona contiene algo peligroso.
- **Conducir solo a un punto del mapa**, con la ruta a la vista antes de salir. En marcha se puede cambiar el destino.
- **Convoy.** «Que me sigan en otro vehículo», con clic derecho en el tuyo. Van en fila y con más hueco cuanto más rápido, y avisa si alguien se queda atrás o se pierde.
- **Registro de viajes**, en «Misiones»: ruta, atascos, paradas y lo recorrido fuera del camino. Se puede apagar.
- **Lo que le falta al grupo**, en «Formación»: qué no sabe hacer nadie, qué sabe solo una persona y a quién enseñar, con un botón. Avisa si falta algo vital.
- En la tabla de «Equipo», al pasar el ratón se explica por qué alguien tiene ese nivel en una tarea.

### Corregido
- Al marcar la zona de una misión, el botón de enviar podía usar la función de LOS, que manda a una sola persona, en lugar de al grupo elegido.

## 1.48.0 (2026-12-31)

### Añadido
- **Siempre por caminos.** Tu personaje y tus supervivientes conducen por carretera o por caminos de ripio. Solo salen para rodear un obstáculo, y al salir o al llegar si no hay camino hasta allí. Se puede desactivar en Ajustes.
- Mientras vas en un vehículo se recuerdan los caminos por los que pasas, aunque no figuren en el mapa, para volver por ellos.
- **Reparto equilibrado de tareas.** Lo que está en automático se reparte entre todos: cada tarea tiene un encargado, nadie carga con más de dos en primer lugar y quien está fuera no cuenta hasta que vuelve. Lo fijado a mano no se toca. Se puede desactivar en Ajustes.

### Cambiado
- Quien vuelve a la base deja el vehículo en un aparcamiento marcado o en la calle más cercana, y no en mitad del terreno.
- Con el reparto equilibrado, a quien se une ya no se le fija un rol: se le tiene en cuenta en el reparto.

### Corregido
- Al volver conduciendo se cortaba por el pasto teniendo un camino al lado.
- Los electricistas y soldadores no contaban para la energía, y ser fuerte contaba como saber de madera.
- Las carreteras en diagonal no se tenían en cuenta al elegir por dónde ir.

## 1.47.0 (2026-12-31)

### Añadido
- **Conducir solo hasta la base.** Clic derecho en un vehículo y tu personaje va hasta él, sube, espera a quienes te siguen y conduce hasta un aparcamiento marcado o la carretera más cercana a la base.
- Cualquier tecla de conducir te devuelve el control al momento. También puedes pararlo con clic derecho.
- Si no puede, la opción dice por qué: sin llave, sin gasolina para llegar, con otro vehículo enganchado, volcado u ocupado.
- Ajuste «Velocidad al conducir solo», en «Tu personaje».

## 1.46.0 (2026-12-31)

### Añadido
- **Rocola.** Puesta en la base y con corriente, se deja sonando y levanta despacio el ánimo de quien la oye, según sus gustos. La enciende cualquiera de los tuyos o tú, con el botón derecho.
- **La rocola mejora con discos.** Con 2, 5, 9 y 14 CD de música distintos sube hasta el nivel 5: anima más, llega a un ánimo más alto y va cambiando de género. Los supervivientes meten los del almacén; los audiolibros y sermones no cuentan.
- Se calla sola de noche, sin corriente o con alarma, y vuelve después. Tiene tres volúmenes: más alto llega a más gente y a más zombis.
- **Recreativas y pinball.** Se pueden jugar, de uno en uno, con récords por máquina. Cada partida del mismo día anima menos.
- **Cine.** En los ratos libres ponen películas del género que les gusta. Los vídeos que enseñan algo se dejan para aprender. Al acabar guardan la cinta y apagan la tele.
- **CD en un reproductor** cuando no hay rocola.
- **Gustos.** Cada persona tiene dos músicas y dos clases de película favoritas y una que no soporta. Están en «Comunidad», «Ocio», donde también eliges los tuyos.
- Tu personaje se distrae solo si está aburrido, y prefiere las películas que le gustan.
- «Ocio» en Búsqueda, para pedir CD y vídeos en las salidas.
- Siete ajustes nuevos, en «Ánimo» y «Tu personaje».

### Corregido
- **Error diario de Knox Dominion.** Desde la 42.23 el juego necesita una opción que ese mod no declara y fallaba al dar la experiencia de Reputación. Ahora la declaramos nosotros.
- Tres textos de opciones con un signo de porcentaje dejaban avisos en el registro del juego.

## 1.45.1 (2026-12-31)

### Corregido
- **Heridos que no volvían de una misión.** Enhanced ya no deja volver a quien recibe una mordedura o se queda sin balas en una salida ordenada por ti. En las misiones eso anulaba el ajuste «Misiones: ante el peligro» para quien venía de seguirte. Ahora vuelve a cumplirse: «Volver todos», «Volver heridos» o «Aguantar». Quien se queda sin balas pero lleva un arma de mano sigue.
- Lo mismo para quien sale solo a por las reservas de la base.

### Añadido
- **Aviso si Enhanced se apaga solo.** Desde el 31 de diciembre se desactiva cuando Last Ones Standing cambia de versión y él aún no. El aviso y Ajustes dicen qué ha pasado, en lugar de una lista de funciones que faltan.

### Mods base
- Revisado Enhanced del 31 de diciembre. La comida pasada pero comestible ya no cuenta como basura, buscan antes un arma de fuego en el almacén y no tocan los armarios de otras facciones de Knox Dominion. Nada de eso se cruza con lo nuestro.

## 1.45.0 (2026-12-30)

- **Platos completos.** Quien cocina prepara estofados, sopas, salteados, asados, pasta, arroz, pizza, tartas, repostería, omelettes, avena, bocadillos y ensaladas con todos sus pasos: recipiente, agua, masa, ingredientes, fuego y mesa. Antes, casi todo era comida suelta calentada.
- Junta los ingredientes de toda la base: primero lo que va a caducar, variados y con especias. Lo que no caduca solo se usa para llegar al mínimo.
- Abre latas si faltan ingredientes, y con el agua cortada usa botellas guardadas sin tocar un litro por persona.
- **Recetas.** Quien mejor cocina lee las revistas de cocina de la base; las que faltan se buscan en las salidas, y las que tú conoces las explicas al estar allí.
- **Página «Cocina»** en «Base»: cada plato, qué le falta y un botón para encargarlo.
- Una barbacoa dentro de casa ya no figura como cocina lista: nadie la enciende bajo techo, y ahora se explica.
- Que no haya revistas de un tema ya no retrasa las de otro.
- Ajustes nuevos en «Comida»: preparar platos completos, ingredientes por plato y aprender recetas.

## 1.44.0 (2026-12-30)

### Corregido
- **Nadie llenaba el generador.** Last Ones Standing solo busca gasolina en contenedores marcados. Ahora toman también los bidones del suelo de la base y de cajas sin marcar y, si lo activas, de los maleteros de los vehículos aparcados dentro.
- **Nadie lo volvía a encender.** Si se paró por falta de gasolina y ya está conectado, lo enciende cualquiera de la base. Conectarlo y repararlo sigue pidiendo saber de electricidad.

### Añadido
- **Luz en toda la base.** Con el generador de la base encendido, la corriente llega a todas sus casillas y plantas. Lo que queda lejos también gasta gasolina. Los generadores de fuera de la base no cambian.
- Filas del generador en «Qué falta»: cuánta gasolina tiene, si está encendido y cuántos litros hay al alcance. Avisa si se queda sin nada.
- Tres ajustes en «Base»: luz en toda la base, de dónde toman la gasolina y encender al llenarlo.
- Tu personaje, cuando actúa por su cuenta, también usa los bidones del suelo.

## 1.43.0 (2026-12-30)

### Añadido
- **Encargar desde el menú de construcción del juego.** Con cualquier estructura elegida, «Encargar a la base» muestra su fantasma y, al colocarlo, la pone en la cola de obras. No hacen falta el plano ni los materiales. El doble clic hace lo mismo cuando no puedes construirla tú.
- La base lleva los materiales, toma las herramientas que pida la receta y devuelve lo que sobre del soplete, las varillas o el alambre.
- **Planos.** Si nadie conoce el de una obra, quien más sabe del oficio lee la revista que lo enseña; si no hay, la suman a lo que buscan las salidas. Los que tú conoces los explicas al estar en la base.
- Estado «falta el plano» en la cola, con la revista que hace falta, y las herramientas de cada obra con lo que hay en el almacén.
- Dos ajustes en «Obras y mudanza»: encargar desde el menú y aprender los planos que faltan.

### Cambiado
- Las obras de cuatro caras se pueden orientar hacia las cuatro.
- Una pared, el suelo y un mueble se pueden encargar en la misma casilla.

## 1.42.0 (2026-12-30)

### Corregido
- **La cola de obras se llenaba sin decirlo.** El tope era fijo, 12. Ahora es 30 y se ajusta entre 5 y 60.
- Con la cola llena lo dicen el panel, el menú del suelo y el cursor, antes de marcar nada.
- El motivo por el que no se puede poner algo sale también junto al ratón, no solo en el cartel de arriba.

### Cambiado
- **«Obras y mudanza», rehecha.** A la izquierda, la cola con el estado de cada obra y cuántas caben; a la derecha, lo de la elegida, con lo que falta primero y las acciones en una fila. El muro y la mudanza se eligen igual.
- Las obras repetidas llevan número y se puede poner una la primera de la cola.
- **Elegir qué construir.** Grupos a la izquierda y sus obras a la derecha, sin plegar ni desplegar. Al pulsar una se ve todo lo que pide.

## 1.41.0 (2026-12-30)

### Corregido
- **La vista libre no se movía.** El juego centra la cámara en el personaje al empezar cada dibujo, después de nuestro cambio. Ahora se mueve en cualquier piso, en marcha y en pausa.
- Si algo impide mover la cámara, tu personaje recupera sus teclas y se avisa. Antes se quedaba clavado.

### Añadido
- **Cámara o personaje.** Un botón de la barra cambia lo que mueven las teclas sin cerrar la vista. Con la cámara quieta, sigue a tu personaje.
- **Sin caídas.** Al recuperar el control con una tecla de andar pulsada, tu personaje espera a que la sueltes.

## 1.40.0 (2026-12-30)

### Añadido
- **Practican.** Quien quiere aprender carpintería, costura, primeros auxilios, electricidad, metalurgia o mecánica ensaya en sus ratos libres, dos veces al día, con material que sobre. No toca lo que esperan las obras ni lo último que queda.
- **Aprenden lo que hace falta.** Si nadie sabe hacer una obra encargada, la persona que más cerca está se pone la meta sola y se avisa.
- Tres ajustes en «Formación»: practicar, cuánto se avanza y aprender lo que pidan las obras.

### Cambiado
- Los ajustes de formación, ánimo, diario y relevo pasan a la subpestaña «Comunidad».

## 1.39.0 (2026-12-30)

### Añadido
- **Planos.** El catálogo de obras tiene conjuntos completos: suelo, cobertizo, caseta y torre con escalera y terraza; dormitorios, enfermería, comedor, taller y almacén con sus muebles; casas de una y dos plantas, y corrales para aves, cerdos, ovejas y vacas.
- **Se construyen entre varios.** Hasta tres personas a la vez, ajustable de una a seis, cada una con su pieza y por fases. La página de obras muestra el avance.
- **Sirven para ampliar.** Aprovechan el suelo y las paredes que ya haya, también sobre una terraza. Se ven enteros antes de ponerlos y se giran.
- **Corrales listos.** Al terminar quedan marcados como zona de animales.

### Cambiado
- El catálogo de obras y el menú del suelo van por grupos plegables.

### Corregido
- Quien cargaba material para una obra y no encontraba el siguiente lo abandonaba; ahora lo entrega.

## 1.38.0 (2026-12-30)

### Añadido
- **Mesa de radio de Knox Dominion.** Está en el catálogo de obras cuando la partida usa ese mod. Sirve cualquier radio del almacén, tiene que ir dentro de un edificio y avisa si la región ya tiene mesa o dueño. Al terminarla solo queda reclamar la región.

### Corregido
- Una obra que ocupa varias casillas comprueba todas, no solo la primera, y no se superpone a otra pendiente.

## 1.37.0 (2026-12-30)

### Añadido
- **Comen lo que hay en conserva.** Con hambre sacan del almacén latas, tarros, miel y salsas, y buscan un abrelatas o un cuchillo, aunque lo lleve otra persona de la base. Antes solo podía abrirlas quien ya llevaba con qué.
- **Agua de lluvia.** Con el agua cortada recogen la de los baldes y ollas puestos fuera, la hierven y la guardan. Sin recolectores, sacan ellos mismos los recipientes vacíos del almacén.
- **Más avisos en «Qué falta en la base».** Latas sin nada para abrirlas, agua de lluvia sin hervir y ningún recipiente recogiendo la lluvia.

### Cambiado
- Los ajustes de comida y los de obras y mudanza tienen su propia subpestaña, para que ninguna página obligue a desplazarse.

## 1.36.0 (2026-12-30)

### Añadido
- **Órdenes en toda la base.** Dentro de sus límites reciben tus órdenes sin acercarte y sin radio, también las de Last Ones Standing y Enhanced. Fuera sigue haciendo falta la voz o la radio. Solo hay que estar al lado para dar algo en mano o registrar juntos un edificio.
- **La emisora de la base repite la señal.** Con una radio de aficionado o militar encendida, los walkies del mismo canal llegan a cualquier distancia. Donde hay corriente no gasta ni necesita pila, y se enciende desde la página de la radio.
- **Lo que ayuda, a un clic.** En «Ánimo», la fila «Qué ayuda» lleva su botón: das el día libre ahí mismo, también si estás lejos y esa persona trabaja en la base.

## 1.35.0 (2026-12-30)

### Añadido
- **Cambia de piso en la vista libre** con Re Pág y Av Pág o con las flechas de su barra. Se ven muebles y paredes de otro piso, y un icono señala dónde está tu personaje. Lo que pongas queda en el piso que miras.
- También se ve dentro de otros edificios de la base sin acercarte.
- **Grifos del piso de abajo.** Desde un piso alto se marca dónde un recolector llega a lavabos, duchas y lavadoras. Al poner una obra de agua, el cartel dice a qué se puede conectar. Se apaga en «Ajustes», «Escenario».

### Corregido
- Un error que se repetía en cada repaso del grupo. Impedía fabricar lo que faltaba, dar clases y conceder días libres.
- Con CheatMenu Reborn activado, tu personaje caminaba a la vez que la vista libre.

### Interno
- `ln.py contrato` avisa si a una función de otro mod se le dan argumentos de menos.

## 1.34.0 (2026-12-30)

### Añadido
- **Tu personaje actúa por su cuenta en la base.** Se cura, bebe, come, descansa y duerme sin que se lo pidas, para que gestiones la base mientras sigue con su vida.
- **También hace deberes:** llena botellas y el generador, cambia las pilas de su linterna y de las radios, recoge lo suelto, se lava, ve vídeos y lee.
- Empieza al abrir la vista libre o tras 30 segundos sin tocar nada. Lo que tú le mandes va siempre primero; al moverlo o si hay peligro lo deja todo.
- La barra de la vista libre dice qué hace, con un botón para que deje eso y otro para apagar la autonomía.
- Lo que toma del almacén vuelve a su contenedor. No toca lo privado, lo favorito ni lo que colocaste a mano.
- Doce ajustes nuevos en «Ajustes», «Escenario»: cuándo actúa, cuánto espera y cada tarea por separado.

## 1.33.0 (2026-12-30)

### Añadido
- Vista libre: la tecla Inicio separa la vista de tu personaje para recorrer y gestionar toda la base, en marcha o en pausa. Se mueve con
  las teclas de andar, las flechas o arrastrando con el botón central. La rueda sigue acercando y alejando.
- Se abre sola al poner un puesto, una obra, el muro o una zona, también con las herramientas de Last Ones Standing y Enhanced: ya no
  hace falta llevar al personaje hasta donde se vea el sitio.
- Vuelve al personaje con Esc, con su botón o sola si te persiguen o te hieren.
- En «Plano», un botón lleva la vista al sitio elegido.
- Ajustes en «Escenario»: abrirla al marcar, volver si hay peligro, velocidad y mover con los bordes de la pantalla (apagado).

### Límites
- Se ve la planta en la que está tu personaje y lo que el juego tiene cargado a su alrededor. Desde fuera de una casa se ve su tejado.
- No funciona con Viewpoint en 3D.

## 1.32.0 (2026-12-30)

### Añadido
- Lo que está por construir se ve en su sitio: la silueta de cada obra y de cada tramo del muro, con sus puertas, hasta que se termina.
  Azul si espera, verde si va en marcha y roja si algo estorba.
- Un icono sobre cada puesto de guardia, aparcamiento, mesa, punto de quema, refugio y punto de descarga. Con el ratón encima dice cuál
  es; los de guardia señalan hacia dónde miran, y los de obra, cuántos materiales hay ya.
- Subpestaña «Escenario» en «Ajustes»: siluetas sí o no, e iconos siempre, solo al gestionar la base o nunca.

## 1.31.0 (2026-12-30)

### Añadido
- Asistente para montar la base en cinco pasos: la casa, el almacén, las camas, la defensa y la gente. Dice qué está hecho y qué
  falta, y se abre por el primer paso pendiente. Mientras no haya base aparece al pulsar «Base»; también se llega desde «Ayuda».
- La base se elige con un clic en el edificio, sobre el escenario, y se le pueden sumar zonas como el patio. Antes solo se podía
  con el menú de Last Ones Standing.
- El almacén del grupo se elige con un clic en el mueble. Avisa si no vale: una cocina, una nevera, un cubo de basura o algo de fuera de la base.
- Un botón pone a todo el grupo a trabajar en la base y arranca el reparto automático; otro reparte las camas.
- Si ya hay alguien en el grupo y no hay base, un aviso lo recuerda una sola vez.
- Ajuste «Asistente de la base», en «Interfaz», encendido.

### Cambiado
- «Primeros pasos», en «Ayuda», lleva al asistente en vez de mandar al menú de otro mod.

## 1.30.0 (2026-12-30)

### Añadido
- «Base», «Plano»: la casa vista desde arriba, con sus paredes, puertas y ventanas, y encima los puestos de guardia, aparcamientos,
  mesas, puntos de quema, refugio, obras, muro y gente. Tiene plantas, se acerca con la rueda y se mueve arrastrando.
- Arrastra algo para cambiarlo de sitio: se ve si ahí se puede y, si no, por qué. Un puesto conserva su nombre, su horario y a
  quien tenga asignado; una obra, lo que ya le hayan llevado.
- Arrastra un lado del muro para cambiar su tamaño. Se conservan las puertas que sigan en él.
- Desde el plano también se pone, se gira, se señala y se quita.

### Cambiado
- Las subpestañas de «Base» vuelven a caber con su nombre.

## 1.29.0 (2026-12-30)

### Añadido
- Los avisos que se pueden atender llevan una flecha. Al pasar por encima sale su botón: señala el sitio, abre la página del
  panel que toca, manda descansar a quien está agotado o te deja marcar la cama o el punto de quema que falta.
- Los mismos botones en «Base», «Últimos avisos» del panel.
- Ajuste «Botones en los avisos», por si prefieres la ventana solo para leer.

El resto de la ventana sigue sin recibir clics, y los botones no salen mientras apuntas o construyes.

## 1.28.1 (2026-12-30)

### Corregido
- Quien está en un puesto de guardia ya no lo deja para ir a comer a la mesa, salvo que el hambre apriete.
- El arma que alguien cambia al ponerse un conjunto ya no puede acabar en una nevera ni en un contenedor de otra cosa.

### Cambiado
- Revisada la versión de Enhanced del 30/12/2026: compatible.

## 1.28.0 (2026-12-30)

### Añadido
- Ventana flotante de avisos, translúcida y siempre a la vista. El ratón la atraviesa: no estorba para apuntar ni construir.
  Al pasar por encima sale una barra para moverla, fijarla, ocultarla o abrir sus ajustes. Recuerda su sitio.
- Los avisos llevan icono según el tema, cuánto hace que ocurrieron y resaltan los recientes y los urgentes.
- También entran las llegadas, marchas, bajas y desapariciones del grupo.
- Subpestaña «Avisos» en «Ajustes»: fondo, ancho, cuántos se ven, cuándo se quitan, fijarla y qué sale sobre el personaje.
- Ajuste de depuración, apagado, para ver en la ventana los errores del mod.

### Cambiado
- Con la ventana activa, sobre el personaje solo sale lo urgente.
- Leer los ajustes cuesta menos: la consulta del estado del grupo baja alrededor de un 20 %.

## 1.27.0 (2026-12-30)

### Añadido
- Marcar en el escenario: puestos de guardia, aparcamientos, mesas, puntos de quema, refugio, obras, muro, puertas, edificio
  de la mudanza y punto de descarga se ponen con un clic en el suelo. La casilla sale en verde o en rojo, con el motivo.
- Mientras se marca se ve lo que ya hay de ese tipo y, en las guardias, hacia dónde mira cada puesto.
- Vista previa de cada obra, que se gira con R o arrastrando antes de ponerla.
- El muro se traza de esquina a esquina, se amplía, se le ponen puertas y se empieza o se detiene desde «Obras y mudanza».

### Cambiado
- Desaparecen «Añadir donde estoy», «Aquí» y «Descargar donde estoy»: ahora es «Marcar» y no hace falta estar en el sitio.
- La mudanza puede elegir el edificio sin entrar en él.
- «Construir», en el clic derecho, enseña cómo quedará antes de ponerlo.

## 1.26.0 (2026-12-30)

### Añadido
- Subpestañas en todas las páginas del panel y dos columnas en las que no muestran a la gente: casi nada obliga a desplazarse.
- Reservas ya configuradas: cantidades recomendadas según cuántos sean. Ajuste «Reservas recomendadas» y botón para volver a ellas.

### Cambiado
- «Reservas mínimas» y «Existencias mínimas» son una sola lista: cada tipo con su cantidad y, dentro, los objetos concretos.
  Antes de esta versión hacían casi lo mismo en dos sitios. Lo que tenías configurado se conserva.
- En «Comunidad», la lista queda a la izquierda y lo que abres, a la derecha.
- La página de la base solo calcula la subpestaña que se ve.
- El horario elige qué pintar en una fila de botones, en lugar de seis filas.

## 1.25.0 (2026-12-30)

### Añadido
- Sección «Horario» en «Base»: 24 casillas por persona, sobre la misma tabla que la pestaña nueva de Enhanced.
  Salidas, clases, guardias y camas respetan lo que toca a cada hora.
- Quien no puede más de sueño y está en la base se va a dormir. Ajuste «Que descansen solos».
- `tools/ln.py novedades`: qué cambió en los mods base desde la última revisión y qué arreglos nuestros sobran.

### Cambiado
- Los puestos de guardia son los de Enhanced: los que tenías pasan a su lista y hay una sola.
- Los avisos de agotamiento salen juntos en una frase, y no se avisa de quien trabaja en la base.

### Corregido
- Las linternas vuelven a alumbrar: Enhanced solo enciende las que van en la mano o colgadas, y ahora se cuelgan.
- Enhanced ya no guarda cosas en los vehículos aparcados en la base que no marcaste para ello.

### Retirado
- Dos arreglos de Enhanced que ya no hacen falta: la rueda de hablar y la costura.

## 1.24.0 (2026-12-29)

La muerte no acaba la partida. Probado con simulaciones; falta comprobarlo dentro del juego: la primera vez, con una copia de la partida.

- **Relevo**: al morir, encima de los botones del juego sale «Seguir como uno de los tuyos». Eliges a alguien del grupo y continúas donde esté esa
  persona, con su aspecto, su ropa, lo que lleva, sus habilidades y sus heridas.
- **Conservas** el grupo, la base, la confianza de todos y la relación con los vecinos. Tu cuerpo queda donde caíste, con tus cosas.
- **El diario** recuerda a quien fuiste y apunta quién tomó el relevo.
- Si prefieres crear un personaje nuevo, los botones de siempre siguen ahí. Se desactiva en «Ajustes», «Relevo». Con mando no aparece.
- **Ayuda** tiene temas nuevos: la comunidad, mudarse de base y qué hacer si mueres.

## 1.23.0 (2026-12-29)

Cambiar de base sin dejar nada atrás. Probado con simulaciones; falta comprobarlo dentro del juego: la primera vez, haz antes una copia de la partida.

- **Mudanza**, en la página Base. Primero la preparas: cuentan los muebles, lo que hay en cada uno y lo que está en el suelo. Después eliges la base
  nueva, en el mapa o entrando en el edificio, y la anterior deja de serlo.
- **Van y vienen solos** con los vehículos marcados para el grupo, dentro del horario de salidas y mientras estés en la base nueva. Eliges
  cuántas personas van en cada uno, cuánto cargan por viaje y si traen los muebles o solo el contenido.
- **Descargan** alrededor del punto que digas. Cada mueble llega con lo que tenía dentro y con sus marcas de almacén. Lo demás va a su sitio, si lo hay.
- **Sabes cómo va**: qué falta por traer, viajes hechos y en camino, y por qué no sale nadie. Se puede pausar o dar por terminada.
- **No se trae**: puertas, ventanas, adornos de pared, sanitarios, animales, cuerpos ni mapas con anotaciones. Los vehículos que queden allí hay que traerlos aparte.
- Si alguien mueve cosas en la base anterior justo antes de irte, alguna podría repetirse o faltar: la cuenta se renueva cada media hora de juego.
- Los colectores de lluvia y otros recipientes de obra llegan vacíos.

## 1.22.0 (2026-12-29)

La comunidad tiene memoria. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Diario**, en la página Comunidad: quién llega y quién se marcha, misiones, obras terminadas, peligros en la base, cambios con los grupos
  vecinos y muertes, cada cosa con su fecha.
- **Quienes siguen**: cuántos días llevan contigo, cuántos zombis han abatido y con qué arma.
- **Los que cayeron**: cuándo, cómo y dónde, con un botón que señala el sitio. Si alguien no da señales, el diario solo dice que no hay noticias.
- Empieza a contar al instalar esta versión: lo anterior no se puede recuperar. Se desactiva en «Ajustes», «Diario».

## 1.21.0 (2026-12-29)

Cada uno sale con lo que toca. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Equipo por ocasión**, en la página Comunidad: para saqueo, combate y noche eliges qué ropa y armas lleva cada persona y qué objetos toman
  todos, como dos vendas y una linterna. «En la base» es lo que se vuelven a poner al regresar.
- **Se preparan solos**: antes de una misión, de una salida de la base o de una guardia, quien esté en la base toma lo que le falta del almacén y
  se cambia. Salen cuando todos terminan, o a los 90 segundos como estén.
- **Al volver** dejan en el almacén lo que no usaron.
- **En Misiones** eliges con qué equipo salen; en automático, de noche usan el de la noche.
- La ropa se guarda en los conjuntos de Enhanced, así que también se ve y se cambia desde su inventario. La mochila no se toca. Se desactiva en
  «Ajustes», «Equipo de las salidas».

## 1.20.0 (2026-12-29)

Los grupos que conoces, en un solo sitio, y lo que esperan de ti. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Grupos vecinos**, en la página Comunidad: relación, dónde viven, qué necesitan, qué encargos suyos aceptaste y si te pagan tributo.
- **Contestar desde el panel**: tributos, peticiones de apoyo en una guerra y compensaciones por una muerte, con las horas que quedan y lo que
  trae cada respuesta.
- **Hablarles por radio**: pedir una tregua, preguntar qué necesitan o dónde viven, llamar a alguien para comerciar, pedir ayuda a los aliados o
  exigir tributo. Si no se puede, dice por qué.
- **«Buscar»** apunta lo que piden en tu lista de búsqueda.
- **Avisos** cuando esperan respuesta o cambian de opinión sobre ti. Se desactivan en «Ajustes», «Diplomacia».

## 1.19.0 (2026-12-29)

Pide qué construir en la base y lo levantan ellos. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Obras**, en la página Base: recolector y barril de lluvia, compostador, gallinero, cajón, estantería, cama, mesas y silla. Se piden desde
  «Añadir una obra», en la casilla donde estás, o con clic derecho en el suelo.
- **Con materiales de verdad**: quien trabaja en la base y sabe hacerlo los lleva del almacén, en los viajes que hagan falta, y construye con el
  martillo. Lo que cuesta y la habilidad que pide son las del juego.
- **Qué falta y quién puede**: cada obra dice qué hay en el sitio, qué queda en el almacén y, si nadie sabe hacerla, qué nivel hace falta. Lo
  que no haya lo traen las salidas de la base; se desactiva en «Ajustes», «Obras».
- **Muro**: el de Last Ones Standing, con sus tramos hechos y un botón para pausarlo. Se traza en su ventana.

## 1.18.0 (2026-12-29)

Cómo se siente la gente, por qué, y qué hacer antes de que se marche. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Ánimo**, en la página Comunidad: de peor a mejor, con la causa (hambre, cansancio, un duelo, demasiados combates…), qué ayuda y con quién
  se lleva bien cada uno.
- **Aviso antes de perder a alguien**: cuando piensa en irse, sale un aviso con el motivo, y la página dice cuántas horas quedan.
- **Lo que puedes hacer**: preguntarle qué le pasa, prometerle que mejorará, darle un día libre o que lo pase con su mejor amigo.
- **Días libres solos**: a quien trabaja en la base y baja mucho de ánimo le dan uno, de uno en uno y como mucho cada tres días. Se desactiva en
  «Ajustes», «Ánimo».
- **Comer todos juntos**: con comida servida, un botón reúne a la base en la mesa. Mejora el ánimo y la relación entre quienes coman.

## 1.17.0 (2026-12-29)

Página nueva, «Comunidad», que empieza por la formación. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Qué sabe la comunidad**: cada habilidad con quien mejor la domina, en verde, ámbar o rojo, y cuántos la están aprendiendo.
- **Quién aprende qué**: con + eliges hasta qué nivel debe llegar cada uno, y ves en qué punto está: si tiene el libro, si falta, si ya solo
  le queda practicar y con qué trabajo.
- **Buscan el libro que falta** en las salidas automáticas de la base, y lo leen en su tiempo libre.
- **Clases**: quien sabe más enseña una vez al día a quien quiere aprender, si los dos están en la base y en calma. Se puede desactivar o
  cambiar cuánto se avanza, en «Ajustes», «Formación».

## 1.16.0 (2026-12-29)

La base mantiene sola lo que decidas que no debe faltar. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Existencias mínimas**, en la página Base: eliges objetos concretos («siempre 20 vendas, 50 clavos») y cada uno muestra cuántos hay, cuántos
  quieres y qué se está haciendo para llegar.
- **Lo fabrican si pueden**: alguien de la base que sepa la receta usa los materiales del almacén y después vuelve a su trabajo. Lo hace una
  persona cada vez, y una receta que no aumenta lo que hay descansa un día.
- **Si no, salen a buscarlo**: lo que no tiene receta, material o quien sepa hacerlo entra en las salidas automáticas de la base.
- Dos ajustes nuevos en «Almacén»: fabricar lo que falte y buscar lo que no se pueda fabricar.

## 1.15.0 (2026-12-29)

Menos trabajo inútil en la base y un medidor para saber qué frena el juego. Probado con simulaciones y, las marcas de las cajas, con el
código real de Last Ones Standing fuera del juego; falta comprobarlo dentro.

- **Tus contenedores son tuyos**: el mod añadía categorías a cajas que ya habías configurado, y «Deshacer» borraba también las tuyas.
  Ahora solo toca las que eligió él y siguen como las dejó. En las pilas distingue cada caja. La lista de contenedores elegidos por el mod
  se vacía una vez al actualizar; las categorías puestas se conservan.
- **Lo que sobra ya no va y viene** entre el armario y el cubo cada hora.
- **Las herramientas no cuentan como armas**: destornilladores, martillos y demás ya no acaban en la basura por el tope de armas.
- **El repaso de la base se reparte** entre muchos fotogramas, en vez de dar un tirón cada hora de juego.
- **Lo que no alcanzan descansa**: tras tres intentos fallidos dejan ese contenedor cuatro horas de juego, y «Reordenar la base» hace que
  prueben ya. Ajuste «Horas sin insistir en lo que no alcanzan».
- **Medidor de rendimiento**, en «Ajustes», «Depuración»: FPS y qué parte del tiempo gastan este mod, Last Ones Standing, Enhanced y el
  resto. Cada minuto lo anota en el registro.
- **La depuración se enciende cuando hace falta**: el medidor y el nuevo «Registro detallado» vienen apagados, y apagados no miden ni
  escriben. Los errores se anotan siempre.

## 1.14.2 (2026-12-29)

Corrige un fallo de Last Ones Standing con las cajas apiladas. Comprobado con su código real fuera del juego; falta comprobarlo dentro.

- **La primera caja de una pila no se dejaba configurar** si en esa casilla hubo antes otro tipo de mueble con categoría: lo elegido se
  escribía en la marca del mueble viejo. Ahora esa marca se retira al configurar la caja. También ocurría con una caja sola.

## 1.14.1 (2026-12-29)

Corrige una caída de rendimiento muy fuerte en bases con muchos contenedores. Medido con el código real de LOS y Enhanced fuera del
juego; falta comprobarlo dentro.

- **Maletero lleno con el almacén lleno**: al descargarlo se buscaba sitio para cada objeto entre todos los muebles, varias veces por
  segundo. Ahora hace unas quince veces menos trabajo por paso y no lo repite mientras la persona camina.
- **Muchas cajas sin configurar**: la ventana del almacén de Last Ones Standing hacía el mismo cálculo por cada caja en cada
  fotograma. Ahora cuesta unas cuatro veces menos.
- **Contenedores que se marcaban una y otra vez**: si uno no admite la categoría, se elige otro en lugar de repetirlo cada hora.
- **Sitios a los que no llegan**: la causa de un mismo sitio se busca como mucho una vez por minuto.
- **Aparcar**: buscar sitio cerca de ti para un vehículo que vuelve ya no da tirones.
- **Registro**: lo que tarde más de una décima de segundo queda anotado como «Lento», para encontrar antes estos problemas.

## 1.14.0 (2026-12-29)

La basura se quema sola. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Quemar la basura**: con un cubo lleno, alguien que trabaje en la base la lleva de día a tu punto de quema más cercano y la quema,
  hasta dejar el cubo a la mitad. Gasta un poco de gasolina por viaje y usa un mechero o cerillas del almacén, que después devuelve.
- **Qué no se quema**: lo favorito, las bolsas con algo dentro y lo que haya en el cubo y no sea basura.
- **Seguridad**: no encienden sobre hierba ni cerca de edificios, vehículos o personas, y se apartan del fuego.
- **Si no pueden**, «Qué falta en la base» dice por qué: no hay punto de quema, el fuego se extendería, falta gasolina o mechero, o lo
  que llena el cubo no es basura.
- **Ajuste** «Quemar la basura» para desactivarlo. Lo quemado se pierde para siempre.

## 1.13.0 (2026-12-29)

Completa dos detalles que habían quedado fuera. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Ropa a trapos**: la ropa de tela que sobra o está rota se rasga en vez de ir a la basura, hasta tener 40 trapos en la base.
  Lo hace quien trabaja en ella. El cuero y los vaqueros necesitan tijeras y siguen yendo al cubo; lo favorito no se toca.
- **Por qué no llegan**: si alguien no llega a un contenedor de la base lo dice, y queda en «Qué falta en la base» con la causa:
  puerta con llave, puerta tapiada, rodeado de muebles o sin sitio delante. «Señalar» muestra dónde está el problema, y la línea
  desaparece al arreglarlo.
- **Ajustes**: «Trapos que guardar» y «Avisar si no llegan a algo».

## 1.12.0 (2026-12-29)

La radio se entiende y se arregla, y la base aprovecha mejor lo que tiene. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Radio**, sección nueva en «Base»: qué le falta a cada uno para oírte (radio, pila, encenderla, canal o alcance) y un botón para
  darle una, cambiarle la pila, encenderla o pasar el grupo a tu canal. En «Equipo», una línea dice cuántos te oyen.
- **Emisora de la base**: con una radio de aficionado encendida y con corriente, hablas con quien esté en la base aunque no lleve walkie.
- **Knox Dominion**: tu mesa de mando también sirve de emisora, y los mensajes sin leer se ven y se abren desde «Radio».
- **Cuidan de su radio**: la encienden y le cambian la pila si llevan una o la hay en el almacén.
- **Últimos avisos**, en «Base»: los iguales no se repiten en 3 horas y todos quedan en una lista. Los de peligro salen siempre.
- **Lo que sobra**: las armas rotas y lo que pasa de 10 prendas o armas iguales va al cubo de basura. Se quedan las mejores y lo
  favorito. No se borra nada.
- **Camas compartidas**: quien vigila de noche usa la cama de quien duerme de noche, y las parejas duermen juntas.
- **Comer en grupo**: cuando alguien come de la mesa, quien trabaja cerca y tiene algo de hambre se acerca también.
- **Ajustes**: todo lo anterior se puede cambiar o desactivar.

## 1.11.0 (2026-12-29)

La comida se sirve en la mesa, lo podrido se aprovecha y piden cada cosa por su nombre. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Comida servida**: dejan lo que cocinan sobre una mesa. Prefieren la que elijas, después una del mismo cuarto que la cocina, la
  mesada y una mesa cercana de la base. Si no hay ninguna, usan la nevera como hasta ahora. Quien tiene hambre come de ahí.
- **Dónde servir**: hasta tres mesas, con clic derecho en ellas o en «Base», «Lugares de la base». «Comida hecha» dice en qué mesa está.
- **La mesa se recoge**: lo que nadie come en 6 horas vuelve a la nevera. Se cambia en «Ajustes».
- **Comida podrida**: va al compostador si hay uno en la base, y guardan las lombrices para pescar. Lo que no sirve va a la basura. Si
  no tienes compostador, «Qué falta en la base» dice cómo construirlo.
- **Medicina por su nombre**: dicen si necesitan vendas, aguja de sutura, férula, pinzas, desinfectante, antibióticos o analgésicos,
  y solo si no lo llevan ni lo hay en la base. Desde «Qué falta en la base» se añade a la lista de búsqueda con un clic.
- **Balas y armas**: en la base ya no te piden lo que hay guardado en ella.
- **Ajustes**: nuevo grupo «Comida» con todo lo de la cocina y la despensa.

## 1.10.0 (2026-12-29)

Un solo sistema de prioridades y ventanas más cómodas. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Prioridades**: «Equipo» muestra y cambia la misma tabla que «Prioridades» de Enhanced, con sus 13 tareas y su nivel. Lo
  que cambies en una ventana se ve en la otra, y «Autoasignar» ya no deja la nuestra desactualizada. Un punto marca lo que
  fijaste tú. Clic: lo primero o automático. Clic derecho: cambia el nivel.
- **«Repartir el trabajo solo»** hace lo mismo que «Autoasignar todo» de Enhanced.
- **Roles**: ahora son plantillas que rellenan esa tabla, en lugar de lo que hubiera. Si cambias algo a mano, el rol pasa a
  «A tu gusto»; «Ayudante» se llama «Automático».
- **Inventario**: un botón por persona. Cerca se abre junto al tuyo; lejos se ve lo que lleva. También su ficha completa.
- **Quién trabaja**: sin tildes verdes. El icono y el texto dicen qué hace cada uno, y un botón asigna a la base a quien no trabaja.
- **Sin contacto**: la fila dice el motivo y, al señalarla, cómo se arregla.
- **Lugares de la base** en árbol: guardias, aparcamientos, puntos de quema y refugio, cada tipo con los suyos dentro, su
  número y «Añadir donde estoy». Clic en uno para llegar hasta él; «Quitar» lo borra.
- **La ventana** se puede arrastrar más allá de los bordes y se pliega con doble clic en el título. Se recuerda al volver.
- **Ventana rápida** más estrecha y translúcida (65 %), con siete órdenes y el resto en «Más».
- **«Sígueme»** hace también lo de «¡Conmigo!»: despierta a quien duerme, detiene a quien huye y, si hay zombis, corren hacia ti.
  «Espera aquí» y «Vigila este punto» explican en qué se diferencian.

## 1.9.0 (2026-12-29)

La base se ordena sola. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Cada cosa en su sitio**: al cambiarse de equipo o vaciar un maletero ya no usan heladeras ni contenedores de otra
  categoría cuando el suyo está lleno. Enhanced guardaba en el primero que tuviera hueco.
- **Más sitio para lo que no cabe**: si una categoría se llena, el mod le dedica un contenedor vacío de la base que no hayas
  marcado. Avisa, y se deshace con un clic.
- **«Qué falta en la base»**, al principio de la página: camas, sitio, cubo de basura, agua corriente y cosas fuera de lugar,
  con un botón para lo que se puede resolver o la explicación de cómo hacerlo.
- **«Reordenar la base»**: vacían las heladeras de lo que no es comida y llevan cada cosa a su contenedor, andando.
- **Basura**: los cubos de la base se usan solos. Van ahí latas y botellas inservibles, recibos, bolsas de semillas vacías y
  ratas muertas, además de lo podrido. Se guardan diez botellas para agua. La lista se cambia con clic derecho en un objeto.
- **Camas**: se reparten solas entre quienes no tienen, sin tocar las que asignaste. Si faltan, avisa y pone un icono sobre
  quien no tiene.
- **Agua corriente**: dice cuántos días quedan según las opciones de la partida y avisa tres días antes. Se puede ocultar.

## 1.8.2 (2026-12-29)

- Corregido: un error de Enhanced 1.13.0 cuando alguien iba a coser, que impedía arreglar la ropa rota.

## 1.8.1 (2026-12-29)

- Corregido: un error continuo cuando alguien de la base cocinaba en una cocina o un microondas. Cada vez estropeaba además
  la acción siguiente de otro mod: por eso fallaban a ratos sacar o guardar el arma, cocinar o abrir un menú.
- Corregido: con ese error, la comida olvidada en la cocina no se recogía.
- Si algo del mod falla a ratos, ahora se reintenta cada vez menos en lugar de insistir.
- Comprobado con Aftermath 1.37.0.

## 1.8.0 (2026-12-28)

Carros de carga, carretillas y carritos de compras. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Mod nuevo en el mismo artículo: «Los Nuestros: carros»** (1.0.0). Los carros son de Unified Carts, de Ixidron, que ahora
  hace falta. Este mod añade:
  - Mantener la tecla de interactuar (E) junto a un carro lo toma y lo lleva delante; mantenerla otra vez lo deja.
  - En tierra o pasto frena más.
  - Andando apenas se oye. Corriendo atrae a los zombis, y más cuanto más cargado va.
  - Todo se ajusta en las opciones de sandbox. Funciona también sin Los Nuestros.
- **Los supervivientes también los usan**: «Lleva un carro» les asigna el libre más cercano. Guardan en él lo que encuentran,
  lo vacían en el almacén, lo sueltan para pelear y vuelven por él.
- Ajuste «Tomar un carro al salir», desactivado al principio: quien sale de la base a pie se lleva uno.
- Los que ordenan la base no guardan los carros en los armarios.

## 1.7.0 (2026-12-28)

Viajes en vehículo y limpieza. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Salen enseguida**: Last Ones Standing calculaba la ruta entera antes de moverse, y con la base lejos tardaba más de un
  minuto. Ahora van por tramos cortos. Si aun así no se mueven o se atascan, el vehículo desaparece y siguen el viaje.
- **Velocidad de viaje** configurable, 80 km/h al principio. Al salir se avisa de cuánto tardarán, y «Misiones» muestra
  lo que falta.
- **Aparcar bien**: antes de poner un vehículo se comprueba todo lo que ocupa, no una sola casilla. Lo dejan en los
  aparcamientos que marques (hasta cinco, en «Base» o con clic derecho en el suelo) o en la calle más cercana.
  Si vuelca al aparecer, se endereza solo; cualquier otro, con clic derecho.
- **Limpian la basura de Aftermath**, si usas ese mod, como parte de «limpiar». No hace falta lejía, y con una escoba en el
  almacén tardan menos. Se puede desactivar.
- Corregido: si la zona se descargaba antes que ellos, el vehículo se quedaba atrás y seguían a pie sin avisar.
- Corregido: un vehículo guardado volvía con las puertas cerradas y la llave dentro. Los de la base y los marcados que
  estén así se abren solos.
- Corregido: quien no llegaba a subir hacía que el vehículo reapareciera a su lado.

## 1.6.0 (2026-12-28)

- **Llevarse lo que esté enganchado**: si el vehículo remolca otro, se van con los dos. El de atrás desaparece cuando
  arrancan y vuelve a aparecer a su lado, con su carga, cuando llegan, se atascan o les das otra orden. Queda sin
  enganchar. Sirve para volver a la base y para las misiones, y se puede desactivar en Ajustes.
- No se llevan un remolque con animales dentro ni, por su cuenta, uno «solo mío».
- Corregido: la llave puesta en el contacto se perdía si el vehículo hacía un viaje lejos de ti. Ahora queda en la
  guantera. Pasaba también con los que te siguen en su propio coche.
- Corregido: tras un viaje así, la batería, el motor y el tipo de cada pieza cambiaban al azar, y un vehículo
  puenteado dejaba de estarlo. Ahora vuelven como estaban.
- Si la llave está dentro del vehículo, ya cuenta para poder llevárselo.

## 1.5.1 (2026-12-28)

- Corregido: «Que vuelva a la base en él» mandaba a la persona andando si ese vehículo no servía. Ahora se queda donde
  está, y el propio menú dice por qué: remolca otro, lo remolcan, está ocupado, no arranca, sin gasolina o sin llave.
- Corregido: con «Vuelve a la base», el motivo de ir a pie era siempre «no hay un vehículo libre que funcione» si el
  vehículo marcado remolcaba otro, estaba ocupado o no arrancaba. Ahora se dice cuál es.
- Corregido: la carga en el asiento de un acompañante impedía usar todo el vehículo. Ahora solo quita esa plaza.
- El registro anota el motivo cuando alguien no va en vehículo.

## 1.5.0 (2026-12-28)

- **De quién es cada vehículo**: del grupo, solo tuyo o de las personas que elijas. Se marca con clic derecho en el
  vehículo o en «Misiones», donde también se ve a qué distancia está cada uno y quién lo lleva.
- **Volver a la base en vehículo**: quien reciba «Vuelve a la base» lejos de ella va en un vehículo cercano que tenga
  permitido, y el coche queda aparcado allí. Si va a pie, el panel dice por qué. También se puede elegir el
  vehículo con clic derecho: «Que vuelva a la base en él».
- Quien te sigue ya no toma para ir detrás de ti un vehículo que no puede usar. Uno «solo mío» tampoco se vacía
  en la base ni se ofrece para las misiones.
- Corregido: una orden dada a quien iba en coche a una misión se perdía al bajar.
- Dos ajustes nuevos: volver en vehículo y usar también los que no has marcado (apagado).

## 1.4.2 (2026-12-28)

- Corregido: quien solo lleva armas de fuego y no puede disparar aguantaba a empujones hasta que lo mordían. Ahora,
  si lo agarran más de dos segundos y medio, dispara.
- Corregido: en «No provocar» daban la espalda al zombi que ya venía a por ellos. Ahora pelean con los que persiguen
  al grupo y están a menos de cuatro casillas. Siguen sin ir a buscar a los demás.
- Corregido: al dejar en paz a los zombis con los que no podían, ignoraban también al que acababa de llegar.
- **Aviso de agotamiento**: con mucho sueño, sus golpes apenas hacen daño y quien te sigue no se acuesta por su
  cuenta. Ahora se avisa, y «Tómate un descanso» hace que duerma. Se puede desactivar en Ajustes.

## 1.4.1 (2026-12-28)

- Corregido: quien solo llevaba armas de fuego y tenía orden de no disparar se quedaba parado mirando a los zombis
  caídos. Pasaba con «No provocar», con «Defender» y con la orden que Knox Dominion da a todos. Ahora los remata:
  con un arma cuerpo a cuerpo si la tiene o, si no, a pisotones, y antes empuja al que siga de pie.
- Si en doce segundos no puede con ellos (una valla, el agotamiento), los deja y sigue con lo suyo. Si uno lo tiene
  agarrado, dispara. Falta comprobarlo dentro del juego.

## 1.4.0 (2026-12-28)

Guardias, despensa y una flecha hasta lo que buscas. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Puestos de guardia**: hasta seis, desde «Base» o con clic derecho en el suelo. Al oscurecer los cubre quien
  esté más descansado, primero el turno de noche; hay relevo y al amanecer cada uno vuelve a lo suyo. Quien te
  sigue no hace guardia, y una orden tuya manda sobre ella.
- **Zonas a oscuras**: de noche, «Base» dice qué partes no tienen luz y una flecha te lleva a la más cercana. Un
  puesto sin luz sale en rojo.
- **Señalar objetos**: en «Búsqueda», cada tipo u objeto dice cuánto hay guardado en la base y a qué distancia.
  Al pulsar la señal, una flecha te lleva. Lo que ya tienes sale primero.
- **Dónde dejan la comida hecha**: se elige con clic derecho en el contenedor.
- **Comida por estropearse**: sale en «Base» y «Equipo», con aviso una vez al día. Cuenta si está en una nevera
  con corriente. La podrida va aparte.
- **Congelan lo que sobra**: dejan diez alimentos crudos a mano y llevan el resto a un congelador con corriente,
  primero lo que antes caduca.
- Ajustes nuevos: «Guardias de noche», «Avisar si caduca en días» y «Comida cruda sin congelar».

## 1.3.0 (2026-12-28)

La noche cuenta y la comida se encuentra. Probado con simulaciones; falta comprobarlo dentro del juego.

- **Linternas**: quien no tenga una la toma del almacén y la conserva (antes la guardaba al vaciar la mochila).
  Si no hay para todos, la buscan al salir. Gastan pila y la cambian solos si hay repuestos.
- **A oscuras ven menos**: de noche solo ven de lejos a los zombis iluminados. Un zombi muy cercano, o que va a
  por ellos, sí lo notan.
- **No pelean a oscuras**: sin linterna no van a buscar zombis ni a mirar ruidos en lo oscuro. Se defienden si
  están cerca, a la luz o atacan al grupo. Un icono señala a quien le falta la linterna.
- **Descansan donde hay luz**: quien no tiene nada que hacer se acerca a un sitio iluminado de la base.
- **Comida hecha**: la página «Base» dice cuánta hay y en qué contenedor; con un clic, una flecha te lleva. Se
  avisa cuando alguien termina de cocinar y ya no la dejan en el congelador si hay otro sitio.
- Corregido: la comida cruda se quedaba en el microondas y se estropeaba si el cocinero se dormía o se iba.
  Ahora vuelve a la nevera.
- **Grupos más claros**: las cabeceras destacan y lo que pertenece a cada una va sangrado y unido por una línea.
- Categoría «Linternas y pilas» en la búsqueda y grupo «Noche» en Ajustes: todo lo anterior se puede desactivar.

## 1.2.1 (2026-12-28)

- Corregido: la ventana de comercio daba errores sin parar y no dejaba entregar nada a quien llevara un arma,
  munición o algo marcado como favorito (error de Enhanced con Last Ones Standing).

## 1.2.0 (2026-12-27)

Menos clics. Rehace la forma de dar órdenes a partir de la segunda prueba real. Lo nuevo está probado con
simulaciones; falta comprobarlo dentro del juego.

- **Página «Equipo»**: es la primera y sustituye a la de órdenes. Una fila por persona y un botón por cosa:
  qué hace, qué es lo primero en la base y qué hace ante los zombis. Un clic basta, y la primera fila vale
  para todos. Las demás órdenes se abren con un clic en el nombre.
- **Lo primero de cada uno**: ordenar, limpiar, cocinar, cultivar, leña, defensas, generador, taller,
  trampas, curar o vigilar. No es exclusivo: cuando no queda nada de eso, hace el resto. Las órdenes de una
  sola tarea siguen ahí, en «Una sola tarea y nada más».
- **Hordas y helicóptero**: quienes estén en la base se ponen a cubierto en vez de salir a pelear. Se elige
  «A cubierto», «Contigo» o «Defender» para cada caso, y cuántos zombis son una horda. Hay un botón para
  ordenarlo en cualquier momento. Al pasar el peligro, cada uno retoma lo suyo.
- **Puntos de quema**: hasta cinco, desde la página «Base» o con clic derecho en el suelo. Cada cuerpo va al
  más cercano. Avisa si ahí no se puede quemar o si falta gasolina o mechero. También se elige el refugio.
- **Vehículos de la base**: se vacía el maletero de todo lo aparcado en ella, sin marcarlo. Se puede excluir
  uno o volver a marcarlos a mano en Ajustes.
- **Cocina**: usan el microondas si no hay otra cosa, sin meter nada de metal. La página dice con qué
  cocinan y si a la barbacoa le falta gas.
- **Cómo está la base**: si hay cosas por ordenar, manchas de sangre y qué falta para limpiarlas.
- **Modo avanzado**: un botón abre la ventana de Last Ones Standing y Enhanced en el mismo sitio, y otro en
  ella devuelve al modo simple.
- La página «Base» se pliega por secciones.
- Corregido: hablar con alguien desde la rueda fallaba si había un vehículo marcado (error de Enhanced).

## 1.1.0 (2026-12-27)

La base, más clara. Sale de la primera prueba real de una base. Lo nuevo está probado con simulaciones;
falta comprobarlo dentro del juego.

- **Quién trabaja**: la página «Base» dice qué hace cada uno y por qué no trabaja: te sigue, duerme, tiene
  hambre, le falta material o está de guardia por la alarma. Con un clic queda asignado a la base.
- **Rol y a trabajar**: al elegir un rol para alguien que está en la base sin nada que hacer, empieza a
  trabajar. Antes el rol se guardaba, pero seguía contigo. Si aún no puede, el panel dice por qué. Se
  puede desactivar en Ajustes.
- **Luces de la base**: nuevo ajuste, «No tocarlas» (de serie), «Solo encender» o «Encender y apagar».
  Sustituye a la opción de Enhanced en la partida.
- **Alarma de la base**: aviso y botón para terminarla. Una orden dada durante la alarma ya no se pierde al
  acabar.
- **Vehículos que se vacían**: se marcan en la página «Base», sin buscar el menú del vehículo.
- **Cocina**: dice si falta un horno que funcione o comida cruda.

## 1.0.0 (2026-12-27)

Primera versión completa. Probada solo con simulaciones; falta recorrerla dentro del juego.

- Página **Ayuda** en el panel: una lista de primeros pasos que se marca sola y la explicación de cada
  parte, con las teclas que tengas puestas. Se abre sola la primera vez si aún no tienes a nadie.
- **Objetos raros**: lejos de ti, un objeto concreto cuesta más o menos de encontrar según cuánto
  aparece en el botín del juego y de tus mods. Antes una katana costaba lo mismo que un martillo. La
  página «Búsqueda» colorea los raros.
- El panel solo evalúa las órdenes que se ven y Knox Dominion se consulta una vez por segundo.
- Las pruebas fijan un límite de coste con doce personas a lo que se repite sin parar.
- Ficha del Workshop preparada. No está publicada.

## 0.9.0 (2026-12-27)

Integración opcional con Knox Dominion. Probado solo con simulaciones.

- El panel dice quién **lidera** o **guarda** una región, quién va de camino y quién espía.
- **Respetar los puestos**: a esas personas no se les dan órdenes que las saquen de allí, ni salen por
  las reservas. Con el ajuste apagado obedecen y dejan el puesto, como desde la radio de Knox Dominion.
  Quien viaja o espía no recibe otras órdenes hasta terminar.
- «Misiones» muestra la región en la que estás y quién la controla. Al marcar una zona en territorio en
  guerra contigo, el mapa avisa.
- Los grupos que responden por radio aparecen con el nombre de su facción.
- Sin Knox Dominion, o en una partida sin su comienzo, nada cambia.

## 0.8.0 (2026-12-27)

Vehículos en las misiones. Probado solo con simulaciones.

- En «Misiones» se elige un **vehículo** que funcione y esté cerca de ti. Conduce quien pueda arrancarlo;
  si la llave la llevas tú, se la das. Suben los que quepan y el resto va a pie.
- Nadie sale si no hay **gasolina** para ir y volver.
- Cerca de ti conducen de verdad. Al alejarse, el coche se guarda con sus piezas y su carga, viaja más
  rápido que a pie, gasta gasolina y vuelve a aparecer con ellos o donde estaba aparcado.
- Lejos de ti, lo encontrado va al **maletero** y pueden traer más.
- Si el conductor cae, otro se queda con el coche. Si caen todos, el coche espera en la zona.
- Si no consiguen arrancar o pasar, siguen a pie.
- Tres ajustes: distancia a la que se ofrecen vehículos, espera al subir y uso del maletero.

## 0.7.0 (2026-12-27)

Misiones de grupo desde el mapa. Probado solo con simulaciones.

- Página **Misiones** en el panel: marcas la zona y la hora de regreso en el mapa y salen todos los
  elegidos que tengan contacto. Buscan lo de la lista o, si está vacía, lo de siempre.
- **Conducta ante el peligro**: vuelven todos al primer problema, vuelve solo quien esté malherido o
  aguantan hasta la hora.
- Seguimiento por persona, botón «Que vuelvan ya», informe final y la zona dibujada en el mapa.
- **Grupos guardados** para elegir a varios de un clic. Son las escuadras de Enhanced.
- Orden **«Que vuelva ya»** para cualquiera que haya salido a buscar.
- Dos ajustes: conducta ante el peligro y dibujar las misiones en el mapa.

## 0.6.0 (2026-12-27)

Base autónoma. Probado solo con simulaciones.

- Página **Base** en el panel: asignar personas a la base, turno de día, de noche o sin turno fijo, y
  encender o apagar el trabajo automático de Enhanced.
- **Reservas mínimas** por tipo de objeto, con lo que hay guardado. Si algo baja del mínimo, sale
  alguien asignado a la base, lo trae y retoma su trabajo. La página dice por qué no sale nadie.
- Solo sale gente sana, descansada y sin una tarea concreta tuya; primero, quien es Saqueador.
- Siete ajustes: activar las salidas, horario, personas a la vez, cuántas se quedan, salud y descanso.
- Corregido: al cambiar de página, la lista mostraba un momento la anterior.

## 0.5.0 (2026-12-27)

Búsqueda de lo que hace falta. Probado solo con simulaciones.

- Página **Búsqueda** en el panel: lista del grupo con dieciséis tipos de objeto o cualquier objeto
  concreto del juego y de otros mods, buscado por su nombre, y la cantidad de cada uno.
- Quienes salen con la lista comparten las cantidades. Al completarla vuelven, guardan en la base y
  retoman lo que hacían. La orden pide contacto, de viva voz o por radio, como las demás.
- Seguimiento de quién está fuera, qué lleva encontrado el grupo e informe de la última salida.
- Lejos de ti el juego no carga los edificios: lo encontrado se calcula según sus habitaciones.
- Tres ajustes: traer solo lo de la lista, suerte al buscar lejos y aviso al volver.
- El panel se organiza en páginas; si la ventana es estrecha, los botones muestran solo su icono.

## 0.4.1 (2026-12-27)

- Corregido un error que se repetía en cada fotograma e impedía dibujar los iconos de estado.
- Un fallo repetido ya no puede llenar el registro del juego: se reintenta cada vez más espaciado.

## 0.4.0 (2026-12-27)

Conducta ante los zombis, pestaña en el borde e iconos de estado. Probado solo con simulaciones.

- **Conducta ante los zombis**, por persona o para todo el grupo: No provocar, Defender o Atacar.
  Con las dos primeras nadie se aleja de ti para ir a buscarlos. Por defecto, Defender.
- Se cambia con F9 (configurable), con un clic en la pestaña, desde la ventana rápida o en el panel.
- **Pestaña acoplable** a cualquier borde, en lugar del botón de encuentros. Su color indica el
  riesgo, por personas y por zombis que te persiguen. La ventana rápida se abre a su lado.
- **Iconos sobre tus compañeros**: sangrado, mordedura, heridas, salud baja, sin arma, sin munición,
  hambre, sed, cansancio, sueño y conducta.
- Quince ajustes nuevos: opacidad de la pestaña y de la ventana rápida, latido, distancia al
  defender, disparos, conducta inicial y qué iconos se ven, con qué umbral y tamaño.
- En la ventana rápida de tu grupo, la conducta sustituye a alto el fuego, abrir fuego y agacharse,
  que siguen en el panel. «Abran fuego» pasa la conducta a Atacar.

## 0.3.1 (2026-12-27)

- La ventana rápida incluye también a tu grupo, con nueve órdenes y acceso al panel. Antes decía que
  no había nadie cerca aunque te acompañaran.
- Corregido el aviso en pantalla al recibir un rol, que fallaba y podía dejar a otros reclutas sin rol
  durante unos minutos.

## 0.3.0 (2026-12-27)

Roles y trato con otros supervivientes. La 0.2.0 cargó en el juego sin errores; lo nuevo solo se ha
probado con simulaciones.

- Diez roles. Al unirse alguien recibe el que encaja con su oficio y habilidades, y se cambia desde
  el panel. Cada rol fija las prioridades de trabajo de Enhanced sin pisar las que cambies a mano.
- Ventana rápida para tratar con otros supervivientes (Bloq Mayús, configurable): una acción por
  número, sin escribir ni usar la rueda. Cambia según sean hostiles, estén en tregua, tranquilos o
  al otro lado de la radio.
- Alto el fuego temporal. La respuesta depende de su carácter, las fuerzas, las heridas, los zombis
  cercanos y tu historial. Pueden negarse o mentir. Apuntarles o golpearles lo rompe.
- Durante la tregua: proponer la paz o que cada uno siga su camino.
- Botón en pantalla cuando hay desconocidos cerca, en rojo si son hostiles.
- Ajustes nuevos: roles automáticos, duración de la tregua, treguas falsas, posibilidades y botón.

## 0.2.0 (2026-12-27)

Primera versión para probar. Aún no se ha comprobado dentro del juego.

- Panel con cada integrante: oficio, salud, hambre, sed, cansancio, heridas, actividad y contacto.
- 47 órdenes con icono en seis secciones desplegables, para una persona, varias o todas.
- Voz o radio: sin contacto, la orden queda bloqueada y se explica el motivo.
- Ajustes en el sandbox y dentro de la partida; tecla configurable (F7) y botón en pantalla.
- Opción para ocultar el botón de hablar y la rueda de órdenes de Last Ones Standing.
- Aviso si falta un mod, está desactualizado o es incompatible. Si un mod base cambia, se desactiva
  solo la función afectada.
