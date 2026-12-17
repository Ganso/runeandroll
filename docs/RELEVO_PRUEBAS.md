# Relevo de pruebas de Rune & Roll · 13 de diciembre de 2026

El autor ha reservado las pruebas finales para otra IA. Trabaja en /home/ganso/codigo/runeandroll. Lee primero AGENTS.md, docs/PLAN.md y docs/AYUDAS_Y_PRUEBAS.md. El capítulo 3 se hará después. Esta revisión es interna. El trabajo encargado al relevo consiste en probar, explicar fallos reproducibles y entregar evidencias al autor por Telegram. Conserva las partidas reales, los cambios ajenos y las pruebas originales. No publiques versiones ni cambies el balance para que pase una prueba.

## Qué se ha preparado

El combate está en scripts/poc/maqueta_combate.gd. Busca las funciones _activate_rune, _commit_board_power, _track_combo, _enemy_act, _hero_lesson, _new_power_dialog y _practice_power. Las fichas y los costes base están en scripts/reglas/reglas.gd. Los poderes siguen usando identificadores internos antiguos. La pantalla de selección permite revisar las ramas. En combate se llega a los ejemplos desde la guía «?» o manteniendo pulsado un poder. Las ventanas usan el panel violeta y los botones de RuneUi, con el botón de regreso fuera del contenido desplazable. La referencia visual ya enviada está en docs/evidencias/poderes/comparativa.png.

Se interrumpió la última ejecución por orden del autor. La prueba de poderes había registrado cero fallos tras separar el azar visual del de combate. Solo Ulf había completado las nueve lecciones en esa ejecución. La comparación de la fase 10 llevaba siete de doce combates. Repite desde cero. En los primeros casos Hildur y Theobald perdían más, pero con tan pocos datos no se puede atribuir a los personajes. El programa que elige jugadas también puede equivocarse.

## 1. Preparar una sesión y ejecutar la batería completa

Usa Bash en una sola sesión para conservar la variable de salida. Si cambias de terminal, recupera la ruta que imprimió mktemp. Ejecuta las tareas una detrás de otra. Verifica que ComfyUI no está generando antes de capturar.

```bash
cd /home/ganso/codigo/runeandroll
git status --short
git rev-parse HEAD
rr_out=$(mktemp -d /tmp/rune-pruebas-XXXXXXXX)
echo "$rr_out"
set -o pipefail
tools/probar_juego.sh 2>&1 | tee "$rr_out/suite.log"
echo "Código de salida: $?"
rg -n 'SCRIPT ERROR|ERROR:|FAIL|failures:|fallos|PASSED|PASSES SUCCEEDED' "$rr_out/suite.log"
```

El script ejecuta tests/test_*.gd en serie dentro de un perfil temporal. Exige código cero, cero fallos y la línea final «ALL TUTORIAL E2E PASSES SUCCEEDED (4 heroes x 9 steps)». Una interrupción deja la prueba pendiente. Si falla, guarda el registro completo y repite solo el archivo afectado con un perfil nuevo. Por ejemplo, para los poderes:

```bash
XDG_DATA_HOME="$(mktemp -d)" ~/bin/godot-4-fp --headless --path . --script tests/test_poderes.gd
```

Esta prueba consulta los 24 poderes en ambos idiomas, avanza los ejemplos y completa cuatro prácticas. Comprueba también curación, Castigo, reserva del mago, secuencia de Elowen, Aliento, descuento y cancelación. Las llamadas directas a funciones y señales no acreditan por sí solas que el gesto táctil llegue al botón correcto.

## 2. Revisar pantallas reales

Estos comandos crean capturas nuevas fuera del repositorio. Usa un perfil vacío para que el idioma guardado no prevalezca sobre la configuración regional. El parámetro --ejemplo usa posiciones desde cero. La captura se cierra sola. Si aparece un error de recursos al salir, anótalo y compáralo con la pausa de referencia. Los errores de script durante el juego deben investigarse aunque exista el PNG.

```bash
captura_rr() {
    local etiqueta=$1
    shift
    XDG_DATA_HOME="$(mktemp -d)" LANG="$rr_lang" ~/.local/bin/carga_segura xvfb-run -a -s "-screen 0 1280x1400x24" ~/bin/godot-4-fp --path . --audio-driver Dummy --resolution 720x1280 -- --semilla=1000 --segundos=2 --captura="$rr_out/$rr_lang-$etiqueta.png" "$@" >"$rr_out/$rr_lang-$etiqueta.log" 2>&1
}
for rr_lang in es_ES.UTF-8 en_US.UTF-8; do
    captura_rr pausa --pausa=1
    captura_rr guia --guia=1
    captura_rr selector --selector=1
    captura_rr biblioteca --biblioteca
    captura_rr nivel --subida=1
    captura_rr castigo --heroe=hildur --ejemplo=1
    captura_rr torbellino --heroe=ulf --nivel_heroe=5 --vista-tablero
    captura_rr espinas --heroe=elowen --ejemplo=1
    for heroe in ulf hildur theobald elowen; do
        captura_rr "practica-$heroe" --heroe="$heroe" --practica
    done
done
```

Abre cada PNG y confirma el idioma visible. Compara los marcos, letra, botones y márgenes con Pausa. Busca texto fuera de las tarjetas, filas que se pisan, bordes grises del sistema, botones planos, gemas deformadas y botones cortados. Comprueba especialmente Elowen y la cuarta opción de Theobald. Repite en una ventana de 360 × 640 y otra de 720 × 1600. Si solo puedes comprobar escritorio virtual, declara Android y navegador pendientes.

## 3. Probar la interacción y las reglas

Usa tests/test_tutorial_e2e.gd como ejemplo para cargar main.tscn con un perfil temporal. Para comprobar el enrutamiento real envía pulsación y liberación mediante Input.parse_input_event y deja pasar un fotograma entre ellas. Mantén la pulsación 0,6 segundos para abrir la ayuda. Usa la posición central de cada control obtenida con get_global_rect(). Registra el estado antes de abrir, después de cerrar y tras repetir el mismo turno sin abrir el panel.

- En Manual, Reloj y Automático, prueba mantener pulsado, abrir desde «?», reproducir, avanzar manualmente, volver y cerrar con Escape. Verifica que el reloj, la iniciativa, la salud, el maná, la siguiente tirada y el guardado se conservan. Comprueba que soltar el dedo no activa el poder ni pulsa un botón por debajo. En el selector prueba las cuatro pestañas, las dos ramas y el regreso al menú de origen.
- Con Ulf, intenta Torbellino en un borde y junto a una trampa. Solo debe aceptar una espada con dos vecinas normales. Cancela y comprueba que no hay gasto. Después confirma con 5 de maná y verifica que se resuelve una sola jugada. Furia dura dos impactos. Usa Aliento dos veces con 6 puntos de maná en la misma oleada. Recuperas hasta 8 puntos de salud. Con la salud completa no se consume maná. Resistir reduce el próximo golpe que acierte.
- Con Hildur, intenta Castigo sin Guardia. Después consume Guardia con un ataque real, incluso si falla. Comprueba que puedes devolver el golpe al agresor una vez por 2 de maná. Comprueba la curación cuando solo faltan 2 puntos y la rama de Égida con una moneda entre escudos.
- Con Theobald, desactiva y reactiva Escudo. Con 6 puntos de maná debe bloquear dos impactos, incluso críticos. Los fallos no consumen maná. Prueba Permutar con dos gemas vecinas y con dos separadas. Comprueba que Transmutar excluye el maná y permite cancelar. Marca una gema con Ascua y síguela al caer. Solo debe activarse al combinarla.
- Con Elowen, marca una presa y activa Espinas. Repite escudos dos veces y después combina espadas. Solo debe dispararse una flecha extra al cambiar de tipo. Comprueba que las cascadas y Paso leve no adelantan la secuencia. Repite con una presa que muere y con un cambio de oleada.
- Frente al gólem, comprueba que una combinación adyacente quita una capa aunque toque varias caras. Al romper la segunda debe recibir 6 de daño. Comprueba que no desaparecen las capas al caer piezas y que el daño no pasa a la siguiente oleada.
- Recorre los niveles 3, 5, 6, 7 y 8 con los cuatro héroes. La rama del 3 determina el poder del 5. El 6 da dos puntos de salud máxima, el 7 mejora el ataque característico y el 8 descuenta un punto de maná en el primer uso del definitivo por oleada o mejora Santuario. Comprueba el cambio gratuito de rama entre combates y la recuperación de una copia de guardado antiguo. Verifica que el PX compartido de Niveles no mezcla especialidades ni sobrescribe Historia o Casual.

## 4. Medir el balance

```bash
for fase in 1 10 30 60; do
    tools/comparar_heroes.sh --fase="$fase" --semillas=3 2>&1 | tee "$rr_out/fase-$fase.log"
done
```

Cada fichero debe contener doce filas numéricas, una por héroe y semilla de 1000 a 1002. Las columnas indican fase, semilla, héroe, victoria, turnos y salud. Repite la fase 10 para comprobar la reproducibilidad. Amplía a 100 semillas las situaciones anómalas tras confirmar que el simulador actúa correctamente. Conserva los casos perdidos. Calcula victorias, mediana de turnos y salud por héroe. El comparador usa la escena real con decisiones programadas, la primera rama y dificultad normal. No cubre las otras ramas ni las decisiones humanas. Para evaluar la segunda rama, añade --rama=2. Para evaluar dificultad Difícil, añade --dificil. Puedes cambiar la tanda de semillas con --semilla-inicial=N. Conserva los resultados de cada combinación en su propio registro. El calibrador histórico tools/calibrar_niveles.gd todavía simula poderes antiguos.

## 5. Entregar resultados

Anota revisión, comandos, idioma, modo, semilla, pasos, resultado esperado y observado. Identifica los bloqueos, cualquier pérdida de progreso y los fallos de lectura. Separa los casos aprobados, fallidos y pendientes. Entrega al autor las capturas revisadas con ~/bin/send_telegram_photo y un resumen con send_telegram. No uses la cifra de pruebas pasadas de una revisión anterior para dar por válida esta.

## Resultado de la validación

El relevo ejecutó los 12 scripts de tools/probar_juego.sh con código de salida cero sobre c1b5154. Los cuatro héroes completaron las nueve lecciones y las pruebas de poderes pasaron en español e inglés. La prueba de Expedición volvió a pasar en 58eb2cc tras añadir un caso para la especialidad de una partida antigua.

Se inspeccionaron capturas del juego a 720 × 1280 de Pausa, Castigo, la práctica de Elowen y Torbellino. Los textos y botones quedan dentro del panel. Godot registró avisos de V-Sync y de recursos al cerrar el capturador en las cuatro pantallas. Los casos automatizados activan funciones y señales de los botones. La interacción táctil en un dispositivo y las exportaciones siguen pendientes de comprobar.

La fase 30 se repitió con el comparador corregido en 91d731f. En dificultad normal y con la primera rama, Ulf y Theobald ganaron una de tres partidas cada uno. Hildur y Elowen perdieron las tres. Con la segunda rama y la semilla 1000 solo ganó Theobald. Antes de corregir las salvaciones, los cuatro habían ganado las tres partidas de la fase 1. En la fase 10 habían ganado tres de tres Ulf y Elowen y una de tres Hildur y Theobald. La fase 60 quedó pendiente. Estas tandas pequeñas miden la política de jugadas del comparador, que usa parte de los poderes, y no establecen la dificultad para un jugador. Se mantuvieron los valores del juego para poder comparar tandas posteriores con la misma referencia.

- Prueba el último turno de Presa con Elowen. Al activar Espinas el contador debe volver a tres. Si Espinas estaba preparada y su primera combinación llega cuando solo queda una jugada, la segunda debe poder disparar en la siguiente. La ayuda y el ejemplo de Espinas deben explicar ambos casos.
