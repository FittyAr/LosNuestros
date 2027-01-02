# Los Nuestros

Mod de Project Zomboid 42.23 para dirigir a tu comunidad desde un panel: quién es cada uno, cómo
está, qué hace y qué orden puedes darle, de viva voz o por radio.

![Panel de Los Nuestros](docs/img/panel.png)

*Composición de ejemplo generada con `tools/captura.py`; no es una captura del juego.*

> **Versión 1.61.2.** Está completa y pasa todas sus pruebas, pero son simulaciones: de la 0.5.0 en
> adelante falta recorrerla dentro del juego. Guarda una copia de tu partida. Todavía no está en el
> Workshop. Lo siguiente está en la [hoja de ruta](CLAUDE.md#hoja-de-ruta).

## Requisitos

| Mod | Mínimo | |
|---|---|---|
| [NeatUI Framework](https://steamcommunity.com/sharedfiles/filedetails/?id=3508537032) | 1.0.12 | Obligatorio |
| [Last Ones Standing](https://steamcommunity.com/sharedfiles/filedetails/?id=3830310103) | 1.5 | Obligatorio |
| [Last Ones Standing: Enhanced](https://steamcommunity.com/sharedfiles/filedetails/?id=3861069662) | 1.13.0 | Obligatorio |
| [Unified Carts](https://steamcommunity.com/sharedfiles/filedetails/?id=3841311674) | 0.95.2 | Obligatorio |
| Los Nuestros: carros | 1.0.1 | Obligatorio; se instala junto a este |
| [Knox Dominion](https://steamcommunity.com/sharedfiles/filedetails/?id=3861883568) | 3.8 | Opcional |
| [Aftermath](https://steamcommunity.com/sharedfiles/filedetails/?id=3861471562) | 1.33.0 | Opcional: recogen la basura que deja |
| [Attachments UI](https://steamcommunity.com/sharedfiles/filedetails/?id=3816324722) y [Gunsmith](https://steamcommunity.com/sharedfiles/filedetails/?id=3813655486) | 1.0.11 | Opcionales: con los dos, la ventana de accesorios dice qué falta para montar una pieza y la monta. Con Gunsmith, mejor puntería contra personas |

Solo para un jugador. No es compatible con Bandits, que usa otro sistema de personajes.

## Instalación desde el código

```bash
python3 tools/ln.py install
```

Reinicia el juego, activa el mod junto a los obligatorios y empieza una partida. El panel se abre
con **F7** o con el botón de la pantalla. La [guía de pruebas](docs/PRUEBAS.md) recorre lo principal.

## Uso

- «Equipo» tiene una fila por persona. Un clic en un icono da esa orden; en verde, lo que ya hace. La
  primera fila vale para todos.
- Con el cursor sobre un icono se lee su nombre y, al pie, la explicación o por qué no se puede.
- «Trabajo en la base» muestra el nivel de cada tarea, de 1 (lo primero) a 4, o «-» si no la hace. Es la misma tabla que
  «Prioridades» de Enhanced. Un clic la pone la primera o de nuevo en automático; el clic derecho cambia el nivel. El
  punto naranja marca lo que fijaste tú, y «Repartir el trabajo solo» lo deja todo en automático.
- El maletín abre el inventario de esa persona: cerca, junto al tuyo; lejos, para mirar lo que lleva.
- La ventana se arrastra más allá de los bordes. Con doble clic en el título se pliega y se abre al pasar el ratón.
- Un clic en un nombre abre todas sus órdenes, su rol y sus necesidades.
- «Avanzado» cambia a la ventana completa de Last Ones Standing y Enhanced; «Modo simple» vuelve.
- «Ayuda» dice qué te falta para empezar y cómo se usa cada parte.
- «Ajustes» cambia las opciones de la partida y muestra las versiones de los mods. En «Depuración» hay un medidor de FPS y un registro
  detallado: vienen apagados y solo hacen falta para buscar un problema.

![Página de ayuda](docs/img/ayuda.png)

### Búsqueda

![Página de búsqueda](docs/img/busqueda.png)

En «Búsqueda» marcas lo que falta por tipo o escribes el nombre de un objeto, fijas cuánto y envías a
quien tengas elegido. Varias personas suman para las mismas cantidades y vuelven al completarlas.

Cerca de ti registran contenedores de verdad. Lejos el juego no carga los edificios, así que lo que
encuentran se calcula según las habitaciones de cada uno y, si es un objeto concreto, según lo raro que
sea: el color de la cantidad avisa. Si en la base ya hay de eso, la fila dice cuánto y a qué distancia: pulsa su
señal y una flecha te lleva. Hace falta un almacén de Last Ones Standing
en la base para que guarden lo que traen; sin él, vuelven cuando no pueden cargar más.

### Base y reservas

![Página de la base](docs/img/base.png)

Marca la base y el almacén con el menú de Last Ones Standing. Nadie trabaja mientras te siga: en «Quién
trabaja» ves qué hace cada uno, y un botón lo asigna a la base. En «Ajustes» decides si pueden tocar las
luces.

- **Qué falta en la base:** camas, sitio, cubo de basura o agua, con lo que hay que hacer en cada caso.
- **Orden:** llevan cada cosa al contenedor de su categoría, que se elige en «Avanzado». Si una se llena, el mod le
  dedica uno vacío. «Reordenar la base» lo pone en marcha ya.
- **Reservas:** cuánto debe haber siempre en la base, en una sola lista. Cada fila es un tipo (20 de comida, valga lo que
  valga) y dentro van los objetos concretos (20 vendas, 50 clavos). Vienen con cantidades recomendadas según cuántos sean y
  cambian con el grupo; si tocas una, se queda la tuya. Lo que falta lo fabrican o salen a buscarlo.
- **Basura y camas:** los cubos de la base se usan solos y las camas libres se reparten entre quienes no tienen.
  Si no quedan, extienden un saco de dormir o un catre de los guardados, también si está dentro de una mochila.
  Quien vigila de noche comparte cama con quien duerme de noche, y las parejas duermen juntas. Las armas rotas y lo que pasa
  de un tope de prendas o armas iguales va al cubo. La ropa de tela se rasga antes, si faltan trapos.
  Con el cubo lleno, queman la basura en tu punto de quema.
- **Si no llegan a algo:** dicen por qué (puerta con llave, tapiada, muebles delante) y un botón señala dónde.
- **Radio:** qué le falta a cada uno para oírte y un botón para arreglarlo. Con una radio de aficionado encendida en la base,
  te oye quien esté en ella aunque no lleve walkie. Con Knox Dominion, tu mesa de mando también sirve.
  En cualquier radio, el desplegable de canales termina con «Mi base»: se elige y se sintoniza sin recordar el número.
- **Avisos:** una ventana flotante y translúcida, siempre a la vista, con lo último que pasó: salidas, peligro, base, llegadas y bajas.
  El ratón la atraviesa; al pasar por encima sale una barra para moverla, fijarla u ocultarla. En «Ajustes», «Avisos», se eligen el
  fondo, el ancho, cuántos se ven, cuándo se quitan y si además salen sobre tu personaje. Los repetidos se agrupan.
  Los marcados con una flecha se pueden atender: pasa por encima y sale su botón, que señala el sitio, abre la página o da la orden.
- **Vehículos:** vacían el maletero de todo lo aparcado en la base, salvo el que desmarques.
- **Conducir solo hasta la base:** junto a un vehículo, mantén V, «Los Nuestros», y tu personaje sube, espera a quienes te siguen y conduce hasta
  un aparcamiento marcado o la carretera más cercana. Cualquier tecla de conducir te devuelve el control.
- **Conducir a un punto del mapa:** la misma rueda abre el mapa. Haz clic en el destino, mira la ruta y confirma. Avisa si pasa
  junto a algo peligroso y en marcha se puede cambiar.
- **Convoy:** al volante, mantén V, «Los Nuestros», y «Que me sigan en otro vehículo». Van en fila por tu mismo camino, con más hueco cuanto más
  rápido vayas, y avisa si alguien se queda atrás o se pierde.
- **Notas en el mapa:** hordas, gente hostil, bases ajenas, caminos cortados, atascos y caídos se anotan solos cuando tú o los tuyos
  los ven. Las rutas los evitan, las misiones avisan y se borran al ver el sitio despejado. Quien no tiene radio lo cuenta al volver.
- **Registro de viajes:** por dónde fue cada vehículo, dónde se atascó y dónde paró, con la ruta en el mapa. Se puede apagar.
- **Siempre por caminos:** tu personaje y tus supervivientes van por carretera o por caminos de ripio. Solo salen de ellos para
  rodear un obstáculo, y al salir o al llegar si no hay camino hasta allí. Rodean también el huerto y cualquier surco.
- **Reparto equilibrado:** las tareas en automático se reparten entre todos. Cada una tiene un encargado, nadie carga con más de
  dos en primer lugar y quien está fuera no cuenta hasta que vuelve. Lo que fijes a mano no se toca.
- **Por qué cada número:** en la tabla de «Equipo», pasa el ratón por una tarea y al pie dice por qué esa persona tiene ese nivel.
- **Lo que le falta al grupo:** en «Comunidad», «Formación», qué no sabe hacer nadie, qué sabe solo una persona y quién puede aprenderlo.
- **De quién es cada vehículo:** mantén V junto a él, o en «Misiones», y elige: del grupo, solo tuyo o de las
  personas que digas. Con «Vuelve a la base», quien esté lejos va en uno cercano que tenga permitido.
- **Cocina:** sirve una cocina con luz, una hoguera, una estufa, una chimenea o una barbacoa de carbón o de
  gas. Si solo hay un microondas, también, sin meter metal.
- **Platos:** estofados, sopas, salteados, asados, pasta, arroz, pizza, tartas, bocadillos y ensaladas, con todos sus pasos: recipiente, agua, masa, ingredientes, fuego y mesa. Usan lo que antes caduca. En «Base», «Cocina» se ve qué le falta a cada uno y se puede encargar.
- **Recetas de cocina:** quien mejor cocina lee las revistas guardadas en la base; las que faltan se buscan en las salidas y las que tú sabes las explicas.
- **Mesa:** sirven la comida en una mesa cercana a la cocina y comen de ahí; con clic derecho en una mesa eliges cuál.
  Lo que sobra vuelve a la nevera.
- **Despensa:** con clic derecho en una nevera o un armario eliges dónde guardan la comida hecha. La página avisa de
  lo que está por estropearse, y lo crudo que sobra lo llevan al congelador. Lo podrido va al compostador.
- **Conservas:** con hambre sacan latas, tarros y dulces del almacén, y buscan con qué abrirlos aunque el abrelatas lo
  lleve otra persona. Si no hay ninguno, aparece en «Qué falta en la base».
- **Lluvia:** con el agua cortada recogen la de los baldes y ollas que haya al aire libre, la hierven en una cocina o un
  fuego, la guardan en botellas y, si no hay recolectores, sacan a la lluvia los recipientes vacíos del almacén.
- **Medicina:** cada herido dice qué necesita, y solo si no lo hay en la base. Un clic lo añade a la lista de búsqueda.
- **Guardias:** los puestos son los mismos que los de «Puestos» en Enhanced. Si asignas a alguien, se respeta; los que
  no tienen a nadie los cubre cada noche una persona descansada, que se releva al cansarse.
- **Órdenes sin distancia:** dentro de los límites de la base te oyen todos, estén donde estén. Fuera, por voz o por radio.
- **Emisora:** una radio de aficionado o militar encendida en la base da contacto con quien esté en ella y repite la señal de los walkies de su
  mismo canal, sin límite de distancia. Donde hay corriente funciona sin pila.
- **Ejercicio:** nadie entrena si no se lo pides. Se encienden los días de la semana de cada persona y su horario gana una hora de deporte.
- **Horario:** qué hace cada persona a cada hora, en la misma tabla que Enhanced. En sus horas de sueño, ocio o
  ejercicio no se le encarga nada, y quien tiene horas de guardia es la primera opción para los puestos.
- **Generador:** con el de la base encendido hay luz en toda la base, no solo a su alrededor. Lo llenan con cualquier bidón del almacén, del suelo o de una caja sin marcar (los maleteros, si lo activas) y lo vuelven a encender si se paró por falta de gasolina. «Qué falta» dice cuánto le queda.
- **Zonas a oscuras:** señala los puestos de guardia donde falta una lámpara.
- **Cuerpos:** marca hasta cinco puntos de quema. Hacen falta gasolina y mechero.
- **Montar la base:** sin base, el botón «Base» abre un asistente de cinco pasos: la casa, el almacén, las camas, la defensa y la gente.
  La casa se elige con un clic en el edificio y el almacén, con un clic en un mueble. Se desactiva en «Ajustes».
- **Plano de la base:** en «Base», «Plano», la casa desde arriba con todo lo que has puesto. Arrastra para cambiarlo de sitio, también los
  lados del muro; la rueda acerca y hay un botón por planta. Lejos de la base se ven los sitios, pero no la casa.
- **Marcar en el escenario:** puestos de guardia, aparcamientos, mesas, puntos de quema, refugio, obras, el muro y sus puertas
  se ponen con un clic en el suelo. Se ve si ahí se puede, lo que ya hay y hacia dónde mira; R o arrastrar lo giran y Esc termina.
- **Lo encargado, a la vista:** la silueta de cada obra y de cada tramo del muro se ve en su sitio hasta que se construye: azul si espera,
  verde si va en marcha y roja si algo estorba. Los puestos, aparcamientos, mesas, puntos de quema y el refugio llevan su icono.
- **Vista libre:** la tecla Inicio separa la vista de tu personaje para recorrer la base entera, en marcha o en pausa. Se mueve con WASD, las flechas o
  arrastrando con el botón central, y se abre sola al poner algo en el escenario, también con las herramientas de Last Ones Standing y Enhanced.
  Un botón de su barra cambia entre mover la cámara y mover a tu personaje sin cerrarla.
  Vuelve a tu personaje con Esc o si te persiguen o te hieren, y no da ningún paso hasta que sueltas las teclas, para no caer de un techo. Con Re Pág y Av Pág, o
  las flechas de su barra, cambias de piso: ves muebles y paredes como si estuvieras allí, y tu personaje queda señalado con su icono.
  Desde un piso alto se marca dónde un recolector llega a los lavabos, duchas y lavadoras de debajo. Llega lo que el juego tiene cargado.
- **Reunir solo lo que hace falta:** en la base, las ventanas de fabricar, construir y cocinar cuentan todos los almacenes. Tu
  personaje va por lo que falta, vuelve, trabaja y devuelve las herramientas. Si una obra pesa demasiado, hace varios viajes.
- **Taller:** marca vehículos de la base como «Taller» (manteniendo V, o en «Misiones», «Vehículos»). Nadie viaja en ellos y llevan un
  icono encima. Sirven para entrenar mecánica, tú con Better Auto Mechanics y ellos en sus ratos libres, y como repuestos de los demás.
- **Tu personaje, por su cuenta:** dentro de la base se cura, bebe, come, descansa y duerme. También llena botellas y el generador, cambia pilas, recoge lo
  suelto, se lava, ve vídeos y lee. Lo hace con la vista libre abierta o tras un rato sin tocar nada. Lo que tú le mandes va primero, y al moverlo lo deja.
  Usa las mismas acciones del juego, devuelve al almacén lo que toma y no toca lo privado, lo favorito ni lo que colocaste a mano.
- **Hordas y helicóptero:** los de la base se ponen a cubierto. Puedes elegir que vayan contigo o que
  defiendan, a partir de cuántos zombis y dónde se refugian.

El turno de cada persona se elige en sus órdenes o en el horario. Cuando falte algo de las reservas saldrá alguien a
buscarlo, con el horario, la salud y la gente que se queda que fijes en «Ajustes». Lo guardado se cuenta cuando estás a
menos de 60 casillas; lejos vale la última cuenta más lo que hayan traído.

**Obras.** En la página Base, «Obras»: a la izquierda la cola, con lo que lleva cada una y cuántas caben (30, ajustable), y a la derecha lo de la elegida. «Añadir una obra» o clic derecho en el suelo: recolectores de lluvia, compostador, gallinero, cajones, camas,
mesas… Quien sabe hacerlo lleva los materiales del almacén y lo construye; lo que falte lo traen las salidas de la base. El muro
se traza en el suelo de esquina a esquina, con sus puertas, y desde ahí se empieza y se detiene. Con Knox Dominion, también su mesa de
radio de mando, con cualquier radio que haya en el almacén.

La cola se hace de arriba abajo. Cambia el orden con las flechas de cada fila o arrastrándola. El muro de la base también está en la lista, al final si no lo mueves.

**Desde el menú de construcción del juego.** Con cualquier estructura elegida, «Encargar a la base» muestra su fantasma y, al colocarlo, la pone en la misma cola. No hacen falta el plano ni los materiales. Si nadie conoce el plano, quien más sabe del oficio lee la revista que lo enseña, o la buscan en las salidas; los que tú conoces los explicas al estar en la base. La pintura y el papel pintado no se pueden encargar.

**Bolsas y cajas.** Lo guardado dentro de una bolsa o una caja también cuenta. Si de algo no queda nada suelto en los muebles, alguien saca un puñado de la bolsa o de la caja de cosecha, o abre una caja de clavos, tornillos, vendas o anzuelos. Los favoritos y lo privado no se tocan. Se apaga en los ajustes, «Usar lo que hay en bolsas y cajas».

**Desguace.** Con máscara de soldar y soplete, clic derecho en un elevador de taller, o mantén V junto a un auto sin quemar, para cortarlo y sacar metal, como con los autos quemados. Solo pide confirmación si el auto está marcado como del grupo o de alguien; si no, tu personaje empieza enseguida. Se pierden las piezas que tenga puestas, y lo que lleve dentro cae al suelo.

**Aprender.** En «Comunidad», «Formación», abres una habilidad y eliges quién la aprende y hasta qué nivel, con la escala de diez cuadros. Leen el libro que ayuda, reciben una clase al día de quien
sabe más y ensayan dos veces al día con material que sobre: tablas, trapos, chatarra o electrónica. Si una obra pide algo que nadie sabe, la persona
que más cerca está se pone a aprenderlo.

**Planos.** El mismo catálogo tiene conjuntos completos: suelo, cobertizo, caseta, torre con escalera; dormitorios, enfermería, comedor, taller y
almacén amueblados; casas de una y dos plantas, y corrales para aves, cerdos, ovejas y vacas. Hay más de sesenta, también casas en L y en U, con patio,
con porche o con balcón, patios con fogata, un escenario, un huerto vallado y establos. Cada uno se hace en varios acabados: rústico, cuidado, fino, de
troncos, de piedra, de ladrillo tosco o fino, de chapa o de metal. La piedra y el ladrillo piden albañilería; el metal, soldadura y su revista. El hormigón lo mezclan
solos con un saco, un cubo y agua, y el soplete lo recargan en una bombona de gas. Al pulsar un plano se dibuja en la ventana, por fuera o por dentro. Encargar el mismo plano encima con un acabado mejor de tablas, o de metal sobre chapa, cambia las paredes. Se ven enteros antes de ponerlos y se giran con R.
Los levantan entre varias personas, por fases, juntando el material de cada tanda. Lo que ya existe se aprovecha: sirven para ampliar un edificio,
incluida una terraza, o para empezar en mitad del campo.

### Comunidad

- **Ocio:** una rocola en la base se deja sonando y anima despacio a quien la oye. Con CD de música sube de nivel, anima
  más y cubre más gustos. También juegan a las recreativas y ven películas del género que les gusta. Tú, igual: con el
  botón derecho o por tu cuenta cuando estás aburrido.
- **Ánimo:** cómo se siente cada uno, por qué y qué lo arregla: escucharle, prometerle que mejorará, un día libre o pasarlo con
  un amigo. Avisa antes de que alguien se marche. Con comida servida, puedes hacer que coman todos juntos.
- **Equipo por ocasión:** qué ropa, armas y objetos llevan para saquear, combatir o hacer guardia de noche. Se equipan solos antes de
  salir y devuelven lo que sobra. Para guardar la ropa de alguien, vístele a tu gusto y pulsa «Guardar».
- **Diario:** llegadas, misiones, obras y bajas con su fecha, y el recuerdo de los que cayeron: cuánto estuvieron, qué hicieron y dónde murieron.
- **Mudanza:** un asistente dice qué falta para cambiar de base: limpiar la nueva, aparcar, radio y el sitio de cada caja y cada cama. Con todo listo, los tuyos lo llevan caja por caja en los vehículos, también los animales, y la nueva pasa a ser la base cuando lo esencial está allí.
- **Relevo:** si mueres, sigues la partida como uno de los tuyos, donde esté, con sus habilidades y sus cosas, y conservas el grupo y la base.
- **Formación:** qué saben hacer entre todos y qué falta. Abre una habilidad y elige a la persona; con un cuadro de su escala, hasta qué nivel. Leen el libro que les
  sirve en su tiempo libre; si no está, lo traen las salidas de la base. Quien sabe más les da clase una vez al día.

- **Grupos vecinos:** relación, qué necesitan, qué encargos aceptaste y qué esperan que contestes (tributos, guerras, compensaciones). Se les
  habla por radio desde ahí: tregua, ayuda, comercio.

### Misiones

![Página de misiones](docs/img/misiones.png)

Elige a quién enviar y pulsa «Misión: marcar zona en el mapa». Arrastra un rectángulo, elige la hora de
regreso y confirma. Buscan lo que haya en la lista de «Búsqueda». «Ante el peligro» decide si vuelven
todos al primer problema, solo quien esté malherido o nadie hasta la hora.

En «Vehículo» eliges si van a pie o en un coche que funcione y esté cerca de ti. Hace falta que alguien
tenga la llave, sepa puentearlo o que la lleves tú: en ese caso se la queda quien conduce. Al volver, lo
que no puedan cargar viene en el maletero; si has marcado el coche como almacén en Last Ones Standing,
Enhanced puede descargarlo solo.

En «Grupos guardados», un clic en el nombre elige a su gente y el icono de la derecha mete o saca a los
elegidos. La zona de cada misión se dibuja en el mapa. Lejos de ti la búsqueda se calcula, como arriba.

### Knox Dominion

Si juegas con su comienzo, el panel muestra quién lidera o guarda cada región, y a esas personas no se
les dan órdenes que las saquen de allí salvo que apagues «Respetar los puestos». «Misiones» dice de
quién es la región en la que estás y el mapa avisa si la zona marcada está en guerra contigo.

### Conducta ante los zombis

![Pestaña en varias situaciones e iconos de estado](docs/img/pestana.png)

| Conducta | Qué hacen |
|---|---|
| No provocar | Los dejan en paz. Solo pelean si los tienen encima o atrapan a alguien |
| Defender | Atacan a los que vienen por el grupo cuando ya están cerca. Es la inicial |
| Atacar | Atacan a los que ven, como en Last Ones Standing |

**F9** cambia la de todo el grupo; en el panel se elige por persona. Vale para quienes te siguen o te
esperan cerca, y no afecta a la pelea con personas hostiles. Con las dos primeras usan armas cuerpo a
cuerpo contra los zombis para no atraer a más.

### La pestaña

Se queda en un borde de la pantalla y su color dice el riesgo: verde, ámbar o rojo que late. Muestra
cuántos hay, a qué distancia y la conducta del grupo. Un clic abre la ventana rápida, un clic en la
conducta la cambia, el botón derecho abre el panel y se arrastra a cualquier borde. La transparencia,
el latido y los iconos que aparecen sobre tus compañeros se configuran en «Ajustes».

### Otros supervivientes

![Ventana de trato](docs/img/trato.png)

**Bloq Mayús** abre y cierra la ventana rápida; también un clic en la pestaña. Los
números eligen la acción, **Tab** cambia de grupo y **Esc** cierra. La tecla se cambia en Opciones de mods.

- **Hostiles:** alto el fuego, exigir que se rindan, rendirte u ordenar a los tuyos.
- **En tregua:** proponer la paz, que se marchen, soltar a los rendidos o romperla.
- **Tranquilos:** saludar, invitar a unirse, comerciar, preguntar, pedir que se vayan o amenazar.
- **Tu grupo:** seguir, esperar, vigilar, volver a la base, retirada y conducta, para todos a la vez.
- **Por radio:** llamar, proponer la paz o un intercambio, pedir noticias, posición o ayuda.

Un alto el fuego no está garantizado: mientras lo piensan pueden seguir disparando, y si les apuntas
se niegan. Si aceptan, dura 90 segundos (ajustable). Romperlo se recuerda durante una semana.

## Desarrollo

Las instrucciones y la arquitectura están en [CLAUDE.md](CLAUDE.md). Las pruebas piden Python 3 y Lua 5.1:

```bash
python3 tests/run.py
```

## Créditos

- **JGUAR**: Last Ones Standing. **KodeMan**: Last Ones Standing: Enhanced. **Cihangir**: Knox Dominion.
- NeatUI Framework, de sus autores.
- Iconos: [Material Design Icons](https://pictogrammers.com/library/mdi/) de Pictogrammers, con
  licencia [Apache 2.0](https://www.apache.org/licenses/LICENSE-2.0); convertidos a PNG.

Hecho con ayuda de IA. El código propio tiene licencia [MIT](LICENSE). No incluye archivos de otros mods.
