# Los Nuestros

Mod de Project Zomboid 42.23 para dirigir a tu comunidad desde un panel: quién es cada uno, cómo
está, qué hace y qué orden puedes darle, de viva voz o por radio.

![Panel de Los Nuestros](docs/img/panel.png)

*Composición de ejemplo generada con `tools/captura.py`; no es una captura del juego.*

> **En desarrollo.** La versión 0.3.0 trae el panel, las órdenes, la radio, los roles y el trato
> con otros supervivientes. La búsqueda por tipo de objeto, las misiones de grupo y los vehículos
> llegan después ([hoja de ruta](CLAUDE.md#hoja-de-ruta)). Todavía no está en el Workshop.

## Requisitos

| Mod | Mínimo | |
|---|---|---|
| [NeatUI Framework](https://steamcommunity.com/sharedfiles/filedetails/?id=3508537032) | 1.0.12 | Obligatorio |
| [Last Ones Standing](https://steamcommunity.com/sharedfiles/filedetails/?id=3830310103) | 1.5 | Obligatorio |
| [Last Ones Standing: Enhanced](https://steamcommunity.com/sharedfiles/filedetails/?id=3861069662) | 1.13.0 | Obligatorio |
| [Knox Dominion](https://steamcommunity.com/sharedfiles/filedetails/?id=3861883568) | 3.8 | Opcional |

Solo para un jugador. No es compatible con Bandits, que usa otro sistema de personajes.

## Instalación desde el código

```bash
python3 tools/ln.py install
```

Reinicia el juego, activa el mod junto a los obligatorios y empieza una partida. El panel se abre
con **F7** o con el botón de la pantalla. La [guía de pruebas](docs/PRUEBAS.md) recorre lo principal.

## Uso

- Pulsa un nombre para elegir a esa persona. La casilla o Ctrl suman más; «Todos» elige al grupo.
- Pulsa una orden para darla. Si está apagada, al pie se explica por qué.
- «Rol en la comunidad» decide de qué trabaja cada uno en la base.
- «Ajustes» cambia las opciones de la partida y muestra las versiones de los mods.

### Otros supervivientes

![Ventana de trato](docs/img/trato.png)

**Bloq Mayús** abre la ventana de trato; también el botón que aparece cuando hay alguien cerca. Los
números eligen la acción, **Tab** cambia de grupo y **Esc** cierra. La tecla se cambia en Opciones de mods.

- **Hostiles:** alto el fuego, exigir que se rindan, rendirte u ordenar a los tuyos.
- **En tregua:** proponer la paz, que se marchen, soltar a los rendidos o romperla.
- **Tranquilos:** saludar, invitar a unirse, comerciar, preguntar, pedir que se vayan o amenazar.
- **Tu grupo:** seguir, esperar, vigilar, volver a la base y órdenes de combate, para todos a la vez.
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
