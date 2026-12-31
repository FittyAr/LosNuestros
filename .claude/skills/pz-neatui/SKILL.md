---
name: pz-neatui
description: Crear o cambiar la interfaz de Los Nuestros dentro de Project Zomboid (paneles, filas, botones, iconos, ajustes) con NeatUI Framework. Úsala antes de tocar media/lua/client o los iconos.
---

# Interfaz con NeatUI en Project Zomboid 42.23

## Antes de escribir

1. Mira si basta con una celda en `LN_FilasEquipo.lua` o una fila en `LN_FilasBase.lua` o `LN_FilasAjustes.lua`.
2. Los datos se piden con `LN.Canal.pedir`. Si falta un dato, se añade en `LN_Ordenes.lua` o
   `LN_Puente.lua`, nunca en el cliente.
3. Al terminar: `python3 tests/run.py` y `python3 tools/captura.py salida.png`, y mira la imagen.

## Usabilidad

Se juega con zombis cerca: la interfaz se usa en segundos y mirando poco. Antes de añadir algo:

1. **Lo habitual, a un clic y donde está la persona.** Una acción frecuente va en su fila (`LN_FilasEquipo`), no
   en una lista aparte que exija elegir antes a alguien.
2. **Crece bien.** Imagina doce personas: si el número de clics se multiplica, falta una acción para todos.
3. **Se ve el estado sin abrir nada.** Lo que hace cada uno se reconoce por color e icono; no hay que recordarlo.
4. **Primero lo principal.** Lo raro va plegado o detrás de «…», con una señal visible de que existe.
5. **Reconocer un icono no se da por hecho.** Nombre junto al cursor y explicación al pie, siempre.
6. **La mitad de palabras.** Si hace falta una nota para usar un control, el control está mal.
7. **Solo se avisa de lo que va mal.** Una fila sin iconos de aviso es alguien que está bien.
8. **Un fallo dice qué hacer** y, si se puede, lleva allí («lista vacía» abre «Búsqueda»).
9. **Botones de 24 px como mínimo** y toda la altura de la fila como zona de clic.
10. **Contar clics en las cinco tareas comunes** antes y después: cambiar de tarea, de prioridad, de conducta,
    enviar a buscar y ponerse a cubierto. Si suben, no se publica.

11. **Sin desplazarse.** Lo de una página cabe a la vista con el tamaño inicial: si no, va en otra subpestaña o en la
    segunda columna. El pedido al servidor lleva la subpestaña para no calcular lo que no se ve.

## Páginas

- `PAGINAS` en `LN_Panel.lua`; `subs = { { id, icono, sola } }` crea subpestañas y pide el texto `Sub_<página>_<id>`.
- Con `sola` hay dos columnas. `filas` puede devolver las dos; si devuelve una, se reparte sola (`enColumnas`) o, con
  `detalle`, lo de la fila abierta (`hondo`) va a la derecha.
- Se llega con `irA("base/lugares")`. En capturas: `tools/captura.py salida.png base lugares`.

## Piezas

| Pieza | Uso |
|---|---|
| `LN.UI.Lista.crear(padre, altoFila)` | Lista con desplazamiento sobre `NIVirtualScrollView` |
| `LN.UI.Lista.colocar(l, x, y, w, h)` | Mover o cambiar de tamaño; crea las filas que falten |
| `l:setDataSource(filas, true)` | Datos. El `true` es necesario: sin él no se repintan las filas visibles |
| Fila `{ dibujar, pulsar, ayuda }` | `dibujar(f, dato, encima)`, `pulsar(dato, x, ancho)`; `ayuda` sale al pie y `globo`, junto al cursor |
| `Filas.botones` + `Filas.pulsarBotones` | Varios botones en una fila, para las acciones de lo que se ve a la derecha |
| `d.elegida` en `Filas.detalle` | La fila cuyo detalle está en la segunda columna (`LN_FilasObras`) |
| `Filas.boton`, `FilasAjustes.opcion` | Botón que envía un pedido; ajuste de la partida en cualquier página |
| `LN.UI.Boton:new(icono, texto, fn)` | Botón con icono y texto |
| `NI_SquareButton:new(x, y, lado, textura, destino, fn)` | Botón cuadrado de NeatUI |
| `LN.Tema.panel(ui, LN.Tema.TEX.x, x, y, w, h, color, alfa)` | Fondo redondeado |
| `LN.Tema.texto` / `textoDerecha` | Texto recortado al ancho; devuelven lo que ocupa |
| `LN.Tema.dibujarIcono(ui, nombre, x, y, lado, color)` | Icono propio, teñido |
| `LN.Tema.medidor(ui, icono, x, y, ancho, 0..1)` | Barra con icono |

## Reglas

- Medidas siempre a partir de `Tema.FH` (alto de letra): el jugador puede cambiar el tamaño.
- Colores de `Tema.COLOR`. Verde es acción o bien, amarillo parcial, rojo problema, azul radio.
- El color nunca va solo: acompáñalo de icono o texto.
- **Todo elemento lleva icono.** Se añade en `art/iconos.json` (nombre de Material Design Icons) y
  se genera con `tools/art.py`. Son blancos de 64 px y se tiñen al dibujar.
- **Grupos a la vista.** Lo que va detrás de una cabecera (`Filas.seccion` o `Filas.titulo`) se dibuja sangrado
  y con una línea a la izquierda. Lo marca `Filas.agrupar` en `LN_Panel`; una fila con dibujo propio empieza
  en `Filas.sangrar(f, d)`, no en 0, y lo que se pulse por posición desde la izquierda suma `Tema.sangria`.
- Una orden que no se puede dar se muestra apagada y con el motivo; no se esconde.
- Órdenes en imperativo y breves («Trae agua»); la explicación, en la ayuda.

## Trampas

- `drawRect` y `drawTextureScaled` reciben **alfa, r, g, b**; `drawText`, **r, g, b, alfa**.
- El fondo se pinta en `prerender` (debajo de los hijos) y lo de encima en `render`.
- Cada `setStencilRect` necesita su `clearStencilRect`, también con la ventana plegada.
- `NinePatchTexture:render` usa coordenadas de pantalla: suma `getAbsoluteX/Y`.
- Instancia la lista (`initialise`, `instantiate`) antes de configurarla o duplicará filas.
- `initialise()` vacía los hijos: llámalo antes de `addChild`.
- Los archivos de `LosNuestros` cargan antes que los de `neatui_framework`: usa `NI*` y `NeatTool`
  solo dentro de funciones.
- No guardes una textura que salió `nil`: puede no estar lista al arrancar.
- `getText` interpreta `%`: evita el signo suelto en los textos.
