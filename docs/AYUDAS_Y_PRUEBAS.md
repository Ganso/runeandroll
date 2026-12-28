# Aprender Rune & Roll jugando

## Leer una mecánica por primera vez

Primero se indica qué tocar o cuándo esperar. Después se explica el efecto y, si hay una decisión, qué se gana y qué se arriesga. La guía rápida distingue las tiradas automáticas del Dado del Destino, que se desliza sobre una gema. Mantener pulsado un enemigo muestra cuándo actúa, cómo responder y el daño de un golpe normal antes de aplicar protecciones.

En Casual, toca el objetivo para ver cómo cumplirlo. En Combate por niveles, mantén pulsado el contador para saber cuántas jugadas y cuánta salud necesitas para cada estrella. Los ejemplos de poderes se pueden consultar sin gastar maná.

En Historia, la prueba de poleas se puede resolver sin reloj. La pista señala un giro del camino más corto desde la posición actual. El contador central recuerda el mínimo del reto inicial. La prueba independiente recorre hacia atrás todas las posiciones alcanzables de cada ciclo y comprueba la solución, su longitud y la vuelta a la posición inicial. En el capítulo 4, un 11 en el dado congela dos gemas del próximo combate y un 12 gana el premio.

Para comprobar ambos límites, las correcciones y el maná, usa un perfil temporal por prueba. La prueba de lectura recorre ambos idiomas con los dos tamaños de letra.

```sh
for test in bestiario cielo entrada_niveles niveles poleas mareas lectura_dialogos lectura_combate casual_e2e i18n; do
    XDG_DATA_HOME=$(mktemp -d /tmp/rr-nav-XXXXXXXX) godot --headless --script "tests/test_$test.gd"
done
```

## Guía de enemigos

`test_bestiario.gd` comprueba las cinco animaciones y el símbolo de cada rival, abre las fichas en ambos idiomas y prueba la pulsación larga. Con pantalla guarda las capturas en `build/evidencias/bestiario/`. Hay que comprobar que la última parte se alcanza al deslizar el dedo y que Volver recupera la partida. La guía de [Ventajas y retos](LIGA.md) explica el progreso de Combate con ejemplos.

## Órbita y retos de Combate

Mantén pulsada la franja de dos gemas. En Historia basta con combinar uno de los dos tipos. Si ves «Barrera activa», puedes seguir jugando y la protección se usará sola. En Combate hay que combinar ambos tipos en orden. Cuando queda un solo icono, la ayuda explica el último paso. Mantén pulsado al jefe para ver qué hechizo prepara.

`test_cielo.gd` comprueba la última marea, las bifurcaciones, los dos efectos de Órbita, las transformaciones y el guardado independiente del héroe. Con pantalla guarda las capturas en `/tmp/rr44/`. `test_entrada_niveles.gd` simula la selección táctil y una jugada en los niveles 1, 55, 70, 71 y 80.

## Desde la primera partida

En Casual, la primera jugada enseña a intercambiar dos piezas, muestra qué objetivo ha avanzado y deja seguir jugando. En Historia y Niveles, Cosme enseña esa misma acción y señala al enemigo que recibe el golpe. La primera intervención termina ahí. Cuando aparecen por primera vez la Guardia, el maná o una bomba, se ofrece una explicación que se puede cerrar, repetir o consultar después desde la pausa. El tutorial completo sigue disponible para quien disfrute aprendiendo por anticipado.

Las ayudas tendrán un acceso visible llamado «Ver ejemplo». Mantener pulsada una gema, un enemigo o un poder abrirá el mismo panel. En escritorio se podrá abrir con teclado y cerrar con Escape. El combate y el reloj se detendrán mientras se lee. Al cerrar, el foco volverá al elemento consultado. El gesto que abre la ayuda nunca gastará maná ni activará el poder.

## Una ficha que enseña algo concreto

Al consultar Imposición de manos, la ficha dirá «Hildur recupera hasta 6 puntos de salud. Usar este poder cuesta 3 puntos de maná». La demostración empezará con 8 de 18 puntos de salud y 5 de maná. Primero se ilumina el poder, después el maná baja a 2 y por último la salud sube a 14. Una segunda escena mostrará a Hildur con 16 de salud para explicar por qué solo recupera 2. El jugador podrá repetir, avanzar paso a paso o leer las tres escenas con la animación desactivada. Cada cambio llevará texto y un icono distinguible sin color ni sonido.

Para construir estas fichas se ejecutarán las reglas de la versión instalada sobre una copia aislada de un combate pequeño. La vista mostrará el resultado de esa copia. Así un cambio de coste o curación afectará también al ejemplo. Cuando intervenga el azar, la ayuda explicará el abanico de resultados y presentará la tirada mostrada como un ejemplo. Si falta maná, se indicará cuánto falta y qué gemas lo recuperan.

## Una práctica opcional por personaje

Cada lección durará dos o tres movimientos y estará disponible al elegir al personaje, desde la posada y desde la pausa. Se podrá saltar desde el principio. En el diseño propuesto, Ulf compara dos ataques sobre el mismo enemigo y ve qué arriesga al activar Temerario. Hildur aprende primero a curarse y más adelante a preparar la respuesta de Castigo cuando se implemente ese cambio. Theobald carga maná y compara gastarlo en dardos con reservarlo para su escudo. Elowen marca un objetivo y, cuando se incorpore su nuevo poder, prepara dos movimientos distintos para aprovechar la marca. En el nivel 3 se podrán probar las dos ramas antes de elegir. En el 5 se ofrecerá una demostración del poder recién aprendido. Cada práctica usará un guardado independiente y permitirá volver al punto exacto donde se abrió.

## Revisar lo que ya está publicado

1. Revisar la portada, las nueve lecciones y el selector desde una instalación limpia, en ambos idiomas. Anotar por pantalla la frase literal, la acción disponible y el resultado que realmente produce.
2. Recorrer Historia desde una partida antigua y una nueva. Revisar cada decisión de evento, vista previa de ruta, tienda, campamento, subida de nivel y reintento. Antes de aceptar debe quedar claro quién gana o pierde qué, en qué momento y si interviene un dado.
3. Revisar Combate por niveles en Manual, Automático y Reloj. Consultar cada poder inicial, de especialidad y definitivo, cada enemigo, trampa, potenciador y estado de derrota. Explicar una tirada del registro junto al resultado que acaba de verse en pantalla.
4. Recorrer Casual con inventario vacío y con herramientas disponibles. Mostrar qué casillas admite el Martillo, qué cambia al usar el Guante, cuánto falta para completar el objetivo y cómo se retoma una partida interrumpida.
5. Validar cada pantalla en español e inglés, en vertical y con texto ampliado. Guardar capturas del texto más largo. El cierre de cada pantalla exige poder leer hasta el final, cerrar la ayuda y continuar la jugada. Los textos nuevos describirán únicamente mecánicas disponibles en su versión.

## Pruebas que podremos repetir

Después de cada cambio, ejecutar tools/probar_juego.sh. Recorre las pruebas en serie con Godot headless y un perfil temporal. Para las nuevas ayudas, añadir pruebas de apertura por pulsación y por botón, devolución del foco, pausa del reloj, fondos desplazables y reanudación. Comparar tablero, maná, salud, turno, semilla y guardado antes y después de consultar cada ejemplo. Verificar los casos sin maná, con salud casi llena y con un enemigo derrotado. Ejecutar cada lección con ambos idiomas y con animación reducida.

Para balancear, reutilizar tools/calibrar.gd, tools/calibrar_niveles.gd y tools/simular_historia.gd. Registrar revisión, semilla, héroe, nivel, rama y dificultad. Repetir contra un rival, un grupo, un jefe y una oleada con pocos recursos. Comparar victoria en primer intento, turnos y poderes utilizados con la revisión anterior usando las mismas semillas. Separar las partidas con ayuda de Cosme. Conservar semillas aparte para comprobar que un ajuste también funciona fuera del conjunto utilizado al diseñarlo. Para Casual usar tools/comparar_casual.py. Una diferencia inesperada debe producir una partida reproducible para inspección. Codex ejecutará las pruebas, leerá las capturas y corregirá los fallos. La participación del autor se reserva para decisiones de gusto. Ningún hito depende de reclutar jugadores externos.

## Orden de entrega

Primero se corrigen las ayudas actuales y se hace un inventario de las pantallas pendientes. Después se construye una ficha completa de Hildur y se comprueba que no altera la partida. Una vez validada en móvil, se extiende a los demás poderes, a los enemigos y a las herramientas. Las lecciones de cada especialidad se entregan junto a su mecánica. La campaña empieza después de comprobar el recorrido real desde la ficha pública hasta la primera jugada.

## Comportamiento de la revisión actual

Las fichas explican cada poder con su propio ejemplo en dos o tres pasos. El botón «Siguiente» avanza y en el último paso cambia a «Volver al primer paso». Los dibujos de gemas aparecen cuando representan la jugada explicada. Las prácticas ofrecen dos movimientos con piezas reales en un tablero aislado. Se abren desde el selector y desde la biblioteca accesible en la guía de combate. Mantener pulsado un poder abre directamente su ficha. La práctica y la ficha conservan el estado de la partida. Si cambia un coste o el efecto de un poder, revisa su ejemplo junto a la regla y ejecuta tests/test_poderes.gd en español e inglés.

Para medir los héroes de esta revisión usa tools/comparar_heroes.sh. Los calibradores anteriores conservan sus propios modelos simplificados de combate. El comparador nuevo ejecuta la escena jugable y registra semilla, fase, héroe, resultado, turnos y salud. Sus resultados miden una estrategia automatizada en condiciones controladas.

Temerario muestra «Activado» o «Desactivado». Escudo muestra «Desactivado» en gris, «Falta maná» en ámbar o «Preparado» en verde. Con 3 puntos de maná disponibles bloquea un impacto, incluidos los críticos. Cada grupo de tres rombos de la barra equivale a un bloqueo. Si el ataque falla o el poder está desactivado se conserva el maná.

Mantén pulsada la barra de salud para ver las causas de los tres últimos cambios. La ayuda distingue la protección temporal, los ataques, el daño de bombas y maldiciones, las curaciones y los bloqueos.

Para comprobar los cambios de modo sin modificar una partida personal, ejecuta la prueba de navegación con un directorio temporal.

```bash
XDG_DATA_HOME=$(mktemp -d /tmp/rr-nav-XXXXXXXX) godot --headless --fixed-fps 60 --script tests/test_transiciones.gd
```

La prueba entra y sale del selector de cada modo, abre Historia y el primer nivel, simula la suspensión y reanudación, cambia la velocidad, pasa por Casual y comprueba la preferencia al regresar.
