# Rune & Roll · El río al revés

**Cuaderno de diseño y producción · Historia 3 y Combate por niveles 51–70**

Base publicada 0.9.20 · Propuesta para implementar por entregas · 13 de diciembre de 2026

## 1. Qué verá quien juega

Cosme entra en la posada con una hogaza diminuta. «La suerte ha vuelto a Valdetrébol. La harina, por lo visto, sigue de viaje». Por la ventana se ve una rueda que gira al revés. Al recuperar el Trébol y caer el Bastión de Morduk, las defensas del canal se quedaron intentando devolver toda el agua montaña arriba. Hay que llevar el primer saco al molino, averiguar qué cerró las compuertas y devolver el agua al pueblo.

En la primera pelea hay una cesta dibujada **debajo** de una gema. Si unes tres espadas junto a la cesta, atacas como siempre y además recuperas el saco. El agua empuja al enemigo y le quita 6 puntos de vida. Si prefieres unir cuatro gemas moradas al otro lado y lanzar un hechizo, también puedes ganar. La cesta seguirá ahí. Así se aprende dónde mirar antes de que aparezca peligro alguno.

Más adelante una rueda empieza a girar en sentido contrario. El juego indica qué casilla tocar con una combinación y qué enemigo se beneficiará si la dejas girar. Puedes cerrar la compuerta o acabar con ese rival antes de que se proteja. **Siempre se gana derrotando a los enemigos.** Ni los sacos ni las ruedas son objetivos obligatorios. El capítulo termina cuando el agua vuelve a bajar y la misma hogaza ocupa la mesa entera.

### Decisiones de alcance

- Mantener los cuatro héroes, sus ocho especialidades, el tope de nivel 8, las tiradas visibles y los modos de control actuales. Esta expansión pone a prueba lo que ya saben hacer. No exige una nueva barra de recursos.
- Incorporar tres adversarios, dos marcas de suelo con una misma regla de contacto, tres arenas, un mapa y dos episodios. Usar personajes existentes para los diálogos. Las denominaciones de enemigos son descripciones provisionales. Consultar al autor antes de fijar nombres de personajes. No hacen falta nombres propios para desarrollar.
- La Historia cuenta por qué se mueve el agua. Los episodios permiten probar las mismas ideas en encuentros cortos, sin exigir haber jugado Historia. Casual conserva su tablero, sus reglas y sus partidas.
- El primer trabajo será construir una pelea completa con arte provisional. Si cuesta entenderla, corregirla antes de producir el resto. Los valores numéricos de este documento son hipótesis para las pruebas.

## 2. El recorrido de la campaña

El mapa se lee de abajo arriba. La primera bifurcación permite ahorrar fuerzas o ganarse una ventaja. La segunda permite elegir entre gastar el oro y descansar. En ambas se puede consultar la otra ruta antes de decidir.

```text
                   8  Gran rueda
                          ↑
                   7  Último dique
                    ↗           ↖
          5  Brom                6  Hoguera
                    ↖           ↗
                   4  Dos cauces
                          ↑
                   3  La esclusa
                    ↗           ↖
          1  Atajo               2  Aserradero
                    ↖           ↗
                   0  Embarcadero
```

En scripts/sim/expedicion.gd crear CHAPTER_3. Los índices son posiciones de la lista, incluidos los dos desvíos. Las coordenadas normalizadas se refieren al rectángulo que usa el mapa actual. Respetar estos índices aunque cambie la ilustración.

| Índice e ID | Título ES / EN | Tipo | Posición x, y | next |
|---|---|---|---|---|
| 0 c3_dock | Embarcadero / Docks | combate | .50, .79 | 1, 2 |
| 1 c3_ferry | Atajo / Shortcut | suceso | .26, .68 | 3 |
| 2 c3_sawmill | Aserradero / Sawmill | combate | .74, .68 | 3 |
| 3 c3_lock | La esclusa / The Lock | combate | .50, .57 | 4 |
| 4 c3_fork | Dos cauces / Twin Streams | elite | .50, .46 | 5, 6 |
| 5 c3_shop | Brom / Brom | tienda | .26, .35 | 7 |
| 6 c3_fire | Hoguera / Campfire | hoguera | .74, .35 | 7 |
| 7 c3_dam | Último dique / Last Dam | combate | .50, .24 | 8 |
| 8 c3_wheel | Gran rueda / Great Wheel | jefe | .50, .13 | vacío |

### Encuentros exactos

Cada fila de la tabla describe un nodo. Cada barra separa oleadas sucesivas, la coma separa enemigos simultáneos. Copiar la última oleada a roster y su tamaño a enemies. Solo el nodo 8 lleva boss=true. Usar wave_base 7, 7, 8, 8, 9 y 9 respectivamente, verificando que la lógica de oleadas libres nunca sustituya la lista. Mantener los PG entre oleadas, reiniciar marcas y sanear tablero. Aplicar las reglas de maná actuales.

| Nodo | Forma y fondo | Oleadas en orden |
|---|---|---|
| 0 | cuadro8, river | porter / porter, goblin |
| 2 | pilares, river | arana, goblin / porter, trampero |
| 3 | esquinas, lock | keeper / keeper, goblin |
| 4 | puente, lock | porter, keeper / keeper, chaman / porter, keeper, goblin |
| 7 | escudo, mill | golem, goblin / keeper, esqueleto |
| 8 | cuadro8, mill | porter, goblin / keeper, porter / wheel |

**0.** Presentar la cesta sin límite de movimientos. La primera aparición se sitúa junto a la combinación legal que sugiera el sistema. Tras liberarla, señalar la pérdida de vida en el enemigo correcto. Si la ignoran, no detener el combate.

**1 o 2.** Zarza ofrece llevar al grupo en barca. «Si eliges la barca, no tendrás que luchar. Tira un dado de veinte caras y suma tu bonificación de Fuerza. Si llegas a 12, ganarás 30 monedas y 65 puntos de experiencia. Si sacas menos, cruzarás igualmente, pero perderás 3 puntos de vida. Siempre te quedará al menos uno». Usar fue y dc 12. Mostrar el modificador real. Solo aplicar el mínimo de 1 PG en este suceso. Resolver y guardar una vez.

En el aserradero se ven los sacos atrapados entre troncos. «Tendrás que superar dos oleadas sin descansar entre ellas. Al ganar recibirás 35 monedas adicionales. En cada oleada posterior de este capítulo recuperarás 2 puntos de vida al rescatar la primera cesta». Implementar la reliquia **Pan de viaje** con un indicador persistente en la expedición. Limitar a los PG máximos. No se activa al romper una rueda ni al matar al portador sin recoger la cesta. Elegir un camino cierra el otro al completar el nodo. Si se pierde antes de completarlo se puede volver al cruce.

**3.** Zarza muestra cómo frenar una compuerta. Enseñar primero al guardián solo. La segunda oleada permite elegir entre quitarle la protección y concentrar los ataques en su compañero.

**4.** Primera decisión simultánea. Si el guardián va a protegerse y solo le quedan 5 PG, se puede atacar directamente. Si se necesita curación y se lleva Pan de viaje, la cesta puede ser mejor. No colocar peligros iniciales adicionales. Mostrar la decisión al inspeccionar, sin obligar a abrir dos ventanas.

**5 o 6.** Brom mantiene los precios y las existencias del capítulo 2. Leer el catálogo real al construir la vista previa. El botón dirá «Continuar hacia el dique». Salir sin comprar conserva el oro y cierra la opción de la hoguera. La hoguera de Ortiga cura el 50 % con el redondeo de apply_campfire. Mostrar los PG exactos antes y después y advertir si ya están al máximo. En ambos casos se llega al nodo 7.

**7.** El gólem recuerda que su coraza pide dos contactos. La compuerta aparece en la oleada siguiente para evitar confundir los símbolos. No duplicar la regla de la coraza ni cambiar el daño histórico.

**8.** Dos oleadas cortas y una última contra la rueda sola. El retrato de la máquina se ilumina al cambiar de fase. Tras vencer, guardar antes de mostrar la escena final. Desde el mapa se puede volver a la posada sin borrar la partida.

### Guion para las viñetas

Usar los retratos existentes de Cosme, Zarza, Ortiga y el héroe elegido. En scripts/sim/dialogos.gd asociar cada escena a claves de textos/es.json y textos/en.json. Respetar los nombres localizados actuales en inglés. Los parlamentos son breves para dejar ver las caras.

| Cuándo y quién | Español | English |
|---|---|---|
| intro_cap3 · Cosme | La suerte ha vuelto a Valdetrébol. La harina, por lo visto, sigue de viaje. | Luck is back in Clovervale. The flour seems to be taking the scenic route. |
| intro_cap3 · Zarza | Mira la rueda. ¡Está enviando el agua cuesta arriba! Vamos a seguir esos sacos. | Look at the wheel. It's sending water uphill! Let's follow those sacks. |
| c3_lock_intro · Zarza | Las compuertas del Bastión se quedaron cerradas. Si frenamos las ruedas pequeñas, podremos llegar al molino. | The Bastion gates are stuck shut. Stop the little wheels and we can reach the mill. |
| c3_fire_intro · Ortiga | Guardé las últimas brasas. Siéntate un rato mientras se seca la ropa. | I saved the last embers. Sit down while your clothes dry. |
| jefe_wheel · Cosme | ¡Ahí está el atasco! Esa rueda aún cree que tiene que llenar el foso de Morduk. | There's the trouble! That wheel is still trying to fill Morduk's moat. |
| Respuesta de Ulf | Yo la paro. Vosotros apartad los sacos. | I'll stop it. You get the sacks out of the way. |
| Respuesta de Hildur | Poneos detrás de mí. El agua saldrá de golpe. | Get behind me. All that water will rush out at once. |
| Respuesta de Theobald | Si invierto el giro, puede que nos ahorremos el baño. | If I reverse the spin, we might stay dry. |
| Respuesta de Elowen | ¿Veis esa tabla suelta? Por ahí podemos pasar. | See that loose plank? We can slip through there. |
| victoria_cap3 · Cosme | ¡El río vuelve a bajar! Ahora solo nos falta una mesa más grande. | The river is running downhill again! Now we just need a bigger table. |

La primera viñeta enmarca el pan pequeño junto al laúd. En la última se repite el plano con un pan enorme. Usar dos escalas de un recorte sobre la posada. Mantener el chiste aunque se salte cualquier diálogo intermedio. Mostrar una sola respuesta de héroe. Marcar vistas las escenas también al saltarlas.

## 3. Reglas que compartirán los dos modos

| ID y descripción provisional | PG | Armadura | Ataque | Daño al acertar | PX | Oro base | Escala | intent |
|---|---|---|---|---|---|---|---|---|
| porter · Porteador del río / River Porter | 32 | 12 | +4 | 1d4 + 2 | 60 | 9 | 1.04 | basket |
| keeper · Guardián del canal / Canal Keeper | 40 | 13 | +5 | 1d6 + 1 | 75 | 12 | 1.12 | gate |
| wheel · Autómata del molino / Mill Automaton | 136 | 14 | +6 | 1d8 + 2 | 255 | 80 | 1.30 | mill |

Son valores base de Rules. Aplicar los modificadores de dificultad y botín del modo una vez. Los tres hacen tiradas de ataque convencionales. Las marcas son efectos adicionales de la escena, independientes del acierto de esos ataques. No consumir otro dado. Añadir nombres y descripciones EN también a los rivales antiguos reutilizados que hoy carecen de entrada propia en ENEMIES_EN. Verificar el resultado de get_enemy en los dos idiomas.

### La cesta

El porteador trae una cesta al empezar la oleada. Si una combinación pasa por la casilla o por una de sus cuatro vecinas en horizontal o vertical, el porteador recibe 6 puntos de daño fijo, sin tirada. En diagonal no cuenta. Se recoge aunque la combinación normal fuese a fallar su ataque. El daño se aplica a la protección antes que a los PG. No consume marcas de Elowen, no activa ataques adicionales ni genera maná. Solo la combinación de gemas concede sus efectos normales.

Cada porteador puede traer **una** cesta por oleada. Si muere con la cesta pendiente se retira, sin premio ni penalización. En el diseño inicial nunca hay dos porteadores a la vez. La única excepción a la asignación por tipo es la segunda fase del autómata, que trae una cesta propia.

### La compuerta

Al aparecer el guardián se muestra una rueda con tres muescas y un contador. El contacto la detiene. Si termina el tercer movimiento válido sin contacto, su dueño gana una protección que absorbe los próximos 6 puntos de daño que reciba. Si tenía 2 de protección, pasa a 6. Nunca se acumula por encima de 6. No modifica la armadura, no altera la tirada de ataque y no recupera PG. Aplicarla una vez por cada impacto tras calcular su daño final. Si llegan 9 puntos contra 6 de protección, se pierden 3 PG. Si el daño queda a cero, el acierto sigue siendo un acierto. Registrar la absorción y la protección restante.

Un guardián normal solo lo intenta una vez. Destruirlo elimina su aviso. No trasladar el efecto a otro compañero. El número se refiere a movimientos del jugador incluso en Reloj. Un intercambio inválido, una pista, la pausa, un ataque enemigo, un poder gratuito y las cascadas no restan movimientos adicionales. Si un poder produce combinaciones reales, sí pueden resolver marcas. Convertir una gema sin combinarla no las resuelve.

### El jefe, movimiento a movimiento

1. Empieza solo con una compuerta de tres movimientos. Conserva su ataque normal. Cuando se cierre o expire, la zona queda despejada. La protección obtenida dura hasta agotarse.
2. La primera vez que quede vivo con la mitad de PG o menos, retirar la rueda pendiente, conservar la protección y mostrar la rueda grande girando en sentido contrario. Usar dos veces los PG restantes frente a los máximos reales. Un golpe letal termina el combate de inmediato.
3. En el siguiente tablero estable aparecen una cesta y una compuerta de tres movimientos. La cesta afecta al propio autómata. Las zonas de contacto no se solapan al nacer. Si no caben ambas, priorizar la rueda. Cada una tiene un uso. La rueda puede dar la misma protección de 6. No se repite el ciclo.
4. Si entra en fase durante una cascada, no colocar marcas hasta acabar la jugada. Si ocurre durante un hechizo gratuito, el siguiente intercambio será el primero que cuente. Con 68 de 136 PG se activa la segunda fase. Con 69 aún no. Probar también el máximo impar de la versión escalada.

### Ejemplo para la ayuda interactiva

```text
       A   B   C   D   E       El aro está bajo la gema de C3.
  1    ·   ·   E   ·   ·       E significa espada y M significa maná.
  2    ·   E   M   E   ·       Mueve la espada de C1 a C2 en la práctica.
  3    ·   ·  (M)  ·   ·       B2, C2 y D2 forman una línea.
  4    ·   ·   ·   ·   ·       Solo C2 toca el aro y eso es suficiente.
```

En la práctica real usar las texturas del juego y rellenar el resto sin tríos ni efectos accidentales. Animar solo al tocar «Ver la jugada». Dejar luego un resumen quieto. Si el último movimiento disponible toca la rueda, se detiene antes de que pueda proteger al enemigo. Si se juega en otra parte, mostrar cómo su placa recibe 6 puntos de protección. Ningún ejemplo escribe en la partida.

### Contrato técnico de resolución

Crear scripts/sim/river_marks.gd como lógica pura. El estado contiene turn, phase, phase_pending, bread_used y una lista de marcas con kind, cell, owner_slot, wave_token, created_turn y remaining. Usar índices estables de aparición durante esa oleada, incluso si se elimina un enemigo. Guardar la protección en el estado del rival. Mantener las marcas separadas de traps y bombs, que cambian de posición en _swap_cell_data. Aquí queda marcada la casilla aunque caigan otras gemas.

1. Al abrir la oleada terminar _sanitize_initial_board y colocar los obstáculos existentes. Enumerar intercambios legales en orden de fila, columna, derecha y abajo. Simular sin tocar el azar real. Buscar una casilla libre que esos intercambios permitan tocar. Excluir huecos, bombas, trampas, especiales y marcas. Usar distancia Manhattan mínima de 3 entre centros. Desempatar por fila y columna. Si no hay destino, omitir la marca y registrar el caso en la prueba. Nunca colocar un peligro inevitable.
2. Antes de intercambiar tomar la lista de marcas existentes. En _resolve_runs aprovechar cleared y añadir las eliminaciones reales de potenciadores, también las combinaciones de dos especiales que tomen otro camino. Una combinación que cree un especial cuenta en toda su línea. No contar una limpieza administrativa del tablero. Reunir por pasada los contactos una sola vez por marca.
3. Resolver primero compuertas y después cestas, por orden de aparición. Retirar antes de animar. Aplicar Pan de viaje si procede antes del daño de cesta. Mantener el orden relativo previo de coraza, impactos de gemas y caída. Tras cada await comprobar wave_token y fin del combate. Si la cesta mata al último enemigo, registrar una sola victoria. Si queda otro, respetar la selección normal del objetivo vivo.
4. Al final de una jugada válida y tras todas las cascadas, procesar derrotas de enemigos y cambios de fase, después descontar una unidad solo a las ruedas pendientes al comenzar la jugada. Si la partida sigue en curso, resolver expiraciones antes de ceder iniciativa. Acoplar a _after_player_turn y verificar que se invoca una sola vez. No duplicar el consumo de moves_left. Las marcas nuevas deben nacer después del descuento. Prioridad de victoria sobre derrota por último movimiento.
5. Tras barajar, si una marca ya no admite contacto en una jugada, recolocarla con la misma cuenta. Si no se puede, cancelar sin conceder defensa. Al crear nuevas trampas, excluir marcas y conservar al menos una jugada legal. Si una trampa deja una rueda sin respuesta, usar la misma recolocación. No garantizar que cada decisión del jugador deje otra jugada favorable.
6. Centralizar la absorción en la entrada común del daño a enemigos, cubriendo espada, hechizo, crítico, impactos múltiples, área, reflejo, coraza y cesta. Auditar todas las escrituras de PG. No descontar dos veces desde _power_damage y su llamador. El registro distinguirá lo absorbido de lo perdido.
7. Reiniciar los datos de oleada al reintentar, cambiar de modo o cambiar de oleada. Las vistas previas ejecutan una copia sin sonido, premio, ni mutación del generador. El bot consulta la misma función de contactos. Evitar llamadas a randomize o al generador de dados desde la interfaz.

## 4. Ayudas, poderes y accesibilidad

Al aparecer la primera marca de cada clase, pausar el reloj y el automático. Resaltar una jugada posible sobre el tablero real. Ofrecer «Ver la jugada» en una copia y «Seguir jugando». Guardar por separado si la lección se ha visto. Permitir repetirla desde la guía. Si la primera visita ocurre en el nivel 70, presentar una ayuda cada vez, al aparecer su marca. Una pulsación mantenida de 0,45 segundos abre la ficha sin mover la gema. Si la misma casilla contiene una gema especial, ofrecer las dos fichas.

| Situación | Texto que se debe mostrar en español | English |
|---|---|---|
| Cesta | Forma una línea sobre la cesta o en una casilla que comparta un lado con ella. El agua empujará al porteador y le quitará 6 puntos de vida si no tiene protección. | Match on the basket or directly above, below, left or right of it. The current will hit the porter for 6 damage before protection. |
| Compuerta | Te quedan 3 movimientos para detener la rueda. Combina gemas sobre ella o en una casilla que comparta un lado con ella. Si sigue girando, el guardián absorberá los próximos 6 puntos de daño. | You have 3 moves to stop the wheel. Match on it or on a square that shares an edge with it. If it keeps turning, the keeper will absorb the next 6 damage. |
| Última ocasión | Si no paras la rueda en este movimiento, el guardián recibirá 6 puntos de protección. | Stop the wheel on this move or the keeper will gain 6 protection. |
| Tras un impacto | El golpe causó 9 puntos de daño. La protección absorbió 6 y el guardián perdió 3 puntos de vida. | The hit dealt 9 damage. Protection absorbed 6 and the keeper lost 3 health. |
| Poder de tablero | Si confirmas el cambio, se formará una línea junto a la rueda y la detendrás. El ataque todavía depende de la tirada. | Confirming this change will make a match beside the wheel and stop it. The attack still depends on the roll. |

Sustituir números y sujeto por datos reales, con singular, plural y variantes del jefe. Si la protección solo sube de 2 a 6, explicar que pasa a 6. Mostrar el último texto únicamente ante una línea garantizada y un ataque con tirada. Nunca pronosticar una cascada aleatoria. Si no se produce contacto, explicar que la rueda seguirá girando.

- **Ulf** puede priorizar las espadas para acabar con el guardián antes del plazo. En la práctica mostrar una tirada fallida que aun así detenga la rueda. Conservar visible el estado de Temerario.
- **Hildur** puede usar su conversión a escudo si tiene la especialidad correspondiente. Preparar una casilla entre dos escudos junto a la rueda. La vista previa muestra el resultado y cancelar conserva el poder.
- **Theobald** puede usar una línea morada para cerrar la rueda y reunir maná. Distinguir la protección del rival del poder Escudo. Los tres proyectiles descuentan protección en orden. Escudo sigue mostrando si está activado y si hay maná suficiente.
- **Elowen** puede preparar una segunda combinación distinta junto a la cesta. El empujón no sustituye a la segunda combinación ni consume la marca de su presa. Mostrar en la práctica qué tipo de gema usó antes.

Conservar la ficha de poderes actual, su marco, sombras, botón en relieve y tipografía. En el tablero, cesta cuadrada con asa y rueda circular dentada. Señalar al dueño iluminando la placa al mantener pulsado. Mostrar las muescas y una cifra legible aunque no se distinga el color. En modo de movimiento reducido sustituir el giro por dos posiciones estáticas. No tapar la gema, la placa de PG, los estados de Escudo y Temerario ni la fila de botones. Con la ayuda abierta detener animaciones que adelanten la simulación. Al cerrar, consumir el toque y restaurar el estado previo de pausa.

## 5. Combate por niveles · Dos episodios completos

El juego actual ya genera niveles sin fin. Se sustituyen las composiciones de los niveles 51 a 70 en la siguiente entrada al nivel. Un jugador que iba por el 94 seguirá en el 94 y podrá volver al 51 directamente. Mostrar una vez «Han cambiado los niveles del 51 al 70. Conservas tus estrellas y puedes volver a jugarlos cuando quieras». Ofrecer «Ver el nivel 51» solo si está desbloqueado y «Seguir en mi nivel». Los niveles del 1 al 50 y desde el 71 conservan su generación actual.

### Episodio 6 · Las orillas / The Riverbanks

En todos hay una sola oleada. La columna de obstáculos indica lo que hay **al comenzar**. Los enemigos mantienen sus capacidades durante el combate. Los movimientos indicados son anteriores a cualquier mejora de la tienda.

| Nivel | Enemigos por orden | Forma | Movimientos | Obstáculos | Qué se aprende |
|---|---|---|---|---|---|
| 51 | porter, goblin | cuadro8 | 24 | Ninguno | Se puede recoger la cesta mientras se ataca. |
| 52 | porter, arana | esquinas | 24 | Ninguno | La cesta se queda en el suelo al mover las gemas. |
| 53 | keeper, goblin | cuadro8 | 25 | Ninguno | Se dispone de tres movimientos para parar la rueda. |
| 54 | keeper, chaman | pilares | 26 | Una escarcha | Un contacto lateral también sirve. |
| 55 | porter, keeper, goblin | puente | 28 | Ninguno | Se elige qué marca resolver primero. |
| 56 | porter, esqueleto | escudo | 26 | Una telaraña | Conviene elegir a quién atacar tras la reanimación. |
| 57 | keeper, trampero | esquinas | 25 | Una escarcha | Se puede vencer al dueño antes del plazo. |
| 58 | keeper, arana, goblin | hueco | 27 | Una telaraña | Hay que buscar contactos en el borde interior. |
| 59 | porter, keeper | cuadro8 | 27 | Ninguno | Se pueden resolver las dos marcas con un potenciador. |
| 60 | caballero_cripta, porter | escudo | 34 | Una escarcha | La cesta ayuda a retirar al acompañante del jefe. |

### Episodio 7 · El gran molino / The Great Mill

| Nivel | Enemigos por orden | Forma | Movimientos | Obstáculos | Qué se aprende |
|---|---|---|---|---|---|
| 61 | porter, goblin | esquinas | 25 | Ninguno | Se practica sin presión tras el jefe. |
| 62 | keeper, esqueleto | pilares | 27 | Ninguno | Hay que decidir a quién conceder otro turno. |
| 63 | porter, golem | cuadro8 | 29 | Ninguno | Se distingue la cesta de la coraza de dos capas. |
| 64 | keeper, chaman | cruz | 27 | Una escarcha | Se aprovecha el centro de la cruz. |
| 65 | keeper, porter, arana | puente | 29 | Ninguno | Se puede cerrar la rueda antes de que aparezcan redes. |
| 66 | porter, artificiero | escudo | 27 | Ninguno | Las bombas tienen prioridad sobre la cesta opcional. |
| 67 | keeper, golem | esquinas | 30 | Ninguno | Una misma línea puede tocar rueda y coraza. |
| 68 | keeper, porter, esqueleto | reloj | 30 | Una escarcha | Se reserva un poder para después de la reanimación. |
| 69 | keeper, porter | pilares | 28 | Ninguno | Se ensaya la segunda fase del jefe. |
| 70 | wheel | cuadro8 | 36 | Ninguno | Se supera el giro de la rueda y se vuelve al recorrido infinito. |

### Cómo construir las definiciones

Incluir una tabla con las veinte filas en scripts/sim/river_levels.gd. En CombatLevels.generate desviar solo el intervalo cerrado 51–70. Usar episode_index, tag, level_seed, difficulty, expected_hero_level y victory_xp_bonus actuales. Así los respiros son 51 y 61, las difíciles 55, 58, 65 y 68 y los jefes 60 y 70. Asignar river a 51–54, lock a 55–60 y mill a 61–70. Usar seis colores, cero bombas iniciales y bomb_fuse 3. Asignar 1 o 0 a init_frost e init_webs según la tabla. Generar los títulos del episodio con claves ES y EN.

Para empezar usar _scaled_enemy con multiplicador de PG 2,6 en respiro, 3,0 en normal, 3,1 en difícil y 2,3 para el jefe en primera posición. El acompañante del 60 usa 2,6. Sumar 2 a armadura, ataque y daño en los veinte niveles. Usar init_step de 0,32 en respiro, 0,35 en normal, 0,37 en difícil y 0,36 en jefe. Ajustar después de medir. **No aplicar además la fórmula infinita.** _spawn_wave aplica por su cuenta el factor de reintentos y en niveles reduce los PG a la mitad en Normal. Ejemplo sin ayudas para el 70, redondear 136 × 2,3 a 313 en la definición, y luego a 157 PG en Normal o 313 en Difícil. Validar estos valores contra el juego.

Conservar la función histórica de formas en una función privada que se llame a sí misma para calcular el nivel anterior. El selector público devuelve la forma editorial dentro del intervalo y la histórica fuera. Así la recursión antigua del 71 no toma la nueva forma del 70. En 0.9.20 se comprobó que el 50 usa reloj y el 71 esquinas. Las uniones con cuadro8 no repiten forma. Si se optimiza la recursión, comparar resultados antes y después por semilla. No añadir enemigos al conjunto aleatorio global.

### Opciones nuevas, gratuitas y reversibles

Al tocar una tarjeta nueva abrir una vista previa con los rivales y sus intenciones, la silueta, los movimientos base, los añadidos por botas, el total y la mejor puntuación. «Jugar» abre el encuentro normal. «Practicar» abre la misma semilla con los mismos atributos en una copia que se descarta al salir. «Volver» no cambia de nivel. La práctica se limita a niveles desbloqueados y no consume ni concede oro, PX, estrellas, fallos, logros, compras o desbloqueos. No abrir tienda ni avanzar automáticamente. Repetir y salir deben volver al nivel y héroe correctos. Aislar también las escrituras indirectas de subida de nivel y derrota.

Desde la vista previa se puede elegir una ayuda para ese intento. La elección predeterminada es «Sin preparación». Conservar las botas y demás compras en todos los casos. No introducir una moneda ni una pantalla obligatoria aparte.

| Opción | Explicación ES | English |
|---|---|---|
| Sin preparación | Empiezas con tus mejoras habituales. | You start with your usual upgrades. |
| Cuerda | Si aparece una rueda, tendrás un movimiento más para detenerla. No tendrás más movimientos para terminar el nivel. | You get one extra move to stop each wheel. Your total moves for the stage stay the same. |
| Merienda | Cuando recojas la primera cesta del nivel, recuperarás hasta 3 puntos de vida. Si ya tienes toda la vida, gastarás igualmente la merienda. | The first basket restores up to 3 health. It uses up your snack even at full health. |

Ocultar Cuerda si faltan keeper y wheel. Ocultar Merienda si faltan porter y wheel. En el 70 la cuerda da cuatro movimientos a **cada** rueda. La merienda funciona en la segunda fase. No mezclar con Pan de viaje. Reintentar conserva la opción y repone el uso. El siguiente nivel vuelve a «Sin preparación» y abre su previa, también tras salir de la tienda del 60. Poder cambiar la opción al volver a la ficha. Las ayudas mantienen las mismas estrellas. El presupuesto de movimientos de calc_stars solo incluye la tabla y las botas.

## 6. Integración sin pérdidas

- **Expedición.** En _raw_chapter, chapter_map, chapter_title y advance_chapter sustituir el tope de dos por una selección explícita. Usar «El río al revés» y «The Backward River». Solo se avanza desde una victoria con capítulo siguiente. Una segunda pulsación no puede reiniciar el mapa. Conservar héroe, salud, progresión, oro, mejoras, reliquias y especialidades. Limpiar solo ruta local, victoria y existencias de visita. Guardar la nueva partida de forma atómica antes de abrir intro_cap3. Si falla, conservar la copia anterior y permitir repetir.
- **Partidas antiguas.** Al cargar chapter=2 y victory=true ofrecer «Continuar hacia el río». No repetir la victoria de Morduk, cobrar premios ni iniciar una expedición nueva. Una partida en curso sigue en su nodo. No adivinar progreso perdido en una partida ya reiniciada. Una versión de guardado de un capítulo futuro debe conservarse intacta y mostrar un aviso. Los campos nuevos ausentes se interpretan como falsos.
- **Interfaz.** En scripts/poc/maqueta_combate.gd revisar conjuntamente el clic inferior del mapa y _refresh_map. Actualmente si no se cumple la condición del capítulo 1 el clic puede acabar en _reset_expedition. Separar «Nueva expedición» con confirmación que detalle lo que se perdería. Unificar las dos ramas que hoy eligen victoria_cap2. Mostrar el aviso de final de Historia solo en el 3. Revisar la selección de jefe, la música, el retrato, el texto de tienda, el resumen del evento y las ayudas del menú. Comprobar zonas táctiles y títulos de 148 píxeles en ambos idiomas.
- **Historia.** Conservar inicialmente la escala de capítulo 2, incluidos el multiplicador 1,20 y el aumento de ataque y daño que ya recibe chapter >= 2. Mantener el avance de iniciativa 0,33 o 0,37 en Turnos. Revisar la longitud de los combates por oleada. No sumar otra vez esos modificadores al declarar los enemigos. El último enemigo solo debe producir una liquidación de PX y oro.
- **Niveles.** Mantener progreso_niveles.json y su migración v4. No tocar unlocked_until, stars, fails, shop, heroes, shared_xp ni gold al actualizar. Usar record_victory para respetar la mejor puntuación. El aviso único de cambio y las lecciones vistas son preferencias opcionales. En práctica usar copia profunda y bloquear toda escritura aunque la ruta tenga valor por defecto.
- **Separación.** En _spawn_wave colocar las marcas en la rama de niveles antes de su retorno y en la rama de Historia tras preparar a los enemigos. Una única función debe cubrir ambas. Limpiar también al abandonar al título. En _start_procedural_level inicializar la preparación antes de crear marcas. El modo por niveles empieza por turnos en el código actual. Probar Reloj donde esté disponible sin forzar un cambio de modo.

## 7. Producción multimedia local

La [dirección artística y ficha de recursos](RECURSOS.md) concreta las viñetas, animaciones, iconos y efectos. Esta sección contiene instrucciones para la futura implementación. Los JSON adjuntos describen encargos pendientes. Se pueden abrir como texto. No existe aún arte aprobado. Las semillas permiten repetir el encargo con el mismo flujo y modelos, pero hay que conservar los originales de cada toma.

### Inventario y destino

| Recurso | Entrega | Criterio para escoger entre las tres variantes |
|---|---|---|
| c3_map | assets/fondos/mapa_cap3.png, 768 × 1344 | Superponer primero los nueve centros. Deben verse el embarcadero abajo y el molino arriba sin tapar la cabecera. Dibujar caminos, bifurcaciones y medallones en Godot. |
| c3_river, c3_lock, c3_mill | assets/fondos/arena_river.png, arena_lock.png y arena_mill.png, 1024 × 768 | El agua turquesa une los escenarios. Elegir suelo despejado y siluetas legibles tras el recorte real de la arena. |
| c3_porter | assets/personajes/porter y assets/ui/retrato_porter.png | La nutria baja con cesto y delantal debe distinguirse de perfil por el asa. Evitar que el cesto parezca el objetivo interactivo. |
| c3_keeper | assets/personajes/keeper y assets/ui/retrato_keeper.png | El castor alto de impermeable naranja debe leerse incluso sin color por la gorra y el hocico cuadrado. |
| c3_wheel | assets/personajes/wheel y assets/ui/retrato_wheel.png | El torso redondo del autómata de madera debe dejar ver la cabeza y ambos brazos. Mantener el eje de latón centrado. |
| c3_gate y c3_basket | assets/ui/river_gate.png y river_basket.png, RGBA de 256 × 256 | Recortar fondo y probar a 32 y 48 píxeles. La rueda tiene dientes y la cesta tiene asa. El aro de suelo, muescas, contador y brillo pertenecen a la interfaz. |
| c3_bread | assets/ui/river_bread.png, RGBA de 512 × 512 | El mismo pan debe poder crecer sobre la mesa sin recortes. Usar también en la ficha de Pan de viaje y Merienda. |

### Orden de trabajo para quien genere el material

**Antes de cada lote**, leer AGENTS.md y GDD §9. Comprobar espacio, sensores, acceso al NAS y que no hay otro proceso intensivo. Trabajar en serie en este PC. Nunca hacer coincidir ComfyUI o Stable Audio con Blender, rembg, Godot, ffmpeg o simulaciones. Usar ~/.local/bin/carga_segura para trabajo pesado de CPU y registrar_sensores.py en sesiones largas. Detener ComfyUI al terminar cada tanda completa. No descargar el modelo a mitad de una tanda.

**Lote A.** Ejecutar desde la raíz del proyecto solo cuando toque producir. La primera orden de generación contiene 33 diseños independientes de FLUX.2 klein. Para revisar estilo antes de generar los demás se puede pasar la opción --solo c3_porter_1. Para continuar, seleccionar por nombre los demás trabajos con --solo y evitar sobrescribir la prueba.

```bash
~/docker/ComfyUI/start.sh
python3 tools/arte/comfy.py docs/capitulo3/01_designs.json
~/docker/ComfyUI/stop.sh
```

Hacer una hoja de contacto por familia con nombre y semilla. Evaluar de 0 a 2 la silueta, afinidad con el juego, legibilidad en tamaño final y facilidad de animación o recorte. Seleccionar con al menos 7 de 8 y sin defectos anatómicos. Si ninguna pasa, variar una cosa y guardar con sufijo nuevo. No sustituir tomas. Para cada personaje copiar el frontal seleccionado a tools/arte/generado/c3_ID_selected.png reemplazando ID por porter, keeper o wheel. Registrar el origen. No usar otro personaje como referencia.

**Lote B.** Comprobar que existen los tres selected antes de arrancar. 02_models.json usa únicamente el frontal del propio personaje para la espalda y la malla. Para ahorrar regeneraciones, ejecutar primero los tres trabajos de espalda por nombre. Si cambia un frontal, invalidar su espalda y su malla. Revisar centrado, pose frontal en A, manos separadas y proporciones. La preparación cuadrada para Hunyuan3D corresponde a comfy.py.

```bash
~/docker/ComfyUI/start.sh
python3 tools/arte/comfy.py docs/capitulo3/02_models.json --solo c3_porter_back,c3_keeper_back,c3_wheel_back
python3 tools/arte/comfy.py docs/capitulo3/02_models.json --solo c3_porter_mesh,c3_keeper_mesh,c3_wheel_mesh
~/docker/ComfyUI/stop.sh
```

**Lote C.** Tras cerrar la GPU de generación, seguir esta plantilla de Blender por personaje. Crear primero su ficha tools/blender/personajes/ID.json midiendo las articulaciones en el frontal elegido. Usar la ficha del gólem como guía de formato. No copiar coordenadas. Configurar mirar a la izquierda, parpadeo si procede y poses sin objetos en las manos. Aplicar los pesos con escala ×10 y respetar el espacio POSE. Conservar el contorno de silueta del juego.

```bash
id=porter
base="tools/arte/generado/c3_${id}"
safe="$HOME/.local/bin/carga_segura"
"$safe" python3 tools/arte/mascara.py "${base}_selected.png"
"$safe" python3 tools/arte/mascara.py "${base}_back.png"
"$safe" blender -b -P tools/blender/preparar.py -- "${base}_mesh.glb" "${base}_selected.png" "${base}_back.png" "${base}_prep.blend" "${base}_views"
"$safe" blender -b -P tools/blender/esqueleto.py -- "${base}_prep.blend" "tools/blender/personajes/$id.json" "${base}_rig.blend" "${base}_frames"
"$safe" python3 tools/arte/empaquetar_sprites.py "${base}_frames" "assets/personajes/$id"
bash tools/arte/respaldar.sh
```

Inspeccionar las cuatro vistas antes de animar. Probar RR_SOLO=reposo en una carpeta temporal. Para el porteador hacer que ajuste el asa, para el guardián que plante los pies y para el autómata que incline el torso. Reutilizar los nombres y tiempos que lee scripts/mundo/combatiente.gd para reposo, parpadeo, ataque, golpe y victoria. En el giro del jefe animar un aro independiente sobre el eje, sin deformar la cara. Extraer retratos del render aprobado con encuadre y transparencia iguales a los del Caballero Óseo. Revisar que los pies no patinen, el arma de otros personajes no se superponga a los ojos y ningún gesto se recorte. Si falla la malla de rueda, separar el aro como pieza rígida en Blender y mantener el torso articulado.

### Sonido y música

**Lote D.** 03_music.json incluye dos tomas para el recorrido a 112 pulsos por minuto en sol mayor y dos para el jefe a 132 en re menor. ACE-Step 1.5 produce música instrumental. La primera combina flauta, laúd y cuerdas con un ritmo de agua. La del jefe cambia a percusión de madera, cuerda grave y respuestas de metal. Dejar la música del menú, el campamento y el jefe del nivel 60 como están. Usar el tema del río en los demás encuentros nuevos y el del autómata solo al aparecer wheel. Evitar reiniciar una pista que ya suena entre oleadas.

```bash
~/docker/ComfyUI/start.sh
python3 tools/audio/generar_musica.py docs/capitulo3/03_music.json tools/arte/generado/c3_audio
~/docker/ComfyUI/stop.sh
bash tools/arte/respaldar.sh
```

Verificar las cuatro salidas aunque el programa termine sin error. Elegir sin voces, saturación ni cortes. Con la GPU de generación parada, pasar la toma real, la ruta WAV y el tempo a tools/audio/hacer_bucle.py. Convertir con ffmpeg -c:a libvorbis -q:a 6 -ar 48000 a assets/audio/musica/river.ogg y wheel.ogg. Igualar el volumen percibido a la pista de batalla publicada. Escuchar tres vueltas completas en altavoz y auriculares. El giro de fase debe oírse por encima de la música sin ocultar el dado.

**Lote E.** Usar el [manifiesto de efectos 04_sfx.json](04_sfx.json) y adaptar sus entradas al formato de tools/audio/generar_sfx_historia.py para Stable Audio. No volver a generar los sonidos antiguos. Cada fila pide una toma seca sin voz, música, eco ni fondo continuo. Generar dos variantes con la semilla indicada y la misma más 100. Conservar las tomas completas y recortar solo copias.

| Nombre y semilla | Duración final | Prompt | Disparo |
|---|---|---|---|
| river_basket 34101 | 0,65 s | Small wicker creak followed by a playful splash | Una vez al recoger, incluso con cascadas. |
| river_stop 34102 | 0,45 s | A small wooden ratchet clicks shut, soft cork pop | Una vez al parar una rueda. |
| river_guard 34103 | 0,55 s | Hollow wooden panels locking together, low gentle knock | Al conceder protección. |
| river_break 34104 | 0,35 s | Dry light wooden snap with a short airy release | Solo cuando se agota la protección. |
| river_reverse 34105 | 1,15 s | Large mill wheel slows, creaks and catches in reverse | Una vez al cambiar la fase. |
| river_flow 34106 | 1,8 s | Short bright rush of river water settling into a trickle | Al recuperar la corriente en el final. |

Exportar WAV mono con el formato de los efectos actuales a assets/audio. En scripts/ui/sfx.gd respetar el volumen y silencio del grupo de efectos. Usar los sonidos de impacto existentes para los tres adversarios. No hace falta doblaje. Si coinciden varios sonidos, priorizar el cambio de fase y conservar el aviso visual de cada resultado.

**Archivo final de cada lote.** Guardar originales de imágenes, mallas, renders, audio y manifiesto de selección en tools/arte/generado. Ejecutar bash tools/arte/respaldar.sh y comprobar físicamente tamaño y hash de las tomas elegidas en ~/GusDatos/Codigo/GeeseBumps/RuneAndRoll/originales/arte/. El script puede devolver éxito aun si falta el NAS. No borrar originales. Versionar encargos, fichas, recursos optimizados y sus importaciones según las convenciones del repositorio. Registrar tamaño de la descarga antes y después.

## 8. Orden de ejecución para la IA que implemente

En cada tarea leer su apartado, trabajar solo sobre ese alcance y devolver el identificador de la tarea, archivos, comprobaciones, evidencias y cuestiones abiertas. Actualizar docs/PLAN.md. Seguir las normas del proyecto para commit, push y evidencias por Telegram. Si falla una prueba, conservar la semilla y resolver antes de marcar terminada la tarea. No publicar desde este encargo.

| Tarea y dependencia | Trabajo que se debe realizar | Prueba de salida |
|---|---|---|
| T00 · Inicio | Leer AGENTS.md, PLAN.md y este cuaderno. Tomar la versión de referencia, capturas de Pausa, mapa y ayuda, registros de pruebas y copias sintéticas de partidas. | Se pueden repetir las pruebas sin tocar user:// real. |
| T01 · T00 | Crear river_marks.gd y tests/test_river_marks.gd con marcas, contacto, plazo, protección, fase y copia de vista previa. | Resolver los ejemplos del apartado 9 sin nodos de Godot. |
| T02 · T01 | Declarar porter y keeper en reglas.gd. Montar la pelea 55 en una escena de prueba con arte provisional y conectarla al tablero real. | Se puede ganar cerrando la rueda o ignorándola. El registro explica ambos resultados. |
| T03 · T02 | Añadir ficha, miniatura animada, guía, traducciones y lectura del estado del enemigo. Actualizar la selección de jugadas de Auto. | Capturas en dos idiomas de cesta, rueda, último turno y absorción. |
| T04 · T03 | Implementar wheel y el cambio de fase. Asegurar la liquidación única de la oleada y limpiar todas las marcas. | Ganar con golpe letal, durante una cascada y en el último movimiento. |
| T05 · T04 | Ampliar Expedition, mapa, selector, escenas, guardado y victoria. Introducir los nueve nodos, reliquia, tiendas y suceso. | Recorrer las cuatro rutas desde una victoria guardada de Morduk. |
| T06 · T04 | Crear las veinte definiciones y comprobar límites del generador. Adaptar el test que enumera jefes permitidos y mantener sus comprobaciones anteriores. | Los niveles 50 y 71 coinciden con la referencia. Los veinte nuevos se pueden abrir en el entorno de prueba. |
| T07 · T06 | Implementar previa, opciones, práctica aislada, reintento, tienda y retorno al nivel infinito. | Se conservan las estrellas y ningún ensayo escribe en los guardados. |
| T08 · T05 y T07 | Integrar pruebas de partidas completas, comparar perfiles y ajustar valores con recursos provisionales. | Informe por héroe y especialidad con casos de derrota reproducibles. |
| T09 · T03 y T04 | Producir y seleccionar arte y sonido de los lotes A a E. Hacerlo en una franja sin otras cargas. | Hoja de selección, muestras de audio y originales verificados en el NAS. |
| T10 · T08 y T09 | Integrar recursos, música, efectos, guías, detalles de interfaz, créditos y localización. Eliminar recursos provisionales. | Comparativa visual con Pausa y capturas reales de los dos modos. |
| T11 · T10 | Repetir pruebas completas, medir rendimiento y auditar exportaciones de prueba. Documentar incidencias y actualizar guías. | Entregar un informe de aceptación y separar cualquier limitación pendiente. |

**Primer encargo listo para copiar.** «Trabaja en runeandroll. Lee las instrucciones del proyecto y docs/capitulo3/README.md. Realiza únicamente T00 y T01. Conserva los cambios ajenos. Escribe primero pruebas de las dos marcas, incluyendo el contacto en el último movimiento. No modifiques aún el menú ni generes multimedia. Al terminar, indica qué prueba reproduce cada regla y dónde queda el registro. La siguiente tarea será T02».

## 9. Pruebas que quedarán automatizadas

Usar un directorio temporal distinto para XDG_DATA_HOME. Los nombres de scripts nuevos que siguen son entregables futuros. El ejecutor actual tools/probar_juego.sh recoge tests/test_*.gd. Ejecutar la importación tras añadir recursos, python3 tools/textos.py y la batería completa con carga_segura. Revisar los registros en busca de errores incluso con salida cero. Para animaciones usar el procedimiento xvfb de AGENTS.md. Las pruebas deben poder repetirse sin colaboradores externos.

### Casos mínimos

| Archivo futuro o existente | Preparación y acción | Resultado exigido |
|---|---|---|
| test_river_marks.gd | Marca en (3,3). Probar centro, cuatro lados, cuatro diagonales, hueco interior y borde. | Solo centro y lados resuelven. Una cruz no duplica el efecto. |
| test_river_marks.gd | Dos jugadas sin contacto, una inválida y una cascada que toca en la tercera jugada. | La cuenta pasa de 3 a 2, a 1 y sigue en 1 tras el intento inválido. Al final desaparece sin protección. |
| test_river_marks.gd | Dejar expirar, recibir impactos de 2, 1 y 5. | La protección pasa de 6 a 4, a 3 y a 0. Solo se pierden 2 PG. |
| test_river_marks.gd | Recibir protección cuando aún quedan 2. Probar después una cesta y protección de 6. | Se restablece a 6. La cesta la consume y no resta PG. |
| test_river_combat.gd | Intercambiar la gema del aro, convertir sin combinar, cancelar, combinar dos especiales y barajar. | La marca queda en el suelo. Solo las eliminaciones reales la activan. El reloj no cambia en la vista previa. |
| test_river_combat.gd | La cesta mata al último enemigo durante una cascada. Abrir la oleada siguiente. | Una recompensa. El tablero nuevo queda sin movimientos pendientes ni daño heredado. |
| test_river_combat.gd | Bajar al jefe de 136 a 69, 68 y 60 PG. Repetir con muerte directa y máximo impar. | Solo una inversión si sigue vivo. Las dos marcas nuevas nacen con el plazo completo. |
| test_expedicion.gd | Cargar capítulos 1 y 2 a medias, victoria antigua del 2, capítulo 3 en cada bifurcación y victoria final. Repetir carga. | No hay reinicio, premios duplicados ni diálogos incorrectos. Rechazar índices inaccesibles sin modificar el estado. |
| test_chapter3.gd | Simular las cuatro rutas, fallo de barca con 2 PG, tienda sin oro, hoguera a máxima salud y cesta tras reintento. | Queda 1 PG en la barca. Cada beneficio se concede una vez. No aparece Pan de viaje en el atajo. |
| test_niveles.gd | Generar 1–100 dos veces en cada idioma. Comparar definiciones numéricas exteriores con 0.9.20 y las interiores con las tablas. | Misma semilla, forma, enemigos y datos salvo cambios expresos. El 60 y el 70 tienen su jefe exacto. |
| test_river_levels.gd | Cargar progreso hasta 94, tres estrellas en 60 y mejoras máximas. Repetir con peor resultado, comprar, salir y recargar. | Se conserva 94, la mejor puntuación y cada compra. Ganar 70 desde 70 abre 71. |
| test_river_levels.gd | Practicar victoria, derrota, subida de nivel y salida a mitad. Comparar archivos y diccionarios antes y después. | Igualdad de progreso y preferencias de partida. Ninguna tienda ni premio. |
| test_river_help.gd | Abrir la ayuda con tiempo, pausado y en automático. Alternar idiomas y volver. | Nadie actúa detrás. Las fichas corresponden al propietario real. Volver no consume la pulsación como intercambio. |
| test_river_help.gd | Repetir los cuatro ejemplos de héroes con sonido apagado y movimiento reducido. | La información se entiende en pantalla y los estados de poderes siguen visibles. |

### Balance que se pueda repetir

1. Ampliar tools/comparar_heroes.gd, tools/calibrar_niveles.gd y tools/simular_historia.gd o crear un ejecutor común. Antes de confiar en una simulación rápida, reproducir 10 secuencias de acciones en la escena real y comparar PG, maná, protección, contactos, tiradas, ganador y movimientos. Si divergen, corregir el simulador y descartar esa tanda.
2. En Historia guardar perfiles realistas al vencer a Morduk por las dos ramas, con y sin compras. No asignar automáticamente nivel 8. En niveles usar primero el rango previsto de 7 en 51–57 y 8 desde 58, luego repetir con un héroe un nivel por debajo y tienda vacía. Probar también el límite de mejoras. Separar las dos especialidades de cada héroe.
3. En cada cambio probar los nodos 0, 4 y 8 y los niveles 51, 55, 60, 65 y 70 con diez secuencias por especialidad. En la revisión completa cubrir las cuatro rutas y los veinte niveles, primero en Normal sin preparación ni reintentos. Comparar también Difícil, Cuerda, Merienda y los reintentos 1, 2 y 3 por separado. Mantener la semilla oficial de cada nivel. Variar las decisiones legales del bot con un generador independiente, sin cambiar las tiradas del juego. Si salen repeticiones idénticas, informar del número de secuencias distintas.
4. Usar perfiles que prioricen ataque, supervivencia y contacto con ruedas a punto de expirar. Desempatar con semillas 1000–1099 para ajuste y 9000–9099 para validación. No permitir que el bot vea gemas futuras. Registrar en CSV revisión, modo, ruta o nivel, héroe, especialidad, dificultad, compras, opción, semilla, perfil, intentos, victoria, causa de derrota, PG finales, movimientos, contactos, absorción, poderes y duración. Adjuntar la lista de acciones del peor caso por héroe.
5. Objetivos iniciales para el bot equilibrado en Normal al primer intento, sin ayuda. Buscar 80–95 % en respiros, 60–80 % en normales, 45–65 % en difíciles y 40–60 % en jefes. En Historia medir cada nodo por separado y la ruta completa con reintentos. Procurar al menos 90 % de finalización con hasta tres reintentos por nodo y una diferencia entre héroes de hasta 12 puntos porcentuales en el agregado comparable. Publicar recuentos e intervalos de confianza junto a cada porcentaje. Un bot no representa la experiencia de una persona.
6. Si predominan derrotas por movimientos con vida alta, probar dos movimientos más. Si predominan muertes antes de la primera rueda, bajar 0,02 la iniciativa. Si un enemigo prolonga la batalla sin peligro, reducir sus PG un 5 %. Si una rama queda rezagada, revisar primero cómo la utiliza el bot. Cambiar una sola variable, repetir las mismas secuencias y conservar la comparación. Revisar niveles 30 y 50 aparte para distinguir un problema heredado de uno nuevo.

### Revisión final de presentación

Guardar evidencias en docs/evidencias/capitulo3/ con modo, idioma, escena y resolución. Capturar mapa, ambas rutas, la rueda con 1 movimiento, la cesta, la protección, la segunda fase, la viñeta final, la previa del 70, la práctica y el regreso al 71. Revisar 720 × 1280, web 480 × 854 y pantalla alta 720 × 1600. Comparar con Pausa y Escudo. Comprobar recortes, contraste sin color, controles táctiles, mando o teclado donde existan, silencio, pausa, regreso desde segundo plano y guardado al cerrar.

Antes de proponer una versión, probar Android, web y escritorio. Registrar tiempo de carga, memoria, tamaño y fluidez en la transición más cargada frente a 0.9.20 en el mismo equipo. Investigar aumentos de más de 10 % y cualquier bloqueo. Auditar cero permisos solicitados en APK y AAB. Actualizar GDD, INTERFAZ, AYUDAS_Y_PRUEBAS, BALANCEO_NIVELES y las notas de versión con lo que se haya comprobado. Dejar las fichas de tienda como borrador hasta la orden de publicar.

**Criterio de entrega.** Desde una partida antigua se llega al río, se entienden las dos marcas sin leer el manual, se puede ganar con los cuatro héroes y se regresa al mapa sin perder nada. Desde Combate por niveles se puede aprender lo mismo sin abrir Historia. El informe final distingue las pruebas ejecutadas, los resultados y lo que quede sin verificar.
