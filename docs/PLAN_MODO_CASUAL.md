# Plan de desarrollo: Casual y bienvenida de Cosme

**Estado:** Especificación para implementar; no es una descripción de trabajo terminado. El código vigente manda si el documento histórico discrepa. La IA ejecutora leerá este documento completo, `AGENTS.md`, `docs/PLAN.md`, `docs/GDD.md`, `docs/INTERFAZ.md` y `../notrunner/docs/versiones/DULCE_VOLTAJE.md` §§4–8, además del código citado. Registrará el commit de ambos repositorios y el estado de trabajo antes de empezar. No modificará Notrunner.

## 1. Objetivo y decisiones

Añadir «Casual» a la portada: Un juego de puzles match-3 autónomo, sin héroe, combate, dados de rol, maná ni historia obligatoria. Reproducir la estructura, niveles y mecánicas actuales del modo principal de Dulce Voltaje, vestidos con gemas y fantasía de Rune & Roll. Seguir disponibles Tutorial, Historia y Combate por niveles con sus reglas y partidas actuales. Casual tiene partida y recompensas propias y puede jugarse desde el inicio. No hay vidas, anuncios, compras, espera ni tiempo límite.

Al abrir esta versión por primera vez, tanto en instalación nueva como en una instalación anterior, Cosme presenta las cuatro opciones de portada iluminando cada botón. Su guía se puede omitir, volver a abrir y completar sin elegir modo. Casual se explica solo desde el nivel 1 y presenta cada novedad en contexto. Diseñar sin depender de nombres de personajes nuevos.

### Decisión de geometría

**Combatir seguirá en 8×8; Casual usará su propio tablero lógico 9×9**, con formas pequeñas y máscaras de origen. Evidencia: `scripts/poc/maqueta_combate.gd` usa `CELL = 80`, `BOARD_X = 40` y numerosas operaciones fijadas a 8; Notrunner `scripts/sim/m3/tablero.gd` define W/H = 9 y `data/m3_niveles_fijos.json` contiene presets de 9 caracteres y coordenadas 9×9. Su generador y 40 máscaras también dependen de esa geometría. Cambiar todo Rune & Roll a 9×9 alteraría combate, tutorial, trampas, escalado y balance sin necesidad. Un generador 8×8 obligaría a reconstruir presets y guías, remodelar máscaras de 9, ajustar aparición de obstáculos, objetivos y probabilidades de especiales, y recalibrar miles de niveles; preservaría la idea, pero no los niveles pedidos.

En Casual aprovechar un ancho lógico de 640 dentro de 720: 9 celdas de aproximadamente 71,1 unidades, frente a las 80 del combate (11,1 % menos por lado). No es una medida física garantizada: Verificar tacto y legibilidad en dispositivos reales, áreas seguras y distintas relaciones de aspecto. Centrar las formas pequeñas y escalar uniformemente según el espacio disponible, sin ampliar su máscara lógica; casillas vacías fuera de la forma no son jugables. Los controles y objetivos se sitúan fuera del tablero. Si la prueba de dispositivo revela un problema, revisar distribución y gráficos antes de cambiar reglas. No alterar 8×8 ni generador de combate.

## 2. Contrato de conversión de piezas

En Casual, cada color es una familia de gemas, no una acción de combate. Índices del motor y presets se conservan; usar los seis assets existentes de `assets/gemas/`, sin interpretar sus iconos como efectos RPG:

| Índice origen | Pieza de Casual | Aclaración contextual |
|---|---|---|
| 0, `a` rosa | Espada roja | Cuenta como gema roja; no ataca. |
| 1, `b` amarillo | Oro dorado | Cuenta como gema dorada; no añade oro de combate. |
| 2, `c` cian | Escudo azul | Cuenta como gema azul; no da guardia. |
| 3, `d` verde | Poción verde | Cuenta como gema verde; no cura. |
| 4, `e` violeta | Maná violeta | Cuenta como gema violeta; no carga runas. |
| 5, `f` naranja | Estrella clara | Cuenta como gema clara; no da PX de héroe. |

Los cinco colores de los primeros niveles son índices 0–4; el sexto aparece cuando lo indique el generador. El motor debe usar índices, no inferirlos por color del PNG. Objetivos e información accesible nombran forma y color («Recoge espadas rojas»). Mantener formas distinguibles: Comprobar tamaño real y añadir silueta, marca o contraste si una pareja se confunde. Los porcentajes de aparición son los del motor de Dulce Voltaje, no los pesos RPG `WEIGHTS` de combate.

Las runas activas inferiores de los héroes (`runa_furia`, etc.) no se convierten en hechizos: No hay héroe ni barra de maná. Los **especiales de tablero** sí se traducen con nombres y apariencia familiares, pero se rigen por el motor original de Casual:

| Origen | Nombre Casual | Arte | Creación y efecto |
|---|---|---|---|
| Rayo H/V | Filo horizontal/vertical | Adaptar `potenciador_filo_h/v.png`, conservando color de la gema y una flecha de dirección inequívoca. | Cuatro en línea vertical crean horizontal y viceversa; limpia la fila o columna indicada. |
| Burbuja | Estallido | Adaptar `potenciador_estallido.png`, con halo del color. | L/T/cruz; área de 21 casillas de origen. |
| Prisma | Dado del Destino | Adaptar `potenciador_destino.png`, multicolor y sin color propio. | Cinco en línea; intercambiado elimina el color elegido. |
| Dron | **Duende** | Nuevo icono de gema encantada con alas y punto luminoso, sin cara ni personaje nuevo. | Cuadrado 2×2; golpea cruz local y vuela al objetivo según motor. |

Duende es el único especial nuevo imprescindible respecto a los cuatro identificadores de combate: El motor de origen lo necesita para cuadrados y combinaciones. No añadirlo al combate. No inventar reglas para especiales ya existentes: Activación al tocar consume movimiento, deslizamiento, prioridad, combos, cadena y selección de destino siguen el código de Notrunner aunque el especial se llame igual que en combate. La ayuda debe advertir que las piezas funcionan según el modo; verificar que nombres y flechas coinciden con el efecto realmente ejecutado.

**Potenciadores externos:** Cuatro herramientas independientes de los especiales: Martillo (golpea una casilla/capa), Guante (intercambia dos vecinas aunque no formen combinación), Remezcla (baraja) y Bolsa de movimientos (+5). Reutilizar iconos existentes solo si son inequívocos; crear cuatro iconos visualmente coherentes si no lo son. El cuarto reemplaza visualmente la pila sin cambiar sus reglas. Regalo inicial 3 de cada uno, límite 9 y caja por 20 estrellas nuevas según `data/m3.json`; presentar Martillo nivel 8, Guante 12, Remezcla 15 y Bolsa 18 conforme al controlador de origen, aunque la clave genérica `potenciadores` se estrene en 8. Copiar exactamente consumo y condiciones del código `use_booster`, no deducirlos del texto. No añadir otros potenciadores.

**Obstáculos y objetivos:** Losas → Baldosas rúnicas apagadas/encendidas; cristal → Cristal arcano de 1–3 capas; candado → Sello; glitch → Zarza invasora; virus → Maldición con contador; gatito → Reliquia viajera que cae hacia una salida marcada; premiado → Gema con sello de premio. Cada representación necesita icono propio distinguible y contador visible. La reliquia conserva íntegramente física y objetivo de gatito; la zarza crece y la maldición hace perder según código de origen. Las gemas premiadas conceden solo la recompensa interna de Casual; no oro/PX de combate. Dibujar estado de losa sobre la pieza y capas del cristal visibles; pulsación larga debe describir pieza subyacente, capas y objetivo.

## 3. Portada y arte

Portada actual `_build_title_overlay()` en `scripts/poc/maqueta_combate.gd`: Logo, Tutorial, Historia, Combate por niveles, Reiniciar progreso y Salir; `--portada=1` permite inspección. Añadir Casual sin tapar idioma, reinicio, salir ni copyright. Reorganizar los cuatro accesos en columna usando contenedor adaptable, no añadir otro rectángulo fijo sin actualizar su detección de entrada. Orden: Casual, Tutorial, Historia, Combate por niveles. Cada botón debe compartir un único `Control` y señales o rectángulo derivado de su geometría para dibujo, toque y resaltado de Cosme; revisar el manejador actual, que usa coordenadas manuales. Validar Web, donde Salir se oculta, y altura expandida.

**Icono nuevo:** `assets/ui/menu_casual.png`, con original sin comprimir en el NAS de RuneAndRoll. Encargo: Icono cuadrado, fondo transparente, vista frontal, gema violeta facetada junto a dos gemas pequeñas formando una fila, un discreto destello dorado; material 3D toon cálido, bisel y luz como `menu_historia.png` y `menu_combate.png`, sin texto, dado, armas ni personajes. Silueta legible a 44×44, sin detalle fino; exportar al tamaño y márgenes de los iconos actuales tras inspeccionarlos. Comprobar sobre los dos estados del botón y con simulación de escala de grises. Si es generado, respaldar original antes de procesar. Usar `menu_casual.png` también en ayuda/mapa cuando proceda.

## 4. Cosme presenta el menú

### Activación, persistencia y navegación

Crear un guardado de preferencias de interfaz separado, por ejemplo `user://presentacion_menu.json`, con `{ "schema": 1, "menu_intro_completed": true }`. Al abrir la portada normalmente y faltar el marcador, comenzar tras inicializar idioma y disponer los botones. Esto incluye instalaciones anteriores independientemente de que exista `save_runeandroll.json` o `progreso_niveles.json`; no inferir novedad ni borrar nada a partir de esos archivos. No iniciar automáticamente en capturas o argumentos directos de prueba como `--tutorial=`, `--mapa=` y `--niveles=`: Comprobar nombres reales en parser antes de aplicar la exclusión. Añadir argumento específico de depuración `--presentacion-menu=1` que fuerza la guía sin sobrescribir marcador.

La guía es modal mientras se muestra: Capa oscura, borde cálido animado alrededor del botón destacado, retrato existente `assets/ui/retrato_cosme.png`, texto, indicador «N de 5», Continuar, Atrás y Saltar. El resaltado no depende solo del color; evitar destellos fuertes y respetar ajuste existente. La geometría del resaltado se obtiene del botón tras recalcular layout, no de coordenadas duplicadas. Las pulsaciones sobre el fondo o el botón destacado no deben entrar en modos accidentalmente. Botón Atrás en paso 1 deshabilitado. Escape/atrás de Android equivale a Saltar; al finalizar o saltar, persistir `completed` inmediatamente. Al cerrar el proceso antes de completar, comenzar desde el paso 1 al volver; no guardar pasos intermedios. Si falla la escritura, dejar que se juegue y volver a intentar guardarla sin bloquear. El botón «?» junto al selector de idioma permite repetir manualmente y no modifica otros guardados. Cambio de idioma actualiza el texto y el foco sin perder paso. Texto y controles no se solapan con el elemento resaltado; reposicionar la tarjeta arriba o abajo según espacio y permitir scroll con texto grande.

### Guion inicial: Claves localizadas, texto exacto de partida

1. Sin botón: «Bienvenido a Rune & Roll. Soy Cosme. Te enseño los caminos que puedes tomar.» / «Welcome to Rune & Roll. I'm Cosmo. Let me show you the paths you can take.»
2. Resaltar Casual: «Si solo quieres resolver puzles y pasar un rato, entra en Casual. Combina gemas, supera niveles y juega a tu ritmo.» / «If you just want to solve puzzles and unwind, choose Casual. Match gems, clear levels and play at your own pace.»
3. Resaltar Tutorial: «Si quieres conocer la experiencia completa de dados y combates, empieza por el tutorial. Te enseñará a jugar paso a paso.» / «If you want the full dice and combat experience, start with the tutorial. It will teach you step by step.»
4. Resaltar Historia: «En Historia acompañarás a tus héroes en una expedición, con encuentros, decisiones y recompensas.» / «In Story mode, guide your heroes on an expedition with encounters, choices and rewards.»
5. Resaltar Combate por niveles: «En Combate por niveles superarás fases de lucha y mejorarás a tus héroes. Elige el camino que más te apetezca.» / «In Combat Stages, fight through stages and improve your heroes. Choose whichever path you like.» Botón final «Elegir modo» / «Choose a mode» cierra la guía y deja portada abierta.

No introducir combate en Casual al explicar «experiencia completa». Probar tanto una instalación anterior con ambos guardados como una nueva, y confirmar que marcar la presentación no cambia bytes de partidas. Revisar reinicio de progreso actual: Debe describir claramente qué borra; no borrar Casual o marcador por accidente. Si el usuario elige un reinicio total, el diálogo debe enumerar los modos afectados y solo borrar lo seleccionado.

## 5. Entrada y enseñanza de Casual

Primera entrada: Antes de generar o mostrar nivel 1, tarjeta de Cosme con «Casual: Combina tres o más gemas iguales para cumplir los objetivos antes de quedarte sin movimientos. No hay prisas: Puedes repetir cualquier nivel.» / «Casual: Match three or more identical gems to complete the goals before you run out of moves. Take your time: You can replay any level.» Botones «Empezar» y «Volver». Volver no consume presentación ni inicia partida; Empezar marca la tarjeta vista, crea nivel 1 y muestra guía de su jugada. Si la app se cierra durante la guía, restaurar su estado o reiniciar el paso en forma segura, nunca dejar input bloqueado. En entradas posteriores: Reanudar partida en curso si existe, o mapa. Aclarar con botón de mapa que puede elegirse un nivel ya superado.

Copiar las tarjetas, textos y secuencia reales de Dulce Voltaje, adaptando términos y traducciones ES/EN a esta tabla; no copiar nombres de monedas o marca. Calendario de `data/m3.json`: Premio 2, Filo 3, Estallido 5, Destino 7, Martillo 8, Duende 9, baldosa 11, combos 12, cristal 16, reliquia 21, sello 26, losa doble 31, zarza 36, cristal de tres capas 46 y maldición 56. Integrar presentación de Guante 12, Remezcla 15 y Bolsa 18. Si coinciden novedades, encolar tarjetas con una sola activa, guardando vistas solo al cerrarlas; permitir continuar sin que se solapen. Guías del preset se portan con coordenadas originales; la pieza especial se sigue por UID tras caer, y si deja de existir se libera la guía, como la corrección documentada del origen.

Durante juego: Cabecera con nivel, movimientos, objetivos con progreso y puntuación/estrellas; pistas de inactividad heredadas del origen si están implementadas, sin ejecutar jugadas por el usuario. Consejos breves en contexto y solo la primera vez, p. ej. «Cuatro en línea crean un Filo», «Mantén pulsado para ver qué hay en una casilla» y «Una baldosa doble necesita dos golpes». Antes de traducir o mostrar un consejo, contrastar el evento y las reglas de activación en origen. No dar consejos en bucle ni pausar cascadas. Botón `?` accesible siempre: Piezas, especiales, obstáculos y herramientas; mostrar ilustración real, descripción, capas y nivel de desbloqueo. Mantener pulsado 0,45 s sobre pieza, objetivo o herramienta muestra información contextual; soltar después no mueve pieza. Mostrar origen y destino permitidos, no señalar piezas inexistentes. Tutoriales saltables y reconsultables sin perder progreso.

## 6. Niveles, motor y datos

Portar con nombres propios y rutas internas `scripts/sim/m3/{datos,tablero,niveles,bot}.gd` y `data/{m3.json,m3_formas.json,m3_niveles_fijos.json,m3_calibracion.json}` desde Notrunner a `scripts/sim/casual/` y `data/casual/`. Registrar commit origen y conservar licencia/procedencia aplicable. Ajustar clases, rutas y pruebas; no depender del otro repositorio en tiempo de ejecución. Eliminar solo dependencias de recompensas externas tras inventariarlas. Portar los niveles fijos 1–10 y generador 11+, formas, semillas, dificultad y calibración. Mantener por versión el generador y los datos requeridos para reconstruir niveles antiguos; guardar en curso el estado serializado completo y RNG. No afirmar que cambiar el generador preserva los niveles: Una versión nueva exige migración o mantener la antigua.

`M3Board.swap`, `tap`, `use_booster`, `to_dict`, `from_dict` son el contrato inicial; inspeccionar las estructuras retornadas y los eventos antes de escribir la vista. Motor resuelve la jugada y vista reproduce pasos en orden. Bloquear input mientras haya animación; al salir o pasar de nivel invalidar la secuencia mediante token; estado persistido solo cuando la jugada esté asentada, de manera que al cerrar durante animación se reanude coherentemente. Al completar objetivos ejecutar final y permitir aceleración por toque; no duplicar premios si se cierra durante la victoria.

Mapa de episodios de 15 niveles, insignias de objetivo, puntuación y hasta tres estrellas como origen. Conservar dificultad normal/difícil/muy difícil/respiro y recuperación tras 3, 5 y 6 fallos según `progreso_m3.gd`; inspeccionar la opción de salto exacta, su elegibilidad y tratamiento de estrellas antes de copiarla. Caja cada 20 estrellas nuevas, sin concesión repetida. Recompensas internas: Herramientas, estrellas y logros de Casual; retirar neobits, PM y pegatinas vinculadas a Notrunner. Los logros que dependan de esas colecciones se adaptan a insignias locales, sin premio de otro modo. Definir explícitamente IDs y condiciones copiando origen; no prometer colección de arte nueva.

## 7. Guardado y aislamiento

Archivo `user://progreso_casual.json`, esquema 1: Versión de generador, nivel desbloqueado, récords y estrellas por nivel, intentos, potenciadores, estrellas gastadas en cajas, logros/insignias, tutoriales vistos y partida en curso con definición, tablero, RNG, movimientos, objetivo, eventos de victoria pendientes y estado de cobro. Conservar la definición de nivel en curso además de versión, para no reconstruirla con datos cambiados. Usar escritura temporal, flush y sustitución con estrategia compatible con Android/Web; verificar semántica real de Godot y persistencia de IndexedDB en Web, sin prometer atomicidad donde no exista. Si falla escritura, avisar sin destruir la última partida válida. Validar esquema y limitar valores antes de usarlos; ante fichero inválido conservar copia y empezar estado recuperable sin tocar otros guardados.

Guardar cada jugada estable, cambio de herramienta, victoria, derrota, tutorial y salida; premios idempotentes mediante ID de victoria y operación única de actualización. Evitar duplicar una caja o un booster tras interrupción. Tests con rutas temporales inyectables: Cerrar tras jugada y victoria, recuperar RNG y continuar; corromper archivo, simular fallo de escritura; comprobar ausencia de cambios en `user://save_runeandroll.json`, `user://progreso_niveles.json` y `user://idioma.json`. La bienvenida tiene su propio archivo y nunca depende del guardado de Casual.

## 8. Secuencia, entregables y criterios

**0. Auditoría:** Registrar `git status`, commits, test inicial, comportamiento real de fuente y dependencias del controlador de Notrunner. Inventariar todos los eventos, combinaciones y reglas de premios, iconos y textos. Documentar diferencias con esta especificación antes de adoptar código. No tocar archivos preexistentes sin relación.

**1. Motor y paridad:** Copiar motor y datos; adaptar tests `../notrunner/tests/test_m3_tablero.gd`, `test_m3_niveles.gd`, `test_m3_bot.gd` y progreso cuando corresponda. Comparar motor original y portado bajo mismo nivel, intento y acciones, normalizando solo nombres visuales: Estado, RNG, objetivos, movimientos, puntuación, pasos y victoria/derrota. Cubrir 1–10, fronteras 11/12/15/16/18/21/26/31/36/46/56, 100, 1000 y 2000, formas con huecos, cadenas y todos los combos. Verificar objetivos válidos, IDs únicos, ningún tablero estable sin movimiento y recuperación de bloqueos según reglas originales. Aceptación: Paridad y tests verdes antes de UI.

**2. Progreso:** Portar y separar progreso, recompensas, reintentos, herramientas y logros. Aceptación: Tests de persistencia, integridad, reanudación, recompensas únicas y aislamiento de modos.

**3. Arte y vista:** Crear icono de portada, icono Duende, herramientas y obstáculos necesarios; tabla de assets con fuente, licencia, ruta original y exportación. Importar Godot; integrar vista separada `scenes/casual.tscn` y `scripts/casual/`, con mapa y animaciones que consumen eventos. Aceptación: Partidas manuales 1–15, victoria, derrota, pausa, salida, reanudación y controles ratón/tacto.

**4. Cosme y ayudas:** Implementar presentación, almacenamiento y localización, luego tutorial de Casual, tarjetas y ayuda contextual. Aceptación: Instalación nueva y actualización con guardados previos; completar/saltar/reabrir, cambio de idioma, interrupción y ausencia de selección accidental. Validar todos los niveles de introducción, incluidos nuevos elementos coincidentes.

**5. Balance y cierre:** Ejecutar bot de origen adaptado con semillas y protocolo reproducibles sobre 1–10 y muestra estratificada hasta al menos 1200, comparando resultados de ambos motores. La referencia histórica informa 72 % normal, 71 % difícil, 21 % muy difícil y 93 % respiro con muestras pequeñas: No tratarlas como umbrales universales ni usar tasas con muestras distintas como prueba de equivalencia. Investigar discrepancias deterministas antes de recalibrar. Jugar manualmente, revisar pantalla en ES/EN, formatos y tamaños, registrar evidencia y rendimiento. Probar Android físico si disponible; declarar limitación si no. Actualizar GDD, interfaz, plan principal, instrucciones y documentación de pruebas con estado real.

## 9. Verificación y riesgos

Ejecutar todos los `tests/test_*.gd` con `~/bin/godot-4-fp --headless --path . --script <test>` y `python3 tools/textos.py`, más tests nuevos. Si un test necesita preparación o falla antes de cambios, documentarlo y no ocultarlo. Ejecutar capturas bajo `xvfb-run` según `AGENTS.md` en portada con cada foco, primer nivel, ayudas, obstáculos, mapa, victoria y derrota, en ambos idiomas; inspeccionarlas. Verificar que cuadros de texto crecen o desplazan, objetivos no quedan ocultos y tamaños permiten interacción. Si se exporta Android, usar `tools/export_android.sh` y auditar manifiesto sin INTERNET. No publicar por el mero hecho de ejecutar el plan.

| Riesgo | Medida y comprobación |
|---|---|
| 9×9 queda pequeño al tacto | UI exclusiva sin arena de combate; medir en móvil real y ajustar distribución, nunca cambiar simulación sin nueva decisión. |
| Mismo nombre, efecto distinto en combate | Ayuda específica del modo y nombres/direcciones visibles; comprobar cada combinación contra motor. |
| Íconos actuales sugieren ataque/curación | Texto inicial y ayuda explícitos; objetivo por forma y color; sin contadores RPG. |
| Portar vista de Notrunner arrastra dependencias | Usar motor puro y contrato de eventos; inventariar atlas, audio y estado global antes de portar componentes. |
| Guardado o victoria duplicados | Archivo aislado, identificación de recompensa, pruebas de interrupción y recuperación. |
| Tutorial bloqueado por cascada o pieza movida | UID estable, cancelación segura y pruebas de pieza desaparecida. |
| Cosme se repite o tapa botones | Marcador independiente, botón Saltar/repetir, prueba en instalación anterior y layout dinámico. |
| Valores de niveles cambian en versiones futuras | Guardar definición y RNG, versionar generador; pruebas de carga con fixtures antiguas. |
| Alcance infinito y rendimiento | Pruebas hasta niveles altos, historial compacto y perfilado en Android/Web; no garantizar infinitud matemática. |
| Imágenes nuevas insuficientemente distinguibles | Revisar a escala final, formas y contraste; no depender únicamente del color. |
| Diferencias del código con documentación antigua | Código y pruebas de origen prevalecen; documentar desviación y justificarla. |

## 10. Fases de desarrollo: Instrucciones de ejecución

Cada fase termina con los entregables y controles indicados. Ejecutarlas en orden: No empezar una fase dependiente si la anterior no supera sus criterios. Los nombres de archivos propuestos pueden ajustarse a las convenciones del proyecto, pero hay que mantener separados el motor, la vista y los guardados. Al cerrar cada fase, actualizar este apartado con fecha, commit de referencia, comandos y resultados; registrar cualquier desviación y su motivo. No declarar probada una función por existir el código.

### Fase 0. Auditoría y preparación

**Ejecutada el 08-12-2026.** Las revisiones de partida, los resultados y el inventario están en [la línea base de Casual](evidencias/casual_linea_base.md). La auditoría confirma que el bot se verifica con las pruebas de tablero y el calibrador, ya que el archivo `test_m3_bot.gd` citado en el plan no existe en la revisión de referencia.

**Depende de:** Nada. **Objetivo:** Dejar una línea base reproducible y comprobar los contratos reales antes de portar.

1. Leer las instrucciones y documentos indicados en el encabezado. Anotar los commits y `git status --short` de Rune & Roll y Notrunner. Preservar todos los cambios preexistentes.
2. Ejecutar individualmente los tests existentes de Rune & Roll y el validador de textos. Guardar comandos, salidas y fallos previos en `docs/evidencias/casual_linea_base.md`.
3. Inspeccionar en Notrunner el motor, generador, progreso, pruebas y vista. Documentar entradas, salidas, eventos, RNG, serialización, ayudas por derrota, herramientas, presentación, costes y requisitos de premios. Verificar los nombres reales de las clases y rutas y localizar recursos imprescindibles.
4. Inspeccionar en Rune & Roll la portada, sus zonas de entrada, cambio de idioma, reinicio, navegación y modo de presentación. Anotar los argumentos de depuración realmente implementados y los puntos de conexión.
5. Crear en la evidencia un inventario de IDs de piezas, obstáculos y eventos, con el recurso visual previsto para cada uno. Identificar con precisión los elementos aún sin recurso.

**Entregables:** Informe de línea base, tabla de contratos y listado de recursos. **Cierre:** Existe un procedimiento reproducible para arrancar los dos juegos y ejecutar sus pruebas; toda incidencia previa está identificada, no necesariamente corregida si es ajena.

### Fase 1. Datos y motor de tablero

**Depende de:** Fase 0. **Objetivo:** Reproducir la simulación 9×9 sin interfaz.

1. Copiar motor, datos y calibración indicados en §6 a rutas internas; renombrar clases si hace falta y corregir referencias `res://`. Registrar procedencia y commit de origen. No modificar el proyecto fuente.
2. Verificar carga de configuración y las 40 formas; conservar semilla, RNG, máscaras, reglas de grupos, gravedad, obstáculos, movimientos, puntuación, especiales y eventos. Ninguna regla debe depender de assets, escena o estado de combate.
3. Adaptar los tests de tablero de origen al proyecto destino. Añadir comprobaciones de serialización y restauración con RNG, UID únicos, partida sin movimientos, cascadas limitadas y tableros con huecos.
4. Crear pruebas diferenciales ejecutables frente a una copia de referencia fijada a la revisión auditada: Misma definición, semilla y acciones; comparar estado, pasos, puntuación, objetivos y resultado. Explicar cualquier normalización de nombres. Cubrir todos los especiales, combinaciones y obstáculos, incluidos `swap`, `tap` y `use_booster`.

**Entregables:** Motor puro, datos y pruebas. **Cierre:** Tests de tablero y comparaciones diferenciales pasan; el motor funciona headless sin cargar vista ni recursos de Notrunner. No añadir funcionalidades de combate al motor.

### Fase 2. Niveles y generador

**Depende de:** Fase 1. **Objetivo:** Conservar niveles y ritmo de Dulce Voltaje.

1. Portar los diez presets y generador de niveles posteriores, calendario, etiquetas, formas, estrellas y calibración. Mantener exactamente sus coordenadas 9×9 y semillas.
2. Portar la validación y tests de niveles. Comprobar especialmente que las guías de 1–10 apunten a casillas válidas y produzcan el especial indicado.
3. Comparar definiciones normalizadas con la fuente para 1–10, fronteras del calendario, cambios de episodio y niveles 100, 1000 y 2000; ejecutar la validación de rango amplio indicada en §8.
4. Fijar una versión inicial de generador y definir cómo una versión futura conservará datos antiguos; probar la reconstrucción de una definición guardada.

**Entregables:** Generador versionado y tests de paridad de niveles. **Cierre:** Las definiciones comparadas coinciden con la fuente y el rango ensayado no genera niveles inválidos. Si existe una diferencia, detenerse y documentarla antes de continuar.

### Fase 3. Progreso, economía y persistencia

**Depende de:** Fases 1 y 2. **Objetivo:** Hacer que Casual se pueda abandonar y retomar sin afectar otros modos.

1. Portar la progresión de niveles, estrellas, récords, fallos y ayudas, inventario de herramientas, caja y logros, adaptando las recompensas según §§2 y 6. Documentar las reglas exactas extraídas del código de origen.
2. Crear el archivo y esquema de §7; guardar definición, estado y RNG de partida, además de la versión del generador. Implementar validación, recuperación y un procedimiento de escritura compatible con las plataformas reales.
3. Hacer idempotentes los premios, cajas y victorias. Guardar en transiciones y tras jugadas estables; definir el comportamiento de cierre durante animación y victoria.
4. Probar desde rutas temporales inyectables: Primera partida, derrota, ayudas, repetición, interrupción antes y después de la victoria, caja, inventario al máximo, guardado inválido y fallo de escritura. Comparar los guardados de Historia y Combate antes y después.

**Entregables:** Módulo de progreso y pruebas de recuperación. **Cierre:** Reanudar conserva el resultado de continuar sin interrupción; ningún premio se duplica y los guardados de los otros modos permanecen intactos.

### Fase 4. Recursos y lenguaje visual

**Depende de:** Fase 0 y del inventario confirmado en fases 1–3. **Objetivo:** Preparar imágenes inequívocas para representar todas las mecánicas.

1. Revisar a escala real los iconos actuales de portada, gemas y especiales. Crear el icono Casual según §3 y el Duende según §2. Preparar herramientas y obstáculos que no tengan representación apropiada.
2. Definir para cada ID de motor su textura, nombre localizado, forma, color y estados: Capas, bloqueos, indicadores de objetivo y selección. No cambiar el ID lógico por razones visuales.
3. Generar o adaptar recursos al estilo del proyecto; preservar los originales sin compresión en el NAS según las instrucciones locales, importar los finales en Godot y documentar procedencia.
4. Montar una lámina de comprobación con las seis gemas, especiales y todos los obstáculos, incluidos estados similares, al tamaño previsto y en escala de grises. Inspeccionarla y corregir ambigüedades.

**Entregables:** Assets finales, originales respaldados, tabla ID→recurso y lámina revisada. **Cierre:** Cada elemento que puede generar el motor tiene representación legible y distinguible; no hay dependencias de imágenes del otro proyecto en ejecución.

### Fase 5. Tablero interactivo y efectos

**Depende de:** Fases 1–4. **Objetivo:** Jugar niveles completos con el motor portado.

1. Crear la escena y controlador de Casual. Calcular geometría del 9×9 y sus máscaras a partir del tamaño disponible, manteniendo las celdas cuadradas y la zona de objetivos fuera del tablero.
2. Traducir eventos del motor a animaciones de intercambio, rechazo, creación, activación, daños, caída, aparición, barajado, final y cambios de objetivos. Mostrar capas y marcadores de salida. Usar assets y audio propios.
3. Conectar ratón y tacto a las acciones del modelo; bloquear input durante animaciones, gestionar cancelación al salir y evitar que una acción se aplique dos veces. Habilitar activación de especiales y herramientas conforme al motor.
4. Mostrar objetivos, movimientos, puntuación y pausa; gestionar victoria, derrota, final acelerable y reintento. Guardar según fase 3.
5. Añadir argumentos de depuración aislados para abrir nivel, semilla, victoria y derrota, sin afectar guardados normales; verificar sus nombres contra el parser real.

**Entregables:** Escena jugable con HUD, efectos y pruebas de interacción. **Cierre:** Un nivel fijo y uno generado se completan, se pierden y reanudan con ratón y tacto; la vista termina siempre coincidiendo con el estado del modelo.

### Fase 6. Mapa, navegación y progresión visible

**Depende de:** Fases 3–5. **Objetivo:** Completar el recorrido de juego y conectarlo a la portada.

1. Crear mapa de episodios de 15 niveles con desbloqueo, objetivos, etiquetas, estrellas y récords. Permitir repetir niveles superados, ver el próximo y abrir una partida en curso.
2. Integrar caja, inventario y ayudas progresivas con el módulo de progreso; presentar recompensas y su límite sin referencias a la economía de combate.
3. Añadir el botón Casual en la portada, reorganizando controles con geometría compartida para visualización e input. Conectar entrada, regreso y reanudación; comprobar que Tutorial, Historia y Combate siguen funcionando.
4. Revisar el diálogo de reinicio: Presentar con claridad qué datos se borran; conservar otros modos salvo elección explícita correspondiente.

**Entregables:** Portada conectada, mapa y pantallas de progreso. **Cierre:** Recorrido completo desde portada hasta victoria y vuelta al mapa; cierre y reapertura de aplicación; modos anteriores accesibles con sus partidas intactas.

### Fase 7. Presentación de Cosme y migración de interfaz

**Depende de:** Fase 6. **Objetivo:** Orientar a jugadores nuevos y existentes sin alterar sus partidas.

1. Crear marcador de presentación independiente y detección por ausencia conforme a §4. No utilizar la existencia de partidas para distinguir usuarios nuevos de antiguos.
2. Implementar cinco pasos localizados con Cosme, foco calculado a partir del botón, Atrás, Continuar, Saltar y cierre final. Mantener la interacción modal sin que los toques activen el botón resaltado.
3. Ofrecer el botón «?» junto al selector de idioma para repetir la guía; cubrir cambio de idioma, escala, rotación o cambio de tamaño, interrupción y fallo de escritura. No forzar la guía en entradas directas de depuración.
4. Probar instalación limpia, actualización con guardados de cada modo, reapertura tras finalizar, omisión y repetición manual. Comprobar que los ficheros de progreso anteriores no cambian.

**Entregables:** Guía de portada, marcador y pruebas de flujos. **Cierre:** La presentación aparece una vez en ambos casos de instalación, se puede omitir y repetir, y ninguna opción se activa accidentalmente durante la guía.

### Fase 8. Tutorial y ayuda de Casual

**Depende de:** Fases 5–7. **Objetivo:** Que Casual se explique de forma autónoma y gradual.

1. Añadir la tarjeta de primera entrada y sus decisiones Empezar/Volver; persistirla solo cuando corresponda y conservar la capacidad de consultar ayuda más tarde.
2. Portar guías y tarjetas de origen, calendario de mecánicas y herramientas, adaptando vocabulario y ambos idiomas. Encolar novedades simultáneas y persistir las tarjetas realmente vistas.
3. Implementar pulsación larga, ayuda `?`, descripción de capas y piezas subyacentes, consejos contextuales e indicaciones de inactividad disponibles en origen. Respetar bloqueo de input y no superponer consejos a cascadas.
4. Validar escenarios de pieza guiada que cae o desaparece, salida durante tutorial, saltar guía y reabrir ayuda. Comprobar mecánicas y textos de cada hito del calendario hasta nivel 56.

**Entregables:** Tutorial autónomo, catálogo de ayuda y textos ES/EN. **Cierre:** Una partida nueva puede avanzar sin conocer el combate, todas las mecánicas se explican antes de exigirlas y ninguna guía puede inmovilizar la partida.

### Fase 9. Balance, regresión y entrega

**Depende de:** Fases 1–8. **Objetivo:** Demostrar que el modo está integrado, se comporta como su referencia y es utilizable.

1. Ejecutar las pruebas diferenciales completas y todas las pruebas existentes, además del validador de textos. Guardar informes y semillas; corregir regresiones introducidas.
2. Ejecutar calibración estratificada con el bot adaptado y el mismo protocolo de origen, como se indica en §8. Anotar muestras y tasas por categoría, sin confundirlas con pruebas humanas.
3. Jugar manualmente 1–15 y niveles de presentación posteriores, incluidos victoria, derrota, ayudas, herramientas, recompensas y recuperación tras cierre. Verificar opciones de portada, reinicio y guardados anteriores.
4. Tomar e inspeccionar capturas ES/EN de portada con los focos de Cosme, mapa, tableros pequeños y completos, elementos, ayudas y resultados. Probar distintos tamaños y Web; probar Android físico si está disponible y anotar cualquier limitación.
5. Medir rendimiento y legibilidad; si se genera APK, ejecutar auditoría de permisos. Actualizar GDD, interfaz, plan principal, instrucciones y registro de pruebas; dejar documentación y estado de cada fase al día.

**Entregables:** Informe de pruebas y balance, evidencias revisadas y documentación actualizada. **Cierre:** Pruebas obligatorias superadas o incidencias explicitadas, recorridos verificados y ninguna regresión conocida sin documentar. La publicación y sus pasos se realizan solo cuando formen parte de una orden de publicación aplicable.

## Estado antes de la F4

F1 y F2 implementadas con el motor, los presets y el generador de Notrunner fijados a la revisión indicada en la línea base. El comparador `python3 tools/comparar_casual.py` contrastó 889 registros idénticos entre definiciones, tableros iniciales y jugadas. Las suites portadas comprobaron 800 niveles y 480 jugadas del bot, además de casos específicos de especiales, obstáculos y combinaciones.

F3 implementada con `CasualSave` y `CasualProgress`. Las transacciones guardan tablero, RNG, gasto de herramientas y resultado juntos. La recompensa local conserva estrellas, cajas, herramientas y logros. Las gemas premiadas incrementan un contador propio. Las cajas conservan dos tiradas de herramientas y se retira la tirada extra vinculada a agotar la colección de pegatinas. El archivo con datos inválidos se preserva y devuelve un error de recuperación a la futura interfaz. La persistencia se probó en Godot nativo. Falta comprobar IndexedDB cuando exista una escena web jugable.

La vista llamará a `checkpoint` una vez por jugada aceptada. Para una victoria debe pasar los movimientos que quedarían tras la acción y antes del final automático. La pantalla de resultado se restaura desde `en_curso.resultado` y se cierra con `close_attempt` tras la decisión del jugador.

### Propuestas de arte para elegir antes de generar

Las seis gemas, el retrato de Cosme y las bases de Filo, Estallido y Destino se reutilizan. Cada fila corresponde a un recurso o familia de estados que sí requiere imagen propia. Todos deben distinguirse por su silueta y compartir el acabado 3D toon de Rune & Roll.

| Recurso | Opción A | Opción B | Opción C |
|---|---|---|---|
| Icono de portada | Tres gemas en fila con destello dorado | Tablilla con tres gemas engastadas | Tres gemas sobre un fragmento de tablero |
| Duende | Gema alada con núcleo luminoso | Escarabajo de latón con gema | Luciérnaga de cristal con estela corta |
| Reliquia viajera | Relicario redondo de asa ancha | Cofre pequeño con cierre circular | Farol de viaje con cristal ámbar |
| Salida de reliquia | Pedestal bajo con flecha hacia abajo | Arco de piedra abierto por abajo | Bandeja de latón con muesca central |
| Cristal arcano | Bloque facetado con una a tres bandas | Geoda con uno a tres núcleos visibles | Placas de cristal superpuestas |
| Zarza invasora | Nudo de ramas con espinas | Enredadera espiral con brote | Mata oscura con tres puntas claras |
| Sello | Broche de latón con dos abrazaderas | Cera con borde dentado y cinta | Anillo de hierro con cerrojo |
| Baldosa rúnica | Losa con uno o dos marcos grabados | Mosaico con uno o dos círculos | Tablilla con una o dos hendiduras |
| Maldición | Placa oscura con contador marfil | Mancha púrpura con contador en cartela | Marca de tinta con contador dentro de un aro |
| Insignia de premio | Sello dorado con estrella hueca | Roseta de latón con cintas | Rombo dorado con orificio central |
| Martillo | Mazo de herrero con mango corto | Martillo de joyero con cabeza estrecha | Mazo de piedra con aro de latón |
| Guante | Guante de cuero abierto | Guante con dos dedos extendidos | Guantelete ligero con palma visible |
| Remezcla | Dos flechas curvas cruzadas | Dos fichas recorriendo un círculo | Dos runas alrededor de un remolino |
| Bolsa de movimientos | Saquito con etiqueta «+5» | Morral con cierre y etiqueta «+5» | Bolsa abierta con fichas y «+5» |

La opción A de cada fila forma la propuesta inicial. El «+5» de la herramienta y los contadores de Maldición son capas de interfaz para mantener la lectura a escala pequeña. Preparar las variantes de daño del Cristal y los estados de la Baldosa en la misma tanda que su recurso base.

La regresión de Rune & Roll quedó en verde tras repetir `test_dialogos.gd` con el idioma español. Su primera ejecución en el perfil limpio heredó el inglés del sistema y falló la expectativa de nombre español. El test de guardado de Casual pasó por separado.

## Estado integrado de F4–F9

Se incorporaron los catorce recursos aprobados, el acceso Casual, el mapa, el tablero con reproducción de eventos, la guía de Cosme y las ayudas de partida. La verificación headless y la comparación estratificada están recogidas en [la entrega de Casual](evidencias/casual_entrega.md). Allí se indican también las comprobaciones que requieren pantalla, dispositivo o almacenamiento externo.

## Revisión de integración tras las pruebas de juego del 8 de diciembre

**Objetivo de aceptación.** Alguien que entre desde la portada por primera vez debe poder identificar qué recoger, hacer su primera combinación siguiendo las indicaciones y entender qué cambió en el marcador. Un jugador que vuelva a un nivel avanzado debe poder consultar cualquier objetivo, herramienta o modificador sin gastar una jugada. La referencia de comportamiento es la recreativa de Dulce Voltaje. La referencia visual y de interacción es el combate de Rune & Roll, con la voz y los diálogos de Cosme de Historia.

### R0. Fijar la referencia y reproducir los defectos

El comparador devolvió **889 registros idénticos** durante esta revisión. Compara simulación con entradas equivalentes. Hay una diferencia antes de entrar al motor: En la recreativa, el primer tablero se construye con el valor devuelto por `next_attempt` (1). En `CasualSave.start` se lee el contador antes de incrementarlo (0). Así, incluso con el mismo nivel fijo pueden cambiar las casillas aleatorias. El nivel 1 original y el importado especifican **25 casillas, cinco colores, 20 movimientos y 12 piezas del color 0** (espadas en Rune & Roll). Mantener las máscaras progresivas dentro de la cuadrícula lógica de 9×9 y el generador actual. Pasar a 8×8 obligaría a modificar los niveles y las jugadas que enseñan.

1. Preparar perfiles desechables independientes para ambos juegos. Registrar revisión, nivel, intento, semilla, máscara, distribución inicial y acción indicada. Comparar arranque normal desde portada, repetición y continuación tras cerrar. Capturar el primer fotograma interactivo tras cerrar los avisos.
2. En la copia local de Notrunner, tomar como referencia `scripts/mundo/m3/recreativa.gd` (entrada, guías, consultas, HUD y resultado), `tablero_vista.gd` (secuencia visual) y `textos/{es,en}/recreativa.md`. En Rune & Roll, usar `scripts/casual/juego.gd`, `scripts/sim/casual/guardado.gd`, `scripts/poc/maqueta_combate.gd` y `docs/INTERFAZ.md`. Archivar pares equivalentes por acción, además de las capturas del resultado.
3. Recorrer mapa, bloqueo, récord, presentación de novedad, pista por inactividad, pausa, ayuda, trucos, reintento, victoria, derrota, recompensa y continuación. Registrar por fila el disparador original, la respuesta esperada en Rune & Roll, la diferencia observada y la prueba que la cubre. Las equivalencias de nombres y el arte aprobado están en las secciones anteriores.

### R1. Restablecimiento y continuidad del guardado

La confirmación de portada llama a `CombatLevels.reset_progress()` y `Expedition.clear_save()`. Omite el fichero propio de Casual. Corregir esto antes de probar la bienvenida en perfiles supuestamente limpios.

- Añadir la operación de restablecimiento al propietario del guardado Casual y llamarla desde la confirmación existente. Mencionar Historia, Combate y Casual en la pregunta ES/EN. Cancelar conserva los tres. Confirmar limpia desbloqueos, récords, inventario ganado, intentos, ayudas vistas, resultados pendientes y tablero en curso. Recargar cualquier copia en memoria. Comprobar el resultado de escritura antes de anunciar éxito y permitir reintentar un fallo.
- Conservar preferencias de idioma y presentación general del menú. El nivel 1 recupera su propia guía. Corregir la selección de semilla para intentos nuevos. Las partidas ya abiertas se reconstruyen desde su tablero serializado.
- Prueba obligatoria desde la portada con un perfil temporal que tenga niveles abiertos y un premio pendiente. Cancelar, cerrar, verificar que sigue todo. Confirmar, cerrar por completo, abrir, comprobar que solo el nivel 1 es accesible y que no se paga el premio anterior. Comparar los intentos primero y segundo con la recreativa.

### R2. Recuperar la enseñanza durante la partida

Hoy `update_guide` elige el paso según si la puntuación vale cero, y guarda en memoria el identificador de la pieza. En el original cada paso tiene texto, gesto y destino, y la entrada comprueba que se ha hecho la acción correspondiente. La presentación de una novedad, la guía obligatoria y la pista por inactividad cumplen funciones distintas.

| Nivel | Qué se debe ver y hacer | Comprobación jugable |
|---|---|---|
| 1 | Cosme indica que se deslice la espada central una casilla hacia abajo. Resaltar ambas casillas y animar el gesto desde el primer instante jugable. | Intercambiar (4,4) y (4,5) en cualquiera de los dos sentidos. Antes de hacerlo se ve la meta de 12 espadas. Después baja el contador y queda libre el tablero. |
| 2 | Presentar la gema con premio, con el distintivo aprobado y la explicación de cómo cobrarlo. | Cerrar el aviso, mantener sobre la pieza y comprobar la recompensa al recogerla. |
| 3 y 5 | Formar el Filo o el Estallido y después indicar que se toque el especial creado. | La marca sigue a esa pieza si cae. Tocar otra pieza conserva el paso. |
| 7 | Crear el equivalente al prisma y guiar su intercambio con la pieza inferior. | La flecha usa la posición final del especial después de la caída. |
| 8 | Explicar el martillo, permitir seleccionarlo y marcar el objetivo concreto. | Garantizar la carga didáctica como en origen. Consultarlo o tocar otra casilla no la consume. |
| 9 | Crear el duende y tocarlo. | Seguir el especial recién creado y dejar ver su vuelo hasta el objetivo. |
| 4, 6, 10 y posteriores | Respetar los niveles sin gesto prescrito. Presentar las novedades y desbloqueos según el calendario. | Revisar, entre otros, sello, baldosa doble, cristal, reliquia, zarza y maldición en su primera aparición. |

- Leer el campo `texto` de cada paso del JSON, traducir su intención con el vocabulario de Rune & Roll y mostrarla en el componente de Cosme. Situar la indicación junto al área activa y comprobarla en pantalla corta. La guía no debe quedar escondida debajo de las herramientas. Suprimir las pistas automáticas competidoras mientras enseña Cosme.
- Guardar paso, identificador estable del especial creado y avisos pendientes con la misma operación que guarda la jugada. Validar gesto y destino antes de gastar movimientos o inventario. Marcar los pasos vistos al completarse. Si una cascada destruye el objetivo, aplicar la salida del original y liberar el tablero. En guardados antiguos sin estos campos, iniciar la guía si el tablero conserva su apertura y liberar cualquier paso irrecuperable.
- Probar entrada errónea, acierto, cierre entre pasos, cierre durante un aviso, reintento y vuelta a un nivel ya aprendido. Verificar que repetir o reanudar nunca duplique una recompensa. Comparar los consejos por inactividad y por acontecimientos con el catálogo original, traducir los aplicables y comprobar que pausa o un diálogo detienen sus temporizadores.

### R3. Portada, cabecera y objetivos

- **Portada.** Mantener el dibujo Casual A. Componerlo dentro de un medallón circular con máscara, fondo y aro dorado del mismo diámetro visible, grosor y posición que Historia y Combate. Usar un retrato de Cosme en un medallón equivalente para el botón Tutorial. Reservar la misma columna de icono en ambas tarjetas. Mantener el botón «?» independiente junto al idioma. Revisar también las copias de las tarjetas iluminadas por Cosme.
- **Cabecera.** En `build_combat_header` el separador mide 354 unidades. Anclar la fila al ancho interior de la tablilla, conservar Menú a la izquierda y usar un separador expansible antes de «?» y «II». Medir en captura el margen derecho con relación a la cabecera de Combate y verificar que ambas zonas pulsables coinciden con sus dibujos.
- **Marcador.** Reproducir la lectura de `_draw_top`: Movimientos restantes destacados, una ficha por objetivo con su imagen y cantidad **pendiente**, estrella de completado y barra de puntos con los tres umbrales de la definición. Aplicar madera, tipografía, runas y dorados del juego. Ampliar el resolvedor `goal_icon` del mapa y compartirlo entre mapa, partida y ayuda. Para recogida usar la runa del color solicitado. Para puntos usar la puntuación actual. Para obstáculos y rescates usar el contador del objetivo. Acotar a cero. Mantener sobre la ficha explica la acción, la meta y cuánto falta.
- **Barra inferior.** Sustituir los cuatro mínimos fijos de 145 por cuatro columnas de igual peso que ocupen el ancho interior. Conservar orden, icono, existencias o nivel de desbloqueo y estado seleccionado. Alinear los extremos con el panel superior. Verificar visualmente nivel 1, nivel 18 y una partida con herramientas agotadas.
- **Aceptación.** En 720×1280 y 480×854, en ES y EN, capturar uno, dos y tres objetivos, incluidos puntos, mezcla de objetivos y uno completado. Comprobar margen exterior simétrico, textos legibles, tablero accesible y ausencia de solapes con ayudas. Si falta altura, compactar separaciones y agrupar puntuación y estrellas antes de reducir las piezas.

### R4. Ayuda contextual táctil y de escritorio

La barra actual depende de `tooltip_text` y desactiva botones enteros. La consulta de casilla añade sello, maldición y baldosa, pero omite `board.coin`. Basar todas las descripciones en el estado real y en las reglas bilingües de la ayuda rápida.

1. Aplicar el gesto de Combate de 0,45 s a tablero, objetivos y las cuatro herramientas. Pulsación breve selecciona o ejecuta según el poder. Mantener abre la ficha y consume únicamente el gesto. Soltar, arrastrar fuera, pausar o cambiar de pantalla la cierra. Los elementos bloqueados y agotados siguen admitiendo consulta.
2. En martillo, guante, remezcla y bolsa +5 explicar la acción, si requiere destino y su estado actual. Ensayar el caso más peligroso: Mantener sobre la bolsa o la remezcla y soltar debe dejar idénticos inventario, tablero y movimientos.
3. En las piezas presentar nombre, icono y efecto. Añadir la propiedad de premio aunque coincida con otra capa. Para sellos indicar qué hay debajo, para cristal y baldosa las capas pendientes y para maldición su contador. Contrastar con `_cell_hint` y las reglas de cobro efectivas del motor. Ajustar la ficha al borde visible y alejarla del dedo. Probar ratón y evento táctil, especialmente en las cuatro esquinas.
4. Capturar la misma gema antes y después de recibir un modificador, una con premio y sello, una herramienta bloqueada y una disponible. Contrastar iconos y terminología con «?».

### R5. Recuperar las animaciones de la recreativa

El reproductor actual ya recibe intercambios, fusiones, golpes, vuelos, caídas y final. En el vuelo ilumina origen y destino, en las caídas conserva solo el último nodo del camino, y en la limpieza retira inmediatamente las piezas. Portar la interpretación visual de `tablero_vista.gd` usando sprites y efectos de Rune & Roll en `scripts/ui/fx.gd`. Conservar el orden de eventos del motor y representar el estado anterior hasta que cada evento termine.

| Secuencia | Trabajo y evidencia esperada |
|---|---|
| Intercambio y error | Desplazar ambas piezas. Para gesto inválido, ida y vuelta sin gasto. Durante guía incorrecta, volver a señalar el destino correcto. |
| Combinación y nacimiento | Converger las piezas hacia el punto de creación, fragmentos del color real, aparición reconocible del nuevo especial. Mantener su identidad durante toda la secuencia. |
| Filo, Estallido, Destino y duende | Haz sobre la fila o columna afectada, onda desde el centro, enlaces a las piezas convertidas y vuelo visible hasta el blanco con impacto. Usar la lista efectiva de celdas también en combinaciones de dos especiales. |
| Daño, premio y caída | Mostrar rotura de capas, recogida del premio, salida de reliquia y avance de zarza o maldición en la casilla correcta. Recorrer los nodos de cada caída y entrada. Conservar las superposiciones durante el movimiento que corresponda. |
| Cascada y cierre | Sincronizar sonido, énfasis de oleada y avance de objetivos. Mostrar conversión de movimientos sobrantes y resolución final antes de estrellas y recompensa. Grabar también una derrota sin celebración. |

Probar reproducción normal, animación rápida y destellos desactivados. En las tres debe verse qué casillas cambian y coincidir tablero final, puntuación, inventario y resultado. Descartar efectos atrasados al abandonar la escena. Medir tiempos de fotograma en la mayor cascada reproducible, reutilizar partículas si es necesario y comprobar que el botón de pausa no ejecuta acciones sobre un tablero intermedio.

### R6. Verificación y entrega

R1 precede a las pruebas con perfil limpio. R2 y R3 definen dónde aparecen el gesto y el marcador. Cerrar R4 sobre sus controles definitivos y R5 con las mismas semillas. Hacer después un recorrido completo sin trucos desde portada hasta ganar el nivel 1. Reservar los perfiles preparados y los trucos para reproducir los casos avanzados.

- Automatizar las regresiones de semilla inicial, restauración del paso guiado, objetivo destruido, consulta sin gasto, objetivo completado, y reinicio confirmado o cancelado. Ejecutar `tests/test_casual_*.gd` y el resto de `tests/test_*.gd` con Godot headless y perfil aislado. Ejecutar `python3 tools/textos.py` y `python3 tools/comparar_casual.py`. Registrar errores de Godot además del código de salida.
- Extender `tools/capturar_interfaz_casual.gd` con portada, Cosme, primer turno, segundo paso, marcador múltiple, cuatro herramientas y consultas superpuestas. Entregar por Telegram comparativas visibles y vídeo corto de un Filo, vuelo, cascada y cierre. Una captura fija no valida movimiento, ritmo ni una pulsación larga.
- Verificar por entrada real el reinicio desde portada y la ayuda por pulsación mantenida. Identificar plataforma y tamaño en las evidencias. Distinguir las pruebas con ratón, táctiles simuladas y táctiles en dispositivo. Registrar cualquier caso sin ejecutar.
- Cerrar la matriz de R0 fila a fila. Un comportamiento diferente necesita una razón concreta de adaptación a Rune & Roll y una prueba. La coincidencia del motor por sí sola deja pendientes la enseñanza, el ritmo visual y las consultas.

### Resultado de la revisión

- **Guardado.** La confirmación de portada restablece los tres modos. Casual escribe su estado inicial mediante el mismo reemplazo de fichero que un guardado normal. La simulación del primer intento usa la semilla 1. Un tablero ya empezado sigue usando su estado serializado.
- **Enseñanza.** Los pasos de los niveles 1, 3, 5, 7, 8 y 9 toman el gesto y el destino del nivel fijo. La pieza creada se sigue por su identificador. Se guardan el paso y su avance con la jugada. Las tarjetas se vuelven a ofrecer si la partida se cerró antes de confirmarlas. En partida libre aparecen pistas tras seis segundos y un aviso cuando quedan tres movimientos.
- **Interfaz.** La portada usa medallones de Casual y Cosme. El marcador indica movimientos, objetivos, cantidad pendiente y umbrales de estrellas. La barra inferior reparte los cuatro poderes. Las ayudas de objetivo, herramienta y casilla comparten el gesto de 450 ms. El tablero inicial ocupa solo la altura de su máscara.
- **Reproducción.** Casual muestra haces, ondas, trayectorias del duende, recogida de premio, caídas por tramos, cascadas y cierre. Los controles de animación rápida y destellos conservan el resultado de la simulación.
- **Comprobaciones.** La prueba headless comprueba las seis lecciones, el rechazo del gesto erróneo, la reapertura del paso del Filo y la equivalencia del tablero con tres configuraciones de animación. El capturador prueba las dos decisiones del diálogo de reinicio con el perfil temporal, una consulta del premio y la bolsa bloqueada y disponible sin gasto. Se revisó la interfaz ES a 720×1280 y EN a 480×854. El vídeo usa el primer intercambio por eventos de puntero y resuelve el resto del nivel 1 con el bot sin trucos.
- **Cobertura.** La revisión gráfica se hizo en escritorio con pantalla virtual. Quedan por medir el rendimiento en un móvil físico y el comportamiento con entrada táctil real. La verificación de eventos y controles cubre los casos anteriores y no constituye una comparación audiovisual fotograma a fotograma de toda la recreativa.

## Correcciones previas a producción

- **Arranque.** Una instalación sin idioma ni presentación guardados muestra «Español» y «English» antes de Cosme. La selección se guarda en el mismo fichero que el selector de portada.
- **Lecciones 2 y 3.** La tarjeta de la gema premiada dice «modo Casual». En el tablero original del nivel 3, la semilla del primer intento enlazaba la línea con dos runas de abajo y creaba un Estallido. Se fijaron los vecinos de la combinación, manteniendo máscara, objetivo, número de movimientos y gesto. La prueba comprueba el Filo en la casilla de destino en 64 intentos. Un tablero anterior ya guardado conserva su apertura y Cosme explica el efecto que se activa.
- **Disposición.** El tablero y la barra de herramientas mantienen su posición al completar la guía. Los niveles guiados reservan el mismo alto para la instrucción hasta el final de la partida. Una prueba compara la posición y tamaño del tablero antes y después del primer intercambio.
- **Estrellas iniciales.** Se simularon veinte intentos por nivel usando el bot. En el nivel 1 ninguna de las 19 victorias llegaba a 12 500 puntos y solo dos a 8000. Los umbrales de 2 y 3 estrellas pasan a 5500/7000 en el nivel 1, 5500/7500 en el 2, 6500/9500 en el 4, 9000/11 500 en el 5 y 9000/12 000 en el 7. Las partidas abiertas reciben los umbrales ajustados. Los resultados cobrados, metas de victoria y presupuestos de movimientos se conservan. El comparador repone los cinco umbrales y el patrón original del nivel 3 solo en la prueba de paridad.
- **Versión de producción.** Los cambios se preparan como 0.9.15. El estado de la publicación y la verificación de cada canal se anotarán después de comprobar los binarios y recibir las respuestas de las plataformas.
- **Ficha de Itch.io.** Preparada la descripción bilingüe para que aparezca Casual junto a Tutorial, Historia y Combate, con sus objetivos gráficos y la consulta al mantener pulsado. El repositorio conserva el HTML de la ficha.
- **Validación de 0.9.15.** Pasaron las once pruebas headless, la comprobación de textos y los 889 registros de referencia. Se verificaron la selección inicial, la bienvenida en inglés, el texto de premio y ambas pantallas de la lección del Filo. El APK y el AAB no declaran permisos de uso. Se comprobó el arranque del binario Linux y el contenido de los cuatro ZIP.
- **Salida de 0.9.15.** GitHub Release publicada con los cinco paquetes, desde la revisión `14e3265`. Itch.io recibió esos mismos paquetes y la ficha pública muestra Casual en español e inglés. En Google Play se inició la subida del AAB firmado a la pista de producción con el código 915.
- **Producción confirmada.** Google Play devolvió `production / completed` para `v0.9.15` (915) en una consulta posterior. Los cinco canales de Itch.io muestran 0.9.15. Se comprobó la descripción renderizada y el selector de idioma en el juego web servido desde la ficha pública. GitHub muestra `v0.9.15` como release publicada con los cinco archivos. El arranque instalado desde Google Play en un dispositivo físico queda fuera de esta comprobación.
- **0.9.16.** Casual resuelve el intercambio al arrastrar el 35 % de una casilla por el eje dominante, como Combate. El movimiento cancela la ayuda mantenida al recorrer 16 unidades. El indicador de foco sigue el contorno redondeado del botón y conserva la navegación por teclado.
- **Música de Casual.** La escena inicia su reproductor al entrar y comparte la selección de pistas de Combate. El mapa usa su música de menú, las fases normales y de respiro alternan las pistas normales y las difíciles y muy difíciles alternan las de jefe. Reconstruir el tablero después de una jugada conserva el punto de reproducción. La opción de sonido de Pausa permite silenciar y reanudar la música.
- **Prueba de audio y gesto.** Un perfil limpio recorrió el nivel 1, el 10, el mapa y el 45. Se comprobó la selección de pista de menú, normal y de jefe, el avance del reproductor tras reconstruir el tablero, el silencio, la reanudación y la carga desde guardado. Se grabó la mezcla de audio del juego. En la prueba de entrada se inyectó un arrastre táctil de 26 unidades, con el dedo aún dentro de su casilla inicial. El intercambio consumió un solo movimiento, incluso tras soltar.
- **Producción 0.9.16.** Publicada en Google Play (916, pista de producción completada), GitHub Releases y los cinco canales de Itch.io. Se verificaron los hashes de los cinco archivos de la release, la ficha bilingüe y el manifiesto sin permisos del paquete de Play. Pasaron las once pruebas headless y la comparación de 889 registros.

## Pulido visual pendiente: Baldosas, mapa y objetivos

### Diagnóstico

La captura de referencia del mapa está en `docs/evidencias/casual-interfaz/mapa.png`; Las del tablero, en `tablero-inicial.png` y `tablero-avanzado.png` de la misma carpeta. El mapa de Casual ahora usa un título y controles genéricos encima de un fondo casi negro. Sus tarjetas tienen una cuadrícula útil, pero no la tablilla, el tratamiento de episodio ni la jerarquía que identifican el mapa de Combate por niveles. La pantalla de Combate tiene una cabecera tipográfica, una ficha de héroe, navegación de episodio y tarjetas con color por dificultad; Reutilizar esos patrones resuelve la diferencia sin copiar sus datos de héroe, tienda ni jefes.

En `scripts/casual/juego.gd`, `draw_board()` dibuja una línea violeta de 3 px sobre cada baldosa rúnica y un segundo rectángulo violeta en las losas dobles. El contorno divide la pieza y compite con los bordes dorados reservados para selección y tutorial. Dulce Voltaje distingue la losa pendiente con su textura de marco `losa_marco` y comunica la baldosa encendida con `losa_on`; No necesita una línea morada en cada casilla. El recurso casual `assets/ui/casual/losa.png` ya muestra la losa apagada.

El objetivo de partida se construye en `build_objectives()`. El significado, la cuenta restante y el icono se agrupan como botones pequeños, mientras que la puntuación y las estrellas se dibujan en una segunda fila. El resultado actual no tiene una lectura tan clara como el marcador de Dulce Voltaje y no comparte el lenguaje de las fichas del mapa de Combate. De Dulce Voltaje conviene copiar la jerarquía funcional (movimientos destacados, cada objetivo con icono y cantidad pendiente, progreso de puntos y tres hitos de estrella); Su acabado neón no debe trasladarse literalmente. En Rune & Roll esa información debe quedar dentro de paneles oscuros, tablillas, bordes dorados, tipografía crema y estados de objetivo coherentes con Combate.

### Solución elegida

Hacer un pulido acotado de presentación. No cambiar el motor, los objetivos, la dificultad, las dimensiones del tablero ni el guardado. No crear iconos nuevos: Los recursos y el estilo necesarios ya existen.

1. **Baldosas rúnicas.** En `draw_board()`, eliminar las dos llamadas `surface.draw_rect(..., Color("#c290f9"), false, ...)`. Mantener `assets/ui/casual/losa.png` con la transparencia actual como estado pendiente. Para una baldosa doble, indicar la capa restante con el mismo marco de losa y un segundo marco interior fino en dorado oscuro, sin violeta y sin cubrir la gema. Para una losa encendida no tiene hoy un recurso gráfico propio en `assets/ui/casual/`; Mostrarla sin reborde y usar un destello dorado breve al completar la casilla, reutilizando el efecto existente. No dejar un brillo persistente que pueda confundirse con selección o guía. No reutilizar el reborde de selección: Este debe seguir siendo brillante, temporal y más grueso.
2. **Cabecera y mapa de niveles.** Cambiar únicamente `show_map()` y sus helpers en `scripts/casual/juego.gd`. Conservar la ilustración de la Posada y la cuadrícula 3×5. Dejar de ocultar todos los `TextureRect` y `ColorRect` hijos en el bucle de `show_map()`; Ocultar solo la decoración que realmente tape el mapa, para que se mantenga el fondo aprobado. Presentar el título «Casual» dentro de `assets/ui/tablilla.png`, alineado con los márgenes de `build_combat_header()`. En la fila superior, colocar «Portada» a la izquierda; A la derecha, el total de estrellas y los controles «?» y «Reanudar» con el mismo acabado de Rune & Roll. Debajo, poner «Episodio N» entre flechas simétricas, en una ficha oscura con borde dorado. Rehacer cada tarjeta con el patrón de `_build_levels_overlay()` / `_refresh_levels_overlay()`: Fondo oscuro, esquinas y borde fino; Borde dorado de la fase actual; Estados bloqueado, superado y disponible claramente distintos; Nombre, tipo de fase si aplica, iconos de objetivos, movimientos y estrellas con posiciones constantes. No copiar retrato, oro, tienda ni texto de héroe de Combate. Mantener el acceso a volver, ayuda y reanudación, y asegurar que las tres acciones siguen pulsables.
3. **Panel de objetivos.** Reorganizar `build_objectives()` para que la primera lectura sea «Movimientos restantes» más una ficha por objetivo. Cada ficha debe tener icono grande y reconocible (`goal_icon()`), nombre corto localizado y cantidad que falta; Al completarse, la cantidad se sustituye por una estrella dorada. Para varios objetivos, distribuir fichas con ancho igual, evitando que el texto de un objetivo desplace los demás. Mantener la puntuación y los tres umbrales debajo como una barra de progreso común con tres estrellas situadas en sus valores reales. Dar al conjunto un panel continuo del estilo del HUD de Combate, en vez de botones redondeados independientes para cada dato. Conservar pulsación mantenida y la ayuda contextual actual en cada ficha. Los objetivos de baldosa, cristal, reliquia y puntos deben probarse; La cantidad debe decrecer y nunca quedar negativa.

### Tareas para la IA que implemente el cambio

1. Leer `AGENTS.md`, `docs/INTERFAZ.md` y esta sección. Comparar las capturas indicadas con `scripts/poc/maqueta_combate.gd` (`_build_levels_overlay()`, `_refresh_levels_overlay()`, `build_combat_header()`) y `scripts/casual/juego.gd` (`show_map()`, `draw_board()`, `build_objectives()`). Usar como referencia funcional original `~/codigo/notrunner/scripts/mundo/m3/recreativa.gd` (`_draw_top()`, `_draw_goals()`, `goal_icon()`) y como referencia de los estados de baldosa `~/codigo/notrunner/scripts/mundo/m3/tablero_vista.gd` (`_draw()` y los marcos de losas). No copiar código con licencia sin respetar la procedencia ya documentada en §F1.
2. Implementar los puntos 1–3 en una sola rama de interfaz. No tocar `scripts/sim/casual/`, `data/casual/`, migraciones ni tablas de balance. Respetar ES/EN y el layout vertical de 720×1280.
3. Generar e inspeccionar capturas nuevas del mapa y de partida en nivel 1, nivel con dos objetivos, nivel avanzado con baldosa doble y una baldosa ya encendida. Compararlas lado a lado con el mapa de Combate y el tablero original. Corregir todo texto recortado, cuenta ilegible, contraste insuficiente, cambio de tamaño del tablero o control que haya perdido su zona de toque.
4. Ejecutar `tests/test_casual_*.gd`, `python3 tools/textos.py` y `python3 tools/comparar_casual.py`. Revisar el log de Godot. Las pruebas deben confirmar también que el redibujo no cambia el valor de `tile`, la progresión de objetivos ni el consumo de movimientos.
5. Actualizar las capturas de evidencia y anotar el cambio en este plan. Hacer commit y push del pulido. No publicar una versión de producción como parte de esta tarea sin una orden de publicación.

### Criterios de aceptación y riesgos

- No queda ningún contorno violeta alrededor de las losas. Una losa simple, doble y encendida se distinguen sobre cada tipo de gema; La selección y las marcas de Cosme mantienen sus contornos dorados.
- La cabecera del mapa se reconoce como Rune & Roll y comparte con Combate tablilla, tipografía, márgenes y jerarquía. «Portada», «?», episodio, flechas y reanudar siguen funcionando. Las tarjetas conservan 15 niveles visibles y sus estados de progreso.
- El marcador deja claro qué hay que hacer, cuánto falta, cuántos movimientos quedan y a qué puntuación corresponden las estrellas. Mantener pulsada una ficha conserva su explicación contextual.
- Revisar en 720×1280 y 480×854, en ES y EN. Riesgos principales: El tablero pierde alto disponible si el HUD crece; Las cadenas inglesas desbordan una tarjeta; Los iconos de objetivo pueden confundirse con el especial; Quitar el bucle de ocultación del mapa podría dejar elementos de tablero visibles. Mitigación: Reusar la altura actual del HUD, permitir ajuste de línea en etiquetas sin achicar iconos, validar `goal_icon()` y reconstruir el árbol del mapa desde `base()` en vez de esconder nodos compartidos.

### Implementación

Los tres cambios de presentación están incorporados. Se revisaron capturas del mapa, la guía inicial y una partida con tres objetivos y baldosa doble en ES a 720×1280 y EN a 480×854. El capturador general se detuvo en el paso de confirmación de reinicio con puntero. Las capturas del pulido se obtuvieron por separado con un perfil temporal.

**Producción 0.9.17.** GitHub Releases e Itch.io publican los cinco paquetes de Android, web, Linux, Windows y macOS. Se comprobaron los hashes de GitHub, la versión activa de cada canal de Itch y la ficha bilingüe renderizada. Google Play confirmó el código 917 en producción con estado `completed`. El APK y el AAB declaran cero permisos.
