# Prueba dentro del juego

`python3 tools/ln.py install` deja el mod en `Zomboid/Workshop/LosNuestros`. Reinicia el juego.

1. **Partida nueva** con NeatUI Framework, Last Ones Standing, Last Ones Standing: Enhanced y Los
   Nuestros, y **sin** Bandits ni sus complementos. Para tener gente desde el principio, elige en
   el sandbox de Last Ones Standing un comienzo acompañado.
2. Pulsa **F7** o el botón de la pantalla. Debe aparecer cada integrante con nombre, oficio, salud,
   necesidades y actividad.
3. Con alguien cerca, da «Espera aquí» y «Sígueme».
4. Aléjate más de 15 casillas sin radio: la orden debe salir apagada y con el motivo.
5. Dale una radio, enciende la tuya en el mismo canal y repite: debe obedecer. Quita la batería:
   vuelve a quedar bloqueada.
6. Elige a dos con la casilla y da una orden; luego usa «Todos».
7. Con la base y el almacén marcados, prueba «Vuelve a la base» y una tarea.
   Los pasos 3 a 7 se pueden dar desde la fila de cada uno en «Equipo» o con un clic en su nombre.
8. En Ajustes cambia la opacidad y oculta las ruedas. Guarda, sal, vuelve y comprueba que sigue igual.
9. Mueve y cambia de tamaño la ventana; prueba con la letra del juego en grande.

## Roles

1. Recluta a alguien: sobre tu personaje debe aparecer su nuevo rol, que también sale en el panel.
2. Cámbialo en «Rol en la comunidad» (clic en su nombre) y asígnalo a la base: debe empezar por lo propio del rol.
3. Cambia a mano una prioridad en la ventana de Enhanced y luego el rol: tu cambio debe seguir ahí.

## Conducta, pestaña e iconos

1. Con un compañero que te siga y en «Defender», acércate a un grupo de zombis sin que te vean: debe
   quedarse contigo. Atrae a uno o dos: debe atacarlos cuando estén cerca, sin disparar.
2. En «No provocar» no debe atacar hasta que los tenga encima o te atrapen.
3. En «Atacar» debe volver a lanzarse como antes. Prueba F9 y el clic en el icono de la pestaña.
4. Herido o rodeado, debe seguir huyendo o soltándose con cualquier conducta.
5. Arrastra la pestaña a los cuatro bordes; guarda, sal y vuelve: debe seguir en su sitio.
6. Los iconos deben quedar justo encima del nombre, también al acercar y alejar la cámara, y debajo
   de las ventanas.

## Encuentros

1. Acércate a un desconocido: la pestaña cambia de color. Pulsa **Bloq Mayús** y el número de «Únete a mí».
2. Con alguien en tu grupo y nadie más cerca, la ventana debe mostrar «Los míos» o su nombre y sus órdenes.
3. Con la ventana abierta, los números no deben cambiar el arma y debes poder moverte.
4. Con hostiles, pide el alto el fuego sin apuntar. Si aceptan, nadie dispara en ningún sentido.
5. Apúntales durante la tregua: primero avisan y a los pocos segundos se rompe.
6. En otra tregua, propón la paz y «Cada uno por su lado»: deben marcharse andando.
7. Con el juego en pausa, el tiempo de la tregua no corre.

## Registro

Los fallos quedan en `Zomboid/console.txt`, en las líneas que empiezan por `[LN]`.

Avisos de dependencias: repite el paso 2 sin NeatUI o con Bandits activo; debe explicar qué ocurre.

## Búsqueda

1. En «Búsqueda», marca «Comida», escribe «clavos» y añade el objeto. Cambia las cantidades con − y +.
2. Elige a una persona cercana y pulsa «Busca lo de la lista». Entra con ella en un edificio: solo debe
   recoger lo pedido (y lo que necesite para sí). El recuento aparece en «Buscando ahora».
3. Envía a otra lejos, por radio. Al completar la lista vuelven, guardan en el almacén y retoman su tarea.
4. Mientras buscas por nombre, el personaje no debe moverse con las teclas; al cambiar de página, sí.

## Base y reservas

1. Con base y almacén marcados, abre «Base», elige a dos personas y pulsa «Asignar a la base».
2. El recuento de cada tipo debe parecerse a lo que hay en el almacén. Sube «Comida» por encima.
3. Entre las 7:00 y las 15:00, en unos diez minutos de juego debe salir una persona. Bajo «Reservas
   mínimas» se explica por qué no sale nadie. Al volver guarda lo encontrado y sigue con la base.
4. Pon a alguien en turno de noche: debe dormir de día y trabajar de noche.

### Quién trabaja

1. Dentro de la base, con alguien que te siga, dale el rol de cocinero: debe dejar de seguirte y ponerse
   a trabajar. Fuera de la base, el rol se guarda y el panel dice que contará más tarde.
2. En «Base», cada persona debe tener su motivo. Clic en quien te siga: queda asignada.
3. Deja una luz encendida y sal de la habitación con ellos cerca: no deben apagarla. Prueba las otras dos
   opciones de «Luces de la base» en «Ajustes».
4. Activa la alarma de Enhanced: la página debe avisar. Asigna a uno y termínala: los demás retoman lo suyo.
5. Aparca un vehículo con cosas en el maletero, sin seguro: deben guardarlo en el almacén. Desmárcalo y
   repite: no deben tocarlo.
6. «Cocina» debe coincidir con lo que haya: cocina con luz, fuego o barbacoa, y comida cruda en el almacén.
7. Solo con un microondas y comida cruda suelta: alguien debe cocinarla en él, sacarla y apagarlo. No debe
   meter ollas ni latas.
8. Deja cosas en el almacén principal y pon a alguien «Primero: ordenar el almacén»: debe repartirlas.
9. Con sangre en la base, lejía y una fregona, «Primero: limpiar»: debe limpiarla y retirar cuerpos.

### Peligro y cuerpos

Haz una copia de la partida antes.

1. Con gente trabajando en la base, atrae a más de quince zombis: deben entrar y quedarse quietos, sin
   salir a pelear. Al irse la horda, a la media hora del juego retoman lo suyo.
2. Repite con «Contigo» y con «Defender».
3. Pulsa «Todos a cubierto» y luego da una orden a uno: solo ese debe salir.
4. Cuando pase el helicóptero estando tú en la base, deben ponerse a cubierto.
5. Clic derecho en el suelo, «Los Nuestros», «Quemar aquí los cuerpos», en asfalto lejos de la casa. Pon un
   segundo punto en otro lado: cada cuerpo debe ir al más cercano y arder al juntarse cuatro.

### Equipo y modo avanzado

1. Cambia varias cosas de dos personas desde sus filas: cada una, con un clic. El icono debe quedar en verde.
2. Prueba la fila «Todos» y la ventana en su tamaño mínimo.
3. «Avanzado» debe abrir la ventana original en el mismo sitio y «Modo simple», devolverte aquí.

## Misiones

1. En «Misiones», elige a dos personas y pulsa «Misión: marcar zona en el mapa». El mapa debe abrirse con
   el panel de Last Ones Standing y decir «el grupo». Marca una zona, elige la hora y confirma.
2. Deben salir los dos. La página muestra si van de camino, buscan o vuelven; el mapa, la zona.
3. Pulsa «Que vuelvan ya»: regresan, guardan y retoman lo que hacían. A la mañana siguiente no deben
   volver a salir solos.
4. Cancela el mapa sin confirmar: no debe salir nadie.
5. Con «Volver todos», si uno resulta herido deben regresar los dos.
6. Guarda un grupo con el icono de la derecha, elige a otra persona y pulsa el nombre: se elige al grupo.
7. Guarda la partida con una misión en curso, sal y vuelve: debe continuar.

## Noche y comida

1. De noche, deja dos linternas con pila en el almacén y ordena «Trabaja en la base»: deben tomarlas y
   alumbrar. «Linternas», en «Base», lo cuenta, y el icono de linterna tachada desaparece de quien la tenga.
2. Atrae un zombi a un rincón oscuro de la base, lejos de ellos: nadie sin linterna debe ir. Acércalo: se defienden.
3. Enciende una habitación: quien no tenga nada que hacer debe acercarse a ella.
4. Mientras alguien cocina en el microondas, ordénale «Sígueme» y aléjate con esa persona, sin salir de la
   zona: al medio minuto la comida debe volver a la nevera.
5. Al terminar de cocinar debe salir el aviso. Haz clic en «Comida hecha»: una flecha lleva al contenedor.

## Zombis caídos

1. Deja a alguien solo con una pistola, sin nada para golpear, en «No provocar». Derriba dos zombis a su lado.
2. Debe acercarse y pisarlos, o empujar antes al que siga de pie. No debe quedarse mirando.
3. Repite con los zombis al otro lado de una valla: a los doce segundos debe dejarlos y volver contigo.

4. Deja que un zombi agarre a quien solo lleva pistola: lo empuja y, a los tres segundos, dispara.
5. Con un arma cuerpo a cuerpo y en «No provocar», un zombi que lo persigue debe recibir golpes, no la espalda.
6. Con alguien agotado (icono rojo de cansancio) debe salir un aviso. «Tómate un descanso» debe acostarlo.

## Guardias, despensa y señales

1. Pon un puesto de guardia bajo una luz y otro a oscuras, con clic derecho en el suelo. El segundo debe avisar.
2. Al anochecer, alguien que trabaje en la base debe ir a cada uno y no acostarse. En «Base» se lee quién es.
3. Dale «Sígueme» a quien vigila: obedece y esa noche no vuelve al puesto. Los demás, al amanecer, trabajan.
4. De noche, «Zonas a oscuras» lleva con un clic a la más cercana. Pon ahí una lámpara: al minuto debe bajar la cuenta.
5. Clic derecho en una nevera → «Los Nuestros» → «Dejar aquí la comida hecha». El próximo plato debe acabar ahí.
6. Con un congelador con corriente y más de trece alimentos crudos en la nevera, alguien debe llevar los que sobran.
7. En «Búsqueda», escribe algo que tengas guardado y pulsa la señal de su derecha: la flecha lleva al contenedor.

## Vehículos

Haz una copia de la partida antes: si algo falla aquí, se puede perder un coche.

1. Aparca un coche con gasolina en un sitio despejado, a menos de 30 casillas. En «Misiones» elige a dos
   personas cercanas y pulsa + en «Vehículo»: debe decir quién conduce.
2. Marca una zona lejana. Deben subir los dos, arrancar y alejarse. Si la llave era tuya, la tiene el conductor.
3. Al perderlos de vista, la misión sigue en el panel y el coche ya no está en su sitio.
4. Al volver, el coche debe aparecer cerca de ellos o donde estaba, una sola vez, con menos gasolina y con
   lo encontrado en el maletero.
5. Repite guardando y cargando la partida con el grupo fuera.
6. Con el coche encerrado o sin salida, deben rendirse y seguir a pie.
7. Mantén V junto a un coche, «Los Nuestros»: márcalo «Del grupo». Lejos de la base, da «Vuelve a la base» a alguien cercano: debe
   subir, arrancar e irse. Al volver tú, el coche debe estar aparcado en la base, una sola vez.
8. Marca otro como «Solo mío» y conduce: quien te sigue no debe tomarlo. Puede ir contigo de pasajero.
9. Engancha otro vehículo con algo de carga al del grupo y mándalo a la base: al arrancar, el de atrás desaparece. En
   la base deben estar los dos, cerca uno del otro, una sola vez y con la misma carga, batería y llave.
   Repite dando «Sígueme» poco después de salir: el de atrás debe aparecer junto al coche al dejar de mirar.
10. Durante el viaje dale otra orden: debe bajar y cumplirla, y el coche quedarse donde estaba.

## Knox Dominion

Solo en una partida creada con su comienzo.

1. Envía a alguien a una región tuya desde la radio de mando. En el panel debe leerse «De camino a…» y,
   al llegar, «De guardia en…» o «Lidera…».
2. Dale la orden «Esperar»: debe estar apagada y decir que tiene un puesto. El rol sí se puede cambiar.
3. Apaga «Respetar los puestos» y repite: obedece y Knox Dominion deja de contarlo en esa región.
4. En «Misiones» debe leerse la región en la que estás. Marca una zona de una facción en guerra: el mapa avisa.

## Ayuda

1. En una partida nueva, sin nadie en el grupo, F7 debe abrir la página «Ayuda».
2. Los primeros pasos se marcan solos al cumplirlos: compañero, radio, base, almacén y alguien asignado.
3. Cambia la tecla del panel en Opciones de mods: la guía debe nombrar la nueva.
4. En «Búsqueda», añade una katana: su cantidad debe verse en rojo o ámbar, con la explicación al pie.

## Carros (1.8.0)

1. Activa Unified Carts y «Los Nuestros: carros». En `console.txt` debe salir `[LNC] INFO  Los Nuestros: carros 1.0.1`.
2. Junto a un carro, mantén E: lo llevas delante. Un toque corto de E sigue abriendo puertas. Mantén E otra vez: lo dejas.
3. Pasa del asfalto al pasto: vas más despacio. Anda y corre cerca de zombis: solo corriendo deben girarse.
4. Con alguien siguiéndote y un carro a menos de 25 casillas, pulsa el icono del carro en su fila. Va por él y te sigue.
5. Que registre un edificio: lo que recoge acaba en el carro. En la base, lo guarda en el almacén y deja el carro.
6. Con el carro en las manos, acércale un zombi: lo suelta, pelea y vuelve por él.
7. Aléjate hasta perderlo de vista y vuelve: el carro y su contenido siguen ahí, una sola vez.

## Avisos, plano y asistente (1.29.0 a 1.31.0)

1. Sin base y con alguien en el grupo, pulsa «Base»: debe abrirse «Montar la base» por el primer paso.
2. «Elegir el edificio» y un clic en la casa: el paso se marca y se abre el almacén. Un clic en la cocina debe rechazarse; en un armario, valer.
3. «Dibujar una zona» sobre el patio: se suma a la base. Compruébalo en el menú de Last Ones Standing.
4. Termina los cinco pasos: «Base» abre desde entonces la página de siempre y no vuelve a salir el aviso.
5. En «Plano» deben verse paredes, puertas y ventanas en su sitio, y cada planta con su botón.
6. Arrastra un puesto y un lado del muro: cambian de sitio y se conservan el nombre, el horario y las puertas. Fuera de lo permitido, dice por qué.
7. Pulsa el botón de varios avisos en la ventana flotante: debe señalar el sitio, abrir la página o dar la orden que dice.

## Fantasmas e iconos (1.32.0)

1. Encarga un cajón con «Añadir una obra»: su silueta azul debe quedar en la casilla exacta y pasar a verde cuando lleven materiales.
2. Al terminarse, la silueta desaparece y queda el cajón en el mismo sitio y con la misma cara.
3. Traza un muro: se ve entero. Cada tramo construido deja de tener silueta; las puertas salen con su forma.
4. Pon un puesto de guardia, un aparcamiento y un punto de quema: cada uno lleva su icono, y el nombre sale con el ratón encima.
5. Aleja y acerca la vista: siluetas e iconos no se mueven de su casilla.
6. En «Ajustes», «Escenario», prueba «Solo al gestionar la base» y apaga las siluetas.

## Vista libre (1.33.0)

1. En la base pulsa Inicio: sale una barra arriba y WASD mueve la vista, no al personaje. Con la tecla de correr va más deprisa.
2. Repite con el juego en pausa: debe moverse igual, sin parpadeos ni volver al personaje.
3. Lleva la vista al otro lado de la base y pon un puesto, una obra y un aparcamiento: deben quedar en la casilla señalada.
4. Con «Añadir otra zona» de Last Ones Standing, la vista libre se abre sola y se cierra al terminar.
5. Esc vuelve al personaje sin abrir el menú. Con algo en la mano, el primer Esc lo suelta.
6. Con la vista lejos, deja que se acerque un zombi: debe volver sola y dejarte mover al momento.
7. En «Plano», el botón de la cámara lleva la vista a lo elegido.

## Autonomía de tu personaje (1.34.0)

1. En la base, con hambre o sed, abre la vista libre: la segunda fila de la barra dice qué hace y tu personaje camina, come y bebe.
2. Mándale algo con el botón derecho: debe hacerlo antes que nada y volver a lo suyo unos segundos después.
3. Cierra la vista libre y no toques nada durante 30 segundos: debe empezar igual. Al pulsar W se detiene y lo llevas tú.
4. Con el generador por debajo de la mitad y un bidón en el almacén, lo llena, devuelve el bidón y vuelve a empuñar su arma.
5. Con una botella medio vacía encima y otra vacía en el almacén, llena las dos; la del almacén vuelve a su contenedor.
6. De noche y con sueño, avisa diez segundos antes de acostarse. «Que deje esto» en la barra lo impide.
7. Con la linterna gastada y una pila en el almacén, la cambia. Con un vídeo sin ver y un televisor con corriente, lo pone y al acabar lo guarda.
8. Deja que se acerque un zombi: lo suelta todo al momento. En «Ajustes», «Escenario», cada tarea se apaga por separado.

## Pisos en la vista libre (1.35.0)

1. Abre la vista libre y pulsa W, A, S y D: se mueve la vista y tu personaje se queda quieto, también con CheatMenu Reborn activado.
2. Pulsa Re Pág: se ve el piso de arriba, con sus muebles, y un icono señala dónde está tu personaje. Av Pág vuelve a bajar.
3. Pausa la partida y repite el cambio de piso.
4. En el piso de arriba, elige una obra y ponla: debe quedar en ese piso. Prueba también con el menú de construcción del juego.
5. Sobre un lavabo o una ducha se ve una zona azul con una gota. Al poner ahí un recolector, el cartel dice a qué se conecta.
6. Vuelve a tu personaje: tiene que estar donde lo dejaste.

## La cámara se mueve de verdad (1.41.0)

1. En la base pulsa Inicio y mantén D: la vista se aleja y no vuelve. Tu personaje deja de verse y un icono señala dónde está. Repite en pausa.
2. Acerca y aleja con la rueda del ratón con la vista lejos: no debe saltar.
3. En la barra, el botón de las cuatro flechas: WASD vuelve a mover a tu personaje y la barra sigue abierta. Púlsalo otra vez.
4. Súbete a un techo, abre la vista y ciérrala con Esc mientras mantienes W: tu personaje no debe dar ningún paso hasta que sueltes la tecla.
5. Con la vista lejos, espera a que pasen unos minutos del juego: tu personaje sigue en su sitio y nadie lo da por desaparecido.

## Órdenes en la base y emisora (1.36.0)

1. Sin radio y desde la otra punta de la base, da una orden a alguien: la cumple. Sal de la base y repítelo: pide voz o radio.
2. Con la emisora militar en un sitio con corriente, espera diez minutos del juego: su ventana ya no pide pila y se puede encender.
3. Corta el generador: vuelve a pedir pila. Retírala con corriente y colócala en otro sitio sin ella: también la pide.
4. Con la emisora encendida y walkies en el mismo canal, envía a alguien a más de 2000 casillas: contesta.
5. En «Gente», «Ánimo», abre a alguien que necesite un día libre y pulsa «Dárselo».

## Conservas y agua de lluvia (1.37.0)

1. Deja en el almacén solo latas y un abrelatas. Quien tenga hambre va por las dos cosas, la abre y se la come.
2. Repítelo con el abrelatas en la mochila de otra persona de la base: se lo pide y lo usa.
3. Quita el abrelatas y los cuchillos: en «Base», «Qué falta» aparece «Hay latas y nada para abrirlas». «Buscar» lo añade a la lista.
4. Con el agua cortada, pon baldes fuera y espera a que llueva. De día, alguien lleva botellas vacías, las llena, las hierve y las guarda.
5. Sin cocina ni fuego, el agua se guarda sin hervir y lo avisa la misma lista.
6. Sin recolectores y con baldes vacíos en el almacén, los sacan fuera, hasta seis. Quien ordena la base no los vuelve a guardar.

## Mesa de radio de Knox Dominion (1.38.0)

1. Con Knox Dominion en marcha y en una región sin dueño, «Base», «Obras», «Añadir una obra»: aparece «Mesa de radio de mando».
2. Ponla dentro de un edificio de la base. Fuera, o en una región que ya tiene mesa o dueño, el cartel dice por qué no se puede.
3. Deja 4 tablas, 4 clavos, un martillo y una radio cualquiera en el almacén: la construyen. Acércate a la mesa y reclama la región.

## Planos (1.39.0)

1. «Base», «Obras», «Añadir una obra», «Ambientes completos», «Dormitorio para dos». Se ve entero bajo el cursor; R lo gira. Ponlo en un claro junto a la base.
2. Con tablas, clavos, bisagras, pomo, colchones y dos martillos en el almacén, trabajan dos o tres personas: suelo, armazones, paredes, techo, puerta y muebles.
3. En «Obras», el plano muestra el avance, quién está y lo que falta. La silueta va perdiendo lo que ya está hecho.
4. Sube a una terraza de la base y pon allí un ambiente: usa ese suelo y solo levanta lo que falta.
5. Pon la torre (Carpintería 6). La escalera sube a la terraza y no queda suelo encima de los peldaños.
6. Pon un corral. Al terminar, la zona aparece en el menú de animales del juego.
7. Deja un coche o un árbol en medio: el cartel dice que estorba.

## Aprender practicando (1.40.0)

1. En «Comunidad», «Formación», pon a alguien una meta de Carpintería. Deja más de diez tablas en el almacén y ninguna obra pendiente que las pida.
2. En sus horas libres toma una tabla y ensaya un rato; la tabla se gasta y la habilidad sube un poco. No repite hasta doce horas después.
3. Encarga un plano que nadie sepa hacer, como la torre: avisa de quién va a aprender Carpintería y hasta qué nivel.

## Cola de obras (1.42.0)

1. «Base», «Obras»: el título dice cuántas hay y cuántas caben. Elige una y a la derecha salen su estado, lo que falta y cuatro acciones.
2. Pulsa «Primera» en la última: pasa arriba y es la que empiezan si hay materiales.
3. En Ajustes, baja «Obras en cola como mucho» hasta las que tengas: «Añadir una obra» se apaga y dice por qué, y clic derecho en el suelo también lo dice.
4. Lleva el cursor sobre una pared: el motivo sale junto al ratón.

## Encargar desde el menú de construcción (1.43.0)

1. Abre el menú de construcción del juego y elige una pared de metal sin saber hacerla: bajo el botón original está «Encargar a la base». Púlsalo: sale el fantasma de la pared, gira con R y queda en la cola al colocarlo.
2. En «Obras» esa obra dice «falta el plano» y qué revista lo enseña. Deja la revista en el almacén: en un rato libre la lee quien más sabe de metalurgia.
3. Deja materiales, soplete, varillas y martillo: lleva los materiales al sitio, toma las herramientas, construye y devuelve lo que sobra.
4. Prueba un mueble, un suelo, una valla y una puerta sin marco: la puerta no se deja poner y dice por qué.
5. Con materiales y plano, el botón original sigue igual: construyes tú.

## Generador de la base (1.44.0)

1. Con el generador de la base vacío y un bidón lleno en el suelo de la base, alguien de tareas lo recoge, lo llena y lo enciende. El bidón acaba en el almacén.
2. «Base», «Qué falta»: la fila «Generador» dice cuánta gasolina tiene y si da luz a toda la base.
3. Ve al rincón más alejado y a la última planta: lámparas, neveras y radios funcionan.
4. Apágalo: a los pocos segundos se quedan sin luz los mismos sitios. No lo vuelven a encender.
5. En Ajustes, «Base», quita «Luz del generador en toda la base»: solo queda la de alrededor.

## Platos completos (1.45.0)

Pon a alguien en tareas de la base con la cocina como lo primero.

1. Con una olla, agua corriente, una cocina con luz y tres verduras o carnes: recoge todo, llena la olla, añade los ingredientes, la cocina y la sirve. En «Base», «Cocina», «Estofado» dice quién lo prepara.
2. Encarga «Pasta» con una olla, un paquete de pasta, una lata de tomate y un abrelatas: abre la lata, pone la pasta en agua, añade el tomate y la cocina. El abrelatas vuelve al almacén.
3. Encarga «Tarta» sin que nadie sepa la receta: dice «Nadie sabe la receta» y qué revista la enseña. Guarda la revista: la lee quien mejor cocina, y después hace la masa, la pone en el molde, la rellena y la hornea.
4. Corta el agua y deja diez botellas llenas: usan algunas y respetan un litro por persona.
5. Pon una barbacoa dentro de casa: no la usan y la página dice que está bajo techo. Al aire libre, sí.
6. Mientras cocina, ordénale «Sígueme»: al volver, lo que llevaba encima acaba en el almacén.
7. En Ajustes, «Comida», apaga «Preparar platos completos»: cocinan como antes.

## Heridos en misión y Enhanced apagado (1.45.1)

1. Con «Misiones: ante el peligro» en «Volver heridos», manda a una zona a dos personas que te estén siguiendo y ve con ellas. Si a una la muerden mientras registra, vuelve ella sola; con «Volver todos», vuelven las dos, y con «Aguantar», ninguna.
2. Repite con alguien que lleve solo un arma de fuego y se quede sin balas: vuelve. Si lleva también un arma de mano, sigue.
3. Cuando Last Ones Standing se actualice antes que Enhanced, al entrar debe avisar de que Enhanced se apagó solo, y en Ajustes, «Sistema», figurar como «apagado».

## Ocio: rocola, recreativas, cine y CD (1.46.0)

Pon la rocola y una recreativa dentro de la base, con corriente, y espera unos segundos cerca.

1. Botón derecho en la rocola, «Encender»: tu personaje va hasta ella y suena música en bucle, más baja al alejarte. En «Comunidad», «Ocio», dice «suena: canciones viejas».
2. Con tres CD de música encima, «Poner los discos que llevas (3)»: sube al nivel 2 y suena el último. Un audiolibro no cuenta. «Otro disco» cambia de música; cada hora de juego cambia sola.
3. Corta la corriente: se calla; al volver, suena. Al anochecer se calla y por la mañana vuelve. Apágala tú: nadie la enciende en doce horas.
4. Sin tocarla, con gente en tareas de la base y ratos libres: alguien la enciende y mete, de uno en uno, los CD de música del almacén.
5. Botón derecho en la recreativa, «Jugar»: suena la máquina, tarda cerca de un minuto y da puntos. Si alguien supera tu récord, avisa. Mientras juega otra persona, la opción sale apagada.
6. Guarda en el almacén una película y un vídeo que enseñe algo, con una tele con corriente: ponen la película, alguien se sienta a verla y al final la cinta vuelve al almacén y la tele se apaga.
7. Levanta la rocola con discos dentro: caen al suelo.
8. Con zombis cerca y volumen alto, se acercan. En Ajustes, «Ánimo», «La música atrae zombis» lo quita.
9. Deja a tu personaje aburrido sin tocar nada: pone la rocola o juega.
10. Con Knox Dominion, pasa un día de juego con territorios: el registro ya no debe mostrar «getOptionByName … is null» con `FW_Rewards.lua`.

## Conducir solo hasta la base (1.47.0)

Lejos de la base, con un vehículo que funcione y su llave.

1. Mantén V junto a él, «Los Nuestros», «Conducir solo hasta la base»: tu personaje va, sube, arranca y conduce. Los que te siguen y están cerca suben antes, si hay sitio.
2. A mitad de camino pulsa una tecla de conducir: dice «Conduces tú» y el vehículo responde al momento, sin acelerar ni frenar por su cuenta.
3. Vuelve a pedírselo desde dentro (con la V) y elige «Dejar de conducir solo».
4. Déjalo llegar: aparca cerca de un aparcamiento marcado o en la carretera junto a la base, y apaga el motor. Tu personaje se queda dentro.
5. Sin llave, sin batería, con poca gasolina o con algo enganchado: la opción sale apagada y dice por qué.
6. Con zombis o un choque en la carretera: los rodea o se rinde y te avisa. Baja del vehículo en marcha: deja de conducir.
7. Guarda y carga a mitad de camino: el vehículo sigue ahí, sin nada enganchado, y conduces tú.
8. En Ajustes, «Tu personaje», cambia «Velocidad al conducir solo».

## Siempre por caminos y reparto de tareas (1.48.0)

1. Lejos de la base, con un camino de ripio cerca, «Conducir solo hasta la base»: arranca a los pocos segundos. Sigue la carretera y el ripio, también en las curvas, sin cortar por el pasto.
2. Deja un vehículo atravesado en el camino: lo rodea pegado a él y vuelve enseguida.
3. Aparca en mitad del campo y pídeselo: va al camino más cercano por lo más corto.
4. «Vuelve a la base» a alguien con vehículo: también va por caminos y lo deja en un aparcamiento marcado o en la calle, no en el terreno.
5. En Ajustes, «Conducir siempre por caminos» desactivado: vuelve a cortar como antes.
6. Abre «Prioridades» de Enhanced con todo en automático («Auto»): nadie tiene más de dos 1, y Obras tiene un encargado y un apoyo.
7. Sal con quien lleva Medic: en unos segundos el 1 pasa a otro, y vuelve a su dueño al regresar.
8. Fija a mano un 1 o un «apagado»: se respeta y los demás se ajustan.
9. Con «Reparto equilibrado de tareas» desactivado, los números son los de Enhanced.

## Notas en el mapa, viajes, destino y convoy (1.49.0)

Notas en el mapa:

1. Fuera de la base, acércate a un grupo de más de 10 zombis hasta verlo y abre el mapa: hay una nota. Con 25 o más es una horda.
2. Pasa el ratón por la nota: dice qué es, quién lo vio y hace cuánto. Clic derecho: señalar o borrar. Fuera de una nota, el clic derecho hace lo de siempre.
3. Mata al grupo y pasa por el sitio: la nota desaparece.
4. Con el minimapa abierto, las notas también salen ahí. En Ajustes, «Notas en el minimapa» las quita.
5. Manda a alguien fuera contigo y que vea una horda antes que tú: te avisa, con quién la anotó. Sin radio y lejos, no sale hasta que vuelva.
6. Un camino tapado de lado a lado por vehículos: a los 8 segundos se anota. Pide después una ruta por ahí: lo rodea si hay otro camino.
7. Gente hostil y la base de un grupo que no sea amigo: se anotan al verlos.
8. «Misiones», «En el mapa»: la misma lista. «Misión: marcar zona en el mapa» sobre una horda anotada: lo advierte.
9. Marca una zona con tres personas elegidas y pulsa «Enviar»: salen las tres, no solo una.

Conducir a un punto y registro de viajes:

10. Mantén V junto a un vehículo, «Los Nuestros», «Conducir solo a un punto del mapa»: se abre el mapa, clic en el destino, sale la ruta y al confirmar conduce. Junto a una carretera, va a ella.
11. A mitad de camino, «Cambiar el destino en el mapa»: sigue hacia el nuevo sin parar. Mover el mapa con el teclado no te devuelve el volante.
12. Un destino demasiado lejos para la gasolina: lo dice y no deja confirmar.
13. Al terminar, «Misiones», «Viajes»: está el viaje, con atascos y paradas. «Ver la ruta en el mapa» la dibuja y se quita al cerrarlo.

Convoy:

14. Con dos personas siguiéndote y otro vehículo cerca, al volante: mantén V, «Los Nuestros», «Que me sigan en otro vehículo». Van detrás, por tu camino.
15. A 80 km/h dejan mucho más hueco que a 20, y al frenar en seco no te embisten. Al parar quedan en fila, sin pegarse.
16. Con «El convoy guarda la distancia» desactivado, van como en LOS: todos a 12 casillas.

Grupo:

17. «Comunidad», «Formación»: «Falta en el grupo» coincide con las habilidades de tu gente.
18. En «Equipo», pasa el ratón por los números: al pie dice por qué. En uno fijado a mano, «Lo fijaste tú».

## Conducir solo: viajes largos (1.49.1)

1. A miles de casillas de la base, «Conducir solo hasta la base»: sale en cuanto están todos sentados, sin tener que mover antes el vehículo.
2. Pídelo con una tecla de conducir pulsada, o mientras tu personaje hace otra cosa: dice qué está esperando y sale al terminar.
3. Con alguien que te sigue y aún no subió: dice a quién espera.
4. Tapa el camino por completo con vehículos: lo intenta tres veces y luego dice que no consigue pasar, sobre el personaje y en los avisos.
5. En «Misiones», «Viajes», ese viaje dice por qué dejó de conducir.
6. «Conducir solo a un punto del mapa», muy lejos: la ruta sale al momento.
7. Desde Riverside el juego no tiene carreteras marcadas: dice que no conoce un camino y pide acercarse a una carretera.

## Encargar desde Neat Building (1.49.2)

Con Neat Building activo y en la base:

1. Elige una estructura para la que no tengas materiales: bajo sus materiales está el botón «Encargar a la base». Púlsalo, coloca el fantasma y queda en la cola de obras.
2. Doble clic en la misma: sale el mismo fantasma, no el rojo de Neat Building.
3. Con los materiales encima, el doble clic sigue siendo para construirla tú.
4. Lejos de la base, el doble clic saca el fantasma rojo de Neat Building, como siempre.

## Formación: quién aprende qué (1.50.0)

1. «Comunidad», «Formación»: a la derecha sale quién aprende ahora, con su habilidad y su escala de nivel. «Quitar» lo anula y el pie lo dice con su nombre.
2. Abre una habilidad de «Falta en el grupo»: cada persona tiene su botón «Elegir». Al pasar el ratón, el pie dice quién aprenderá qué y hasta qué nivel, y la escala lo adelanta.
3. Pulsa el séptimo cuadro de alguien: su meta pasa al nivel 7. Un cuadro que ya tiene lleno no cambia nada.
4. Quien ya aprende otra cosa lo dice. Al elegir, la habilidad pasa al grupo «Aprendiendo».
5. Con el juego en español de Argentina, «Sastrería» se lee bien.

## Orden de las obras, desguace, bolsas y Esc (1.51.0)

1. «Base», «Obras»: sube y baja una obra con las flechas, y arrastra otra por su fila. El muro está en la misma lista. Con una obra con materiales delante, nadie trabaja en el muro; súbelo al primero y empiezan con él.
2. Guarda, sal y vuelve: el orden es el mismo.
3. Deja en la base solo una caja de clavos cerrada y encarga algo que los pida: alguien la abre. Lo mismo con semillas o verduras dentro de un saco guardado en un mueble.
4. En un taller, clic derecho en un elevador: «Desmontar el elevador de autos» pide máscara y soplete. Con ambos, tu personaje se acerca, corta, y el elevador entero desaparece dejando metal.
5. Mantén V junto a un auto entero con el motor apagado: se puede cortar. Con alguien dentro, en marcha o remolcado, la opción sale apagada y dice por qué.
6. Con AdminOptions activo, en un auto entero solo sale nuestra opción; en uno quemado, la suya.
7. Abre el panel y pulsa Esc: se cierra sin que salga el menú del juego. Con el cursor en el buscador, el primer Esc también lo cierra. La pestaña, los avisos y el botón siguen en la pantalla.
8. Todas nuestras opciones del clic derecho, en el suelo, el mapa, los vehículos y la rocola, tienen su icono.
9. Toma un carro ligero (bolsa de ruedas, carrito de jardín) y mantén la tecla de interactuar: lo suelta. Pide a alguien que lleve uno: lo lleva con las dos manos y no lo deja y toma sin parar.

## Huerta y ejercicio (1.53.0)

1. Con una parcela sembrada de cereal y sin secadero ni molino, «Base», «Qué falta» lo dice. «Elegir sitio» saca el fantasma del secadero; al ponerlo, el aviso desaparece.
2. Con plantas recién sembradas y sin abono guardado sale «Plantas sin abonar». Deja un saco de compost o de fertilizante en un contenedor del almacén: el aviso se va y alguien abona.
3. «Cocina» enseña la fila «Huerta» con las plantas y lo que falta por abonar.
4. «Gente», «Ejercicio»: todos salen apagados y nadie entrena por su cuenta. Enciende hoy para alguien: su horario gana una hora de deporte y, al llegar, entrena. Apaga ese día: a esa hora trabaja.
5. Con el secadero y el molino hechos, quien cocina seca el cereal, lo trilla y lo muele.

## Mudanza con plan (1.54.0)

Hazlo con una copia de la partida. Lo que ninguna prueba automática puede confirmar está en los puntos 3, 6, 7 y 9.

1. «Base», «Mudanza», «Preparar una mudanza»: en unos segundos sale la lista con las cajas, camas y colectores contados. La base no cambia.
2. Elige el edificio nuevo. «Limpiarla de zombis» baja según los matas y se marca sola.
3. «Cajas», «Colocar uno a uno»: sale la silueta de cada caja, se gira con la tecla y, tras cada clic, aparece la siguiente. Las siluetas se quedan en el escenario. Apila dos.
4. «Repartir los que faltan» coloca el resto sin tapar puertas; los colectores quedan al raso.
5. Con la radio encendida en las dos bases y un aparcamiento marcado, sale «Todo listo: empieza la mudanza» sin pulsar nada.
6. En la base vieja, cada persona va a una caja, la levanta y va al vehículo. Al llenarse salen. Si tardan más de hora y media de juego, suben el resto de una vez.
7. Con lo esencial entregado sale el aviso del relevo: la base es la nueva, los de la vieja van hacia allí y quien lleva el huerto se queda. Al llegar tú, cada caja aparece en su silueta con su contenido y sus marcas.
8. Siguen los viajes hasta vaciar la vieja. Vuelve a ella: no queda nada repetido.
9. Con animales y un corral terminado en la nueva, aparecen en él con su nombre y su edad. Sin corral, siguen en la vieja.
10. Con un mueble que se rompe al levantarlo y nadie con nivel 3 del oficio, el mueble se queda y su contenido viaja.
11. «Dejar la mudanza» antes del relevo: lo cargado vuelve a su sitio.

## Reunir las cosas y taller (1.55.0)

Ninguna prueba automática puede confirmar que el personaje llega a cada sitio: fíjate sobre todo en 1, 3 y 5.

1. En la base, con las manos vacías, abre la ventana de fabricar. Las recetas cuentan lo guardado en cualquier almacén. Fabrica algo con materiales de dos cajas lejanas: va a las dos, vuelve a la mesa si hace falta y lo hace.
2. Cierra la ventana: en unos segundos devuelve las herramientas a su contenedor. Con la ventana abierta, no.
3. Elige una pared para la que no llevas nada y ponla. El fantasma se quita, sale «Reúno lo que hace falta» y al volver la construye. Con algo de muchos troncos, hace varios viajes y los deja junto a la obra.
4. Muévelo a mitad: deja de reunir y lo dice. «Romper toda la ropa» y opciones parecidas del clic derecho solo ven lo de siempre.
5. Cocina con la ventana de Project Cook y con la del juego: va por los ingredientes.
6. Mantén V junto a un vehículo viejo de la base, «Taller». Sale su icono encima y nadie lo elige para viajar.
7. Mantén V junto a él, «Entrenar mecánica aquí»: trae las herramientas, entrena y las guarda. Con la autonomía encendida lo hace solo, una vez cada doce horas del juego.
8. Quita una rueda o la batería a otro vehículo de la base: alguien libre la saca del taller, la guarda, y el mecánico la pone. Con la V, «Ponerle repuestos del taller» lo haces tú.
9. Dale a alguien la meta de aprender mecánica: en un rato libre ensaya con el vehículo del taller.

## Sacos de dormir (1.56.0)

1. Con más gente que camas, guarda un saco enrollado en un contenedor de la base. En la hora siguiente de juego alguien lo extiende dentro de la casa y quien no tenía cama pasa a tenerla. Esa noche duerme en él.
2. Repite con el saco dentro de una mochila guardada, y con una cama marcada como enfermería vacía: también se extiende.
3. Con todos con cama, los sacos guardados se quedan donde están.

## Tirones al pensar (1.56.1)

1. Con el Medidor encendido y varios supervivientes libres en la base, compara en el registro los «Tiron de … Brain.tick» con los de antes. Si quedan, la línea nombra ahora la conducta («Hacer …», «Pensar …» o «Almacen.…»).
2. Con ellos trabajando, marca una caja para una categoría nueva: la usan enseguida.

## Tirones al elegir tarea y huerto al conducir (1.57.0)

1. Juega un rato en la base con varios supervivientes en automático y el Medidor encendido. No deben quedar tirones de casi un segundo con «Hacer order». Si alguno pasa de 100 ms, el registro nombra ahora la tarea («Auto.BaseSort.step», «Cook.step», «Mirar wood»…).
2. Deja algo en una caja marcada para otra cosa. En menos de un minuto, si hay alguien libre, lo lleva a su sitio. Tras marcar una caja nueva tardan unos segundos en empezar: la base se mira poco a poco.
3. Ponle a alguien un nivel 1 en una tarea: sigue yendo antes que las demás.
4. Pide que te lleven a la base entrando por el lado del huerto, y manda volver a un superviviente en otro vehículo. Ninguno pisa las parcelas ni los surcos sueltos, aunque tenga que rodear. Al aparcar, tampoco.
5. Con una parcela que cierre el único paso hasta el aparcamiento, el vehículo la cruza: no se queda fuera.

## Rueda de los vehículos, planos y despensa (1.58.0)

1. Mantén V junto a un vehículo y dentro de él: sale «Los Nuestros» en la rueda del juego y abre la nuestra, con todo lo que antes estaba en el clic derecho. «Volver» regresa. En el clic derecho ya no queda nada nuestro sobre vehículos.
2. Desguaza un auto sin marcar: empieza sin preguntar. Marca otro como del grupo: pide confirmación.
3. Con un punto de quema puesto, clic derecho encima: «quitar». A cuatro casillas: «traer aquí». Lejos o en otra planta: ninguna de las dos.
4. «Obras», «Añadir una obra», «Bases completas»: pulsa un plano. Se dibuja abajo a la izquierda; gira con un clic y el botón cambia entre por fuera y cada planta. Elige otro acabado: cambian el dibujo y el material.
5. Encarga un plano pequeño con acabado cuidado y otro de troncos. Las paredes salen de ese acabado. Un porche lleva postes y se puede entrar por la puerta.
6. Encarga encima de una habitación rústica el mismo plano con acabado cuidado: cambian las paredes y no se repite el resto.
7. Juega un rato en la base con el Medidor encendido y cajas muy llenas. No deben quedar tirones con «Tidy» en el registro.
8. Con dos generadores conectados y «Luz en toda la base», uno se apaga y queda de reserva. Si el otro se queda sin gasolina, se enciende el de reserva. Knox Dominion no pone uno nuevo en tu base.
9. Con poca comida, «Qué falta» dice cuánta hay de verdad, lo podrido y las plantas. «Salir a buscar» manda a alguien, aunque tenga hambre.

## Acabados de piedra, ladrillo y metal, y canal de la base (1.59.0)

1. «Obras», «Añadir una obra», un plano con paredes: salen nueve acabados. Los de piedra y ladrillo piden albañilería; los de metal, soldadura; todos, también carpintería. En una terraza sin paredes no salen.
2. Encarga algo pequeño en ladrillo, con ladrillos, una paleta, un saco de hormigón y un cubo vacío en el almacén, y agua cerca. Quien construye toma el cubo, lo llena, mezcla junto a la obra y levanta dos paredes por cubo. Al acabar, el cubo vacío vuelve al almacén.
3. Quita el cubo del almacén a mitad de obra: la obra dice «falta: Cubo». Al devolverlo, sigue en el intento siguiente (unos cinco minutos reales).
4. Encarga una pared de metal sin que nadie sepa hacerla: dice que falta el plano y qué revista lo enseña. Con la revista en el almacén, la leen y construyen.
5. Con un soplete casi vacío y una bombona de gas guardada, quien suelda la lleva a la bombona, lo recarga y sigue. La bombona no se mueve.
6. Encarga en metal encima de una habitación de chapa: cambian las paredes. En ladrillo encima de una de madera: las paredes que ya había se quedan.
7. Abre un walkie-talkie, una emisora y la radio de un vehículo: al final del desplegable sale «Mi base» con su canal. Elígelo y pulsa «Sintonizar». Repítelo con Neat Rocco encendido y apagado.
8. Cambia el canal del grupo en «Base», «Radio»: al volver a abrir cualquier radio, sale el nuevo. Una radio comercial que no llegue a esa frecuencia lo dice.

## Accesorios de armas con Attachments UI y Gunsmith (1.60.0)

1. Con los dos mods, lleva una Glock y una funda de empuñadura, lejos de cualquier mesa. Abre Attachments UI y pasa por la funda: dice que hay que acercarse a una superficie de trabajo.
2. Junto a una mesa, la misma funda ya no sale en gris. Un clic la monta con la animación de Gunsmith.
3. Una mira sin destornillador: lo pide por su nombre. Con uno en un mueble cercano, se puede, y el personaje lo toma antes.
4. Un silenciador sin boca roscada dice qué pieza va antes. Quitar esa boca con el silenciador puesto dice qué hay que retirar.
5. Con otra funda ya puesta, elegir la nueva quita la primera y pone la segunda. «Quitar» en el menú del hueco también funciona.
6. Un arma del juego o de otro mod se comporta como siempre. Sin uno de los dos mods, no cambia nada.
7. Abre el comercio con quien lleve un arma o algo favorito: se abre y dice por qué no lo entrega.

## Puntería contra personas con Gunsmith (1.61.0)

1. Con Gunsmith, en «Ajustes», «Combate» salen «Mejor puntería contra personas» y «Acierto que se recupera». Sin Gunsmith, no salen.
2. En una partida de prueba, dispara veinte veces a alguien hostil a unas siete casillas, quieto y sin casco. Apaga la ayuda y repite: los aciertos bajan mucho.
3. Con la ayuda encendida, mira el arma en Gunsmith antes y después de disparar: su precisión no cambia.
4. Con uno de los tuyos delante del enemigo, el tiro no mejora.
5. Con «Acierto que se recupera» a la mitad, el resultado queda entre los dos.

## Combate más fluido (1.61.1)

1. Inicia el juego sin `-debug` y con el Medidor encendido. Sal lejos de la base con la mochila llena y deja al grupo en ella: «Contacto», «Leer estado» y «Pedido resumen» no deben salir entre lo más caro.
2. Combate un par de minutos contra otra facción: mientras apuntas no deben apuntarse tirones con repasos de la base.
3. Apaga tu radio, enciéndela y dásela a alguien: el panel lo refleja en menos de un segundo.
4. Con la emisora de la base encendida, habla por radio desde muy lejos: se sigue pudiendo. En otro canal, no.
5. Mientras alguien ordena la base, saca cosas de la caja que está mirando: no aparece ningún error y al rato sigue ordenando.
6. Con la base ordenándose, aléjate de golpe (viaje rápido o modo dios): no aparece «scanMoves» en el registro.

## Modo dios y dibujo de las obras (1.61.2)

1. En una copia de la partida, enciende el modo dios del menú de trucos y déjate disparar de cerca por varios enemigos a la vez: la salud no baja. Apágalo: vuelven a herirte.
2. Con varias obras y el muro a medio hacer, mueve la cámara, cambia el zoom y sube de planta: las siluetas siguen en su sitio y aparecen en menos de un segundo.
3. Con el Medidor encendido y las obras en pantalla, «Obras y sitios en el escenario» gasta menos que antes (era de 2 a 4 por ciento, con picos de 15).
4. Abre la ventana de la base de LOS en la pestaña de almacén y déjala abierta: ya no hay un parón cada cinco segundos. Al pulsar algo en ella se actualiza al momento.
5. Abre el mapa con el Medidor encendido: si se detiene, el registro dice «Mapa: …» con lo que tardó cada parte.
