# Plan de Proyecto — Rune & Roll

**Estado actual:** Versión `0.4.0` publicada en Itch.io privado (`https://geese-bumps.itch.io/runeandroll`, canal `html5`, clave `match3`) y respaldada en `main` (`1ce6e18`) y en el NAS (`~/GusDatos/Codigo/GeeseBumps/RuneAndRoll/originales/`).
**Fecha de revisión:** 03-12-2026.

---

## 1. Recapitulación: Lo construido hasta la `0.4.0`

### 1.1 Tubería de arte 3D y fondos
- **Tubería operativa local (ROCm + Blender)**: ComfyUI (`flux-2-klein-4b-fp8`) + Hunyuan3D 2.1 -> `mascara.py` (`rembg`) -> `preparar.py` (voxel remesh, proyección de color frontal/trasera y material toon) -> `esqueleto.py` (rigging automático, parpadeo, armas y animaciones) -> `empaquetar_sprites.py`.
- **4 héroes 3D completos**: Ulf (Bárbaro), Hildur (Paladina), Theobald (Mago) y Elowen (Exploradora), con retratos circulares en `assets/ui/` y animaciones de `reposo`, `reposo_parpadeo`, `ataque` (24 fps), `golpe` y `victoria`.
- **3 enemigos 3D completos**:
  - **Goblin** (`assets/personajes/goblin/`): Cuchillo, usado para saqueador, chamán y trampero.
  - **Kobold artificiero** (`assets/personajes/kobold/`): Bombas con banda de latón y mecha.
  - **Jefe Orco Rasca** (`assets/personajes/orco/`): Garrote de hierro, escala superior a la de los héroes (`1.15x hero_h`).
- **2 arenas de combate**: Claro de Musgoviejo (`arena_musgoviejo.png`) y Sala de Mazmorra (`arena_mazmorra.png`, activa en oleadas de jefe cada 3 oleadas).
- **Tablero y sprites UI**: 6 gemas 3D, dado d20 3D (`Die3D`), tablilla y marco de madera, sprites propios de telaraña (`trampa_telarana.png`) y escarcha (`trampa_escarcha.png`), fuentes TTF empaquetadas (`fuente_serif.ttf`, `fuente_sans.ttf`).

### 1.2 Mecánicas, interfaz y audio en la maqueta (`maqueta_combate.gd` + `reglas.gd`)
- **Reglas deterministas puras (`scripts/reglas/reglas.gd`)**: Tiradas d20 con ventaja/desventaja, críticos naturales (doblan dados), pifias, salvaciones contra muerte (con reintento de Cosme conservando oro y PX), reacción de Escudo Arcano de Theobald, y progresión de niveles 1 a 5 (`Temple` o `Fuerza`). Verificadas con `tests/test_reglas.gd`.
- **Combate Match-3 + RPG**: Tablero 8×8, potenciadores (`Filo H/V`, `Estallido`, `Dado del Destino`) y combos entre especiales, cascadas con `¡Impulso!`, bombas con mecha de 3 asaltos, trampas de escarcha y telaraña, pista tras 5 s y rebarajado automático.
- **Modo por Turnos por defecto (`Turnos` / `Reloj`)**, selector de héroe en vivo, ayuda contextual al mantener apretado (`0,45 s`) sin activar botones ni especiales, registro desplegable de tiradas y menú **Trucos** para pruebas rápidas.
- **Jerarquía estricta de capas (`z_index` / `CanvasLayer`)**: `arena` (0) -> `board_layer` (5) -> `gems_layer` (10) -> `hazards_layer` (15) -> `bloom` -> `lock_layer` (20) -> `hud_layer` (30) -> `fx_layer` (40) -> `overlay_layer` (50) -> `tooltip_layer` (60).
- **Audio**: 5 pistas de música de batalla en bucle (pista 2 celta aprobada + 4 variaciones de orquesta y jefe) con selector `Mus 1–5`, y 10 efectos vocales de combate generados con Stable Audio Open (`assets/audio/voces/`).

---

## 2. Plan detallado de las próximas fases

### Fase inmediata `0.4.1` — Cierre de P2: Balanceo de combate, escudo de Hildur y calibración

**Objetivo:** Corregir el exceso de daño actual (donde enemigos normales caen en 1–2 golpes y los jefes duran poco), dar respuesta visual y mecánica clara al bloqueo con escudo de Hildur, y validar los porcentajes de victoria con un bot sin pantalla.

1. **Rebalanceo en `scripts/reglas/reglas.gd`:**
   - **Héroes (nivel 1):**
     - **Ulf (Bárbaro):** 20 PG, CA 13, Ataque +4, daño `1d8+2`.
     - **Hildur (Paladina):** 18 PG, CA 16, Ataque +4, daño `1d6+2`. Manos cura `6 PG`; Castigo suma `1d8` (`2d8` en crítico).
     - **Theobald (Mago):** 14 PG, CA 12, Ataque +4, daño `1d6+1`. Proyectil: 3 dardos de `1d2+1`.
     - **Elowen (Exploradora):** 16 PG, CA 14, Ataque +4, daño `1d6+2`. Presa: `+1d4` durante 3 golpes; Espinas: `1d4+1` a todos.
   - **Enemigos (oleada 1–3):**
     - **Goblin:** 16 PG, CA 13, Ataque +4, daño `1d4+1`.
     - **Chamán:** 18 PG, CA 12, Ataque +4, daño `1d4+1` (+ Escarcha).
     - **Trampero:** 17 PG, CA 13, Ataque +4, daño `1d4+1` (+ Telaraña).
     - **Artificiero (Kobold):** 20 PG, CA 13, Ataque +4, daño `1d4+1` (+ Bomba `1d6+2`).
     - **Rasca (Jefe Orco):** 58 PG, CA 14, Ataque +5, daño `1d6+2` (+ Bomba `1d6+2`).
   - **Tope de daño por gemas extra:** Limitar el bono de gemas en cadena a `mini(extra_gems, 3)` para evitar picos de +10 de daño plano al detonar especiales.
   - **Subida de nivel (`Fuerza`):** `+1` al ataque y `+1` al daño por nivel (en nivel 5: Ataque extra).
2. **Bloqueo con escudo de Hildur:**
   - Ajustar `POSES_PALADINA["golpe"]` en `tools/blender/esqueleto.py` (12 fotogramas alzando el escudo por delante del torso/rostro), re-renderizar `RR_SOLO=golpe` para Hildur y empaquetar en `assets/personajes/hildur/`.
   - En `maqueta_combate.gd`: cuando un ataque enemigo falla contra Hildur (`not res["hit"]`), reproducir la animación `golpe` (bloqueo), sonido de escudo, chispas y cartel `¡Bloqueo!`. Cuando impacta, añadir chispas de parada en el escudo.
3. **Bot de calibración (`tools/calibrar.gd`) y selección musical:**
   - Simular 200 combates por héroe (modos `Turnos`, `Reloj rápido/medio/lento`) verificando las metas del GDD §11.5 (60–120 s en combate normal, 3–5 min en jefe, 85–95 % de victoria en medio/turnos).
   - Fijar en `sfx.gd` las pistas definitivas según tu validación de las variaciones enviadas.
   - Actualizar `tests/test_reglas.gd`, exportar Web `0.4.1`, actualizar ficha de Itch.io, respaldar y subir a `main`.

---

### Fase `P3` (`0.5.0`) — La Posada, Ruta de Expedición y Capítulo 1

**Objetivo:** Pasar de una maqueta de oleadas infinitas a un juego con estructura de campaña: base en la posada, mapa del Capítulo 1 (Bosque de Musgoviejo -> Guarida de Rasca), sucesos narrativos con pruebas d20, tienda y guardado persistente.

1. **Separación de arquitectura (`scripts/sim/` vs `scripts/mundo/` y `scripts/ui/`):**
   - Extraer el tablero match-3 y la máquina de estados del combate desde `maqueta_combate.gd` a simulación pura sin nodos (`scripts/sim/tablero.gd`, `scripts/sim/batalla.gd`, `scripts/sim/expedicion.gd`, `scripts/sim/campana.gd`).
   - Garantizar determinismo por semilla doble (una para tablero, otra para dados) reproducible con lista de acciones.
2. **La Posada en ruinas (Hub):**
   - Fondo de posada (ComfyUI) con **Cosme el Bardo** como guía, mesa de mapas para elegir héroe y lanzar expedición, y acceso al registro/colección.
3. **Mapa de ruta del Capítulo 1 (5–7 nodos):**
   - Nodos de **Combate normal**, **Élite** (Kobold artificiero + escolta), **Suceso con prueba de habilidad** (d20 + atributo contra CD 10–14: Ej. cruzar puente roto, desactivar trampa antigua, negociar con mercader goblin), **Hoguera** (descanso: curar PG o mejorar una runa) y **Jefe final (Rasca en la Mazmorra)**.
4. **Tienda básica y equipo:**
   - Uso real del oro acumulado en combate para comprar pociones de reserva, amuletos (+1 CA, +1 daño) o recargas de maná entre combates.
5. **Guardado persistente e internacionalización:**
   - Ranuras de guardado en `user://` (campaña, oro, PX, nivel, héroe activo).
   - Extracción completa de textos a `textos/es` y `textos/en` validada por `tools/textos.py` (cero texto incrustado en código).

---

### Fase `P4` (`0.6.0`) — Niveles 1–5 completos, Subclases, Jefes con Fases y Nuevos Enemigos 3D

**Objetivo:** Dar profundidad táctica al progreso de partida y ampliar el bestiario 3D.

1. **Subclases y huecos de runa 3 y 4:**
   - Al alcanzar nivel 3, elegir subclase (2 opciones por héroe) que desbloquea la **tercera runa** en la barra inferior; en nivel 5 se desbloquea la **cuarta runa** o rasgo maestro (ataque extra / conjuro mayor).
2. **Nuevos enemigos 3D por la tubería completa (ComfyUI + Hunyuan3D + Blender):**
   - **Esqueleto guerrero** (resistente o con reanimación si no se remata con crítico).
   - **Araña gigante** (sprite 3D propio para el trampero/bosque, aplicando telarañas) y **Chamán goblin** diferenciado con báculo rúnico.
3. **Jefes con fases y acciones de guarida:**
   - Al bajar del 50 % de PG, Rasca entra en fase de furia (cambia intención, invoca refuerzo o activa acción de guarida en el tablero cada 2 asaltos).

---

## 3. Hoja de ruta hasta la `1.0`

| Fase | Versión | Hitos principales | Criterio de aceptación |
|---|---|---|---|
| **P5 — Acto I completo** | `0.7.0` | Capítulos 2–5, reconstrucción progresiva de la posada con oro, música por bioma, nuevos monstruos (orco chamán, hombre lagarto, cofre mordedor) y jefe final del Acto I (Morduk). | Acto I completable de principio a fin con los cuatro héroes. |
| **P6 — Sótano sin Fondo** | `0.8.0` | Modo infinito procedural tras el Acto I, bestiario ilustrado con botín y lore, baladas desbloqueables de Cosme, dados cosméticos y trofeos. | Generación de pisos validada por bot sin bloqueos ni picos imposibles. |
| **P7 — Pulido y Publicación** | `1.0.0` | Pase bilingüe (`es`/`en`) completo, opciones de accesibilidad (tamaño de texto, destellos, modo tranquilo), optimización de memoria de atlas en Android modesto, auditoría `aapt2` sin permiso `INTERNET`, lanzamiento en Google Play, Itch.io y GitHub Releases. | APK auditado sin permisos de red, 60 fps estables en móvil Android estándar y publicación oficial `1.0.0`. |

---

## 4. Riesgos técnicos y normas operativas

- **Seguridad hardware (ROCm + CPU):** Nunca solapar ComfyUI o Stable Audio (GPU) con Blender, `rembg`, Godot o `ffmpeg` (CPU). Ejecutar siempre por turnos estrictos usando `carga_segura`.
- **Respaldo e historial:** Respaldo obligatorio de originales a `~/GusDatos/Codigo/GeeseBumps/RuneAndRoll/originales/` tras cada lote de arte/audio, y commit + push en `main` tras cada hito.
- **Publicación web y tienda:** En cada subida a Itch.io actualizar la descripción HTML con las instrucciones del estado actual y comprobar el renderizado visual. En Android mantener el invariante de cero permisos de red y cero monetización predatoria.

---

## 5. Puntos para validar antes de empezar `0.4.1`

1. **Balanceo `0.4.1`:** ¿Apruebas los rangos propuestos (enemigos normales 16–20 PG, Jefe Rasca 58 PG, héroes 14–20 PG con daño base 1d6+2 / 1d8+2 y bono máximo +3 por gemas extra) y la animación de escudo al bloquear para Hildur?
2. **Música definitiva:** De las 4 variaciones nuevas enviadas por Telegram (orquestal v2/v3 y jefe v2/v3), ¿cuáles dejamos junto a la pista 2 celta ya aprobada?
3. **Prioridad de enemigos 3D para P3/P4:** ¿Confirmamos **Esqueleto guerrero** y **Araña gigante** como los dos siguientes modelos 3D?
4. **Orden de ejecución:** ¿Arrancamos primero `0.4.1` (balanceo + escudo de Hildur + calibración) y pasamos después a la refactorización de `P3` (La Posada y Capítulo 1)?
