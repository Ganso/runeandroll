# Rune & Roll

**[Jugar en Itch.io](https://geese-bumps.itch.io/runeandroll) · [Android](https://play.google.com/store/apps/details?id=com.geesebumps.runeandroll) · [Experimentar con el dado / Try the dice](docs/DADO.md)**

| Combate · Combat | Historia · Story | Elige héroe · Pick a hero |
|:---:|:---:|:---:|
| ![Combate en la fragua](docs/play/capturas/captura_2_combate_fragua.png) | ![Mapa del primer capítulo](docs/play/capturas/captura_3_mapa_cap1.png) | ![Selección de héroe](docs/play/capturas/captura_5_selector_heroes.png) |

## Español

Une tres espadas y mira rodar el dado de veinte caras que decide si aciertas. Junta gemas moradas y podrás gastar maná en tus poderes. Con Theobald, quizá prefieras reservarlo para absorber el siguiente golpe.

Puedes resolver puzles en Casual, elegir tu ruta en Historia o superar los 80 niveles de Combate y probar el modo infinito. Juega por turnos o contrarreloj. Gratis, sin anuncios ni compras integradas. Disponible en español e inglés.

En el cuarto capítulo, **Las doce mareas**, los rivales congelan y enredan las gemas que ibas a usar. Puedes elegir un desvío y equilibrar seis pesas con poleas. En el selector de héroe, abre Poderes y evolución para probar otra subclase sin perder experiencia.

### ¿Qué hago si un enemigo cambia una gema?

Mantén pulsado al rival para leer qué prepara y cómo responder. También puedes abrir la **Guía de enemigos** desde la ayuda del combate.

Tras completar Las doce mareas llegas al quinto capítulo, **El cielo sumergido**. En Órbita, fíjate en los dos dibujos de abajo. Imagina que ves una poción a la izquierda y un escudo a la derecha.

- Si el hielo te impide hacer una jugada, junta primero tres pociones en línea para quitar el hielo, las redes y las maldiciones del tablero.
- Si el tablero está limpio y esperas un hechizo, junta primero tres escudos en línea. Recuperas hasta tres puntos de maná y bloqueas el próximo hechizo. Un golpe normal aún puede hacerte daño.

Solo cuenta la primera de las dos combinaciones, aunque se forme sola al caer las gemas. Los dibujos son pistas. Haz la jugada en el tablero.

### ¿Y si estoy en Combate por niveles?

Aquí puedes completar **los dos dibujos en orden** desde el nivel 3. En el nivel 4, junta primero tres pociones y después tres escudos para recuperar dos movimientos. Puedes hacer otras jugadas entre medias o ganar sin completar el reto. Abre **[Ventajas y retos](docs/LIGA.md)** en el selector de niveles para elegir una ventaja sin gastar estrellas. Cada héroe progresa en Combate independientemente de Historia.

**Abrir el proyecto.** Descarga una copia, abre Godot 4.7.2, importa `project.godot` y pulsa F5. Espera a que termine la primera importación. Los recursos del juego ya están incluidos. Para probar una regla sin abrir el tablero, sigue la [guía del dado](docs/DADO.md).

## English

Match three swords and watch a twenty-sided die decide whether you hit. Purple gems give you mana. As Theobald, you can spend it on spells or save it to absorb the next blow.

Solve a Casual puzzle, choose your path through Story mode, or take on 80 combat levels and try endless mode. Play at your own pace or against the clock. Free, with no ads or in-app purchases. Available in English and Spanish.

In chapter four, **The Twelve Tides**, enemies freeze and trap gems you could use. Take a detour to balance six weights with pulleys. Open Powers and progression in hero selection to try a different subclass without losing experience.

### What if an enemy changes a gem?

Hold the enemy to read what it plans to do and how to respond. You can also open the enemy guide from combat help.

Finish The Twelve Tides to reach chapter five, **The Sunken Sky**. In Orbit, imagine the two symbols at the bottom show a potion on the left and a shield on the right.

- If ice blocks your move, line up three potions first to clear ice, webs and curses.
- If the board is clear and you expect a spell, line up three shields first to regain up to three mana and block the next spell. A regular hit can still hurt you.

Only the first of those two matches counts, even if falling gems make it for you. Make your move on the board. The symbols are hints.

### What changes in Combat levels?

From level 3, match **both symbols in order**. In level 4, match three potions and then three shields to get two moves back. You can make other moves in between or win without completing the goal. Open **Perks and goals** in level selection to choose a perk without spending stars. Each hero progresses in Combat independently of Story.

**Run the project.** Download a copy, import `project.godot` in Godot 4.7.2, wait for the initial import and press F5. Game assets are included. Try the [dice walkthrough](docs/DADO.md) to explore the rules without opening the board.

## Terminal

Desde la raíz, con Godot en el PATH · From the project root, with Godot on your PATH

```sh
godot --headless --path . --import
godot --headless --path . --script tests/test_reglas.gd
godot --path .
```

[Diseño · Design](docs/GDD.md) · [Interfaz · UI](docs/INTERFAZ.md) · [Reglas · Rules](scripts/reglas/reglas.gd) · [Pruebas · Tests](tests)

## Código y recursos · Code and assets

El código y los recursos propios se ofrecen bajo [MIT](LICENSE). Las fuentes conservan su [licencia DejaVu](assets/legal/DejaVu.txt). Consulta [cómo se hizo el juego](docs/PRODUCCION.md), [cómo colaborar](CONTRIBUTING.md) y [cómo comunicar un problema de seguridad](SECURITY.md).

Original code and assets are available under [MIT](LICENSE). Fonts retain their [DejaVu license](assets/legal/DejaVu.txt). Read about [production and AI tools](docs/PRODUCCION.md), [contributing](CONTRIBUTING.md) and [security reports](SECURITY.md).
