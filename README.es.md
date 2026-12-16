# Pantomime

Todos los emotes de **World of Warcraft: Forever** a uno o dos clics: panel con búsqueda, ruedas
radiales, atajos de favoritos, emotes de rol propios y secuencias. Traducido, sin dependencias y 100 %
gratis.

[Read in English](README.md)

<p align="center">
  <img src="docs/images/panel.png" alt="Panel de emotes en cuadrícula, pestaña Todos" width="360">
  <img src="docs/images/wheel.png" alt="Rueda radial de emotes" width="280">
</p>
<p align="center">
  <img src="docs/images/editor.png" alt="Editor de emotes propios junto al panel, con vista previa en vivo" width="640">
</p>
<p align="center">
  <img src="docs/images/preview.png" alt="Pestaña Favoritos con la vista previa animada y el tooltip de un emote" width="560">
</p>

## Funciones

- **Todos los emotes, en tu idioma.** La lista se lee del propio cliente del juego: los emotes nuevos
  aparecen solos y los nombres, alias y comandos coinciden con tu cliente. Se agrupan en categorías de
  rol (Saludos, Amistoso, Risa y diversión, Emociones, Romance, Hostil, Acciones, Posturas, Combate y
  grupo).
- **Búsqueda mientras escribes** en nombres y alias; Enter ejecuta la primera coincidencia.
- **Pestañas**: Favoritos, Recientes, Animados, Voz, Todos (categorías plegables) y Propios. Los emotes
  animados, con voz y las secuencias llevan un ícono (nunca solo un color). Oculta de las listas los emotes
  que nunca usas (clic derecho); la búsqueda los sigue encontrando.
- **Lista o cuadrícula**: filas con comandos y alias, o una cuadrícula de casillas que muestra más emotes a la
  vez. Cada emote tiene su propio ícono.
- **Control total con teclado**: flechas para moverte, Enter para ejecutar, 1-9 para las filas
  numeradas, Shift+Enter o Shift+clic para no cerrar el panel, ESC para cerrarlo.
- **Usa tu objetivo**: el encabezado muestra tu objetivo y los emotes van dirigidos a él. Los atajos de
  favoritos y las ruedas apuntan en cambio al jugador bajo el ratón, si hay uno.
- **Ruedas de emotes**: hasta 4 ruedas radiales de 4 a 12 casillas. Mantén la tecla, apunta y suelta. O
  cámbialas a clic para confirmar.
- **Atajos de favoritos**: asigna teclas a tus 10 primeros favoritos (Opciones > Asignación de teclas >
  Pantomime). Arrastra los favoritos para cambiar su orden.
- **Barra de emotes** (opcional): tus favoritos como botones que se quedan en pantalla, igual que una barra
  de acción. Elige su disposición y el número de casillas, muévela, bloquéala o pliégala en una pestaña
  pequeña.
- **Emotes propios**: un emote del juego y/o una línea `/e` con `%t` (objetivo), `%n` (tu nombre) y `%f`
  (nombre de pila), con otra línea para cuando no tienes objetivo. Dale hasta 5 líneas y cada uso elige
  una al azar. Elige su ícono y su categoría.
- **Secuencias**: por pasos (cada uso ejecuta el siguiente paso) y de animaciones (un uso reproduce
  varios emotes con pausas).
- **Vista previa animada** (experimental): pasa el mouse por un emote para ver a tu propio personaje
  haciéndolo.
- **Compartir**: exporta emotes propios, favoritos y ruedas como texto legible y pégalo en Discord. Lo
  importado se valida y nunca se ejecuta como código.
- **Opciones nativas** (Opciones > Accesorios > Pantomime), botón en el minimapa, botón junto al chat,
  botón flotante opcional y entrada en el Addon Compartment. Si otro accesorio cargó LibDBIcon (BigWigs,
  Atlas, LuckyoneUI...), el botón del minimapa es un botón de LibDBIcon, así que los accesorios que agrupan
  botones del minimapa (LuckyoneUI, NaowhForever...) lo recogen y las barras LibDataBroker lo muestran.
- Idiomas: inglés, español (España y Latinoamérica), portugués de Brasil, alemán, francés y ruso.

## Qué hace y qué no hace

| Pantomime hace | Pantomime no hace |
| --- | --- |
| Ejecutar un emote cuando haces clic, pulsas una tecla o escribes un comando | Emotear solo, con temporizadores o como reacción a eventos |
| Reproducir los emotes de una secuencia que tú iniciaste, con pausas de al menos 1 s | Repetir emotes en bucle ni nada sin ti |
| Enviar tu texto `/e` justo después de tu clic o tecla | Enviar texto `/e` después de una pausa (WoW no lo permite) |
| Aplicar su propio límite de velocidad además del del servidor | Usar botones seguros, incluir librerías propias ni enviar mensajes ocultos por la red |
| Guardar todo en tus SavedVariables | Leer nada del combate ni datos de otros jugadores, salvo el nombre del jugador al que apuntas |

### ¿Por qué el texto `/e` no puede ir después de una pausa?

WoW solo deja que los addons envíen texto al chat justo después de un clic o de una tecla (un "evento de
hardware"). Una secuencia puede reproducir emotes del juego como `/wave` tras una pausa, pero el texto
`/e` propio solo lo puede enviar el paso que tú pulsas. El editor te avisa en ámbar cuando una línea de
texto no se enviaría.

### ¿Por qué los emotes no funcionan en los campos de batalla?

WoW bloquea los emotes de los addons en las partidas JcJ y puede hacerlo en otras instancias. Pantomime te
avisa en el chat cuando pasa y te sugiere escribir tú el comando, p. ej. `/wave`.

## Comandos

| Comando | Qué hace |
| --- | --- |
| `/panto` o `/pmime` | Abrir o cerrar el panel |
| `/panto <emote>` | Ejecutar un emote o un emote propio por su nombre, p. ej. `/panto bailar` |
| `/panto wheel <1-4>` | Abrir una rueda |
| `/panto wheels` | Elegir los emotes de cada rueda |
| `/panto wheelmode` | Alternar las ruedas entre mantener y soltar o clic para confirmar |
| `/panto new` | Escribir un emote propio o una secuencia |
| `/panto export` / `/panto import` | Compartir emotes propios, favoritos y ruedas |
| `/panto stop` | Detener una secuencia en curso |
| `/panto preview` | Activar o desactivar la vista previa animada |
| `/panto bar` | Mostrar u ocultar la barra de emotes |
| `/panto chatbutton` / `/panto button` | Mostrar u ocultar el botón del chat / el botón flotante |
| `/panto minimap` | Mostrar u ocultar el botón del minimapa |
| `/panto config` | Abrir las opciones |
| `/panto reset` | Restablecer posición, tamaño y escala del panel |
| `/panto debug` | Mostrar y guardar información de diagnóstico (útil para reportar errores) |
| `/panto help` | Listar los comandos |

## Versiones

Pantomime sigue [Versionado Semántico](https://semver.org/lang/es/) desde su primera versión pública, la
1.0.0: MAJOR para cambios que rompen los datos guardados o quitan funciones, MINOR para funciones nuevas y
PATCH para correcciones. Ver el [registro de cambios](CHANGELOG.md) (en inglés).

## Reportar errores

Abre un issue en [GitHub](https://github.com/tyndorael/pantomime/issues) con lo que hiciste, lo que pasó,
el idioma de tu cliente y la salida de `/panto debug`.

## Apoyar el proyecto

Pantomime es y seguirá siendo totalmente gratis, con todas las funciones para todos. Si quieres apoyar su
desarrollo, puedes hacerlo aquí, fuera del juego:

<!-- Agregar los enlaces de donación antes del lanzamiento (también en .github/FUNDING.yml):
- [GitHub Sponsors](https://github.com/sponsors/<usuario>)
- [Ko-fi](https://ko-fi.com/<usuario>)
-->

## Desarrollo

Las reglas técnicas están en [CLAUDE.md](CLAUDE.md). Lint con `luacheck .`, tests con `busted`, formato con
`stylua .`. Los datos de emotes se generan con `Tools/gen_emote_flags.lua` y las texturas del tema con
`node Tools/gen_media.js`.

## Licencia

[MIT](LICENSE). Las fuentes incluidas en `Media/Fonts` usan la SIL Open Font License 1.1.
