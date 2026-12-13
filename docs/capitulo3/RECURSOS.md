# Dirección artística y recursos · El río al revés

Este documento fija cómo se ve y se oye cada elemento nuevo. El [cuaderno de campaña](README.md) contiene el guion bilingüe, las reglas y la posición de cada nodo. Las denominaciones de enemigos son provisionales.

## El viaje se reconoce por el agua

| Lugar | Primer término | Fondo | Luz y movimiento |
|---|---|---|---|
| Embarcadero y aserradero | Tablones claros. Sacos y cañas en los extremos. | Orilla verde, canal ancho y tejado rojo pequeño. | Mañana cálida. Espuma estrecha que sube hacia el molino. |
| Esclusa y dos cauces | Plataforma oscura con borde de piedra. Despejar toda la línea de los pies. | Muros de piedra, dos salidas de agua y mecanismo de latón a la derecha. | Sombra lila. Reflejos turquesa confinados al agua. |
| Dique y gran rueda | Suelo seco de madera. Un saco roto contra la pared. | Gran rueda elevada y ventanas en el lado contrario. | Rayos cálidos. El giro invertido se entiende por el desplazamiento de la espuma y los cangilones. |
| Posada | La misma mesa para abrir y cerrar el capítulo. | Fondo publicado de la posada. | Misma luz y encuadre. El tamaño del pan cuenta el desenlace. |

Paleta de referencia en sRGB. Madera iluminada #CA9454, latón #D6AD63, agua #458F8D y sombra #48405C. Reservar el marfil #FFF0CE para texto, contadores y contornos activos. Revisar la composición con los combatientes y paneles superpuestos. Mantener personajes, marcador y agua en capas independientes. Entregar el agua en movimiento como efecto de Godot sobre la arena fija. Bastan dos líneas de espuma recortadas por una máscara local del canal. La versión estática muestra la dirección con la forma de la espuma.

### Mapa y viñetas

El mapa de 768 × 1344 debe permitir seguir el río con el dedo. Embarcadero ancho abajo, barca a la izquierda y troncos cortados a la derecha. Ambas ramas llegan al estrechamiento de la esclusa. Más arriba, distinguir toldo y hoguera por su silueta. El dique parece un muro bajo con un paso central. La gran rueda y el tejado rojo coronan el recorrido. Los nueve puntos, sus títulos y las líneas activas se dibujan en Godot con las coordenadas del cuaderno. Reutilizar medallones, retratos, botones y estado de ruta del mapa actual.

Para las viñetas se reutilizan los retratos publicados de Cosme, Zarza, Ortiga y los cuatro héroes. El pan es un recorte independiente con transparencia. Usar el centro de la mesa como ancla. En apertura ocupa aproximadamente un décimo del ancho de la viñeta. Al final ocupa un tercio y se mantiene por debajo de las caras y del cuadro de diálogo. Usar una sombra ovalada suave y conservar ambos tamaños en movimiento reducido.

## Hoja de modelo y animación

| Personaje | Volumen y materiales | Pose de lectura | Acción y contacto |
|---|---|---|---|
| Porteador | Nutria baja, hocico crema, delantal verde azulado, mochila de mimbre. Asa separada visualmente de las orejas. | Rodillas blandas, codos bajos. Una mano sube al asa en reposo. | Da un paso corto, se inclina y empuja con el hombro. Contacto en la inclinación máxima. |
| Guardián | Castor alto, hocico rectangular, gorra azul, impermeable naranja mate y dos botones de latón. | Pies separados y codos pegados. Perfil cuadrado. | Se afirma y golpea con el antebrazo. Al ganar protección planta ambos pies y se oye cerrar madera. |
| Autómata | Cabeza cuadrada por encima del torso, eje visible, aro de paletas y pies anchos. Ojos azules. | Cabeza quieta, dos paletas visibles desde la vista de combate. | Inclina el torso y golpea con una mano. En fase dos el aro frena, se queda quieto un instante y arranca al revés. |

Para cada modelo entregar frontal aprobado, trasera correspondiente, GLB, hoja con articulaciones, archivo de Blender con malla preparada, archivo con rig, retrato y secuencias transparentes. Mantener pivote de pies constante y caja de recorte común. Probar primero frente, espalda, perfil y tres cuartos. Usar las poses y carpetas que carga el juego. Como referencia de dirección, ataque de 0,65 s con contacto hacia 0,35 s y recuperación clara. La reacción al golpe debe leerse en unos 0,25 s. Para la inversión reservar 0,8 s y un fotograma que se pueda sostener al pausar. Hacer el giro en una pieza independiente. Reutilizar el rig para las dos fases y la misma silueta para el retrato.

## Recursos de tablero e interfaz

| Pieza | Diseño y comportamiento | Origen |
|---|---|---|
| Cesta | Asa arqueada, base cuadrada y un saco visible. Al recogerla se eleva ligeramente y desaparece. El agua señala al dueño. | Recorte RGBA y animación breve en Godot. |
| Rueda | Cuatro radios anchos, dientes gruesos y huecos amplios. Al pararla, se inmoviliza y se apaga el aro. | Recorte RGBA y rotación en Godot. |
| Cuerda | Lazo con dos cabos, silueta abierta. Usar junto al nombre de la preparación. | Recorte RGBA de 256 × 256 en assets/ui/river_rope.png. Elegir entre las tres variantes c3_rope. |
| Merienda y Pan de viaje | Mismo pan de la viñeta. Identificar cada opción mediante su título y explicación. | Recorte RGBA compartido. |
| Protección enemiga | Placa trapezoidal de madera con cifra de 1 a 6 y etiqueta al consultar. Animar un cierre al ganar protección y una grieta al agotarla. | Placa y texto con el tema del juego. |
| Aviso de fase | Resaltar el retrato del autómata y mostrar «La rueda ha cambiado de sentido». | Retrato, borde y panel publicados. |
| Iconos de mapa | Combate, tienda, hoguera, suceso y jefe. Aplicar los mismos medallones que ya se usan. | Recursos publicados. |
| Práctica y previa | Tutorial con las gemas reales, simulación corta al pulsar y resumen estático. Marcos, botones y espaciado de las fichas de poderes. | Componentes publicados y composiciones en Godot. |

El marcador vive en el suelo de la casilla. Mantener el centro libre para reconocer la gema y dibujar el contador en el borde inferior derecho. La cifra se conserva estática a lo largo de toda una cascada. El contacto prometido se resalta con contorno y forma, también al desactivar el movimiento. Mostrar en la placa del enemigo la protección que realmente queda. Revisar a 32 y 48 píxeles y con el juego a 480 × 854.

```text
┌──────────────────────────────────────┐
│ Guardián del canal          27/40 PG  │
│ La rueda sigue girando.               │
│                                      │
│     ◇       ◇       ◇                │
│     ◇      [◇]      ◇                │
│             ⚙ 1                      │
│                                      │
│ Si no paras la rueda en este          │
│ movimiento, el guardián recibirá      │
│ 6 puntos de protección.              │
│                                      │
│    Ver la jugada     Seguir jugando   │
└──────────────────────────────────────┘
```

La cifra pertenece a la casilla y el aviso describe su consecuencia. La ayuda abre una copia del tablero, señala una jugada legal y mantiene la última imagen hasta cerrar. «Práctica del nivel» comparte el marco y muestra una etiqueta persistente de práctica mientras se juega.

## Sonido

Usar [los encargos de música](03_music.json) y [los encargos de efectos](04_sfx.json). Cada entrada de efectos especifica el texto para Stable Audio, dos semillas, duración de generación, duración de recorte y destino. El archivo de efectos es un manifiesto de producción. Adaptar sus entradas al formato de tuplas del generador local de Historia para ejecutar el lote. Mantener el sonido de dados, golpes, botones y compra publicado. La inversión de la rueda tiene prioridad sobre los efectos de contacto. Si se apaga el audio, las cifras, la placa y la dirección de la rueda explican los mismos cambios.

## Entrega para integración

Organizar los originales por familia bajo tools/arte/generado y respaldarlos según el cuaderno. Registrar en el manifiesto de selección nombre lógico, toma, semilla, modelo, ruta original y ruta de exportación. Entregar una hoja de contacto del mapa con nodos, tres arenas con combatientes, tres siluetas a tamaño real, dos estados de la rueda, un marcador junto a una gema y las dos viñetas del pan. Incluir una grabación breve de cada efecto y una vuelta completa de cada pista. Verificar los recortes, la transparencia, los pivotes, el contraste y que el audio entra cuando se muestra el resultado. Revisar ambas lenguas con el texto final de la campaña.

La [ficha de tomas locales](TOMAS_LOCALES.md) indica qué frontales, traseras y mallas corresponden a la selección final.
