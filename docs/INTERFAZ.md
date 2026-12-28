# Rune & Roll — Interfaz, efectos y colocación del combate

> Estudio del 02-12-2026, tras la prueba de concepto P0. Encargo del usuario: «Habrá que ver cómo hacer
> un interfaz muy atractivo con muchas animaciones y efectos como en Dulce Voltaje, y estudiar cómo ubicar
> los elementos del combate para que encajen cuando haya enemigos».
>
> Referencia: Dulce Voltaje (`DULCE_VOLTAJE.md` §8–9), traducido de pixel
> art a alta resolución.

---

## 1. Principios

1. **Lo que pasa arriba se ve llegar abajo.** Cada grupo de gemas que se limpia suelta **motas** de su color
   que vuelan al sitio de la arena donde actúan: las Espadas al arma del héroe, las Pociones a su barra de
   vida, los Escudos a su escudo, el Maná a la franja de runas, el Oro al contador y las Estrellas a la
   experiencia. Es la costura entre las dos mitades: sin ella parecen dos juegos pegados.
2. **Una acción, una tirada, un golpe.** Cada acción enseña su dado y su fórmula y acaba en un efecto sobre
   alguien: número que salta, destello, retroceso. Nunca queda una tirada sin consecuencia visible.
3. **El tablero nunca espera a la arena.** Las animaciones de la arena corren a la vez que el tablero se
   asienta. Solo el reloj de iniciativa se para mientras el tablero se mueve (GDD §5.2).
4. **Vida en reposo en todo**: gemas con brillo, personajes con su ciclo de reposo y parpadeo, barras que
   laten al acercarse a su fin, un fondo con algo que se mueve (hojas, luz).
5. **Legible a un vistazo**: Lo que va a pasar (intenciones), lo que acaba de pasar (registro y números) y
   lo que puedo hacer (runas que brillan) se leen sin pararse.
6. **Interruptor de destellos** en la pausa, como en Dulce Voltaje: sin sacudidas, sin destellos de pantalla y
   con el brillo al mínimo.

## 2. La pantalla, de arriba abajo

Base lógica de 720 px de ancho. El alto va de 1280 (16:9) a unos 1600 (20:9): **todo lo que sobra se lo
queda la arena**, que es la que necesita sitio cuando hay grupos.

| Franja | Alto | Contenido |
|---|---|---|
| **Cabecera del héroe** | 96 | Retrato redondo (80 px) con el borde de su color. Barra de PG con corazón y cifra, y una «barra fantasma» que baja con retraso al recibir daño. Cristales de maná (10, o 12 en Theobald). Oro. Botón de pausa |
| **Tablero** | 656 | 8×8 casillas de 80 px dentro de un marco tallado de 8 px. Fondo de casillas en ajedrez, translúcido sobre el fondo del lugar |
| **Franja de runas** | 84 | Hasta 4 runas de 150×68. Apagadas en gris piedra; al poder pagarse, se encienden con su color y un brillo que recorre su borde. Coste en cristales debajo |
| **Arena** | el resto (444 a ~764) | El fondo del lugar en dos capas (lejana y suelo) con un leve paralaje al sacudirse. Héroe a la izquierda y enemigos a la derecha. Dados y fórmula en el centro |

La **cinta del registro** (la última tirada en una línea) va pegada al borde superior de la arena, sobre el
fondo, con la letra pequeña y un fondo de pergamino al 85 %.

## 3. La arena con enemigos

### 3.1 Escala y suelo

- La **línea de suelo** está a `arena_bottom - 48`. Todo combatiente apoya los pies en ella o en su fila.
- La **escala de los personajes** depende del alto de la arena: el héroe mide el 62 % del alto (≈ 275 px en
  16:9, ≈ 470 px en 20:9). Los sprites se renderizan a 900 px, así que solo se reducen.
- Los enemigos comunes miden entre el 45 % y el 60 % del alto del héroe (un goblin ≈ 55 %); un ogro, el
  90 %; un jefe, del 110 al 130 %, y puede salirse por arriba de la arena (la cabeza tapa la franja de
  runas: es un jefe).

### 3.2 Huecos fijos

Los enemigos ocupan **huecos fijos** según cuántos hay. Así nada se solapa y cada barra tiene su sitio. Las
coordenadas son en fracciones del ancho (x) y de profundidad (y: 0 es la fila delantera, sobre la línea de
suelo; 1 la de atrás, 70 px más arriba y al 88 % de escala, dibujada detrás).

| Enemigos | Huecos (x, fila) |
|---|---|
| 1 | (0,70, 0) |
| 2 | (0,62, 0) · (0,86, 1) |
| 3 | (0,58, 0) · (0,84, 0) · (0,72, 1) |
| 4 | (0,57, 0) · (0,83, 0) · (0,68, 1) · (0,93, 1) |
| Jefe | (0,74, 0) a escala de jefe; sus esbirros, en (0,55, 1) y (0,93, 1) |

```
 16:9 (arena de 444 px) con 3 goblins                 20:9 (arena de 764 px) con jefe y 2 esbirros
┌──────────────────────────────────────┐            ┌──────────────────────────────────────┐
│ «Espada: d20 (14) + 5 = 19 → impacto»│            │ «Morduk: d20 (17) + 6 = 23 → impacto» │
│                 [♥▓▓░ ⏳▓▓▓░] (atrás) │            │      [esbirro]            [esbirro]  │
│  ULF          ┌──┐ goblin C           │            │         ▲            ████████████    │
│  ║            │20│                    │            │  ULF     ▲          ███ MORDUK ███   │
│  ║   ⚔        └──┘ [♥▓▓▓ ⏳▓░]  [♥▓▓ ⏳▓▓▓]│        │  ║                 ██████████████   │
│  ║╲                goblin A    goblin B│           │  ║       ┌──┐      ██████████████   │
│ ═╩═════════════════════════════════════│           │ ═╩═══════│20│═════════════════════  │
└──────────────────────────────────────┘            └──────────────────────────────────────┘
```

### 3.2b Resultado del estudio (03-12-2026)

Capturas de 1 a 4 goblins en 720×1280 y 720×1600 (`--enemigos=N`, `--resolution 720x<alto>`):

- En 16:9 las plaquitas de la fila de atrás quedaban bajo la cinta del registro, y la del cuarto enemigo se cortaba
  en el borde. Ahora una **pasada de colocación** (`_layout_plates`) las pone sobre la cabeza, pero dentro de la
  pantalla, por debajo de la cinta y sin pisarse: sube como mucho dos escalones y luego se aparta a un lado. Las
  plaquitas ya no siguen el balanceo del reposo: quietas se leen mejor.
- En 20:9 el héroe al 62 % de la arena medía 457 px y la llenaba: **tope de 380 px**.
- Huecos de 4 enemigos ajustados a (0,56, 0) · (0,81, 0) · (0,68, 1) · (0,91, 1).

### 3.3 Lo que lleva cada enemigo

Encima de la cabeza, en una **plaquita** de 150×44 que sigue al sprite (con su balanceo de reposo):

- **Barra de PG** (rojo vino, con barra fantasma) y la cifra pequeña.
- **Anillo de iniciativa** alrededor del icono de intención (40 px): se llena en un asalto. Al 75 % empieza
  a latir; al 100 %, el icono salta y el enemigo actúa. El anillo es mejor que una barra porque ocupa poco
  y se lee como un reloj.
- **Icono de intención**: espada (ataque), copo (Escarcha), telaraña, bomba, calavera (podredumbre)… Al
  tocarlo, un globo con la frase.
- El **objetivo** fijado lleva un chevrón dorado que sube y baja sobre la plaquita, y un contorno dorado en
  vez de negro (el mismo shader con otro color).

### 3.4 Dados

- Los dados ruedan **entre el héroe y su objetivo**, a media altura de la arena. Si hay varias tiradas a la
  vez, en fila, con 12 px entre ellos.
- **La cifra va en la cara de arriba** (textura de números en el d20 3D, la cara que queda hacia la cámara).
  Mientras no esté, una cifra grande con contorno sobre el dado.
- La **fórmula** sale en la cinta del registro y, abreviada, bajo el dado («+5 = 19»).
- **Ventaja**: dos dados; el que no cuenta se apaga y se tacha. **20 natural**: el dado se vuelve dorado,
  rayos y un acorde. **1 natural**: se agrieta y suelta una nubecilla.

## 4. Catálogo de efectos

### 4.1 Tablero (de Dulce Voltaje, a 80 px)

| Momento | Efecto | Tiempo |
|---|---|---|
| Reposo | Cada gema late (halo aditivo al 30–50 %, desfasado); cada 4–7 s una al azar hace un barrido de brillo | — |
| Selección | La gema sube 6 px y rebota; halo blanco | 0,1 s |
| Cambio | Interpolación con salida suave; si no vale, ida y vuelta con un «tic» | 0,14 / 0,24 s |
| Limpiar | Destello blanco, la gema se rompe en 4 fragmentos que caen con gravedad, y suelta **motas** de su color | 0,18 s |
| Motas | De 6 a 10 por gema, vuelan en curva (Bézier con un punto de control al azar) hacia su destino de la arena; al llegar, un chispazo y el efecto de la acción | 0,35–0,55 s |
| Caer | Gravedad, con estirar y aplastar (escala 0,9×1,1 al caer, 1,15×0,85 al tocar) | física |
| Potenciador | Las piezas del grupo resbalan al origen y nace con un anillo de luz | 0,12 s |
| Filo | Haz aditivo que barre la fila o la columna | 0,3 s |
| Estallido | Onda circular y sacudida de 6 px | 0,25 s |
| Halcón | Un halcón de luz vuela en arco a su objetivo, dejando plumas | 0,55 s |
| Dado del Destino | Rueda como un d20 dorado, sale un 20, rayos a todas las gemas de su tipo | 0,6 s |
| Cascada | Exclamación por oleada: 3 «¡Bien!», 5 «¡Brutal!», 7 «¡Imparable!», 10 «¡Legendario!» | 0,9 s |

### 4.2 Arena

| Momento | Efecto |
|---|---|
| Ataque del héroe | Animación de ataque. En el fotograma del impacto: **pausa de impacto** de 60 ms (100 ms si es crítico), arco de tajo aditivo sobre el objetivo, chispas, el objetivo en blanco 2 fotogramas, retrocede 12 px y vuelve; número de daño que salta en arco |
| Crítico | Número dorado y más grande con «¡Crítico!», sacudida de 8 px, destello de pantalla al 20 %, la cámara se acerca un 4 % durante 0,2 s |
| Fallo | El objetivo se aparta (esquiva de 20 px) y sale «falla» en gris |
| Guardia | Burbuja de escudo azul alrededor del héroe con sus cargas (pepitas); al parar un golpe, se agrieta y suena a cristal |
| Cura | Motas verdes que suben por el héroe; la barra de PG se llena con brillo; número verde |
| Daño recibido | Animación de golpe, viñeta roja breve en los bordes, sacudida de 5 px, barra de PG con su fantasma |
| Enemigo actúa | Su anillo salta, el enemigo hace su ataque (o lanza su trampa, con un proyectil que vuela al tablero) y la tirada sale junto a él |
| Trampa en el tablero | Proyectil del enemigo al tablero; las gemas afectadas se congelan, se enredan o se pudren con su efecto |
| Enemigo cae | Destello, cae hacia atrás en 3 fotogramas, se disuelve en motas que dan PX y oro a sus contadores; la plaquita se apaga |
| A 0 PG | La arena se desatura, viñeta oscura, tres pepitas de salvación contra muerte bajo el héroe que se llenan de verde o de rojo |
| Victoria | Confeti, el héroe celebra, el botín vuela a los contadores |

### 4.3 Pantalla entera

- **Brillo propio** (como `brillo.gdshader` de Dulce Voltaje, pero suave): umbral 0,75, suma ×0,35. Solo
  realza gemas, magia y destellos, no la ropa del héroe.
- **Viñeta** suave siempre; roja al recibir daño; oscura a 0 PG.
- **Sacudida** de la arena, no del tablero (el dedo no puede perder la gema): 3–8 px según el golpe. El fondo
  se mueve la mitad (paralaje).
- **Gradación por lugar**: Musgoviejo, verdes cálidos; Pedernal, ocres; Ciénaga, verde agua; Cripta,
  violetas; Peñasco, rojos.

## 5. Rendimiento

- Las gemas, los efectos y los iconos, en **un atlas**; los personajes, en un atlas por personaje y animación
  (fotogramas recortados a su caja común: `tools/arte/empaquetar_sprites.py`).
- **Reserva fija** de 300 partículas reutilizadas; las motas son partículas.
- Objetivo: 60 FPS en cualquier móvil. La arena con 4 enemigos y el tablero en cascada, a menos de 6 ms
  por fotograma de script.

## 6. Estado

| Pieza | Estado |
|---|---|
| Héroe animado con contorno por shader | Hecho (P0) |
| d20 3D | Hecho, sin números en las caras |
| Gemas | Hechas por el pipeline (render como Ulf), con barrido de brillo |
| Fondo de la arena | Musgoviejo, de ComfyUI |
| Enemigos | Goblin hecho (cinco animaciones con muerte); huecos probados de 1 a 4 en 16:9 y 20:9 |
| Motas, impactos, números, sacudida, brillo | Hechos en la maqueta (`scripts/ui/fx.gd`, `shaders/brillo_pantalla.gdshader`) |

## Portada y tablero de Casual

Casual se abre desde la portada. Cosme presenta Casual, Tutorial, Historia y Combate por niveles al aparecer por primera vez la guía de este menú. El botón «?» junto al selector de idioma la vuelve a mostrar. Desde Casual se puede consultar el mapa de episodios y reanudar el tablero guardado. La cabecera indica movimientos, puntos y progreso de los objetivos. El tablero acepta toques y deslizamientos, y mantener pulsada una pieza muestra su descripción.

La tarjeta de Cosme conserva los iconos de los botones que destaca. Casual usa la ilustración de la Posada del Musgoviejo como fondo, con una capa oscura para mantener el contraste del tablero y los controles.

El tablero de Casual utiliza el mismo marco de madera, base oscura y damero suave que el combate. El marco se ajusta al tamaño de la forma de cada nivel.

El nivel, el estado de la partida, los objetivos, las herramientas y los consejos de Casual se apoyan en paneles oscuros con un borde dorado. El mapa usa ese mismo acabado en sus cabeceras.

La barra de Casual toma la tablilla y los botones de ayuda y pausa de Combate. Menú abre el mapa. Pausa conserva el diseño del combate y permite reanudar, ajustar sonido, animación y destellos, cambiar idioma, reiniciar el intento o regresar al mapa o la portada.

Cinco toques seguidos sobre el título «Pausa» abren los trucos. El panel reúne las quince opciones de Dulce Voltaje. Las vistas previas no cambian la partida y los trucos que modifican el progreso se guardan en la partida de Casual.

### Revisión completa de Casual

La bienvenida de Cosme reutiliza la viñeta de Historia y destaca copias de las tarjetas reales de portada. La guía rápida comparte los componentes de fila con Combate. Mantener pulsada una pieza muestra una ficha junto al tablero. El mapa toma las tarjetas de niveles, estrellas y controles de episodio de Combate por niveles. La pantalla de juego conserva la tablilla, el marco de madera y los paneles del juego. La guía marca con una flecha el intercambio y las herramientas usan el acabado de los botones de runa. La entrada, las mecánicas nuevas, la confirmación de reinicio y los resultados usan paneles propios del juego.

La forma identificada internamente como `corazon` se gira 90° para los niveles nuevos y los reintentos. Los intentos guardados conservan su máscara anterior al reanudar. Las pruebas de generación comprueban la forma activa y el comparador con Notrunner restaura la geometría original solo dentro de su proceso para comprobar las reglas heredadas.

Las pruebas visuales cubren la portada, los cinco pasos de Cosme, el mapa, el tablero inicial, dos configuraciones avanzadas, las ayudas, la pausa, el reinicio, los trucos y ambos resultados. El recorrido se reproduce con `tools/capturar_interfaz_casual.gd`, `-- --portada=1` y la variable `CASUAL_CAPTURAS` apuntando a la carpeta de salida. Usar un perfil temporal para que la prueba empiece desde cero.

El mapa de Casual muestra la Posada detrás de las tarjetas. Comparte la tablilla de la cabecera de partida y agrupa la navegación por episodios y el acceso a la partida guardada. El HUD sitúa los movimientos a la izquierda y muestra cada objetivo con icono, nombre y cantidad pendiente. Las baldosas pendientes usan su textura y las dobles añaden un borde fino de latón. Al completar una baldosa se reproduce un destello dorado si los destellos están activados.

### Reflejos de suelo

La esclusa y el Bastión de Morduk usan un reflejo vertical de la animación actual de cada combatiente. Queda anclado a los pies y se desvanece con la distancia. El agua muestra un reflejo más comprimido. El suelo pulido del Bastión lo alarga ligeramente. Los demás escenarios conservan su sombra habitual.

El reflejo toma el borde inferior de cada fotograma cerca de los pies. Cada pie se refleja desde su propia altura en perspectiva. La esclusa desplaza horizontalmente el reflejo con dos ondas suaves, cuya intensidad aumenta al alejarse del contacto. En el Bastión el reflejo permanece quieto respecto al personaje.

El perfil de contacto se interpola entre las suelas y se suaviza antes de dibujar el reflejo. Los bordes interiores del tobillo quedan fuera del cálculo de altura para evitar franjas verticales en el agua.

### Menú de Trucos

Pulsa cinco veces el título de Pausa para abrir Trucos. La confirmación de cada acción queda a la vista en la parte superior. Desplaza la lista para encontrar recursos de combate, saltos de nivel y accesos a los cuatro capítulos. Puedes encadenar varias acciones y cerrar cuando termines. Al abrir otro capítulo se conserva la posición de la ruta anterior y se comparte el progreso del héroe. Los saltos en Combate por niveles amplían el desbloqueo existente.

### Lectura de Espinas y los elementos del río

Espinas muestra en su botón la gema de la primera combinación. Cuando la secuencia se completa, un aviso reúne los poderes utilizados y cada flecha señala al rival que recibe el impacto. Doble y Lluvia tienen el borde resaltado mientras esperan la secuencia. La cesta señala al rival que dejó la marca y la compuerta indica si se detuvo o a quién concedió protección. La guía rápida explica qué conviene hacer con cada marca.

El primer contacto con una gema escarchada rompe el hielo. La gema queda en el tablero y se puede activar en otra jugada. Las demás gemas de la combinación siguen teniendo su efecto.

La cinta del combate ajusta los mensajes a dos líneas dentro de su marco. Si el mensaje es más largo, el registro desplazable conserva el texto completo. Los avisos que aparecen sobre el combate también se ajustan al ancho disponible.

### Poderes con requisitos

Presa añade una placa verde al enemigo marcado y muestra las jugadas que quedan. El contador baja una vez por jugada válida y se retira si el enemigo cae. Mientras queda activa, la marca no se puede repetir. Los poderes dependientes de Presa salen atenuados hasta que existe una presa y pierden su preparación al acabar la marca.

Castigo, Luz y Aura solar esperan a que un ataque enemigo consuma una carga de Guardia. Los poderes preparados se distinguen con un borde verde. Otros avisos indican el uso agotado en la oleada o la necesidad de hacer otra jugada. Consultar el poder muestra el requisito completo.

Doble, Bálsamo y Lluvia piden además que Espinas esté preparada. Si falta ese paso, sus botones se atenúan y muestran «Falta Espinas». Se pueden preparar entre la primera y la segunda combinación.

Activar Espinas renueva a tres jugadas la marca del mismo enemigo. Si la primera combinación llega en la última jugada de Presa, la secuencia puede prolongarla una sola vez para dar tiempo a la segunda. Esto se explica en las fichas, la guía rápida y la práctica de Elowen.

### Lectura de combate en 0.9.27

El marco dorado pulsante identifica la línea que decide el efecto. El marco azul más fino identifica las demás gemas retiradas a la vez. En una coincidencia simultánea se aplica el tipo de la primera línea válida y las casillas adicionales cuentan para su bonificación. Cada cascada tiene su propia señal. La capa conserva las texturas originales por encima de las piezas que caen hasta que termina la acción. La escarcha bloquea la gema durante esa jugada.

Ascua lleva un marco naranja con su nombre que sigue al sprite. Una combinación o un potenciador que consume la gema dispara el estallido una sola vez. Los trazos van del origen al destinatario. En las salvaciones, el cartel anuncia la tirada y después muestra los puntos ganados y el total. Un 1 suma dos fallos y un 20 permite levantarse. Las mejoras automáticas desde el nivel 6 tienen una sola zona activa. La biblioteca de prácticas mantiene los ejemplos de cada poder.

En el capítulo 3 la rueda absorbe hasta 12 puntos si no se detiene. En los niveles absorbe 6. El guardián puede reactivarla tras su tercer ataque. A media vida el autómata renueva las marcas y gana dos puntos de daño en campaña. El porteador que lo acompaña permite desviar la atención del jefe hacia la cesta.

### Opciones y accesos de Trucos

Desde la portada, Opciones abre dos controles de volumen con porcentaje. Música y Efectos y voces se aplican al momento en los tres modos y el cero silencia cada canal. Al soltar el control de efectos se oye una muestra. El panel también controla los destellos y las sacudidas. Con Más tiempo para leer avisos, las salvaciones duran cinco segundos y los demás avisos de acción duran tres. Desde Pausa se abre la misma sección de sonido y efectos y al cerrarla se vuelve a Pausa.

La portada permite además cambiar el idioma, abrir Trucos y reiniciar el progreso de los tres modos con confirmación. El reinicio conserva los ajustes. En Trucos, Volver cancela el salto y Guardar y jugar aplica el avance. Se mantienen los trucos propios de cada partida al tocar cinco veces el título de Pausa.

- Historia abre el capítulo 3 o el 4 con salud completa y nivel mínimo 5. Recupera la ruta si ya se había empezado. Se completan las mejoras pendientes con Temple en el nivel 2, la primera especialidad en el 3 y Fuerza en el 4 y el 5.
- Combate permite entrar al 55 o al 70 con nivel mínimo 7 u 8 respectivamente. El héroe actual recibe las mejoras pendientes y todos comparten los PX. Se conservan las estrellas y los desbloqueos superiores.
- Casual abre el 57 tras la introducción del virus en el 56. Se marcan las guías iniciales como vistas. Si hay otro intento abierto, se pide confirmación para sustituirlo.

El registro conserva cien entradas por encuentro, agrupadas por jugada y filtrables por daño, tiradas o poderes.

Mantener pulsado muestra el ritmo de iniciativa o salvación y las estadísticas actuales. Cosme explica la ayuda a partir de la segunda derrota.

Portada con progreso de los modos, estado del tutorial, novedades locales y acceso al último encuentro o tablero de Casual. Las partidas antiguas permiten repetir el tutorial sin atribuirles un resultado desconocido.

El formato RR1 contiene los tres modos y el último destino. Usa JSON comprimido, Base64 y una suma de comprobación para detectar errores al copiar. Excluye la configuración local.

Antes de importar se guarda una copia recuperable. Una transacción incompleta se revierte al arrancar antes de cargar los modos. Reiniciar el progreso borra la copia.

Opciones → Partidas permite copiar o pegar un código, comparar los niveles antes de confirmar y recuperar la partida previa. El campo admite selección y pegado manual.

Texto grande amplía alrededor del 25 % la lectura de diálogos, ayudas, tarjetas y registro. Los controles del tablero mantienen su espacio. Las tarjetas adaptan la posición de los botones al texto.

La portada refleja inmediatamente el reinicio y muestra el nivel del tablero activo si se está repitiendo un nivel de Casual.

El filtro Daño excluye ataques fallidos, golpes bloqueados por el escudo mágico y fallos de salvación. Siguen disponibles en Tiradas.

La ayuda distingue a un rival listo para actuar del que actuará tras la próxima jugada.

Vibración local de Android independiente del volumen y los destellos. El modo suave reduce duración e intensidad. Se separan los impactos 180 ms y se cancelan los pulsos pendientes al perder el foco.

En Android, Opciones → Vibración alterna entre Suave (predeterminado), Normal y Desactivada. Al elegir una intensidad se reproduce una muestra. El ajuste se guarda en el dispositivo y se puede cambiar durante la partida.

0.9.36 incorpora la vibración de Android y presenta sus ajustes en las novedades de ambos idiomas.

En 0.9.37 Normal es el valor predeterminado si no hay elección guardada. Suave omite los detalles menores y emplea pulsos únicos más breves y de menor amplitud. Los efectos de mayor prioridad pueden sustituir los pulsos pendientes sin cortar el que está en curso.

Normal añade respuesta al tacto, intercambio, dados, recompensas, obstáculos, poderes y combinaciones crecientes en ambos tableros. Críticos, bombas, prismas y combos usan doble pulso a máxima amplitud. La vibración sigue siendo independiente de volumen y destellos.

## Créditos de la portada · 0.9.40

En Opciones, Código y créditos muestra versión, autor, herramientas y dirección del proyecto. Licencias abre un texto desplazable sin conexión. Volver retrocede una pantalla cada vez. La prueba `tests/test_creditos.gd` comprueba ambos idiomas con vibración disponible.

## Las doce mareas · 0.9.41

El pie del combate muestra las dos gemas del Repique. Al resolver la primera, queda visible la segunda. El registro identifica al rival, el hechizo y la posición afectada. El icono de maná distingue a los hechiceros.

Los sucesos sin retrato propio muestran a Zarza tanto en la vista previa como al entrar. La vista previa de un suceso permite comparar recompensas y riesgos antes de entrar. La tirada se resuelve al tocar el botón del dado. En el mecanismo de las poleas, cada pesa muestra su valor y una flecha indica el siguiente. Toca una rueda para cambiar las dos pesas que une. Una pista marca la rueda con un doble aro y destaca las dos pesas. Deshacer revierte el último giro y Reiniciar conserva el mismo reto. Puedes dejar el mecanismo y confirmar que renuncias a las monedas. El juego automático espera en sucesos y hogueras. En la hoguera elige entre preparar tinta y entrenar. El mapa muestra el maná extra o la escarcha que espera al comienzo de la siguiente batalla.

En Historia o Combate, toca el retrato del héroe y abre **Poderes y evolución**. A partir del nivel 2 puedes rehacer tus elecciones. El diálogo final permite comprobar los atributos antes de guardarlos. Volver cancela toda la reconstrucción.

Con protección temporal, el contador de PG reduce el tamaño de letra para dejar libre el de experiencia. Al salir por el menú o terminar una captura, se detienen los reproductores y se deja al hilo de audio completar la parada antes de cerrar Godot.

## Órbita y Liga · 0.9.44

El mapa del cielo sumergido dibuja las estrellas con una semilla separada del combate. Antes de entrar se explica cómo elegir un efecto de Órbita. Al activar la barrera, el pie muestra su estado hasta que absorbe un hechizo o termina la oleada.

En Combate, el botón **Ventajas y retos** se encuentra entre las flechas de episodio. Muestra la ventaja activa y abre la lista de mejoras, umbrales de estrellas y rivales. Cada tarjeta indica el primer rival del nivel. El selector cambia únicamente el héroe del modo desde el que se abrió.


## Guía de enemigos · 0.9.45

Desde la ayuda de combate, abre Guía de enemigos y toca un nombre. La ficha muestra el aspecto en reposo y al atacar, qué ha pasado, cómo defenderse y una jugada de ejemplo. Desliza hacia arriba para seguir leyendo. El botón Volver permanece visible fuera del texto. Durante la partida, mantener pulsado al hechicero abre la misma ficha con la información del encuentro. Al cerrarla vuelves al tablero.

El símbolo junto a la barra de salud permite reconocer al enemigo en el índice. La franja inferior conserva las ayudas de Repique, Órbita y Reto. Las páginas largas se pueden desplazar incluso con texto grande.
