# Rune & Roll v0.9.12 — Informe completo de reevaluación de jugabilidad, progresión y economía

Fecha: 07-12-2026
Versión publicada: 0.9.12 (código Android 912)

---

## 1. Diagnóstico de los problemas encontrados

Al auditar las capturas de tu partida en el Capítulo 2 y revisar el código completo de `maqueta_combate.gd`, `expedicion.gd` y `reglas.gd`, aparecieron seis fallos estructurales que explican por qué el juego resultaba trivialmente fácil y por qué ocurrieron los errores visibles en pantalla:

### 1.1 El jefe final (Morduk) recibió daño automático antes de que tocaras el tablero (12/102 PG al cargar)
- Causa raíz: En los combates multi-oleada del Modo Historia, al pasar de la oleada 2 a la oleada 3 (`exp_wave_idx += 1`), la variable `wave` no cambiaba. Las corrutinas asíncronas de cascada y potenciadores (`_try_swap`, `_resolve_runs`, `_trigger_special`) solo comprobaban `if wave != wave_before` tras los `await`, y además `_spawn_wave()` solo regeneraba el tablero si cambiaba la forma geométrica. Como resultado, las cascadas y bombas pendientes de la oleada 2 terminaban resolviéndose sobre Morduk recién aparecido.
- Problema añadido en la generación inicial: `_apply_board_shape()` no verificaba `_find_matches().is_empty()` ni `_find_valid_move()` tras rellenar huecos, permitiendo tableros con tríos ya formados o sin jugadas.

### 1.2 Héroe en nivel 5 con la runa de subclase (nivel 3) bloqueada
- Causa raíz: El diccionario persistente `exp_state` en `expedicion.gd` no guardaba `subclass`, `bonus_atk`, `bonus_ac`, `bonus_max_hp` ni `extra_attack`. Al cambiar de nodo en el mapa, `_enter_map_node()` reconstruía los atributos del héroe desde cero y dejaba `hero_subclass = ""` y `subclass_rune = {}`. Además, `_open_levelup()` comprobaba `if lvl == 3` en lugar de `if lvl >= 3`, de modo que saltar dos niveles en una pelea o cargar una partida ya avanzada omitía la elección de subclase de por vida.

### 1.3 Economía rota en el Puesto de Brom (475 oro, objetos ilimitados a 10–14 oro y 88+3/90 PG)
- Causa raíz:
  1. Las gemas de oro otorgaban `3–9` monedas (hasta `20+` por combinación en cadena) en combates de 2 y 3 oleadas, sumadas al botín completo de decenas de enemigos.
  2. El Puesto de Brom mantenía precios de un capítulo de 1 oleada (`10 / 12 / 14` oro) y **sin límite de existencias**, permitiendo comprar decenas de Amuletos de Roble (+3 PG máx.) y Piedras de Afilar (+1 daño) de una sola sentada.
  3. El botón de salida del puesto tenía el texto fijo «Continuar hacia Rasca» incluso en el Capítulo 2.

### 1.4 Por qué era casi imposible morir en el Modo Historia
- **Escudo Arcano de Theobald desproporcionado**: Con `1` punto de maná de coste y `12` de maná máximo, Theobald bloqueaba prácticamente todos los ataques enemigos con `+5 CA` automático sin quedarse nunca sin maná.
- **Iniciativa enemiga demasiado lenta**: En Modo Historia (`quiet_mode = true`), los enemigos avanzaban solo `0.34` de iniciativa por jugada (casi 3 turnos tuyos por cada ataque enemigo), mientras las pociones curaban `1d8..1d12 + CON + gemas` sin tope.
- **Inflación de experiencia (`LEVEL_XP`)**: La curva `[0, 0, 260, 650, 1200, 2000]` estaba pensada para un Capítulo 1 de oleada única; con oleadas dobles y triples se alcanzaba el nivel máximo 5 a mitad del Capítulo 2.
- **Simuladores anteriores incompletos**: `calibrar.gd` simulaba una única oleada aislada y `calibrar_niveles.gd` falseaba el nivel y la tienda, sin medir el desgaste real acumulado de una campaña entera.

### 1.5 Bifurcaciones sin incentivo de combate y elegidas a ciegas
- Evitar el combate en el Puente de Piedra o el Puente de la Fragua no tenía coste real frente a luchar, porque las ramas de combate no daban ventajas permanentes claras.
- Al pulsar un nodo disponible en el mapa se entraba directamente sin informar antes de cuántas oleadas tenía, qué riesgos presentaba ni qué recompensa ofrecía cada camino.

---

## 2. Soluciones implementadas en la v0.9.12

### 2.1 Tablero limpio y aislamiento total entre oleadas
- Incorporado `wave_token` monotónico en `maqueta_combate.gd`, incrementado en cada `_spawn_wave()` y verificado tras cada `await` en `_try_swap()`, `_resolve_runs()` y `_trigger_special()`.
- `_spawn_wave()` regenera siempre un tablero nuevo al entrar en la oleada 0 de cualquier nodo de Expedición.
- Añadido `_sanitize_initial_board()` al final de `_apply_board_shape()`: Garantiza **cero tríos preformados** al cargar y **al menos una jugada válida** disponible antes de entregar el control al jugador.

### 2.2 Progresión, subclase y textos corregidos
- `exp_state` persiste `subclass`, `bonus_atk`, `bonus_ac`, `bonus_max_hp`, `extra_attack`, `shop_stock` y `relics` entre nodos y entre Capítulos 1 y 2.
- `_open_levelup()` y `_apply_levelup()` activan la elección de subclase siempre que `hero_level >= 3 and hero_subclass == ""` y unifican el cálculo de `hp_max` (Subclase: `+3 PG máx.`, Temple: `+5 PG máx., cura completa y +1 CA`, Fuerza: `+2 PG máx., +1 ataque y +1 daño`).
- Nueva curva `Rules.LEVEL_XP = [0, 0, 240, 680, 1400, 2400]`: Permite alcanzar nivel 2 en Cap. 1, nivel 3 en Rasca o inicio de Cap. 2, nivel 4 en mitad de Cap. 2 y nivel 5 justo ante Morduk.
- Corregidas todas las referencias fijas a «Rasca»: El Puesto de Brom muestra «Continuar hacia Morduk» en el Capítulo 2, y las tarjetas de Niveles de Combate muestran el nombre real de cada jefe de episodio.

### 2.3 Reequilibrio de héroes, hechizos, curación y ritmo enemigo
- **Theobald (Mago)**: `max_mana` ajustado a `10`; `Escudo Arcano` cuesta ahora `2` maná (en lugar de `1`) y otorga `+4 CA` automático.
- **Ulf y Elowen**: `Ulf` sube de `20` a `22 PG` base (para compensar su `CA 13`); `Elowen` sube de `18 PG / CA 14` a `19 PG / CA 15` para igualar supervivencia sin runa de curación.
- **Curación de pociones (`Rules.resolve_heal`)**: Moderada con factor `0.72` sobre el dado y tope de `+2` por gemas extra, haciendo valiosos el Escudo, la Hoguera y las Pociones del puesto.
- **Ritmo enemigo en Modo Historia**: Iniciativa por jugada subida de `0.34` a `0.28 / 0.32` (Cap. 1 normal / élite-jefe) y `0.33 / 0.37` (Cap. 2 normal / élite-jefe), con `hp_m` de `1.05` en Cap. 1 y `1.20` en Cap. 2.
- **Ánimo de Cosme (anti-bloqueo en <= 3 reintentos)**: Además de reducir PG enemigos (`-12 % / -24 % / -36 % / -45 %`), a partir del 1.º y 2.º fallo consecutivo reduce `-1/-2` al ataque y `-1/-2` al bono de daño enemigo para garantizar que ningún jugador quede atascado más de 2 o 3 intentos.

### 2.4 Nueva economía del Puesto de Brom
- Botín de gemas de oro en Expedición reducido a `2–4` monedas (`+2` máx. por gemas extra) y botín de oro por enemigo escalado al `45 %` en Modo Historia.
- Precios por capítulo y **límite de existencias por visita**:
  - Poción de Musgo (`+12 PG` en Cap. 1 / `+16 PG` en Cap. 2): `25` oro (Cap. 1) / `35` oro (Cap. 2), máximo `2` por visita.
  - Amuleto de Roble (`+3 PG máx. y +3 PG`): `45` oro (Cap. 1) / `75` oro (Cap. 2), máximo `1` por visita.
  - Piedra de Afilar (`+1 daño`): `55` oro (Cap. 1) / `90` oro (Cap. 2), máximo `1` por visita.

### 2.5 Rutas con recompensa real y modal de vista previa
- **Senda de Telarañas (Cap. 1)**: Ofrece `+30` oro extra, PX de combate y reliquia permanente **Colmillo de Araña (`+1 al ataque`)**, frente al **Puente de Piedra** (ruta segura sin desgaste de PG, `+18` oro y `+45 PX` si superas la prueba).
- **Galería de Hueso (Cap. 2)**: Ofrece `+45` oro extra, PX de combate y reliquia permanente **Runa de Hueso (`+1 daño y +3 PG máx.`)**, frente al **Puente de la Fragua** (ruta segura).
- **Vista previa de nodo (`node_preview_panel`)**: Al tocar cualquier nodo disponible del mapa, se muestra un panel con el tipo de encuentro, número de oleadas, peligros, recompensas exactas e indicación de disyuntiva con botones «Entrar» y «Volver al mapa».

---

## 3. Resultados del nuevo simulador de campaña completa (`tools/simular_historia.gd`)

Se ha construido un simulador real de principio a fin (`Cap. 1 -> Cap. 2` completo, oleadas dobles y triples sin curación intermedia, tienda con tope de stock, reliquias, subclase Nv. 3 y Ánimo de Cosme), con `100` campañas completas por cada combinación de héroe y perfil:

| Perfil | Héroe | Campaña sin muertes (1.er intento) | Superada en <= 3 reintentos | Muertes med. / campaña | Nivel en Rasca | Nivel en Morduk |
|---|---|---:|---:|---:|---:|---:|
| Casual | Ulf | 0,0 % | 82,0 % | 7,99 | 3,1 | 5,0 |
| Casual | Hildur | 4,0 % | 97,0 % | 3,80 | 3,1 | 5,0 |
| Casual | Theobald | 0,0 % | 81,0 % | 7,92 | 3,0 | 5,0 |
| Casual | Elowen | 0,0 % | 86,0 % | 6,55 | 3,0 | 5,0 |
| Medio | Ulf | 10,0 % | 99,0 % | 2,83 | 3,0 | 5,0 |
| Medio | Hildur | 28,0 % | 100,0 % | 1,71 | 3,0 | 5,0 |
| Medio | Theobald | 2,0 % | 96,0 % | 3,75 | 2,9 | 5,0 |
| Medio | Elowen | 13,0 % | 95,0 % | 2,64 | 2,9 | 5,0 |
| Óptimo | Ulf | 34,0 % | 100,0 % | 1,25 | 2,9 | 5,0 |
| Óptimo | Hildur | 51,0 % | 100,0 % | 0,72 | 3,0 | 5,0 |
| Óptimo | Theobald | 24,0 % | 99,0 % | 1,74 | 2,8 | 5,0 |
| Óptimo | Elowen | 33,0 % | 100,0 % | 1,12 | 2,7 | 5,0 |

También se revalidó `tools/calibrar_niveles.gd` sobre los 60 Niveles de Combate (6 episodios): El perfil Óptimo mantiene tasas entre `55,7 %` y `97,7 %` con presión real en jefes.

---

## 4. Verificación y publicación (v0.9.12 / 912)

- Pruebas automáticas pasadas en modo headless: `test_reglas.gd`, `test_expedicion.gd`, `test_niveles.gd`, `test_i18n.gd`, `test_tutorial_e2e.gd` (4 héroes × 9 pasos) y `tools/textos.py` (37 claves ES/EN).
- Evidencias visuales revisadas y enviadas por Telegram: Vista previa de ruta en Cap. 2, Puesto de Brom con existencias y «Continuar hacia Morduk», y tablero inicial limpio con subclase Nv. 3 desbloqueada.
- Publicación en producción:
  - Google Play (Producción, `versionCode 912`): Subido `runeandroll-0.9.12-android.aab` (auditoría `aapt2` con 0 permisos, sin `INTERNET`).
  - Itch.io (`geese-bumps/runeandroll`): Actualizados los 5 canales (`android`, `windows`, `linux`, `mac`, `html5`).
  - GitHub (`Ganso/runeandroll`): `main` actualizado y release `v0.9.12` publicada con todos los binarios.
