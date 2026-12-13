# AGENTS.md — Rune & Roll

**Rune & Roll**, de **GeeseBumps**: un *match-3* en el que cada línea es una tirada de dados. Arriba se
juega con gemas y abajo el héroe lucha con reglas de rol de quinta edición (adaptación ligera propia),
con los dados a la vista. Android en vertical, web y escritorio. Gratis, sin anuncios, se progresa solo
jugando (la ética de Notrunner).

> [!IMPORTANT]
> **Autonomía creativa total, como en Notrunner** (usuario, 02-12-2026). Las indicaciones del usuario son
> dirección e intención; la IA diseña, decide y sorprende. **Excepción: los nombres de personajes se
> consultan siempre**, con opciones.
>
> **Sin dioses ni capas por encima de la historia** (usuario, 02-12-2026): «No me gusta meter dioses en el
> juego. Nos centramos en la historia que se juega, no en el jugador real».

---

## 1. Documentación

| Tema | Documento |
|---|---|
| **Diseño del juego** (fuente de verdad) | [docs/GDD.md](docs/GDD.md): decisiones del usuario (§0), combate, reglas, mundo, arte (§9, con lo aprendido en la P0), técnica y plan por prototipos (§12) |
| **Interfaz, efectos y colocación del combate** | [docs/INTERFAZ.md](docs/INTERFAZ.md) |
| **Presentación del concepto** | `docs/presentacion/` (PDF generado por `tools/presentacion/construir.py`) |
| **Motor match-3 de origen** | `~/codigo/notrunner/scripts/sim/m3/` y `~/codigo/notrunner/docs/versiones/DULCE_VOLTAJE.md` |
| **Tableros con formas y tutorial (0.7.0)** | `data/formas.json`, `data/tutorial.json`, `scripts/sim/formas.gd` |
| **Modo combate por niveles (0.9.1)** | `scripts/sim/niveles_combate.gd`, `tools/calibrar_niveles.gd`, [docs/BALANCEO_NIVELES.md](docs/BALANCEO_NIVELES.md) |

## 2. Entorno

- **Godot 4.7.2 oficial**: `~/bin/godot-4-fp`, con `gl_compatibility` en todas las plataformas. Base lógica de
  720×1280 en vertical, `canvas_items` y `expand`.
- **Importar** tras añadir recursos: `~/bin/godot-4-fp --headless --path . --import`. `tools/` y `docs/`
  llevan `.gdignore`: sin él, Godot intentaba importar los `.blend` y las mallas de `tools/arte/generado/`
  y no importaba nada.
- **Capturas y vídeo**, en pantalla virtual, para no abrir ventanas en el escritorio del usuario:
  `xvfb-run -a -s "-screen 0 1280x1400x24" ~/bin/godot-4-fp --path . --audio-driver Dummy --resolution 720x1280 -- --captura=<png> --segundos=<s>`
  y, para vídeo, `--write-movie <avi> --fixed-fps 30 --quit-after <fotogramas>` (después ffmpeg a mp4).
- **ComfyUI** (`~/docker/ComfyUI/start.sh`): FLUX.2 klein para diseño e imagen y Hunyuan3D 2.1 nativo para
  mallas. Mientras dure una tanda de arte, no se para ni se descarga de la VRAM.
- **Blender 4.3** sin ventana (`blender -b -P …`), con EEVEE.

> [!CAUTION]
> **Nunca solapar una generación en ComfyUI con trabajo pesado de CPU** (rembg, Blender, Godot con xvfb,
> ffmpeg). El 02-12-2026 a las 23:55 y el 03-12-2026 a las 00:29 el PC **se apagó de golpe** las dos veces al
> empezar la decodificación VAE mientras otro proceso tenía la CPU al 100 % (probable protección de la fuente;
> análisis en el NAS, `05-problemas-conocidos.md` §13). Todo en serie; lo pesado de CPU, con
> `~/.local/bin/carga_segura <comando>`; en sesiones largas, `~/.local/bin/registrar_sensores.py` en marcha.

## 3. Pipeline de arte (detalle en GDD §9.2 y §9.2b)

```
tools/arte/comfy.py <encargo.json>        diseño (klein) o malla (tipo "hy3d"); respalda en el NAS
tools/arte/mascara.py <png>               silueta con rembg, para proyectar
tools/blender/preparar.py                 limpieza, color proyectado (frente y espalda), material toon
tools/blender/esqueleto.py                esqueleto desde tools/blender/personajes/<x>.json, pesos,
                                          IK de pies, arma, parpadeo, animaciones y fotogramas
tools/blender/toon.py                     el aspecto: color plano + una banda de sombra lila suave
tools/arte/contorno.py                    contorno de silueta sobre PNG (en Godot lo hace un shader)
tools/blender/dados.py                    los dados (sólidos geométricos)
tools/arte/empaquetar_sprites.py          fotogramas al juego, recortados a la caja común de todas sus animaciones
tools/arte/gemas.py · tools/arte/interfaz.py   gemas y piezas de interfaz recortadas de sus renders
```

Ficha de cada personaje (`tools/blender/personajes/<x>.json`): Articulaciones en píxeles de su imagen de entrada,
`ojos` (parpadeo), `arma` y `arma2` (`malla`, `largo`, `agarre`, `agarre_tipo`: `perpendicular` como el hacha o el
bastón, `a_lo_largo` como el cuchillo, `arco` para girar la curvatura al frente o `escudo` en el antebrazo),
`mano_arma` (la que mira a cámara), `mirar` (`derecha` el héroe, `izquierda` los enemigos) y `animaciones`
(`barbaro`, `paladina`, `mago`, `arquera`, `goblin`: Los juegos de poses de `esqueleto.py`). `RR_SOLO=<anim>`
renderiza solo esa.

**Maqueta del combate** (`main.tscn` → `scripts/poc/maqueta_combate.gd`): Interactiva en web/escritorio con selector de
héroe al entrar (y al pulsar el retrato), reglas puras (`scripts/reglas/reglas.gd`), audios de Dulce Voltaje
(`scripts/ui/sfx.gd`), runas propias de los cuatro héroes, potenciadores (Filo H/V, Estallido, Dado del Destino),
impulso por cascada, trampas de escarcha y telaraña, salvaciones contra muerte + reintento de Cosme, modo Tranquilo,
registro desplegable de tiradas y botón Manual/Auto. Automática al pasar `--captura=<png>`. Argumentos tras `--`:
`--heroe=ulf|hildur|theobald|elowen`, `--enemigos=1..4`, `--semilla=N`, `--selector=1`, `--mapa=1`,
`--captura=<png> --segundos=<s>`. Piezas: `scripts/ui/fx.gd` (efectos), `scripts/ui/sfx.gd` (audio),
`scripts/reglas/reglas.gd` (reglas puras), `scripts/sim/expedicion.gd` (ruta de Capítulo 1 y guardado JSON),
`scripts/mundo/combatiente.gd` (sprite, contorno, plaquita), `scripts/mundo/dado3d.gd` (d20 numerado).
Pruebas: `~/bin/godot-4-fp --headless --path . --script tests/test_reglas.gd` y `tests/test_expedicion.gd`.

**Itch.io (privado para pruebas)**: `https://geese-bumps.itch.io/runeandroll` (visibilidad `Restricted` con clave
`match3`, ventana vertical `480 × 854`, canales `html5` y `android`, versión `0.6.1`). Actualizar siempre la descripción de la página de Itch.io con las instrucciones del estado actual en cada publicación.

Reglas que salieron de fallos (no repetirlos):

0. Para un personaje nuevo, **sin imagen de referencia** de otro: con Ulf como referencia, el goblin salió con su pelliza y
   sus trenzas. El estilo se describe con palabras («3D character from a modern animated feature film»).
1. El diseño de entrada es un **render 3D sin contorno** («como personaje 3D de película de animación»),
   nunca un dibujo con trazos.
2. **Todo lo que tenga cara mira de frente** en el diseño: el color se proyecta desde delante.
3. Antes de Hunyuan3D, la silueta **centrada en un cuadrado** (lo hace `comfy.py`).
4. **Contorno solo de silueta**, sin casco invertido.
5. Pesos automáticos: a **×10 de escala** (si no, el calor de Blender falla sin avisar).
6. Restricciones de huesos en **espacio del esqueleto** (`POSE`): el esqueleto está reflejado (escala X −1).
7. Los originales a resolución completa (`tools/arte/generado/`, fuera de git) se respaldan **siempre** en
   `~/GusDatos/Codigo/GeeseBumps/RuneAndRoll/originales/` (`tools/arte/respaldar.sh`).

## 4. Invariantes

- **Cero monetización y cero red**: El APK no pide ningún permiso.
- **Nunca se pierde progreso.** Tiradas siempre visibles; simulación pura y determinista (GDD §11).
- **Textos fuera del código** (`textos/es`, `textos/en`), con mayúscula tras punto y tras dos puntos, y sin
  saturar de iconos ni emojis.
- **Sin marcas ajenas** en el juego, las fichas o los vídeos (GDD §13).

## 5. Forma de trabajar

- **Commit y push con cada progreso** (usuario, 02-12-2026: «Sube el proyecto a un repo privado antes de
  nada, y haz commit y push con cada progreso»). Repositorio privado `Ganso/runeandroll`, rama `main`.
- **Evidencias por Telegram** de cada paso visible, incluidos los intermedios (`~/bin/send_telegram_photo`).
- Código e identificadores en inglés, con comentarios en inglés que explican el porqué. Documentos, textos
  y commits en español. Commits con prefijo: `feat(…)`, `fix(…)`, `arte: …`, `docs: …`, `build: …`.
- Ningún cambio está terminado hasta que la documentación lo refleja.

**Casual** usa `scenes/casual.tscn`, `scripts/casual/juego.gd` y `scripts/sim/casual/`. Consultar el [plan y las equivalencias de piezas](docs/PLAN_MODO_CASUAL.md). Las pruebas headless de Casual son `tests/test_casual_*.gd` y la comparación de revisiones se ejecuta con `python3 tools/comparar_casual.py`. Para abrir la guía de Cosme en una captura, usar `--presentacion-menu=1`.

## Cómo explicamos el juego

Toda explicación dirigida al jugador debe usar frases completas y comprensibles en español e inglés. Esta directiva afecta también al contenido ya publicado de Historia, Combate por niveles y Casual. Explica qué puede hacer la persona, cuándo ocurre el efecto y qué consecuencia observará. Si hay una elección, explica qué sucede al aceptar y al seguir de largo. Presenta las cantidades con sus unidades y distingue los efectos seguros de las tiradas. Un contador puede mostrar «8/12», pero su ayuda debe explicar qué cuenta. Llamamos **poder** a una capacidad del héroe y **hechizo** a un poder mágico. Reservamos **runa** para un símbolo del mundo. El plan de revisión está en docs/AYUDAS_Y_PRUEBAS.md.

## Pista de publicación

Cuando el autor pida publicar, subir la versión a Producción en Google Play. El autor indicó que actualmente es el único jugador y que prefiere recibir todas las versiones allí. Las comprobaciones automatizadas y el empaquetado anteriores a la subida siguen formando parte de la publicación.
