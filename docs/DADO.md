# Un dado, dos resultados · One die, two outcomes

Una tirada con ventaja lanza dos dados y se queda con el mayor. Con desventaja gana el menor. Vamos a aplicar ambas reglas a la misma pareja de números sin abrir una partida.

An advantage roll keeps the higher of two dice. Disadvantage keeps the lower one. Try both rules on the same pair of numbers without opening a save.

## 1. Preparar · Set up

En una copia del proyecto, guarda este bloque como `prueba_d20.gd` junto a `project.godot`. El archivo es temporal. No edites las reglas del juego.

In a copy of the project, save this block as `prueba_d20.gd` next to `project.godot`. This is a temporary file. Leave the game rules unchanged.

```gdscript
extends SceneTree

const Dice = preload("res://scripts/reglas/reglas.gd")

func _initialize():
    var rng := RandomNumberGenerator.new()
    for advantage in [true, false]:
        rng.seed = 42
        var roll := Dice.roll_d20(rng, advantage, not advantage)
        print(roll["rolls"], " -> ", roll["result"])
    quit()
```

## 2. Ejecutar · Run

```sh
godot --headless --path . --import
godot --headless --path . --script prueba_d20.gd
```

En Godot 4.7.2, la primera línea conserva el 18 y la segunda el 9.

In Godot 4.7.2, the first line keeps 18 and the second keeps 9.

```text
[18, 9] -> 18
[18, 9] -> 9
```

## 3. Experimentar · Experiment

Cambia `42` por otro número. La semilla reinicia la secuencia antes de cada tirada, así que las dos líneas mostrarán la misma pareja. Si los dos dados empatan, ambos resultados coinciden. Prueba después `Dice.roll_d20(rng, true, true)`. Ventaja y desventaja se anulan y solo rueda un dado.

Change `42` to another number. Resetting the seed before each roll gives both lines the same pair of dice. If the dice tie, both results match. Then try `Dice.roll_d20(rng, true, true)`. Advantage and disadvantage cancel each other out and you roll just one die.

Busca `roll_d20` en [las reglas](../scripts/reglas/reglas.gd) y compara los casos de [la prueba automatizada](../tests/test_reglas.gd). Al terminar elimina el archivo temporal y su `.uid` si Godot lo creó.

Find `roll_d20` in [the rules](../scripts/reglas/reglas.gd) and compare the cases in [the automated test](../tests/test_reglas.gd). When done, delete the temporary file and its `.uid` if Godot created one.
