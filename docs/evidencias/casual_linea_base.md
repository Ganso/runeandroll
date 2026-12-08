# F0 de Casual — Línea base y contratos

Rune & Roll parte de `28229093d716c288222adf4fd818bbe406c68a5e`. Su árbol ya contenía dos archivos sin seguimiento, `docs/PLAN_MODO_CASUAL.md` y `docs/evidencias/video_novedades_0910_hoja.png`. Notrunner parte de `d7c689923e2c9f364e5edbbffd9956fe47b55416` con árbol limpio. Motor comprobado con Godot 4.7.2 estable oficial.

## Reproducción

Desde cada repositorio, usar un perfil temporal para que los tests y arranques tengan partidas aisladas:

```bash
perfil=$(mktemp -d /tmp/casual-f0.XXXXXX)
export XDG_DATA_HOME="$perfil/data" XDG_CONFIG_HOME="$perfil/config"
# En Rune & Roll:
for t in tests/test_*.gd; do
  timeout 90 ~/bin/godot-4-fp --headless --path . --script "$t"
done
python3 tools/textos.py
~/bin/godot-4-fp --path . -- --portada=1
# En Notrunner:
for t in tests/test_m3*.gd; do
  timeout 90 ~/bin/godot-4-fp --headless --path . --script "$t"
done
~/bin/godot-4-fp --path . -- --recreativa --m3-nivel=1
```

Si falta la caché de clases en un checkout nuevo, importar primero con `~/bin/godot-4-fp --headless --path . --import`. Para probar el arranque sin ventana, añadir `--headless --quit-after 300` antes de `--` en los comandos de escena. El calibrador de referencia es `notrunner/tools/m3_calibrar.gd`; no existe `tests/test_m3_bot.gd` en esta revisión.

## Contratos de Notrunner

| Fuente | Contrato |
|---|---|
| `scripts/sim/m3/datos.gd` | `M3Data.cfg()` y `shapes()` cargan `data/m3.json` y `m3_formas.json`. |
| `scripts/sim/m3/niveles.gd` | `M3Levels.generate(n)` entrega preset o definición generada, con máscara por nombre, colores, movimientos, objetivos, obstáculos, estrellas y guía cuando corresponde. Lee fijos y calibración. Semilla de nivel `n*1000003+17`; semilla de intento `nivel_seed*31+intento`. |
| `scripts/sim/m3/tablero.gd` | Almacén lógico 9×9, índices de filas y columnas desde cero y máscara de casillas. `swap(a,b)`, `tap(c)` y `use_booster(id,a,b)` devuelven `{ok, steps}` en éxito y `{ok:false}` en rechazo. El modelo ya está resuelto cuando retorna. Un intercambio válido o toque de especial consume un movimiento. |
| Serialización | `to_dict()/from_dict()` guardan semilla y estado RNG como cadenas decimales para evitar pérdida de precisión JSON. Incluyen máscara, piezas, colores, capas, bloqueos, UID, objetivos, movimientos, puntos, estado, reliquias y estadísticas. Validar entradas antes de invocar el cargador; la definición y el estado de pago viven fuera del tablero. |
| `scripts/sim/m3/bot.gd` | `M3Bot.choose(board,rng)` elige intercambio o toque; usar RNG de pista separado del de jugada. |
| `scripts/mundo/m3/recreativa.gd` | `_open_level/_setup_board/_resume/_save_now` coordinan inicio, intentos, serialización y vuelta. `_check_guide` sigue al especial por UID; revisar también `_guide_cell` para coordenadas relativas. La pista se activa tras 6 s de inactividad sin guía, con actualización cada 3 s. |
| Frontera con Notrunner | `recreativa.gd` usa `Settings`, `Txt`, `Neon`, audio y callbacks al juego anfitrión; `recreativa_calle.gd` integra la máquina con la calle; `atlas.gd` y `tablero_vista.gd` dependen del atlas original. Portar los contratos, no estos acoplamientos. Textos de origen en `textos/{es,en}/recreativa.md`. |

Los eventos llevan discriminante `t` y se reproducen en orden. El inventario cubre todos los tipos emitidos directamente por el tablero:

| Eventos | Proyección en Casual |
|---|---|
| `swap`, `merge`, `special_new`, `convert` | Mover por UID, fusionar y cambiar textura. |
| `activate`, `drone_fly`, `clear`, `hit` | Mostrar área, vuelo, eliminación y capas restantes. `activate.kind` incluye variantes `combo_*`. |
| `fall`, `exit`, `shuffle` | Actualizar caídas y nuevas piezas, salida de reliquia y barajado. |
| `virus_tick`, `glitch_spread` | Actualizar contador y animar expansión. |
| `score`, `goals` | Refrescar HUD con los estados de cada evento. |
| `win`, `lose`, `final_bolt` | Resultado, motivo y conversión de movimientos sobrantes. Rechazo de intercambio se anima en la vista sin evento del motor. |

### Herramientas, ayudas y premios

- `martillo` / nivel 8 golpea una casilla ocupada válida o activa el especial libre que contiene. Excluye la reliquia. `guante` / 12 cambia vecinas móviles aun sin combinación. `remezcla` / 15 baraja. `pila` / 18 añade cinco movimientos. Son acciones sin coste de movimiento y pasan por `_end_move(false)`. El progreso controla cantidad por separado; persistir el consumo con la jugada aceptada. Regalo inicial 3 por tipo, máximo 9.
- En `progreso_m3.gd`, `mercy_moves()` devuelve +3 tras tres fallos y +5 tras cinco en un nivel sin superar. `can_skip()` se activa tras seis; el salto avanza el desbloqueo, registra cero estrellas y limpia fallos.
- `win()` eleva estrellas y récord, limpia fallos y desbloquea el siguiente en primera victoria. Cada 20 estrellas nuevas da caja con dos tiradas de herramienta; un cierre de episodio en primera victoria también da dos. Pesos Martillo 30, Guante 25, Remezcla 20, Pila 25. Revisar la tirada extra de caja cuando se agotan pegatinas y el RNG compartido antes de adaptar recompensas. Casual debe decidir sustitución local sin conectar neobits, PM ni colección de Notrunner. Mostrar el incremento real de inventario cuando haya tope.

## Integración en Rune & Roll

- `main.tscn` arranca `scripts/poc/maqueta_combate.gd`. `_build_title_overlay()` dibuja la portada; la rama `if title_overlay.visible` del manejador de entrada duplica los rectángulos. Hoy navega vía `_open_hero_selector("tutorial"|"expedition"|"levels")`. Casual requiere ruta directa y fuente común de geometría para entrada y foco.
- Idioma se guarda vía `I18n.set_lang()` en `user://idioma.json`; la portada recarga escena. Guardar o transferir el paso de Cosme durante ese cambio. `_confirm_reset_progress()` reinicia Combate y reemplaza la partida de Historia por una nueva; mantener explícito el alcance al incorporar Casual.
- Argumentos existentes relevantes: `--portada=1`, `--tutorial=N`, `--mapa=1`, `--niveles=1`, `--nivel=N`, `--reiniciar=1`, `--idioma=es|en`, `--captura=<png>`, `--segundos=N`. `--presentacion-menu=1` se incorporará en su fase.

## Inventario visual

| ID lógico | Recurso previsto | Estado |
|---|---|---|
| `vacio` | Sin ficha; máscara distingue huecos y casillas activas | Dibujar en vista |
| `caramelo` 0–5 | `assets/gemas/{espada,oro,escudo,pocion,mana,estrella}.png` | Existen |
| `rayo_h`, `rayo_v`, `burbuja`, `prisma` | `assets/ui/potenciador_{filo_h,filo_v,estallido,destino}.png` | Existen; adaptar color/dirección |
| `dron`, `gatito` | Duende, reliquia y marca de salida | Crear |
| `cristal`, `glitch` | Cristal arcano de tres capas, zarza invasora | Crear |
| `lock/candado`, `tile/losa`, `virus`, `coin` | Sello, baldosa apagada/encendida y doble, maldición con contador, insignia de premio | Crear; `intencion_podredumbre.png` es referencia posible |
| `martillo`, `guante`, `remezcla`, `pila` | Herramientas y bolsa de movimientos | Crear o adaptar tras comprobar silueta |
| Portada y guía | `menu_casual.png`, `retrato_cosme.png` | Crear icono; retrato existente |

## Resultados de la línea base

| Comprobación | Resultado |
|---|---|
| Rune & Roll `test_dialogos`, `test_expedicion`, `test_formas`, `test_i18n`, `test_niveles`, `test_reglas` | Seis pruebas con código 0. |
| Rune & Roll `test_tutorial_e2e` | Código 0. Cuatro héroes completaron los nueve pasos. |
| Rune & Roll `python3 tools/textos.py` | Código 0. 37 claves verificadas en ES y EN. |
| Notrunner `test_m3_niveles` | Código 0. 1706 comprobaciones con 800 niveles muestreados. |
| Notrunner `test_m3_progreso` | Código 0. 34 comprobaciones. |
| Notrunner `test_m3_tablero` | Código 0. 2545 comprobaciones y 480 jugadas del bot. |
| Arranque headless de ambas escenas principales | Código 0 en ambos. Notrunner informó de 42 objetos y 7 recursos todavía en uso al salir por límite de fotogramas. Es una incidencia de la línea base. |

Esta fase verifica comandos y contratos. La verificación visual y la calibración larga corresponden a sus fases de ejecución.
