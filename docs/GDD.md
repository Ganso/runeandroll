# Rune & Roll — Documento de diseño (GDD)

> **Estado**: Primer borrador, 02-12-2026. Escrito por la IA a partir del encargo y de las
> decisiones del usuario (§0). Todo lo que no decidió el usuario está marcado en §0.3 como decisión
> de la IA, y se puede vetar.
>
> **Título: «Rune & Roll»** (usuario, 02-12-2026), **el mismo en español y en inglés**. Juega con
> «rock & roll»: runas (las habilidades) y tiradas de dados. Se pronuncia y se recuerda bien en los
> dos idiomas, así que no hace falta traducirlo.
>
> - Historial: «Triple Crítico / Triple Crit» quedó descartado («me suena a "Clit", que tiene otras
>   connotaciones»: **nada con «crit» en el título**). «Tirada Triple» también se descartó: su
>   versión inglesa, «Triple Roll», ya es una tragaperras online.
> - En una búsqueda del 02-12-2026 no aparece ningún juego con ese nombre. El más parecido es
>   *Rune Dice* (Smart Raven Studio y Kwalee, 2026), un *deckbuilder* con dados; también existe el
>   juego de mesa *Rune & Write*. **[verificar]** En Play, Steam e itch, antes de publicar.
> - El título pone las runas en primer plano: Las habilidades ya son runas (§5.5). En la P2 se
>   valorará que tengan más presencia visual (que la runa cargada brille en el tablero, que se
>   grabe sobre el dado al lanzarla).
>
> Carpeta: `~/codigo/runeandroll`. Estudio: GeeseBumps. Paquete: `com.geesebumps.runeandroll`.

---

## 0. El encargo y las decisiones del usuario

### 0.1 El encargo

> **Usuario, 02-12-2026**: «Quiero migrar el motor del match-3 de Notrunner a otro juego: En este
> caso jugaremos al match 3 en la parte superior de la pantalla, mientras que en la parte inferior
> ocurren combates con las reglas de D&D y dados visibles que operan según nuestros logros en el
> juego. Así, si tardamos recibiremos golpes, si hacemos un match-3 conseguiremos una tirada normal,
> y los potenciadores nos darán golpes críticos o nos permitirán usar nuestras habilidades.
> Acumularemos experiencia que nos servirá para evolucionar nuestro personaje (dentro de las reglas
> D&D estándar), mejorando habilidades y consiguiendo nuevas acciones. En las partidas lucharemos
> contra enemigos sueltos, grupos de enemigos, o bosses, siempre interactuando únicamente a través
> del juego match-3. […] Los gráficos me gustaría que fueran tipo cartoon, hechos en blender pero
> representados en 2D con cel-shading o al menos con un outline negro visible. La filosofía ética
> será igual que notrunner (gratis, sin anuncios, progresión solo jugando). Debes poder elegir entre
> varios personajes según los arquetipos clásicos (quizá los 4 de los Gauntlet clásicos, por
> ejemplo) […] no se referenciará directamente a marcas registradas».

### 0.2 Decisiones del usuario (02-12-2026)

| Tema | Decisión | Qué implica |
|---|---|---|
| **Ritmo** | Tiempo real + modo tranquilo | Cada enemigo tiene una barra de iniciativa que se llena con el tiempo de pensar. Mientras caen las cascadas, el reloj se para. En ajustes hay un «modo tranquilo» que mueve las barras por jugadas (§5.2, §5.10) |
| **Colores del tablero** | Acciones temáticas | Seis gemas: Espada, Escudo, Poción, Maná, Oro y Estrella (experiencia) (§5.3) |
| **Grupo** | Un héroe solo | La historia presta aliados puntuales (§3.3) |
| **Personajes** | Cuatro héroes fijos al estilo Gauntlet | Bárbaro, valquiria paladina, mago y elfa exploradora, con nombre, raza y aspecto propios (§4) |
| **Reglas** | Adaptación ligera propia | Mecánicas de quinta edición sin seguir ninguna al pie de la letra y con todos los nombres propios. No se copia texto de ningún SRD, así que no hace falta atribución (§6, §13) |
| **Alcance de la 1.0** | Acto I (niveles 1–5) + mazmorra infinita | Unas 5 h de historia. Los actos siguientes llegan como actualizaciones (§8, §12) |
| **Mundo** | Base + expediciones | Una posada que se reconstruye, desde la que se sale a expediciones (§8.1, §8.2) |
| **Botín** | Equipo de rol ligero | Arma, armadura, escudo, tres objetos sintonizados y un cinturón de frascos. Oro solo jugando, sin cofres aleatorios (§8.3) |
| **Arte** | ComfyUI → 3D por IA → Blender | Diseño en ComfyUI, malla por imagen a 3D, rig, animación y render toon en Blender, todo convertido a sprites 2D (§9) |
| **Tono** | Aventura luminosa con humor | Para todos los públicos (PEGI 7–12) |
| **Idiomas** | Español e inglés + voces clave | Narrador, jefes y escenas clave con VoiceStudio, siempre validadas con STT (§10) |
| **Sin dioses** | «No me gusta meter dioses en el juego. Nos centramos en la historia que se juega, no en el jugador real» | Sin capa por encima de la historia; el narrador es un personaje (§3.1) |
| **Título** | «Rune & Roll», el mismo en los dos idiomas | Descartados «Triple Crítico» y «Tirada Triple» (cabecera del documento) |
| **Nombres** | Ulf, Hildur, Teobaldo (`Theobald` en EN, **calvo**), Elowen; Morduk el Bizco (`Morduk the Squint`), Brunilda (`Brunhilde`), Cosme (`Cosmo`), Brom, Tía Ortiga (`Aunt Nettle`), Zarza (`Bramble`), Rigoberta (`Rowena`), Rasca (`Scratch`) | Los nombres muy españoles tienen equivalente natural en inglés (§3.3) |
| **Modo automático** | «Hacer un modo automático en que se juegue solo y tú mires, si quieres una experiencia relajante y vistosa. No hace falta que la IA juegue muy bien, porque no hay penalizaciones por fallar y se puede reintentar todo lo que quieras» (03-12-2026) | El juego se juega solo, con el bot del tablero; §8.6 |
| **Autonomía** | Total, como Notrunner | La IA toma las indicaciones como dirección, decide, diseña y sorprende. Avisa por Telegram de todo lo visible |

### 0.3 Decisiones que toma la IA (vetables)

1. **Proyecto independiente, con copia del motor**: Se copian y adaptan los ficheros de Dulce Voltaje
   (§11.2). No se comparte una librería con Notrunner: el tablero va a cambiar demasiado (combate,
   8×8, piezas nuevas) y mantenerlo en común frenaría a los dos juegos.
2. **Plataformas iguales que Notrunner**: Android en vertical para cualquier teléfono, una demo web
   para itch y una versión de escritorio. Godot 4.7.2 con `gl_compatibility`.
3. **Alta resolución, sin pixel art**: Base lógica de 720×1280, `stretch/mode = canvas_items` y
   `aspect = expand`. Las pantallas más altas (20:9) dan más espacio a la arena. Aquí sí se puede
   escalar y rotar sprites: las reglas de pixel art de Notrunner no se aplican.
4. **Tablero de 8×8** de 80 px, como Puzzle Quest y Bejeweled: Deja a la arena al menos 512 px en
   9:16. Se confirma con la maqueta de la P0.
5. **Un asalto dura 6 s**, como en las reglas de mesa. Por defecto, cada enemigo actúa una vez por
   asalto (§5.2).
6. **El bardo narra**: Cosme cuenta la historia como una balada desde dentro del mundo; al caer, «lo
   cuenta otra vez», y así se justifica reintentar (§3.1, §5.8).
7. **Caer no es perder**: Al llegar a 0 PG hay tiradas de salvación contra muerte visibles y se
   puede levantar al héroe con pociones del tablero. Si cae del todo, se reintenta sin perder nada (§5.8).
8. **Los dados se ven en 3D** dentro de la arena 2D: Se renderizan en tiempo real con el mismo
   sombreado toon (§9.3). Es lo único que se dibuja en 3D en el juego.
9. **Pruebas de habilidad como *puzzles***: Los objetivos de Dulce Voltaje (losas, gatitos, cristal,
   glitch, virus) se convierten en pruebas sin reloj, como forzar cerraduras o rescatar mineros, con
   una tirada de habilidad visible antes de empezar (§7.4).

---

## 1. Visión

### 1.1 En una frase

**Un *match-3* en el que cada línea es una tirada de dados de rol**: Arriba juegas con gemas,
abajo tu héroe lucha y los dados ruedan. Si tardas, te golpean; si encadenas, aciertas con ventaja;
si haces un potenciador, críticos.

### 1.2 Pilares

1. **Todo se juega en el tablero**: No hay exploración ni menús de combate. La historia se cuenta
   entre combates, y cada combate se gana moviendo gemas.
2. **Los dados a la vista**: Cada acción de cualquiera muestra su tirada completa
   («Espada: d20 (14) + 5 = 19 contra CA 15 → impacto»). No hay porcentajes ocultos.
3. **Presión justa**: Solo cuenta el tiempo de pensar, siempre se sabe qué va a hacer cada enemigo
   (su intención), y el modo tranquilo existe para quien no quiera reloj.
4. **Rol de verdad**: Seis características, competencia, CA, PG, subclases, dotes, conjuros,
   salvaciones, ventaja y desventaja. Subir de nivel cambia el tablero que juegas.
5. **Cartoon que da gusto mirar**: Personajes con volumen, sombreado por bandas y contorno negro
   grueso. Golpes con peso y dados que ruedan de verdad.
6. **Ética de Notrunner**: Gratis, sin anuncios, sin compras y sin trucos de retención. Se progresa
   solo jugando.

### 1.3 Lo que no es

- No es un juego de gestión ni de exploración: La posada es un menú ilustrado, no un mapa por el que andar.
- No es un *gacha*: No hay botín aleatorio de pago ni cofres con probabilidades.
- No es un *roguelike* que castiga: Nunca se pierde lo ganado.

---

## 2. Invariantes (heredados de Notrunner, AGENTS §3)

- **Cero monetización y cero red**: Ni anuncios, ni compras, ni monedas premium, ni energía ni
  vidas, ni esperas, ni «ver un vídeo», ni premios por entrar cada día. El APK **no pide ningún
  permiso**, tampoco `INTERNET`: `export_android.sh` falla si el manifiesto incluye alguno.
- **Nunca se pierde progreso**: Ni muerte permanente ni pérdida de objetos, oro o PX.
- **Nada reclama atención**: Sin notificaciones y sin contadores rojos.
- **Toda tirada pasa por `scripts/reglas/`** y queda en el registro de tiradas. Las cifras salen de
  `docs/REGLAS.md`; cada adaptación se marca «Adaptación» y lleva su porqué.
- **La simulación no sabe que existe una pantalla**: Las reglas y la simulación son clases puras,
  deterministas, que reciben el tiempo y la semilla por parámetro (§11.4).
- **Los originales no se pierden**: `.blend`, renders y salidas de ComfyUI a resolución completa,
  y tomas de audio, al NAS (`~/GusDatos/Codigo/GeeseBumps/RuneAndRoll/originales/`).
- **Textos fuera del código**, en `textos/es/` y `textos/en/`. Mayúscula tras punto y tras dos
  puntos. Ningún texto desborda (se mira en captura).
- **Sin marcas ajenas** en el juego, las fichas, los vídeos y los devlogs (§13).

---

## 3. Mundo y premisa

### 3.1 Premisa: la historia que se juega

> **Usuario, 02-12-2026**: «No me gusta meter dioses en el juego. Nos centramos en la historia que se
> juega, no en el jugador real».

- **No hay ninguna capa por encima de la historia**: Ni dioses, ni mesa de juego, ni un papel para el
  jugador real. El tablero es la forma de jugar, como en Puzzle Quest, y no necesita explicación
  dentro del mundo.
- La historia es la del héroe en Valdetrébol. La cuenta **Cosme**, el bardo de la posada, como una
  balada que va componiendo mientras ocurre (§3.3): El narrador vive dentro del mundo.
- El humor sale de los personajes y de las situaciones, nunca de guiños al jugador.

### 3.2 Acto I: Valdetrébol

Un valle de pastos y molinos que siempre tuvo buena suerte gracias al **Trébol de Cuatro Hojas**,
una reliquia de plata viva que florece desde hace siglos en el altar de la aldea. **Morduk el
Bizco**, señor de la guerra hobgoblin, jugador empedernido y tramposo, con un dado de cristal por
ojo, lo ha arrancado y ha repartido sus cuatro hojas entre sus lugartenientes. **La suerte robada es
lo que les permite hacer trampas** sobre el tablero: Hielo, telarañas, bombas y podredumbre (§5.7).
Sin el trébol, al valle todo le sale mal: Las vacas no dan leche, los molinos se paran y la cerveza
se agria.

El héroe llega a la **Posada del Último Dado**, medio quemada. Su dueña, **Brunilda**, la ganó en
una partida de dados apostando su último dado (de ahí el nombre), y le ofrece cama y comida a cambio
de recuperar el trébol. Cada uno de los cuatro primeros capítulos recupera una hoja; en el quinto,
Morduk guarda el tallo.

| Cap. | Lugar | Enemigos | Mecánica que enseña | Jefe (y hoja) |
|---|---|---|---|---|
| 1 | **Bosque de Musgoviejo** | Lobos, goblins, araña gigante | Combate básico, guardia, curas, telaraña | **Rasca**, cabecilla goblin |
| 2 | **Minas de Pedernal** | Kobolds artificieros, murciélagos | Bombas con cuenta atrás; rescatar mineros (prueba) | **Chispa**, ingeniera kobold, y su vagoneta acorazada |
| 3 | **Ciénaga Gris** | Hombres lagarto, sapos gigantes | Venenos y maleficios sobre las gemas | **Malva**, la bruja de la ciénaga (la hoja que le regaló Morduk le ha torcido la magia; acaba como aliada) |
| 4 | **Cripta del Barón Ulmo** | Esqueletos, zombis, necrófagos | Podredumbre que se extiende; invocaciones | **Sepulcro**, el nigromante |
| 5 | **Peñasco Torcido** | Hobgoblins, ogro, lobos de guerra | Dados cargados: repetir tus críticos | **Morduk el Bizco** |

Al final, Morduk, vencido, confiesa que el trébol no era para él: Se lo había jugado a los dados, y
lo había perdido, con alguien mucho peor. Ese es el gancho del Acto II.

### 3.3 Personajes no jugadores

| **Cap.** / **PNJ** | **ES / EN** | **Papel** | **Dónde** |
|---|---|---|---|
| **Brunilda** | `Brunilda` / `Brunhilde` | Posadera enana, fuerza de la naturaleza, chistes malos | La posada (centro de la base) |
| **Brom** | `Brom` / `Brom` | Herrero bromista, habla con sus martillos | Herrería |
| **Tía Ortiga** | `Tía Ortiga` / `Aunt Nettle` | Alquimista despistada | Alquimia |
| **Rigoberta** | `Rigoberta` / `Rowena` | Erudita de runas; permite reasignar dotes y subclase gratis (sin dioses) | Sala de estudio |
| **Cosme** | `Cosme` / `Cosmo` | Bardo y **narrador**: Cuenta la historia como una balada que va componiendo, convierte tus hazañas en baladas y, cuando caes, «lo cuenta otra vez» | Sala de trofeos |
| **Zarza** | `Zarza` / `Bramble` | Bruja de la ciénaga (antagonista que se vuelve aliada; en el capítulo 5 ayuda en un combate) | Ciénaga, luego la aldea |
| **Rasca** | `Rasca` / `Scratch` | Cabecilla goblin de Musgoviejo (primer jefe) | Bosque de Musgoviejo |
| **Morduk el Bizco** | `Morduk el Bizco` / `Morduk the Squint` | Señor de la guerra hobgoblin con un dado de cristal por ojo | Peñasco Torcido |

Los **aliados puntuales** (decisión de un héroe solo) aparecen en la arena en algunos combates de
historia y actúan solos en su asalto: Zarza lanza un maleficio a los enemigos y Brunilda lanza jarras.
No se controlan.

### 3.4 Tono y escritura

- Aventura luminosa, como una película de animación: el peligro existe, pero nadie es cruel.
- Diálogos cortos (dos o tres líneas por intervención), con retrato y botón para saltar.
- Cada monstruo tiene una entrada de bestiario con una nota de humor, que se desbloquea al vencerlo.
- Sin iconos ni emojis en los textos. Escritura sobria y con gracia.

---

## 4. Los héroes

### 4.1 El reparto

Cuatro arquetipos al estilo Gauntlet, con clase de rol debajo y nombre propio. Se elige uno al
empezar partida; habrá varias ranuras de partida para jugar los cuatro.

| | **Ulf** | **Hildur** | **Theobald** | **Elowen** |
|---|---|---|---|---|
| Arquetipo | Guerrero | Valquiria | Mago | Elfa |
| Clase | Bárbaro | Paladina | Mago | Exploradora |
| Raza | Humano del norte | Humana del norte | Humano | Elfa |
| Carácter | Bonachón, ruidoso, come mucho | Solemne, con un humor seco que nadie espera | Anciano bromista y despistado. **Calvo** como una bola de billar, con barba hasta el cinturón; el «bald» de su nombre es un chiste que él mismo cuenta | Irónica, impaciente con los humanos |
| Estilo de juego | Daño bruto, aguanta golpes | Defensa, curación, castigos | Frágil, conjuros de área | Precisión, marcas y críticos |
| Gema favorita | Espada | Escudo | Maná | Espada y Estrella |

### 4.2 Ficha a nivel 1 (propuesta; se calibra en la P2)

Matriz estándar (15, 14, 13, 12, 10, 8) con +2/+1 de origen.

| | Ulf | Hildur | Theobald | Elowen |
|---|---|---|---|---|
| FUE | 17 (+3) | 16 (+3) | 8 (−1) | 10 (+0) |
| DES | 13 (+1) | 10 (+0) | 14 (+2) | 17 (+3) |
| CON | 15 (+2) | 14 (+2) | 14 (+2) | 13 (+1) |
| INT | 8 (−1) | 8 (−1) | 17 (+3) | 12 (+1) |
| SAB | 12 (+1) | 12 (+1) | 12 (+1) | 15 (+2) |
| CAR | 10 (+0) | 15 (+2) | 10 (+0) | 8 (−1) |
| Dado de golpe | d12 | d10 | d6 | d10 |
| PG | 14 | 12 | 8 | 11 |
| CA | 13 (sin armadura) | 18 (cota de malla + escudo) | 12 (15 con Armadura de mago) | 15 (cuero tachonado) |
| Ataque de Espada | Hacha a dos manos +5, 1d12+3 | Espada larga +5, 1d8+3 | Descarga de fuego (truco) +5, 1d10 | Arco largo +5, 1d8+3 |
| Habilidades (*skills*) | Atletismo, Intimidación, Supervivencia | Atletismo, Persuasión, Medicina | Arcanos, Historia, Investigación | Sigilo, Percepción, Supervivencia, Acrobacias |

### 4.3 Progresión 1–5

Cada nivel trae algo que **se nota en el tablero**: una runa nueva, una pasiva que cambia una gema o
un salto de daño.

| Nv | Ulf (bárbaro) | Hildur (paladina) | Theobald (mago) | Elowen (exploradora) |
|---|---|---|---|---|
| 1 | **Furia** (runa, 4 maná): 2 asaltos con la mitad del daño físico y +2 al daño de Espada. *Defensa sin armadura* | **Imposición de manos** (runa, 3 maná): cura de un fondo de 5 × nivel. *Sentido divino*: Ves la intención de enemigos ocultos | **Proyectil mágico** (runa, 2 maná): 3 dardos de 1d4+1 que nunca fallan. **Escudo** (reacción automática, 1 maná): +5 CA ante un golpe que iba a acertar | **Presa marcada** (runa, 2 maná): +1d6 a cada golpe contra ese objetivo durante 3 asaltos. *Rasgos élficos*: Ventaja contra sueño y encantamiento |
| 2 | **Ataque temerario** (runa interruptor): Tus Espadas con ventaja, los enemigos contra ti también. *Sentido del peligro*: Ventaja en salvaciones de DES | **Castigo divino** (runa, 2 maná): El siguiente impacto suma 2d8 radiante (4d8 si es crítico). *Estilo Defensa*: +1 CA | **Sueño** (runa, 3 maná): Los enemigos débiles se duermen y su barra se para hasta que reciben daño | *Estilo Arquería*: +2 al ataque. **Espinas** (runa, 3 maná): Daño a todos los enemigos |
| 3 | **Senda**: *del Berserker* (en furia, cada grupo de Espadas ataca dos veces) o *del Oso* (en furia, resistencia a todo y cada Poción cura el doble) | **Juramento**: *de la Aurora* (arma sagrada: +CAR al ataque) o *del Roble* (enreda a un enemigo: su barra se congela 1 asalto) | **Tradición**: *Evocación* (+INT al daño de los conjuros) o *Abjuración* (custodia: PG temporales que se recargan con Escudos). **Rayo abrasador** (4 maná) | **Arquetipo**: *Cazadora* (+1d8 a enemigos heridos) o *Señora de las bestias* (halcón compañero: cada Halcón del tablero ataca además) |
| 4 | Mejora de característica (+2) o **dote** | ídem | ídem | ídem |
| 5 | **Ataque extra**: Cada grupo de Espadas tira dos ataques. *Movimiento rápido*: Barras enemigas un 10 % más lentas | **Ataque extra**. *Aura de protección*: +CAR a todas tus salvaciones | **Bola de fuego** (6 maná): 8d6 a todos los enemigos, salvación de DES para la mitad. Ocho d6 rodando a la vez | **Ataque extra**. **Lluvia de flechas** (5 maná) |

**Dotes de nivel 4 (primera lista)**: Duro (+2 PG por nivel), Alerta (+5 a iniciativa: empiezas con
las barras enemigas vacías), Afortunado (3 repeticiones de dado por combate, con runa), Maestro de
armas pesadas (críticos con 19–20 en Espada), Lanzador de guerra (las salvaciones de concentración
nunca fallan), Curandero (las Pociones curan +nivel).

**Huecos de runa**: 2 a nivel 1, 3 a nivel 3 y 4 a nivel 5. Las habilidades que no caben se
cambian en la posada.

---

## 5. El combate

### 5.1 La pantalla (720×1280 lógicos, vertical)

```
┌────────────────────────────────────────────┐
│ PG ██████████░░ 14/18   Maná ◆◆◆◇◇◇   Oro 37 │  HUD · 56 px
├────────────────────────────────────────────┤
│                                            │
│                                            │
│            TABLERO 8×8 (80 px)             │  640 px
│      Espada Escudo Poción Maná Oro ★       │
│                                            │
│                                            │
├────────────────────────────────────────────┤
│  [Furia 4]  [Temerario]  [  ·  ]  [  ·  ]  │  Franja de runas · 72 px
├────────────────────────────────────────────┤
│                    ⚔ ▓▓▓▓▓░  Goblin  7/7   │
│   HALDOR           ✦ ▓▓░░░░  Chamán  9/9   │  Arena: el resto
│   (sprite)                                 │  (512 px en 9:16,
│              ╔═══╗                         │   ~830 px en 20:9)
│              ║d20║ 14 + 5 = 19 → impacto  │
│              ╚═══╝                         │
└────────────────────────────────────────────┘
```

- Sobre cada enemigo: su **barra de iniciativa** y el **icono de su intención** (qué hará cuando se
  llene: atacar, congelar, invocar…).
- Tocar a un enemigo lo fija como **objetivo**. Por defecto, el objetivo es el más urgente: el de
  la barra más llena.
- Los dados ruedan sobre la arena, con la fórmula escrita al lado. El registro completo está en la pausa.
- Ajuste de accesibilidad: **tablero abajo**, mejor para el pulgar en teléfonos altos.

### 5.2 El reloj: asaltos de 6 segundos

- **Un asalto = 6 s de tiempo de pensar.** Solo corre cuando el tablero está quieto: mientras se
  anima una jugada, una cascada o la acción de un enemigo, se para. Si la aplicación pierde el
  foco, se para.
- Cada enemigo llena su barra en un asalto; al llenarse, actúa y vuelve a cero. Los rápidos
  (velocidad 1,5) actúan cada 4 s; los lentos (0,75), cada 8 s.
- **Iniciativa al empezar**: El héroe y cada enemigo tiran d20 + DES (visible). Un enemigo que gana
  empieza con la barra a medias; uno que pierde, vacía. Si el héroe entra con sigilo (§7.4), todas
  empiezan vacías y hay 3 s de gracia.
- Si una barra se llena con el dedo a medio gesto, la acción enemiga **espera** a que se resuelva la
  jugada. El tablero nunca cambia bajo el dedo.
- El héroe no tiene turno: actúa con cada jugada. El equilibrio sale del número de jugadas por
  asalto (unas 2–3 de un jugador medio) y de los PG y la CA de los enemigos (§11.5).

### 5.3 Las gemas y sus acciones

Seis gemas, cada una con **forma y color propios** (legibles para daltónicos):

| Gema | Forma / color | Grupo de 3 | Con más gemas |
|---|---|---|---|
| **Espada** | Hoja vertical, roja | **Ataque** al objetivo: d20 + ataque contra CA; si acierta, daño del arma | +1 al daño por cada gema por encima de 3 |
| **Escudo** | Escudo heráldico, azul | **Guardia**: Una carga (máx. 3). El siguiente ataque enemigo va con **desventaja** y gasta la carga | +1 PG temporal por gema de más |
| **Poción** | Matraz redondo, verde | **Cura**: Tu dado de golpe + CON | +1 por gema de más |
| **Maná** | Cristal facetado, violeta | **+3 maná** (+1 por gema de más) | — |
| **Oro** | Moneda, amarilla | **+Oro** a la bolsa del combate | — |
| **Estrella** | Estrella de cuatro puntas, blanca | **+PX** (Adaptación: además de los PX de los monstruos, §6.3) | — |

**Cascadas = Impulso**: Desde la segunda oleada de una misma jugada, las Espadas atacan **con
ventaja** (2d20, el mayor) y las Pociones tiran dos veces y se quedan con la mejor. Encadenar se
siente en los dados.

Varios grupos del mismo tipo en una jugada son **varias acciones**, y sus dados ruedan a la vez.

### 5.4 Potenciadores: críticos

Los especiales de Dulce Voltaje, con otro nombre. **Llevan el tipo de la gema que los creó** y, al
activarse, además de limpiar su zona, **hacen la acción de su tipo como crítico**:

| Potenciador | Se crea con | Limpia | Equivale en Dulce Voltaje a |
|---|---|---|---|
| **Filo** (horizontal o vertical) | 4 en línea | Su fila o su columna | Rayo |
| **Estallido** | L, T o cruz | Rombo de 21 casillas | Burbuja |
| **Halcón** | Cuadrado de 2×2 | Su cruz, y vuela a una casilla objetivo | Dron |
| **Dado del Destino** (un d20 dorado) | 5 o más en línea | Todas las gemas de un tipo | Prisma |

| Tipo | Crítico al activarse |
|---|---|
| Espada | **Impacto automático con los dados de daño doblados** (2d12+3 en Ulf) |
| Escudo | Dos cargas de guardia y PG temporales iguales a tu dado de golpe |
| Poción | Cura con los dados doblados |
| Maná | **Lanza gratis tu habilidad de firma** (la runa del primer hueco), sin gastar maná |
| Oro | Bolsa doble |
| Estrella | PX dobles |

**Lo que arrasa un potenciador** se recoge: Cada Espada barrida suma +1 al daño de su golpe, cada
Poción +1 a la cura y cada Escudo +1 PG temporal. Maná, Oro y Estrellas se cobran enteros.

**Dado del Destino**: Al cambiarlo con una gema, desaparecen todas las de ese tipo y su acción se
resuelve como **veinte natural contra todos los objetivos válidos**. Con Espada, un crítico a cada
enemigo; con Poción, la cura máxima; con Maná, el maná lleno y la habilidad de firma.

**Combinaciones** (dos potenciadores cambiados entre sí): Las diez de Dulce Voltaje (§4.6 de su
documento), con las áreas originales. El tipo de acción lo da el primer potenciador, y todas las
acciones de la combinación son críticas. Dos Dados del Destino: un veinte natural de cada tipo.

**El 20 natural de siempre**: Un ataque normal que saca 20 en el d20 también es crítico (5 %), y
uno que saca 1 falla siempre, con una animación cómica.

### 5.5 Habilidades: maná y runas

- El **maná** se llena con gemas de Maná (máx. 10; Theobald, 12). Empieza a 0 en cada combate.
- Las habilidades preparadas son **runas** en la franja bajo el tablero. Una runa que se puede pagar
  brilla; **tocarla la lanza** sin gastar jugada (el reloj no se para). Es la misma interacción que
  los potenciadores de Dulce Voltaje.
- Algunas son **interruptores** (Ataque temerario) o **reacciones automáticas** (Escudo del mago),
  que se pagan solas cuando toca.
- **Concentración** (Adaptación ligera): Las habilidades que duran (Furia, Presa marcada) se rompen
  si el héroe falla una salvación de CON tras recibir daño (CD 10 o la mitad del daño). Se ve en los dados.
- **Frascos del cinturón**: Los consumibles no son botones. Al empezar el combate, los frascos que
  lleves **caen al tablero como gemas especiales**; se activan al incluirlos en una línea o
  tocándolos. Todo sigue pasando por el tablero.

### 5.6 Las tiradas visibles

- Cada acción enseña su tirada **completa** sobre la arena, durante 0,6 s y sin bloquear el tablero:
  `Espada: d20 (14) + 5 = 19 contra CA 15 → impacto · 1d12 (7) + 3 = 10 cortante`.
- Ventaja y desventaja enseñan los dos d20 y tachan el que no cuenta.
- Las tiradas simultáneas ruedan juntas, hasta 8 dados a la vez; si hay más, se agrupan en una fila.
- **Velocidad de dados** en ajustes: normal, rápida o instantánea (solo resultado).
- **Registro de tiradas** en la pausa: todas las del combate, con fórmula, como el de Notrunner.
- Los dados son cosméticos coleccionables (§8.5), pero **nunca cambian el resultado**: El resultado
  lo decide la simulación antes de que ruede el dado (§9.3).

### 5.7 Enemigos

Cada enemigo tiene su **ficha** en `data/monstruos.json`: CA, PG, ataque, daño, velocidad,
salvaciones, resistencias, PX y trucos.

- **Intención**: Sobre su barra se ve lo que hará: un icono y, al tocarlo, una línea de texto. Nada
  pilla por sorpresa: si el chamán va a congelar, se puede correr para matarlo antes.
- **Ataque**: d20 + ataque contra tu CA, y daño. La guardia le impone desventaja.
- **Trampas** (efectos sobre el tablero, que salen de la suerte robada del trébol), con **recarga** de las de mesa: Al final de cada
  acción tira 1d6, y con 5–6 la trampa vuelve a estar lista. El d6 también se ve.

| Trampa | Quién | Efecto en el tablero | Salvación del héroe |
|---|---|---|---|
| **Escarcha** | Chamán goblin | 3 gemas se cubren de hielo (cristal de 1 capa) | CON CD 11: solo 1 gema |
| **Telaraña** | Araña gigante | 4 gemas atrapadas (candado) | DES CD 12: 2 gemas |
| **Bomba con mecha** | Kobold artificiero | Una gema con cuenta atrás de 3 asaltos; si llega a 0, 2d6 de daño | — (se desactiva limpiándola) |
| **Podredumbre** | Zombi, necrófago | Gema podrida que se extiende si no se limpia ninguna en un asalto | — |
| **Ratería** | Bandido | Se lleva hasta 5 gemas de Oro del tablero a su bolsa (las devuelve al morir) | DES CD 12: no roba |
| **Maleficio** | Malva | Convierte tus Pociones en sapos que saltan de casilla en casilla y no forman línea | SAB CD 13: la mitad |
| **Dados cargados** | Morduk | Obliga a repetir tu próximo 20 natural | Afortunado anula |
| **Barajar** | Morduk | Baraja el tablero entero | — |

- **Grupos**: Hasta 4 enemigos en la arena. Los que esperan entran cuando cae uno.
- **Élites**: Un rasgo extra (rápido, acorazado o mágico) y mejor botín.
- **Jefes**:
  - **Fases** por PG (100 %, 66 %, 33 %), cada una con una trampa nueva.
  - **Acciones legendarias**: 2 o 3 acciones rápidas por asalto entre su acción normal.
  - **Resistencia legendaria**: 3 veces por combate convierte una salvación fallida en éxito.
    Se anuncia con sorna.
  - **Guarida**: Un efecto del lugar sobre el tablero al empezar cada asalto.

### 5.8 Caer: salvaciones contra muerte

Al llegar a 0 PG, el héroe cae, pero el combate sigue:

- La arena se oscurece y **los enemigos esperan** (no rematan).
- Cada asalto se tira una **salvación contra muerte** (d20 ≥ 10). Con 3 éxitos te estabilizas a 1
  PG; con 3 fallos, caes. Un 20 natural te levanta a 1 PG; un 1 natural cuenta como dos fallos.
- **Cualquier grupo de Pociones te levanta** con esa cura, como en las reglas de mesa.
- Si caes del todo, Cosme se para en mitad de la balada («No, no, así no fue…») y **lo cuenta otra
  vez**. Puedes **reintentar el combate**,
  con los PG que tenías al empezarlo, o **volver a la posada**. Te quedas con el oro, los PX y el
  botín de lo vencido antes de caer.

Es tensión de las buenas: dados visibles y una salida en el tablero, sin castigo real.

### 5.9 Victoria y recompensas

- **PX**: Los de cada monstruo vencido, más los de las Estrellas.
- **Oro**: El de la bolsa del combate, más el botín fijo del enemigo.
- **Botín**: Fijo y conocido, mostrado en el bestiario («Los goblins llevan de 2 a 8 de oro y a
  veces una daga»). Los jefes sueltan siempre su objeto. Nunca hay probabilidades opacas.
- **Golpe de gracia**: El último golpe de un combate se ve a cámara lenta, con un plano más cerrado
  del sprite.

### 5.10 Modo tranquilo y dificultad

- **Modo tranquilo** (accesibilidad): Las barras avanzan **por jugadas**, no por segundos. Por
  defecto, 3 jugadas = 1 asalto (se calibra en la P2). Mismas recompensas.
- **Dificultad** (Aprendiz, Aventurero o Leyenda): Cambia la duración del asalto (8, 6 o 5 s) y
  ajusta el ataque y los PG de los enemigos. **Las recompensas son las mismas**: No se castiga
  jugar fácil.
- Las dos cosas se cambian en cualquier momento desde la pausa.

---

## 6. Reglas: adaptación ligera de quinta edición

`docs/REGLAS.md` será la fuente de toda cifra, como en Notrunner. Aquí, lo esencial.

### 6.1 Ficha

- **Características**: FUE, DES, CON, INT, SAB y CAR. Modificador = (valor − 10) / 2, redondeando hacia abajo.
- **Bonificador de competencia**: +2 en los niveles 1–4 y +3 en el 5.
- **Ataque** = modificador + competencia. **CD de conjuros** = 8 + modificador + competencia.
- **CA** según armadura, con escudo +2.
- **PG**: El máximo del dado de golpe a nivel 1; luego, la media + CON por nivel.
- **Ventaja y desventaja**: 2d20, el mayor o el menor. No se acumulan; si coinciden, se anulan.

### 6.2 Habilidades (*skills*)

Nueve habilidades, las que tienen uso en el juego: **Atletismo** (FUE), **Acrobacias**, **Juego de
manos** y **Sigilo** (DES), **Arcanos** e **Investigación** (INT), **Percepción**, **Supervivencia** y
**Medicina** (SAB), y **Persuasión** e **Intimidación** (CAR). Se usan en las pruebas (§7.4) y en
los sucesos (§8.2). Mejorar habilidades se gana con dotes, objetos y la mejora de nivel 4.

### 6.3 PX y niveles

- Umbrales de la quinta edición: 300 (nivel 2), 900 (3), 2.700 (4) y 6.500 (5).
- PX por monstruo según su valor de desafío.
- **Adaptación**: Las Estrellas dan PX extra (unos 10–15 % del total de un combate, para premiar el
  buen juego sin volverlo obligatorio). El reparto se calibra para llegar a nivel 5 en el capítulo
  5, antes de Morduk, sin repetir combates.
- **Tope de nivel en la 1.0**: 5. Pasado el tope, los PX se convierten en **Renombre**, que sirve
  para baladas y trofeos (colección, sin efecto en las reglas). El Acto II subirá el tope.

### 6.4 Lo que se adapta, y por qué

| Regla de mesa | En el juego | Por qué |
|---|---|---|
| Turnos por orden de iniciativa | Barras de iniciativa en tiempo real (6 s por asalto) | Es el núcleo del encargo: «si tardamos recibiremos golpes» |
| Una acción por turno | Una acción por grupo de gemas | El tablero es la interfaz |
| Espacios de conjuro por descanso largo | Maná por combate, ganado con gemas | Cada combate es una partida completa |
| Acción de esquivar | Gema de Escudo: cargas de guardia (desventaja) | Traduce la defensa a una pieza del tablero |
| Gastar dados de golpe en un descanso corto | Gema de Poción: tirar tu dado de golpe | Curarse es jugar, no gestionar recursos |
| PX solo por monstruos | Más Estrellas | Decisión del usuario (gemas temáticas) |
| Muerte con 3 fallos | Caer sin pérdida y reintentar | Ética del proyecto (§2) |

---

## 7. El tablero (heredado de Dulce Voltaje)

### 7.1 Qué se conserva

Todo el modelo puro de `scripts/sim/m3/tablero.gd`: grupos con unión-búsqueda, clasificación de
especiales, oleadas, caída con deslizamiento, nacimiento, barajado automático, combinaciones,
obstáculos, guardado del tablero, determinismo con generador propio y **la lista de pasos** que la
vista reproduce. También el bot (`bot.gd`) y el generador de niveles (`niveles.gd`), para las pruebas
y la mazmorra.

### 7.2 Qué cambia

- **Medidas variables**: `W` y `H` dejan de ser constantes (8×8 en combate, hasta 9×9 en pruebas).
- **Seis tipos fijos** de gema con significado; la clasificación de especiales no cambia.
- **Piezas nuevas**: Frascos del cinturón (§5.5) y sapos del maleficio.
- **Pasos nuevos de combate**, mezclados con los del tablero: `roll`, `attack`, `damage`, `heal`,
  `guard`, `mana`, `intent`, `enemy_act`, `trick`, `save`, `death_save`, `enemy_down`, `victory`,
  `defeat`.
- **El reloj**, fuera del tablero: lo lleva la batalla (§11.3).

### 7.3 Obstáculos con tema de fantasía

| Dulce Voltaje | Rune & Roll | Uso |
|---|---|---|
| Losa apagada | **Runa apagada** que se enciende | Pruebas: Abrir un sello |
| Cristal (1–3 capas) | **Hielo** o **roca** | Trampa Escarcha; pruebas |
| Candado | **Telaraña** o **cadenas** | Trampa Telaraña; pruebas |
| Glitch | **Podredumbre** | Trampa de los no muertos; pruebas |
| Gatito | **Llave** o **minero** que hay que bajar | Pruebas: Rescates y cerraduras |
| Virus | **Bomba con mecha** | Trampa del kobold; pruebas |
| Caramelo premiado | **Gema con moneda** | Oro extra |

### 7.4 Pruebas de habilidad

Entre combates, una expedición puede pedir una **prueba**: un nivel de *puzzle* con objetivo y
movimientos limitados, sin reloj y sin enemigos. Es Dulce Voltaje con otro traje, y descansa del
combate.

| Prueba | Habilidad | Objetivo (de Dulce Voltaje) |
|---|---|---|
| Forzar la cerradura | Juego de manos | Romper cadenas |
| Desactivar la trampa | Investigación | Desactivar bombas con mecha |
| Cruzar el río helado | Atletismo | Romper hielo |
| Rescatar a los mineros | Supervivencia | Bajar mineros a la salida |
| Purgar la podredumbre | Medicina | Limpiar la podredumbre |
| Abrir el sello | Arcanos | Encender runas |
| Acercarse sin ser visto | Sigilo | Puntos en N movimientos; con éxito, el combate siguiente empieza por sorpresa |

**Antes de empezar, una tirada visible**: d20 + habilidad contra la CD. Con éxito, +5 movimientos;
con un 20 natural, además un potenciador ya colocado; con un fallo, los movimientos base (el nivel
se puede ganar igual). Reintentos sin límite, y la ayuda tras varios fallos de Dulce Voltaje (§7.5
de su documento).

---

## 8. Estructura de la partida

### 8.1 La base: la Posada del Último Dado

Una **ilustración viva** de la posada y la plaza (no se anda por ella), con edificios que se tocan:

| Lugar | PNJ | Servicio |
|---|---|---|
| **La posada** | Brunilda | Descanso largo (gratis: PG y todo al máximo), escenas, partida guardada |
| **Mesa de mapas** | — | Elegir expedición: El mapa de Valdetrébol con los cinco lugares |
| **Herrería** | Brom | Comprar y mejorar armas, armaduras y escudos |
| **Alquimia** | Tía Ortiga | Frascos para el cinturón |
| **Capilla** | Hermana Clemencia | Reasignar dotes, subclase y runas, **gratis** |
| **Tablón de encargos** | — | Expediciones secundarias repetibles, con condiciones (por ejemplo, «sin Pociones») |
| **Sala de trofeos** | Cosme | Logros como baladas, bestiario, colección de dados |
| **Puerta del sótano** | — | El Sótano sin Fondo (§8.4) |

**Reconstrucción**: La posada empieza en ruinas. Cada edificio se reconstruye **con oro y al
avanzar en la historia**, de forma inmediata (nunca hay esperas). Cada mejora cambia la
ilustración: tejado nuevo, chimenea encendida, gente en la plaza. Es el placer de ver crecer la base.

### 8.2 Expediciones

Una expedición es un **camino de 5 a 9 escenas** con alguna bifurcación, que se ve en un mapa de ruta:

| Escena | Qué es |
|---|---|
| **Combate** | Enemigo suelto o grupo |
| **Élite** | Más duro y con mejor botín; suele estar en el camino opcional |
| **Prueba** | Un *puzzle* de habilidad (§7.4) |
| **Suceso** | Escena narrativa con 2 o 3 opciones, cada una resuelta con una tirada visible (Persuasión para que el troll del puente te deje pasar, Percepción para ver la emboscada) |
| **Hoguera** | Descanso corto: Recuperas la mitad de los PG que te faltan |
| **Cofre** | Botín fijo; a veces es un cofre mordedor |
| **Jefe** | Final de capítulo |

- Los **PG se arrastran** de una escena a otra dentro de la expedición; ahí está la tensión de
  administrarse. En la posada se recupera todo.
- Se puede **volver a la posada en cualquier momento** sin perder nada: Las escenas superadas
  quedan superadas y se continúa desde la última hoguera.
- Duración: 20–40 min por capítulo de historia y 5–10 min por encargo.

### 8.3 Equipo, oro y tiendas

- **Ranuras**: Arma, armadura, escudo (no con armas a dos manos), **3 objetos sintonizados** y un
  **cinturón de 3 frascos**.
- **Armas** con su dado y su característica; las +1 y +2 llegan en el Acto I.
- **Objetos mágicos de ejemplo**: Anillo de protección (+1 CA y salvaciones), Botas de la liebre (barras
  enemigas un 10 % más lentas), Amuleto del trébol (un Escudo extra en cada tablero nuevo), Capa de
  la Ciénaga (ventaja contra Maleficio), Guante del jugador (empiezas cada combate con 3 de maná).
- **Oro**: Solo se gana jugando, y se gasta en equipo, frascos y reconstrucción. **No hay moneda
  premium.**
- **Botín fijo**: Cada jefe suelta su objeto y cada cofre de historia tiene un contenido decidido
  en `data/`. Nada de cajas con probabilidades.

### 8.4 El Sótano sin Fondo (mazmorra infinita)

Brunilda excavó demasiado al ampliar la bodega. Debajo hay pisos y pisos.

- **Pisos generados** con semilla, como los niveles infinitos de Dulce Voltaje: combate, prueba, élite
  y, cada 10 pisos, un jefe. La dificultad sube en dientes de sierra.
- **Escalado**: Los enemigos suben de desafío con el piso; pasado el tope de nivel del héroe, se
  hacen más duros con rasgos de élite y trampas combinadas.
- **Puntos de control** cada 5 pisos: Se sale y se vuelve a entrar ahí. Nunca se pierde lo ganado.
- Premios: Oro, frascos, objetos propios del sótano, trofeos y **dados cosméticos**. Récord de piso
  más profundo por héroe.
- Es el modo para «una más» en ratos muertos, como Dulce Voltaje en Notrunner.

### 8.5 Colección y logros

- **Bestiario**: Ilustración, ficha visible (CA, PG, trampas) y nota de humor de cada monstruo vencido.
- **Baladas de Cosme**: Los logros («Tres críticos en una jugada», «Ganar sin Pociones»…), cada uno
  con una estrofa cantada o recitada.
- **Dados cosméticos**: Juegos de dados con su material (hueso de la Cripta, cristal de la Ciénaga,
  hierro de Morduk). Solo cambian el aspecto; nunca la suerte.
- **Trofeos en la posada**: La cabeza de lobo disecada, el dado roto de Rasca… Decoran la ilustración de la base.

### 8.6 Modo automático: mirar cómo se juega solo

> **Usuario, 03-12-2026**: «Hacer un modo automático en que se juegue solo y tú mires, si quieres una
> experiencia relajante y vistosa. No hace falta que la IA juegue muy bien, porque no hay penalizaciones por
> fallar y se puede reintentar todo lo que quieras».

- Un **interruptor en la pausa y en la cabecera** («Automático»), que se puede activar en cualquier combate,
  prueba o piso del Sótano. Tocar el tablero lo apaga al instante y devuelve el control.
- Juega el **bot del tablero** (el de Dulce Voltaje, `M3Bot`, adaptado al combate en la P2): elige jugadas
  razonables, no óptimas, con una pizca de azar y un **ritmo de espectáculo** (una jugada cada 1,2–2 s, que
  deja ver cada tirada y cada efecto). Usa runas y fija objetivos con reglas sencillas (el enemigo más
  urgente; Furia cuando hay maná).
- **Nada cambia en las reglas ni en los premios**: Mismas tiradas, mismo oro y misma experiencia. Si cae, se
  reintenta solo (Cosme «lo cuenta otra vez») y puede encadenar escenas de la expedición sin pedir nada.
- En **modo tranquilo** el reloj sigue las jugadas del bot, así que el automático nunca va con prisas.
- Es el «acuario» de Notrunner trasladado a este juego, y la maqueta de la P0 ya lo es: se juega sola para
  enseñar los efectos.

### 8.7 Guardado

- Guardado automático **tras cada jugada** (tablero y combate, como Dulce Voltaje) y tras cada escena.
  Al volver a abrir el juego, se continúa en la misma jugada.
- **Tres ranuras de partida**, una por héroe o como se quiera.
- Copia de seguridad de Android (Auto Backup) y **reinicio definitivo** ante la nube, como en Notrunner.

---

## 9. Arte

### 9.1 Dirección

- **Cartoon con volumen**: Proporciones exageradas (cabezas grandes, manos grandes, armas enormes),
  formas legibles en silueta.
- **Una banda de sombra suave** (lila claro, de borde nítido) sobre el color del diseño, con la luz
  siempre desde la izquierda, y un **contorno negro solo alrededor de la silueta**, sin líneas
  interiores (usuario, 02-12-2026: elegida la opción «B2» de tres; §9.2c).
- **Paleta luminosa**: Verdes de pradera, cielos limpios y sombras de color, nunca negras (azules,
  violetas). Cada capítulo tiene su color dominante: verde musgo, ocre de mina, verde agua de
  ciénaga, violeta de cripta y rojo de fortaleza.
- **Animación de 12 fps** con poses muy marcadas (anticipación, golpe, rebote). Recuerda al *stop
  motion* y ahorra memoria.
- **Cámara 3/4 lateral**: Héroe a la izquierda, mirando a la derecha; enemigos a la derecha, mirando
  a la izquierda.

### 9.2 La tubería: ComfyUI → 3D → Blender → sprites

```
ComfyUI (Flux 2 Klein / SDXL)        Hoja de diseño: frente, perfil y espalda, en pose A
        │
        ▼
Imagen a 3D (Hunyuan3D 2.1 o TripoSG,   Malla con forma; textura opcional
en ComfyUI con ROCm)
        │
        ▼
Blender 4.3, sin ventana (blender -b -P)
  · Limpieza: diezmado, cierre de huecos, escala y orientación normalizadas
  · Color plano: proyección del diseño de ComfyUI o pintura de Hunyuan, reducida a manchas planas
  · Rig: Metarig de Rigify ajustado por puntos de referencia y pesos automáticos
         (alternativa: autorig local por IA, como UniRig)
  · Animación: Poses clave por guion (idle, ataque, golpe recibido, conjuro, caída, victoria)
               o reutilizadas de una biblioteca CC0 [verificar licencia]
  · Render: Sombreado toon (Shader to RGB + rampa constante), contorno por casco invertido
            (+ Freestyle para líneas interiores), cámara ortográfica, fondo transparente,
            a 2× del tamaño final
        │
        ▼
tools/arte/: recorte, empaquetado en atlas, reducción a tamaño final
        │
        ▼
Godot: AnimatedSprite2D / atlas
```

- Todo con **semilla fija y guion en `tools/arte/`**, como los encargos de Notrunner: Se regenera
  sin intervención.
- Originales (`.blend`, renders a 2×, salidas de ComfyUI) **al NAS** con `respaldar.sh`.
- Mientras se trabaja el arte, ComfyUI se queda en VRAM hasta que el usuario dé las tandas por buenas
  (directiva de Notrunner).

### 9.2b Lo aprendido en la P0 (02-12-2026)

Probado de punta a punta con Ulf en la RX 6700 XT (`tools/arte/comfy.py`, `tools/blender/preparar.py`,
`toon.py`, `variantes.py`, `tools/arte/mascara.py` y `contorno.py`):

| Paso | Herramienta | Tiempo |
|---|---|---|
| Diseño de frente y de espaldas | FLUX.2 klein, en ComfyUI | ~40 s por imagen |
| Malla | Hunyuan3D 2.1, nativo en ComfyUI (`hunyuan_3d_v2.1.safetensors`, 7,4 GB) | ~5 min |
| Limpieza, color, sombreado y render | Blender 4.3 sin ventana, EEVEE | ~20 s |

Reglas que salen de los fallos:

1. **El diseño de entrada es un render 3D sin contorno**, no un dibujo. Los trazos negros del dibujo,
   proyectados sobre el modelo, caían donde no debían al girarlo (usuario: «Se le forman líneas
   negras raras por el cuerpo»; «debemos partir de un modelo 2D sin outline negro»). Pedirle a klein
   «sin líneas» en estilo dibujo no funciona (solo las adelgaza); pedirle el mismo personaje «como
   render 3D de película de animación», sí. Además, Hunyuan3D saca mejor geometría de un render.
2. **Todo lo que tenga cara mira de frente en el diseño**: El color se proyecta desde delante. La
   cabeza de lobo de Ulf, girada en 3/4 en el dibujo, salió en la malla mirando al frente, con los
   ojos y el hocico pintados de lado (usuario: «Parece que la malla mira a un lado y la textura a otro»).
3. **El diseño se centra en un cuadrado con margen** antes de Hunyuan3D: su codificador recorta el
   cuadrado central, y la primera malla salió sin cabeza ni botas.
4. **El contorno, solo de silueta, sobre el sprite** (en Godot, un shader): El casco invertido de
   Blender asomaba en cada hueco (brazo contra barriga, bajo la barba) como líneas sueltas.
5. **Proyección**: Cada vista solo pinta lo que ve (prueba de rayo) y dentro de su silueta (máscara
   de rembg, encogida 7 px para no coger la luz de borde del render). Los costados, que no ve ninguna,
   toman el color del diseño a su altura. La vista de espaldas de klein no siempre respeta el lado de los
   accesorios: la de Ulf se refleja antes de proyectar.
6. **Normales de sombreado de una copia suavizada**: La banda de sombra sigue los volúmenes y no el
   grano de la malla generada.

Hecho después en la P0 (02/03-12-2026): Esqueleto con pesos automáticos (a ×10 de escala), IK de pies, parpadeo por
capa de color, animaciones a 12 fps de los cuatro héroes (Ulf, Hildur, Theobald y Elowen: reposo, parpadeo, ataque,
golpe y victoria) y del goblin (además, muerte), sus armas (hacha, espada y escudo, bastón, arco y cuchillo),
retratos circulares, gemas, fondo de Musgoviejo, piezas de interfaz y el d20 numerado. Más reglas:

7. **Sin imagen de referencia** al diseñar un personaje nuevo: la de Ulf metía su pelliza y sus trenzas en el goblin.
8. Los **enemigos se renderizan mirando a la izquierda** y con un encuadre más ancho: su caída hacia atrás no cabía.
9. **Nunca generar con ComfyUI mientras otro proceso tenga la CPU al 100 %**: el PC se apagó dos veces (AGENTS.md).

### 9.2c Comparativa de sombreado (02-12-2026)

Con el modelo nuevo se probaron tres: **A**, color del render plano y contorno de silueta; **B2**,
lo mismo con una banda de sombra suave; **C**, cel clásico con el color aplanado por material y dos
bandas. C pierde la cara y queda posterizado, porque el color sale de un render con el sombreado ya
pintado; para hacerlo bien haría falta una textura de color sin luz (por ejemplo, Hunyuan3D-Paint).
**Elegida B2** (usuario).

### 9.3 Qué sale de dónde

| Recurso | Tubería |
|---|---|
| Héroes (4) y monstruos (~25 en el Acto I) | Tubería completa (§9.2) |
| Gemas (6), potenciadores (4) y frascos | Diseño en ComfyUI; modelo por imagen a 3D, o modelado por guion en Blender si la forma es geométrica (moneda, cristal). Render toon con brillo animado |
| **Dados** (d4, d6, d8, d10, d12, d20) | Modelados por guion en Blender (son sólidos geométricos) y **dibujados en 3D en Godot** con el mismo sombreado toon y contorno. La simulación decide el número; la vista elige una tirada física pregrabada en Blender y **cambia el orden de las caras** para que caiga en el resultado decidido |
| Fondos de la arena (uno por lugar, en capas para paralaje) | ComfyUI directo con estilo de render toon y contorno, más un pase de contorno en `tools/arte/` |
| Retratos para los diálogos (con 3–4 expresiones) | Render del busto en Blender, más edición por referencia con Flux 2 Klein para las expresiones (`comfy_editar.py` de Notrunner) |
| Ilustración de la base (antes y después de cada reconstrucción) | ComfyUI con edición por referencia sobre la misma composición |
| Interfaz (marcos, botones, runas, barras) | Diseño en ComfyUI + piezas 9-patch |
| Logotipo, icono y portada | ComfyUI + composición, como Notrunner |

### 9.4 Riesgos y plan B

| Riesgo | Mitigación |
|---|---|
| Hunyuan3D 2.1 no cabe o no arranca en la RX 6700 XT (12 GB, gfx1031). AMD lo documenta en ComfyUI con ROCm y hay una extensión comunitaria (ComfyUI-3D-rocm), pero nadie ha publicado pruebas en RDNA2 | Solo forma, sin pintura (es la parte ligera); probar TripoSG; plan C: Stable Fast 3D o TRELLIS |
| Las mallas de IA salen sucias para animar | Retopología por remallado *voxel* + diezmado en Blender; las proporciones cartoon disimulan los detalles |
| El rig automático falla en cuadrúpedos (lobo, araña) | Rig sencillo hecho a mano por guion para cada familia (cuadrúpedo, araña, sin patas) y animación más simple, con estirar y aplastar |
| EEVEE sin ventana con AMD bajo Wayland | **[verificar]** en la P0; alternativa Cycles con HIP, que con bandas planas renderiza rápido |
| Coherencia entre fondos de ComfyUI y personajes de Blender | Pase común de contorno y paleta en `tools/arte/`; probarlo en la maqueta de la P0 antes de producir |

---

## 10. Sonido y voz

- **Contrato en `docs/SONIDOS.md`**, como en Notrunner: Nombre, duración, bucle y variaciones.
  Provisionales sintetizados mientras no llegan las tomas.
- **Música** con ACE-Step 1.5 (ya está en ComfyUI): Un tema por lugar, uno de combate por lugar y uno
  por jefe, y el de la posada, que cambia al reconstruirla.
- **Efectos** con Stable Audio o AudioCraft: Dados rodando (por material del juego cosmético),
  golpes, cascadas con notas ascendentes (como Dulce Voltaje), críticos y trampas.
- **Voces** con VoiceStudio (OmniVoice): Cosme narra; los jefes, Brunilda y Morduk hablan en las
  escenas clave; el héroe grita en los críticos. **Cada toma se valida con STT** (`faster_whisper`)
  antes de entrar: sin palabras comidas, sin cortes, con la pronunciación correcta. Español e inglés.
- Todo sonido es opcional: Si falta el fichero, el juego sigue.

---

## 11. Técnica

### 11.1 Motor y plataformas

- Godot **4.7.2** (`~/bin/godot-4-fp`), GDScript y `gl_compatibility` en todas las plataformas.
- Android vertical, para cualquier teléfono; demo web para itch y escritorio en ventana vertical.
- 720×1280 lógicos, `canvas_items` y `expand`.
- Código e identificadores en inglés, con comentarios en inglés que explican el porqué. Documentos,
  textos y *commits* en español. Versión `0.<prototipo>.<parche>`.

### 11.2 Qué se reaprovecha de Notrunner

| De Notrunner | A Rune & Roll | Cambios |
|---|---|---|
| `scripts/sim/m3/tablero.gd` (`M3Board`) | `scripts/sim/tablero/tablero.gd` | Medidas variables, tipos con significado, piezas nuevas, pasos de combate |
| `scripts/sim/m3/niveles.gd` | Generador de pruebas y de pisos del sótano | Objetivos renombrados; pisos con combate |
| `scripts/sim/m3/bot.gd` | Bot de calibración | Con modelo de tiempo de pensar (§11.5) |
| `scripts/sim/m3/datos.gd`, `data/m3_formas.json` | Formas de las pruebas | — |
| `scripts/mundo/m3/tablero_vista.gd` | Vista del tablero | Sin las restricciones de pixel art: escala, estirar y aplastar, rotación |
| `scripts/ui/dados_ui.gd` (`DiceTray`) | Idea y formato del registro | La vista nueva usa dados 3D |
| `tools/textos.py` y `textos/` | Igual, con `es` y `en` | — |
| `tools/export_android.sh`, `publicar_version.sh` | Igual | Paquete nuevo; comprobación de permisos intacta |
| `scripts/web.gd`, `scripts/escritorio.gd`, `ajustes.gd`, `sfx.gd`, `registro.gd` | Igual | Ajustes nuevos (modo tranquilo, velocidad de dados, tablero abajo) |
| `tools/arte/comfy_editar.py`, `criba.py`, `respaldar.sh` | Igual | Rutas del NAS nuevas |

### 11.3 Arquitectura

```
scripts/reglas/    PURO: Dice, Rules (ficha, competencia, CA, CD), Hero, Monster, Abilities,
                   Saves, Checks (pruebas de habilidad). Sin nodos.
scripts/sim/       PURO: tablero/ (el motor de Dulce Voltaje adaptado), Battle (el combate: une
                   tablero, reglas y reloj), Expedition, Campaign (historia, base, PX, oro),
                   Shop, Dungeon (el sótano).
scripts/mundo/     Arena (sprites, golpes, cámara), vista del tablero, Dice3D (SubViewport con
                   los dados), base, mapa, escenas narrativas.
scripts/ui/        HUD, runas, pausa, registro de tiradas, ajustes, creación de partida, portada.
data/              héroes, monstruos, habilidades, objetos, expediciones, textos generados.
tools/             arte/ (ComfyUI, Blender, atlas), audio/, textos.py, bot y calibración.
```

**La batalla**, en pseudocódigo:

```gdscript
var battle := Battle.new(hero, encounter, seed)
var r := battle.advance(1.2)      # 1,2 s de tiempo de pensar; puede devolver acciones enemigas
r = battle.swap(Vector2i(3, 4), Vector2i(3, 5))   # pasos del tablero + pasos de combate
r = battle.cast("furia")
battle.set_target(enemy_id)
```

La vista reproduce los pasos en orden, y **solo mientras no hay pasos pendientes** llama a
`advance(dt)` con el tiempo real transcurrido. Así el reloj se para solo durante las animaciones,
sin que la simulación sepa que existen.

### 11.4 Determinismo y pruebas

- La entrada de una batalla es una **lista de (instante, acción)**. La misma semilla y la misma
  lista dan el mismo resultado. Así se graban partidas para pruebas y para reproducir errores.
- Un generador por batalla para los dados y otro para el tablero, los dos guardados con la partida.
  **Nunca** `randf()` ni el reloj para decidir.
- Pruebas sin pantalla: los invariantes del tablero (heredados), las reglas (tiradas, ventaja,
  críticos, salvaciones), el determinismo de la batalla con partidas grabadas y los textos que no desbordan.
- Captura de evidencia en `docs/evidencias/` tras cada cambio visual, mirada a ojo.

### 11.5 Calibración: un bot con tiempo de pensar

El bot de Dulce Voltaje elige jugada; aquí además **tarda** según un perfil:

| Perfil | Tiempo por jugada | Objetivo de victoria en combate normal, a su nivel |
|---|---|---|
| Rápido | ~1,5 s | ≥ 95 % |
| Medio | ~3 s | ≥ 85 % |
| Lento | ~5 s | ≥ 60 % (y ≥ 90 % en dificultad Aprendiz) |
| Tranquilo | — (modo tranquilo) | ≥ 90 % |

Otras metas: combate normal de 60–120 s, élite de 2–3 min, jefe de 3–5 min y una victoria contra
jefe al primer intento del 40–60 % para el perfil medio. Un simulador de campaña
(`tools/simular_campana.gd`) comprueba el ritmo de PX y oro de todo el Acto I, como
`simular_economia.gd` en Notrunner.

---

## 12. Plan por prototipos

Desde el primero, **jugable y vistoso** (filosofía de Notrunner: no hay fases de cimientos invisibles).

| Prot. | Nombre | Qué entra | Se acepta cuando |
|---|---|---|---|
| **P0** | **La tubería** | Puesta a punto de imagen a 3D en ComfyUI con ROCm. Ulf, un goblin, las 6 gemas y un d20 hechos por la tubería real, montados en una **maqueta estática** de la pantalla de combate en Godot | El usuario ve la maqueta y la da por buena; decisión de la tubería final o de su plan B (§9.4) |
| **P1** | **Primer golpe** | Copia del tablero a 8×8 con las 6 gemas; Ulf contra 1–3 goblins; reloj de asaltos, intención, dados 3D, guardia, curas, potenciadores críticos, salvaciones contra muerte, reintento | Se juega un combate entero en el móvil; pruebas de determinismo |
| **P2** | **Cuatro héroes** | Los 4 héroes a nivel 1–2, runas y maná, frascos, grupos, élites, trampas con salvación, modo tranquilo, dificultad, **bot calibrado** | Metas de §11.5 cumplidas |
| **P3** | **La posada** | Base en ruinas, mesa de mapas, capítulo 1 completo (ruta, sucesos, pruebas, hogueras, jefe Rasca), escenas con retrato, tienda, equipo, guardado y ranuras | Capítulo 1 jugable de principio a fin |
| **P4** | **Subir de nivel** | Niveles 1–5 completos, subclases, dotes, capilla, jefes con fases, acciones legendarias y guarida | Un héroe llega a nivel 5 en el simulador con el ritmo previsto |
| **P5** | **Acto I** | Capítulos 2–5, todos los monstruos, reconstrucción de la base, voces, música por lugar, Morduk y el final | Acto I completo con los cuatro héroes |
| **P6** | **El Sótano sin Fondo** | Mazmorra infinita, bestiario, baladas, dados cosméticos, trofeos | Pisos generados validados por el bot |
| **P7** | **Publicación** | Pase bilingüe, accesibilidad, rendimiento en móviles modestos, demo web, escritorio, Play (pruebas internas) e itch | **1.0** |

Cada prototipo cierra con APK en una *release* de GitHub (cuando haya repositorio remoto),
evidencias por Telegram y la documentación al día.

> **Estado (03-12-2026)**: P0 completada y la maqueta evoluciona ya hacia P1/P2 (`0.1.0` en Itch.io privado):
> reglas puras deterministas (`scripts/reglas/reglas.gd`, probadas en `tests/test_reglas.gd`), selector de los
> cuatro héroes con sus runas propias, potenciadores (Filo H/V, Estallido, Dado del Destino), impulso en cascada,
> trampas (escarcha y telaraña), salvaciones contra muerte con reintento de Cosme, modo Tranquilo, registro de
> tiradas y audios importados de Dulce Voltaje (`scripts/ui/sfx.gd`).

---

## 13. Propiedad intelectual

- Las **mecánicas** no se protegen. **No se copia texto** de ningún manual ni SRD, así que no hace
  falta atribución.
- **Nunca** en el juego, las fichas, los vídeos ni los devlogs: «Dungeons & Dragons», «D&D»,
  «Gauntlet», «Puzzle Quest», «Candy Crush» ni nombres de sus editoras. Solo aparecen en este
  documento como referencia.
- Nada de **criaturas o personajes propios de esa marca**: contempladores, desolladores mentales,
  bestias trémulas, osos-lechuza, cubos gelatinosos, tarrascas ni githyanki. Tampoco conjuros con
  nombre de mago (los «de Melf», «de Tasha»…) ni lugares de sus mundos. Sí se usan las criaturas
  del folclore y de la fantasía común (goblin, kobold, orco, hobgoblin, ogro, troll, esqueleto,
  zombi, necrófago, hombre lagarto, araña gigante, cofre mordedor).
- Las clases y razas genéricas (bárbaro, paladín, mago, explorador, elfo, enano) se usan tal cual
  (decisión del usuario: «los arquetipos son tan estándar que no hay que disfrazar razas, clases»).
- Los nombres de héroes, PNJ, lugares y objetos son propios y viven en `textos/` y `data/`.
- Antes de publicar: búsqueda de los nombres del reparto y de los lugares en tiendas, por si chocan
  con otro juego. **[verificar]**

---

## 14. Riesgos y preguntas abiertas

| # | Tema | Situación |
|---|---|---|
| 1 | **Tubería 3D en gfx1031** | Es el riesgo mayor; por eso la P0 es solo eso. Hay plan B (§9.4) |
| 2 | **Equilibrio en tiempo real**: Un jugador rápido hace muchas más acciones por asalto | El bot con perfiles (§11.5) y la CA y los PG de los enemigos. Si no basta: rendimiento decreciente por asalto o enemigos más rápidos en dificultad Leyenda |
| 3 | **Legibilidad** de la arena en 9:16 (512 px) con 4 enemigos y dados | Se prueba en la maqueta de la P0; si no cabe: 3 enemigos como máximo en 9:16, o tablero de 7×7 |
| 4 | **Seis gemas temáticas y el rol**: Oro y Estrella no ayudan en el combate | Es parte del diseño: elegir entre ganar ahora o ganar más. Si en las pruebas resultan ruido, se pueden hacer menos frecuentes (pesos de nacimiento) |
| 5 | **Memoria en Android** con muchas animaciones de sprites | 12 fps, atlas por lugar que se cargan y descargan, tamaño final ajustado a la arena |
| 6 | **Progresión tras el nivel 5** en la 1.0 | Renombre y colección; el Acto II sube el tope |
| 7 | **Nombre del juego** | «Rune & Roll», el mismo en los dos idiomas (usuario, 02-12-2026). Comprobar tiendas antes de publicar, por el parecido con *Rune Dice* |

---

## Anexo A. Así se lee un combate

> *Musgoviejo, escena 2. Ulf (14/14 PG, CA 13) contra dos goblins (CA 15, 7 PG) y un chamán
> goblin (CA 12, 9 PG, Escarcha preparada).*

1. **Iniciativa**: Ulf d20 (12) + 1 = 13. Goblin A 16, Goblin B 9, chamán 11. Goblin A empieza con
   la barra a medias.
2. El jugador ve la intención del chamán (copo de nieve) y toca al chamán para fijarlo como objetivo.
3. Cambia dos gemas y hace un grupo de 3 Espadas. **Espada**: d20 (11) + 5 = 16 contra CA 12 →
   impacto · 1d12 (5) + 3 = 8. El chamán cae.
4. La cascada suelta 3 Escudos: **Guardia**, una carga.
5. Se llena la barra del goblin A: **Cimitarra**: desventaja por la guardia, d20 (17, **6**) + 4 = 10
   contra CA 13 → falla. «¡Ja! Ni con dados cargados», se ríe Ulf.
6. El jugador alinea 4 Espadas en vertical y nace un **Filo horizontal** de Espada. Lo toca:
   limpia la fila, barre 2 Espadas más y su golpe es **crítico** (impacto automático): 2d12 (9, 4)
   + 3 + 2 = 18. El goblin A cae.
7. El goblin B llega con la barra a tres cuartos. Ulf le gana el sprint con un 3 de Pociones que
   no necesitaba y un 3 de Espadas: d20 (**20**) → crítico natural, 2d12 + 3. Golpe de gracia a
   cámara lenta.
8. **Victoria**: 150 PX (50 por cabeza, desafío 1/4) + 6 de Estrellas, 11 de oro y una daga
   (botín fijo del goblin A, que se ve en el bestiario).

## Casual

Casual es un modo de puzles con objetivos y movimientos limitados por nivel. Sus diez primeros niveles guían al jugador y los siguientes se generan por episodios. El tablero lógico admite formas dentro de una cuadrícula de 9×9 y conserva las reglas de Dulce Voltaje. El [plan de Casual](PLAN_MODO_CASUAL.md) recoge los objetivos, las herramientas, la conversión de especiales y el alcance de su progreso.
