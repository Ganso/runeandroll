# Plan de Proyecto — Rune & Roll

**Versión publicada** · 0.9.37 en Google Play, Itch.io y GitHub privado. Las tablas de las primeras fases reflejan el plan original. Consultar las últimas entradas para el estado de cada entrega.
**Candidata privada 0.9.40** · Créditos bilingües, licencias sin conexión y [guía de producción](PRODUCCION.md). Sin cambios en las reglas ni en el formato de partidas. La 1.0 queda pendiente de validar rendimiento, accesibilidad y continuidad de partidas.
En Casual, la pausa al pasar a segundo plano se abre después de que Godot termine de avisar a los nodos. La prueba de escena reproduce dos avisos consecutivos y comprueba el panel y el estado del tablero.

---

## 1. Recapitulación: Lo construido hasta la `0.5.0`

### 1.1 Hito `0.4.0` — Base jugable, arte 3D y audio (Completado)
- [x] **Tubería de arte 3D operativa**: ComfyUI (`flux-2-klein-4b-fp8`) + Hunyuan3D 2.1 -> `mascara.py` (`rembg`) -> `preparar.py` (voxel remesh, proyección de color frontal/trasera y material toon) -> `esqueleto.py` -> `empaquetar_sprites.py`.
- [x] **4 héroes 3D completos**: Ulf (Bárbaro), Hildur (Paladina), Theobald (Mago) y Elowen (Exploradora), con retratos y animaciones de `reposo`, `reposo_parpadeo`, `ataque` (24 fps), `golpe` y `victoria`.
- [x] **3 enemigos 3D completos**: Goblin (cuchillo), Kobold artificiero (bombas con banda de latón y mecha) y Jefe Orco Rasca (garrote de hierro).
- [x] **Arenas y tablero**: Claro de Musgoviejo (`arena_musgoviejo.png`), Sala de Mazmorra (`arena_mazmorra.png`), 6 gemas 3D, dado d20 3D (`Die3D`), telaraña y escarcha, fuentes TTF empaquetadas.
- [x] **Combate Match-3 + RPG (`reglas.gd` + `maqueta_combate.gd`)**: Tablero 8×8, potenciadores (`Filo H/V`, `Estallido`, `Dado del Destino`) y combos, `¡Impulso!`, bombas de 3 asaltos, trampas, modo por **Turnos** por defecto (`Turnos` / `Reloj`), ayuda contextual al mantener apretado (`0,45 s`), registro de tiradas y menú **Trucos**.
- [x] **Audio**: 5 pistas de música de batalla (`Mus 1–5`) y 10 efectos vocales de combate (`assets/audio/voces/`).

### 1.2 Hito `0.4.1` — Balanceo de combate, escudo de Hildur y primer APK Android (Completado)
- [x] **Rebalanceo en `scripts/reglas/reglas.gd`**: Enemigos de 16–20 PG, Jefe Rasca de 58 PG, héroes de 14–20 PG con daño base equilibrado (`1d6+2` / `1d8+2`), tope `+3` al bono por gemas extra y subida de nivel ajustada.
- [x] **Bloqueo con escudo de Hildur**: Pose de 12 fotogramas en `tools/blender/esqueleto.py`, chispas de parada, sonido de escudo y cartel `¡Bloqueo!` al parar golpes.
- [x] **Bot de calibración (`tools/calibrar.gd`)**: Simulación headless de 200 combates por héroe (Oleada 1: 73 %–93 %; Jefe Rasca sin especiales humanos: 4,5 %–17,5 %).
- [x] **Primer APK Android (`tools/export_android.sh`)**: Exportación headless para `arm64-v8a` auditada con `aapt2` (0 permisos de red, `allowBackup=true`), icono de aplicación y canal `android` en Itch.io.

### 1.3 Hito `0.5.0` — La Posada del Musgoviejo y Capítulo 1 (Completado)
- [x] **Fondo de La Posada del Musgoviejo**: Generado en ComfyUI (`assets/fondos/posada_musgoviejo.png`) y respaldado en el NAS.
- [x] **Módulo de expedición y guardado (`scripts/sim/expedicion.gd`)**: Ruta de 6 nodos del Capítulo 1 (`Claro del Bosque`, `Puente de Piedra`, `Campamento Artificiero`, `Hoguera del Viejo Roble`, `Carromato del Buhonero` y `Guarida de Rasca`), pruebas d20 (`resolve_skill_check`), hoguera, tienda y persistencia JSON en `user://save_runeandroll.json`, verificados con `tests/test_expedicion.gd`.
- [x] **Interfaz de campaña en `maqueta_combate.gd`**: Mapa de expedición (`--mapa=1` y acceso desde `Trucos -> Mapa de Musgoviejo (Cap. 1)`), paneles de suceso d20, hoguera y tienda, y avance automático al vencer en cada nodo.

---

## 2. Plan detallado hacia la Primera Versión Pública (`0.6.0`)

### Hito actual siguiente (`0.5.1`) — Cierre técnico de P3
- [ ] **Separación de simulación pura (`scripts/sim/`)**: Extraer tablero match-3 (`tablero.gd`) y máquina de estados de combate (`batalla.gd`) fuera de `maqueta_combate.gd`, garantizando determinismo con semilla doble.
- [ ] **Extracción de textos (`textos/es`, `textos/en`)**: Sacar todas las cadenas de interfaz e historia a ficheros de traducción validados por `tools/textos.py`.
- [ ] **Optimización de tamaño**: Revisar compresión de texturas y atlas para reducir el peso del APK Android y del paquete Web.

### Hito `0.6.0` (P4 — Enemigos 3D, subclases, fases de Rasca y optimización) — Completado para pruebas
- [x] **Subclases y runa 3 (nivel 3)**: Elección de subclase al alcanzar nivel 3 (2 opciones por héroe, 8 subclases totales) que desbloquea la tercera runa activa en la barra inferior.
- [x] **Nuevos enemigos 3D por tubería completa**: **Esqueleto guerrero** (se reanima una vez con 6 PG si no cae con crítico) y **Araña gigante** (aplica telarañas en el bosque).
- [x] **Jefe Rasca con fases**: Al bajar del 50 % de PG entra en Fase 2 (`¡Furia de Rasca!`, `+1` ataque y daño, acción de guarida en el tablero cada 2 turnos).
- [x] **Entrada directa por La Posada, textos `es`/`en` y modo Automático lento**: Botón directo a la expedición desde el selector, diccionarios `textos/es.json` + `textos/en.json` validados por `tools/textos.py`, y estudio de balanceo (`docs/BALANCEO.md`).
- [x] **Optimización de paquete**: Compresión ETC2/ASTC + límite 512 px en sprites de personajes para aligerar descarga Web y Android APK.

### Próximo paso antes de abrir al público (`0.6.1` — tras testeo a fondo)
- [ ] **Separación final de simulación (`scripts/sim/tablero.gd`, `scripts/sim/batalla.gd`)**, pulido tras las pruebas de campo de `0.6.0` y apertura de la ficha de Itch.io a visibilidad **Public**.

---

## 3. Hoja de ruta hasta la `1.0.0`

| Fase | Versión | Hitos principales | Estado / Criterio |
|---|---|---|---|
| **P0–P2 — Base, Combate y Android** | `0.4.0` – `0.4.1` | 4 héroes 3D, 3 enemigos 3D, combate d20 + match-3, rebalanceo, escudo de Hildur y primer APK Android (0 permisos). | **Completado** |
| **P3 (parte 1) — La Posada y Cap. 1** | `0.5.0` | La Posada del Musgoviejo, ruta de 6 nodos, suceso d20, hoguera, tienda y guardado JSON automático. | **Completado** |
| **P3 (cierre) — Arquitectura y Textos** | `0.5.1` | Simulación pura en `scripts/sim/`, textos externos `es`/`en` y optimización de tamaño APK/Web. | Pendiente |
| **P4 — Beta Pública (Primera versión pública)** | **`0.6.0`** | **Subclases, runas 3–4, Esqueleto y Araña 3D, fases de jefe y apertura pública en Itch.io.** | **Objetivo Primera Versión Pública** |
| **P5 — Acto I completo** | `0.7.0` | Capítulos 2–5, reconstrucción progresiva de la posada con oro, música por bioma, nuevos monstruos y jefe final del Acto I (Morduk). | Acto I completable con los cuatro héroes |
| **P6 — Sótano sin Fondo** | `0.8.0` | Modo infinito procedural tras el Acto I, bestiario ilustrado con botín y lore, baladas desbloqueables de Cosme y dados cosméticos. | Generación validada por bot sin bloqueos |
| **P7 — Lanzamiento Oficial** | `1.0.0` | Pase bilingüe completo, accesibilidad, optimización en Android modesto, auditoría `aapt2` sin permiso `INTERNET` y publicación en Google Play, Itch.io y GitHub Releases. | APK auditado sin red, 60 fps estables y lanzamiento `1.0.0` |
| **0.9.0 — Caras y Diálogos** | `0.9.0` | Retratos 3D toon para todo el reparto (Cosme, Brunilda, Rasca, Morduk, Brom, Tía Ortiga, Zarza y Rigoberta), sistema de viñetas de diálogo con réplicas por héroe, retrato de Cosme al reintentar y reparto bilingüe `es`/`en`. | **Completado** |
| **0.9.1 — Cap. 1 Completo, Mapa y Biomas** | `0.9.1` | Mapa ilustrado interactivo del Bosque de Musgoviejo (`mapa_cap1.png`) con 7 nodos bifurcados, ficha del héroe, retratos en el mapa, nuevas arenas (`arena_telarana.png`, `arena_fragua.png`), escena ilustrada de campamento/puesto y 6 SFX orgánicos del Modo Historia. | **Completado** |
| **0.9.2 — Cuarta Runa Definitiva y Curva 15/30** | `0.9.2` | Cuarta runa definitiva al alcanzar el nivel 5 para los 4 héroes (`Torbellino`, `Aura Solar`, `Bola Fuego` y `Lluvia` de flechas), reajuste de la curva de PX en Combate por niveles (`900 / 2500 / 4000 / 5300`: 3.ª runa sobre la fase 15 y 4.ª sobre la fase 30) y reducción progresiva de PG enemigos tras derrota (`-12 %` por intento hasta `-45 %`). | **Completado** |
| **0.9.3 — Versión Bilingüe Completa (ES / EN)** | `0.9.3` | Soporte completo en inglés y español (`I18n`) con detección automática del sistema, selector manual `ES / EN` en Portada y Pausa, traducción íntegra de reglas, runas, diálogos, mapa de historia, niveles y tutorial (`data/tutorial_en.json`), y validación `tests/test_i18n.gd`. | **Completado** |
| **0.9.4 — Iconos Gráficos de Potenciadores y Pulido EN** | `0.9.4` | Iconos gráficos dedicados para los 4 potenciadores del tablero (`potenciador_filo_h`, `potenciador_filo_v`, `potenciador_estallido`, `potenciador_destino`) y localización completa de textos flotantes de combate, registro de tiradas y formas/etiquetas de niveles (`Standard`, `Corners`, `Classic`, etc.). | **Completado** |
| **0.9.5 — Revisión Completa del Tutorial** | `0.9.5` | Localización total de tarjetas, botones y guías del tutorial (`Step 1..8`, `Continue`, `Skip tutorial`, `Mana`), corrección del umbral de PX del Paso 7 (`248/260` para subir a nivel 2 al alinear Estrellas), aislamiento de estado entre modos (`level_mode`, diálogos y reintento en tutorial) y actualización de textos a los iconos gráficos, las 4 runas y los modos Historia y Niveles. | **Completado** |
| **0.9.6 — Pulido de Combate, Ayuda Rápida y Carga** | `0.9.6` | Animación de victoria de Hildur corregida sin recorte en la espada, candado `Nv. 3 / Bloq.` en la 3.ª runa, botón de Guía rápida (`?`) en pantalla con explicación de puntos de salvación/ritmo/auto, Paso 8 del tutorial dedicado a Salvación de la muerte, botón `Salir del juego` en portada, dado d20 girando en cargas e inicio Web, y resolución automática de todos los paneles en modo Automático. | **Completado** |
| **0.9.7 — Replanteo de Trucos, Runas Bloqueadas y Balanceo** | `0.9.7` | Rediseño del panel de Trucos para funcionar en todos los modos (subir nivel +1 Nv., victoria instantánea, salto al próximo Jefe, desbloqueo de las 60 fases, curar/maná/+200 oro, forjar potenciadores +10 PG temp., cambiar héroe), orden destacado `Bloqueado / Nivel 3-5` en runas bloqueadas, y ajuste de balanceo para Theobald (`CA 13`, `ataque +5`, `d8`, definitiva a 5 maná) y Elowen (`ataque +5`, `CON +2`, `Espinas 1d6+2`). | **Completado** |
| **0.9.7 — Tráiler oficial en 4K y campaña** | `0.9.7` | Reconstrucción del tráiler de presentación a 4K nativo (`3840×2160`, 30 fps, capturas `1148×2040`, -14 LUFS) con `tools/video/montar_trailer.py`, eliminación del borrador privado `dndD95edHk8` y publicación directa en YouTube (`https://youtu.be/B48yHQDLvkY`, 06-12-2026) con metadatos completos y lista `Rune & Roll`. | **Completado** |
| **0.9.8 — Progresión de PX compartida (Opción B)** | `0.9.8` | Experiencia 100 % compartida entre los 4 héroes en Combate por niveles (`v4`, migración automática desde `v3`), nueva curva `750 / 2150 / 4200 / 6800` (Nv. 2 en fase 4, Nv. 3 justo al derrotar a Rasca en fase 10, Nv. 5 en fase 28–29) y bono de PX por completar cada fase (`+40 + 10 × ep`, jefe `+100 + 20 × ep`), verificado con `tests/` y `tools/calibrar_niveles.gd`. | **Completado** |
| **0.9.9 — Acto II, 4 Personajes 3D, Cripta y Bastión e Iconos** | `0.9.9` | Segundo acto en Modo Historia (`mapa_cap2.png`, `arena_cripta.png`, `arena_bastion.png`), 4 nuevos personajes 3D animados en Blender (`golem`, `cultista`, `caballero_cripta`, `morduk`) con jerarquía de escalas coherente, nueva mecánica de gemas malditas (`podredumbre`), jefes y arenas propios por episodio en Combate por niveles e integración de 11 iconos de tienda y menús en `assets/ui/`. | **Completado** |
| **0.9.10 — Guía rápida visual y aviso de gemas malditas** | `0.9.10` | Guía rápida (`?`) rediseñada con tarjetas visuales con iconos y scroll, aviso emergente al aparecer por primera vez una gema maldita (con recordatorio de mantener pulsado) y mención en el Paso 7 del tutorial (`es`/`en`) a los PX compartidos entre los 4 héroes. | **Completado** |
| **0.9.11 — Retrato del Caballero Óseo, fundido de maldición y tandas multioleada** | `0.9.11` | Retrato propio para el Caballero Óseo (`retrato_caballero_cripta.png`) en diálogos y Mapa Cap. 2, fundido cíclico a transparente en gemas malditas (`podredumbre`) para ver la gema subyacente, y Modo Historia endurecido con tandas de 2 oleadas en Cap. 1 y 3 oleadas en Cap. 2 sin curación entre medias. | **Completado** |

---

## 4. Normas operativas e invariantes

- **Seguridad hardware (ROCm + CPU):** Nunca solapar ComfyUI o Stable Audio (GPU) con Blender, `rembg`, Godot o `ffmpeg` (CPU). Ejecutar siempre en serie con `carga_segura`.
- **Respaldo e historial:** Respaldo obligatorio de originales a `~/GusDatos/Codigo/GeeseBumps/RuneAndRoll/originales/` tras cada lote de arte/audio, y commit + push en `main` tras cada hito.
- **Niveles de dificultad posteriores:** Reservar la activación obligatoria del modo Reloj en dificultades avanzadas (independientemente de la preferencia del jugador), en lugar de dejarlo siempre opcional.
- **Privacidad y ética:** Cero anuncios, cero monetización predatoria y cero permiso `INTERNET` en Android.


---

## Reevaluación integral de progresión, economía y jugabilidad (v0.9.12, 07-12-2026)

1. **Tablero limpio y aislamiento de oleadas**: `_sanitize_initial_board()` garantiza cero tríos iniciales y al menos una jugada válida; `wave_token` invalida cascadas pendientes entre oleadas de Expedición para que ningún jefe reciba daño automático al cargar.
2. **Persistencia de subclase (Nv. 3) y progresión**: `exp_state` guarda `subclass`, `bonus_atk`, `bonus_ac`, `extra_attack`, `bonus_max_hp` y `relics`. `_open_levelup()` nunca omite la elección de subclase aunque se suban varios niveles de golpe. Curva `LEVEL_XP` calibrada en `[0, 0, 240, 680, 1400, 2400]` para alcanzar Nv. 3 en Rasca y Nv. 5 ante Morduk.
3. **Economía del Puesto de Brom**: Precios escalados por capítulo (`25/45/55` oro en Cap. 1 y `35/75/90` oro en Cap. 2), límite de existencias por visita (`2` pociones, `1` amuleto, `1` piedra de afilar), botín de oro moderado (`45 %` en Expedición) y botón dinámico «Continuar hacia Morduk» en Cap. 2.
4. **Disyuntiva real y vista previa de ruta**: Las rutas de combate ofrecen reliquias exclusivas (`+1 al ataque` en Senda de Telarañas; `+1 daño y +3 PG máx.` en Galería de Hueso) y al pulsar cualquier nodo se abre una vista previa con riesgo, oleadas y recompensas antes de entrar.
5. **Reequilibrio de combate**: El escudo original de Theobald sumaba 4 de armadura por 2 de maná (sustituido por el bloqueo descrito al final), curación de poción moderada (`×0.72`), iniciativa enemiga en Modo Historia (`0.28–0.37`) y Ánimo de Cosme escalado para garantizar victoria en `<= 3` reintentos cuando el jugador se atasca.

## Modo Casual

Las fases F0–F3 cubren la auditoría, el motor 9×9, los niveles y el guardado independiente. La F4 empieza con la elección de recursos visuales. El [plan de Casual](PLAN_MODO_CASUAL.md) recoge los resultados y las tres propuestas por recurso.

F4–F8 incorporadas en el juego. La portada incluye Casual y la presentación de Cosme. El modo tiene mapa, tablero, guardado, herramientas y ayuda en ES/EN. Las [evidencias de Casual](evidencias/casual_entrega.md) documentan la verificación y lo que queda por comprobar fuera del entorno headless.

El [plan de ayudas y pruebas repetibles](AYUDAS_Y_PRUEBAS.md) establece cómo revisar el texto existente, enseñar los poderes de cada héroe y verificar las explicaciones en los tres modos.

## Revisión interna del 13 de diciembre de 2026

Se han incorporado las especialidades de los cuatro héroes, la progresión hasta nivel 8, las prácticas, las fichas de poderes en español e inglés, la vista previa de cambios del tablero y la coraza del gólem. Los ejemplos y los botones comparten la presentación de los menús de combate. Se ha separado el azar de los efectos visuales del que utilizan las tiradas. El relevo completó la batería headless, con los cuatro héroes en las nueve lecciones y las fichas y prácticas en ambos idiomas. Las capturas permiten comparar los menús nuevos con Pausa. El [relevo de pruebas](RELEVO_PRUEBAS.md) recoge los comandos y los límites de la validación.

## Publicación 0.9.19 del 13 de diciembre de 2026

Google Play confirmó el código 919 en Pruebas internas y Producción, con estado `completed` en ambas pistas. La disponibilidad para el usuario depende de la distribución de Google Play. Los cinco binarios se publicaron también en GitHub Releases e Itch.io. Se comprobó el manifiesto del APK y del AAB firmado. Ambos declaran cero permisos solicitados. La batería headless pasó completa y se comprobó el arranque del ejecutable Linux. La ficha de Itch se actualizó y se revisó en español e inglés tras guardar.

## Revisión de claridad en las fichas de poderes

Se revisaron las 24 fichas en español e inglés. Cada poder tiene su propio ejemplo y se lee a ritmo del jugador. Escudo explica cuándo actúa, cuándo se gasta el maná y qué golpes lo superan. Escudo y Temerario muestran su estado tanto en el combate como en la ayuda del héroe en uso.

## Publicación 0.9.20 del 13 de diciembre de 2026

Google Play confirmó el código 920 en Pruebas internas y Producción, con estado `completed` en ambas pistas. Itch.io confirmó la 0.9.20 en Android, Linux, Windows, macOS y Web. GitHub Releases contiene los mismos cinco binarios. La ficha de Itch muestra las novedades en español e inglés. Pasaron los 12 scripts headless, incluidos los ejemplos y el tutorial con los cuatro héroes. El APK y el AAB declaran cero permisos solicitados. Se abrió la ficha de Escudo en el ejecutable Linux exportado.

## Próxima ampliación propuesta · El río al revés

El [cuaderno de producción del capítulo 3 y los niveles 51–70](capitulo3/README.md) detalla la campaña, las reglas compartidas, la continuidad de las partidas, los encargos multimedia y las pruebas previstas. Incluye los archivos de [diseño](capitulo3/01_designs.json), [modelos](capitulo3/02_models.json) y [música](capitulo3/03_music.json). Es una planificación pendiente de implementación.

La [dirección artística del capítulo 3](capitulo3/RECURSOS.md) completa el inventario de escenarios, animaciones, iconos, viñetas, interfaz y audio. El [manifiesto de efectos](capitulo3/04_sfx.json) fija las tomas, semillas y destinos para el lote local.

### Primera integración jugable del capítulo 3

El mapa de nueve nodos, la continuación desde Morduk, las arenas y las definiciones de los niveles 51–70 están incorporados. La cesta y la compuerta tienen una primera implementación con avisos en el registro. Esta revisión usa animaciones existentes para los rivales nuevos mientras se preparan sus modelos. Aún faltan las fichas y prácticas, las opciones de preparación, el montaje multimedia definitivo y la validación de balance.

### Preparación de la 0.9.21

Se integraron los tres adversarios animados, las pistas del río y el molino, los efectos y las ayudas de la cesta y la compuerta. Los niveles 51–70 incluyen preparación y práctica. La prueba de integración verifica contacto en el último movimiento, daño de cesta, cambio de fase y ausencia de experiencia en práctica. La configuración de publicación usa el código 921.

## Publicación 0.9.21 · El río al revés

Google Play confirmó el código 921 en Pruebas internas y Producción. GitHub Releases publicó los cinco paquetes e Itch.io confirmó Android, Windows, Linux, macOS y web. Se revisó la ficha de Itch en ambos idiomas y se abrió su compilación web. Pasaron 13 scripts headless, se probó el arranque del nivel 70 desde el binario Linux exportado y se verificó que el APK y el AAB solicitan cero permisos.

La comprobación de balance ejecutó los niveles 55 y 70 en Normal con los cuatro héroes y las dos especialidades. Se usó un tablero por nivel. En el 70, el bot ganó con Theobald y Elowen en ambas ramas y agotó los movimientos con Ulf y Hildur. Esta muestra orienta la siguiente revisión de balance. Las ayudas de las nuevas marcas funcionan con texto contextual y la práctica se juega en un encuentro real. Quedan por incorporar las miniaturas animadas de esas ayudas.

## Publicación 0.9.22 · Ayudas animadas y ajuste del molino

Mantener pulsada la cesta o la compuerta abre una ayuda con una jugada animada que usa un tablero independiente. El nivel 70 pasa de 36 a 42 movimientos y el autómata de 16 a 14 de armadura en ese encuentro. En la repetición automatizada en Normal, los cuatro héroes ganaron con ambas especialidades. Hildur necesitó 41 movimientos en las dos ramas. La muestra corresponde a un tablero fijo y no mide la dificultad para jugadores humanos.

Google Play confirmó el código 922 directamente en Producción. GitHub Releases e Itch.io publicaron Android, Windows, Linux, macOS y web. Se verificaron la ficha bilingüe y su compilación web, los 13 scripts headless, el arranque del nivel 70 en el binario Linux exportado y los cero permisos del APK y del AAB.

### Ampliación del menú de Trucos

El menú mantiene las acciones disponibles tras cada aviso. Permite subir al héroe con la especialidad elegida, recuperar recursos, retirar peligros, sumar movimientos, saltar uno o diez niveles y abrir cualquiera de los capítulos. La prueba automatizada comprueba los saltos y las subidas consecutivas y la conservación de las rutas.

## Publicación 0.9.23 · Menú de Trucos

Google Play confirmó el código 923 directamente en Producción. Itch.io y GitHub publicaron Android, Windows, Linux, macOS y web. Se verificaron la ficha bilingüe de Itch y la respuesta de su compilación web. Pasaron 14 pruebas automatizadas y el menú abrió en el binario Linux exportado. En la prueba por clics, dos saltos seguidos llevaron del nivel 55 al 75, Trucos se mantuvo abierto y el botón Cerrar mostró el mapa del capítulo 3 tras elegirlo. El APK y el AAB solicitan cero permisos.

### Lectura del combate y prueba de Elowen

Se añadieron avisos con origen y objetivo para Espinas, Doble, Lluvia, la cesta y la compuerta. La escarcha absorbe el primer contacto y conserva la gema para otra jugada. En Fácil, la salud de los enemigos del capítulo 3 pasa del 50 al 72 % de la referencia. Los capítulos anteriores conservan su ajuste.

Se probaron dos semillas con Elowen de nivel 5 y Cazadora. En Dos cauces, las elecciones deliberadas completaron las oleadas en 23 y 41 jugadas frente a 36 y 44 eligiendo combinaciones válidas al azar. En el molino el bot ganó con ambas estrategias y la selección deliberada no fue más rápida. La muestra sirve para orientar ajustes, con alcance limitado a esos encuentros y perfiles.

## Publicación 0.9.24 · Claridad en combate

Google Play confirmó el código 924 en Producción. Itch.io y GitHub publicaron Android, Windows, Linux, macOS y web. Se verificaron la ficha bilingüe de Itch y la respuesta de su compilación web. Pasaron 15 pruebas automatizadas y abrió el ejecutable Linux exportado. El APK y el AAB solicitan cero permisos. Se revisó a 480 × 854 que el aviso completo de Espinas cabe en la cinta. El historial desplazable conserva los textos largos.

## Publicaciones 0.9.25 y 0.9.26 · Estados de los poderes

La 0.9.25 hizo visible el objetivo de Presa y su contador de tres jugadas, bloqueó la nueva marca mientras sigue activa y mostró los requisitos de Castigo y de los poderes preparados. La 0.9.26 añadió un segundo requisito para Doble, Bálsamo y Lluvia. Se atenúan hasta que Espinas esté preparada y se bloquean de nuevo al terminar la secuencia.

Google Play confirmó los códigos 925 y 926 en Producción. GitHub Releases e Itch.io publicaron Android, Windows, Linux, macOS y web. Se verificaron la ficha bilingüe de Itch y la compilación web 0.9.26. Pasaron 16 pruebas automatizadas. Se abrió el binario Linux exportado y se verificó que el APK y el AAB solicitan cero permisos.

## 0.9.27. Seguimiento de las tiradas y dificultad del molino

Espinas renueva Presa a tres jugadas y concede una oportunidad para completar la secuencia si empieza en la última. Las ayudas en ambos idiomas lo explican. Se conserva la imagen de las gemas durante cada tirada, se identifica Ascua y se anuncia cada salvación. Se simplifican la práctica de poderes y las mejoras automáticas. Véanse [las capturas](evidencias/combate-0927.jpg) y la guía de interfaz.

El capítulo 3 aplica un factor de salud de 1,28 frente a 1,20 en el segundo y 1,05 en el primero. En fácil se aplica después el 72 % frente al 50 % anterior. El ataque y el daño reciben dos puntos adicionales frente a uno en el segundo. Por turnos la iniciativa sube 0,39 o 0,46 en élites y jefes y conserva hasta 0,49 de exceso. En tiempo real aumenta un 16 %. El encuentro final incorpora un chamán, un trampero y un porteador repartidos entre las tres oleadas. Se conserva la ayuda por reintentos.

Para comparar los tres jefes, ejecutar `XDG_DATA_HOME=$(mktemp -d) ~/bin/godot-4-fp --headless --fixed-fps 60 --script tools/comparar_jefes.gd`. El escenario usa a Elowen cazadora de nivel 5 en fácil, dos semillas y dos estrategias. El agente aleatorio elige intercambios válidos sin gastar maná. El otro prioriza la rueda, las curaciones, el maná y los ataques y activa poderes disponibles. El límite de 85 jugadas no cuenta como derrota.

### Publicación y verificación de 0.9.27

Google Play confirmó Producción con estado completed y código 927. GitHub publicó los cinco paquetes del commit 57032b3 y se verificaron sus sumas SHA-256. Itch.io confirmó Android, Linux, Windows, macOS y web. La ficha muestra las notas en ambos idiomas y carga la compilación web 2703575. El APK directo conserva el código interno 20 de su preset. Ambos paquetes Android solicitan cero permisos.

Pasaron los 16 scripts de pruebas y las 260 claves bilingües. Linux abrió el nivel 55 y generó una captura. Al cerrar la captura automática Godot informó de cuatro instancias y dos recursos pendientes de liberar. En la comparación de jefes, con las semillas 31 y 67, Elowen ganó usando poderes en 24 y 17 jugadas, 36 y 49, y 45 y 51 respectivamente. Al azar ganó en 18 y 51, 52 y 55, y en el tercero perdió en 28 y ganó en 80. La muestra sirve para repetir estos casos concretos y no estima tasas generales de victoria.

### 0.9.29. Entrada directa al combate por niveles

Se retiró la presentación intermedia. Al elegir un nivel en el mapa, el juego inicia directamente el combate. Esto elimina información repetida del tablero y los movimientos que ya aparecen en el juego. La pantalla de niveles sigue siendo el lugar para elegir el combate.

### 0.9.30. Acceso al combate desde el selector

La selección vuelve a ocultar el mapa antes de cargar el tablero. Soltar la tarjeta no debe activar una gema. La prueba tests/test_entrada_niveles.gd pulsa las tarjetas de los niveles 1, 55 y 70 y comprueba el nivel, el cierre del mapa y de la carga y la presencia de un enemigo vivo. En la 0.9.29 fallaba ya en el nivel 1.

### 0.9.31. Subida del héroe con trucos

El botón «Subir de nivel» abre la ventana habitual y espera la decisión del jugador incluso en automático. Al elegir la mejora o confirmar una mejora automática se regresa a Trucos. La prueba de trucos recorre del nivel 2 al 8, elige la segunda subclase y comprueba el límite.

### 17 de diciembre de 2026 · Fichas y difusión

Google Play aceptó las fichas en inglés y español de docs/play/ficha.md con el tráiler TGjs3af1nSI. Queda por comprobar su propagación pública. En itch.io se verificaron la descripción bilingüe y los enlaces. El resumen anuncia tres capítulos y 70 niveles. Las espadas provocan la tirada de ataque, no todas las combinaciones.

El [anuncio](https://www.reddit.com/r/AndroidGaming/comments/1ylc3yl/) quedó filtrado por AutoModerator con la etiqueta «APK Link Detected». No duplicarlo. Comprobar elegibilidad, plazo de 30 días y reglas antes de volver a publicar. Usar [DEV], nombre oficial y solo el enlace de Google Play.

Borrador para moderación, sin enviar

> Hi, my Rune & Roll post (1ylc3yl) was flagged for an APK link. I included an itch.io browser link alongside Google Play and missed the [DEV] prefix. Should I leave the post in the queue or wait for the next eligible posting window? I’d also like to confirm whether the filtered submission counts toward the 30-day limit. Thank you.

### Aliento y Escudo · Diciembre de 2026

Aliento permite a Ulf recuperar hasta 4 puntos de salud por 3 de maná tantas veces como pueda pagarlo. Con salud plena queda inactivo. Manos sigue recuperando hasta 6 por el mismo coste. Así se conserva la ventaja curativa de Hildur.

Escudo gasta 3 de maná por cada ataque enemigo que habría acertado y evita todo su daño, incluidos críticos. No consume maná al fallar el ataque. Desactivarlo permite reservar el maná para hechizos. Las bombas y los efectos del tablero se resuelven por separado.

Ejecuta `python3 tools/comparar_escudo.py` para reproducir la comparación. Cada variante usa las mismas 10 000 secuencias de 12 ataques, armadura 13, ataque +4, maná inicial 2 y reserva máxima 10. Con una recarga de 3 cada tres ataques se bloquea el 32,3 % de los impactos con la regla antigua. Con bloqueo completo se obtiene el 73,7 % por 2, el 48,7 % por 3 y el 36,0 % por 4. El coste elegido equivale a una combinación básica. La comparación aísla la defensa sin gastar en Proyectil y no mide victorias de campaña.

### Trucos y navegación por Historia

Al elegir una mejora, el juego consume la pulsación antes de volver a mostrar los trucos. Subir de nivel mantiene el combate actual y permite repetir la subida. Desbloquear un capítulo cierra los trucos después de guardar y abre únicamente el mapa elegido. Si falla el guardado, el menú permanece abierto para mostrar el error. La vista previa de la ruta ya no intenta reproducir un sonido inexistente. Al confirmar la ruta se mantiene el sonido de los pasos.

La prueba `tests/test_trucos.gd` envía pulsaciones completas sobre los botones y las zonas de mejora. Comprueba los niveles 2 a 8, el cambio al tercer capítulo, la selección y confirmación de una ruta y la subida de nivel en ese combate. Para proteger la partida personal, ejecuta las pruebas con un directorio de datos temporal mediante `XDG_DATA_HOME=$(mktemp -d)`.

### Versión 0.9.32 · Guardado, ayudas y juego automático

Los tres modos escriben en un archivo temporal y conservan la última versión válida en un archivo local con extensión .bak. Si se interrumpe la escritura, el juego intenta leer la partida principal y después su copia. Historia y Combate por niveles muestran un aviso cuando falla el guardado. Al borrar la partida de Historia también se borra su copia. Casual mantiene su validación de esquema y sus avisos de error.

En el combate, mantén pulsada la barra de salud para consultar hasta tres acontecimientos recientes. Escudo muestra si está desactivado, si falta maná o si está preparado. Cada tres puntos en la barra del mago se puede pagar un bloqueo. La selección de Temple y Fuerza compara los atributos actuales con los que se obtendrán. El poder definitivo se anuncia al alcanzar el nivel 5.

El menú de pausa permite acelerar las animaciones de combate. Casual y combate recuerdan sus preferencias por separado. El botón Atrás cierra las ayudas y los menús sin confirmar mejoras obligatorias. Cuando la aplicación se suspende con un combate en reposo, el juego abre la pausa.

En automático, Ulf prioriza Aliento si está a media salud o menos. Hildur busca Guardia y aprovecha Castigo. Theobald reserva tres puntos de maná si tiene el escudo activo y está a media salud o un enemigo tiene la iniciativa al menos a la mitad. Elowen comprueba los intercambios disponibles antes de gastar en Espinas y vuelve a calcularlos tras cada caída.

Se han probado los textos en español e inglés, las 18 suites de tests de Godot y la validación de llamadas de audio y efectos con python3 tools/verificar_llamadas.py. Para repetir el estudio de combate por turnos, ejecutar bash tools/comparar_combates.sh en Linux. Requiere un directorio de datos aislado por proceso, que el lanzador crea automáticamente. Los resultados se guardan en build/932 y se describen en el informe de balance.

### Versión 0.9.33 · Salvaciones y reintentos

En Combate por niveles, derrotar al último enemigo con 0 PG cierra las salvaciones pendientes y conserva la victoria. Cada nivel nuevo empieza con los contadores de salvación vacíos y el aviso de derrota cerrado. El paso 8 del tutorial explica en español e inglés que los enemigos pueden tener menos salud al reintentar un combate perdido.

Los avisos de salvación se mantienen tres segundos, también con las animaciones rápidas. Los demás avisos flotantes de acciones permanecen 1,8 segundos antes de desvanecerse.

Google Play confirmó el código 933 con estado `completed` en Producción. GitHub Releases publicó los cinco paquetes y se verificaron sus sumas SHA-256. En Itch.io se confirmaron los cinco canales, las notas en los dos idiomas y el arranque en navegador de la compilación 2787575.

Pasaron los 19 scripts headless y la auditoría de cero permisos en APK y AAB. El paso 8 completo cabe a 480 × 854 en ambos idiomas en el ejecutable Linux. La prueba visual confirmó que el resultado de una salvación se lee 2,4 segundos después de la tirada con animaciones rápidas y que una derrota real facilita el reintento. El ejecutable Linux registró recursos pendientes de liberar al cerrar la captura automática.

### Versión 0.9.34 · Opciones y saltos de partida

La portada y las pausas comparten los ajustes de sonido y accesibilidad. Los accesos a Historia, Combate y Casual se encuentran en Opciones → Trucos. Véanse los criterios de progreso y confirmación en [Interfaz](INTERFAZ.md#opciones-y-accesos-de-trucos).

Google Play confirmó el código 934 en Producción con estado `completed`. Se verificaron las sumas SHA-256 del AAB de Play, los cinco paquetes en GitHub Releases y los archivos PCK y WASM de la compilación web 2787706 de Itch.io. Los cinco canales de Itch.io muestran la 0.9.34 y la ficha incluye las novedades en español e inglés.

Pasaron las 19 suites headless, las 302 claves de texto y la validación de audio y efectos. APK y AAB solicitan cero permisos. Se abrieron Opciones y Trucos en el ejecutable Linux exportado a 480 × 854. Al cerrar la captura automática, Godot registró dos recursos pendientes de liberar.

### 0.9.35 · Continuidad y lectura

Portada, registro, iniciativa, ayuda, texto grande y traslado local RR1. Pruebas nuevas en test_partidas, test_reanudar y test_lectura_dialogos. Evidencias enviadas por Telegram tras los cambios visuales. Objetivos de distribución en GitHub e itch.io para Android, Linux, Windows, macOS y web, y en Google Play con el código 935.

Publicada la 0.9.35 el 20 de diciembre de 2026 desde 185f412. Pasaron 22 suites y 313 claves ES/EN. Google Play confirmó producción con código 935 y cero permisos. Se verificaron los SHA-256 del AAB, los cinco archivos de GitHub y los recursos PCK y WASM servidos por itch.io. Los cinco canales de itch.io y las notas bilingües están actualizados.

### Vibración opcional en Android

Único permiso previsto en los dos paquetes Android a partir de la próxima entrega, android.permission.VIBRATE. Sigue prohibido el acceso a la red. Antes de publicar, actualizar también las fichas y la política de privacidad con los textos de docs/play.

### 0.9.36 · Publicada el 20 de diciembre de 2026

El commit 733e1d3 está en producción en Play (936), GitHub e itch.io en sus cinco canales. Pasaron 23 suites, 317 claves bilingües y las comprobaciones de permisos, firmas y archivos publicados. Vibración verificada con pulsos simulados. Falta probarla en un teléfono y desplegar docs/play/runeandrollprivacy.html en ganso.org.

Hasta nueva orden del autor, publicar los cambios de Rune & Roll directamente en producción tras las comprobaciones, sin pasar por pruebas cerradas ni esperar otra confirmación.

### 0.9.37 · Vibración ampliada

Publicada desde e2d1f7a en Google Play (producción 937), GitHub y los cinco canales de itch.io. Verificados los resúmenes SHA-256 de Play, GitHub y los recursos web. Pasaron 23 suites y 317 claves bilingües.

Probado runeandroll-0.9.37-android.apk en el AVD paparazzi, Android 36 en sesión desechable. Se comprobaron instalación, arranque en Normal, navegación, segundo plano, reanudación, combate 55 y Casual 1 con gestos. El servicio de Android registró la muestra Normal de 105 ms al 92 %, Suave de 42 ms al 35 % y ninguna solicitud al desactivar. El combate registró cascadas de 110 ms. Intensidad física pendiente de valorar en móvil. Evidencias en build/937 y Telegram.

## Distribución

Los planes de campaña y los informes de MiroFish se mantienen en el estudio privado. Los presets no almacenan credenciales de firma. La exportación de Play usa el entorno local.
