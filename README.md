# Rune & Roll

**[Jugar en Itch.io](https://geese-bumps.itch.io/runeandroll) · [Android](https://play.google.com/store/apps/details?id=com.geesebumps.runeandroll) · [Experimentar con el dado / Try the dice](docs/DADO.md)**

| Combate · Combat | Historia · Story | Elige héroe · Pick a hero |
|:---:|:---:|:---:|
| ![Combate en la fragua](docs/play/capturas/captura_2_combate_fragua.png) | ![Mapa del primer capítulo](docs/play/capturas/captura_3_mapa_cap1.png) | ![Selección de héroe](docs/play/capturas/captura_5_selector_heroes.png) |

## Español

Une tres espadas y mira rodar el dado de veinte caras que decide si aciertas. Junta gemas moradas y podrás gastar maná en tus poderes. Con Theobald, quizá prefieras reservarlo para absorber el siguiente golpe.

Puedes resolver puzles en Casual, elegir tu ruta en Historia o superar los 80 niveles de Combate y probar el modo infinito. Juega por turnos o contrarreloj. Gratis, sin anuncios ni compras integradas. Disponible en español e inglés.

En el cuarto capítulo, **Las doce mareas**, los rivales congelan y enredan las gemas que ibas a usar. Puedes elegir un desvío y equilibrar seis pesas con poleas. En el selector de héroe, abre Poderes y evolución para probar otra subclase sin perder experiencia.

En el quinto capítulo, **El cielo sumergido**, elige qué gema combinar primero para limpiar maldiciones o bloquear un hechizo. En Combate, toca **[Ventajas y retos](docs/LIGA.md)** para equipar a cada héroe con una ventaja. Tus estrellas cuentan aunque nunca hayas jugado a Historia.

Abre la **Guía de enemigos** con el botón de ayuda del combate. Mantén pulsado a un rival para leer qué puede hacer en su próxima acción y cómo responder.

**Abrir el proyecto.** Descarga una copia, abre Godot 4.7.2, importa `project.godot` y pulsa F5. Espera a que termine la primera importación. Los recursos del juego ya están incluidos. Para probar una regla sin abrir el tablero, sigue la [guía del dado](docs/DADO.md).

## English

Match three swords and watch a twenty-sided die decide whether you hit. Purple gems give you mana. As Theobald, you can spend it on spells or save it to absorb the next blow.

Solve a Casual puzzle, choose your path through Story mode, or take on 80 combat levels and try endless mode. Play at your own pace or against the clock. Free, with no ads or in-app purchases. Available in English and Spanish.

In chapter five, **The Sunken Sky**, your first match of either marked gem type clears curses or blocks a spell. In Combat, tap **Perks and goals** to choose a perk per hero. Your stars count even if you have never played Story.

In chapter four, **The Twelve Tides**, enemies freeze and trap gems you could use. Take a detour to balance six weights with pulleys. Open Powers and progression in hero selection to try a different subclass without losing experience.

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
