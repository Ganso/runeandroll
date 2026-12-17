"""Generate a Markdown report from the fixed-seed, in-scene 0.9.32 experiment."""
from collections import Counter
import csv
from pathlib import Path
from statistics import mean

directory = Path("build/932")
columns = "run hero branch chapter stage hard policy result health turns blocks first second third ultimate".split()
paths = sorted(directory.glob("branch-*.log"))
assert len(paths) == 8
for path in paths:
    log = path.read_text()
    assert "ERROR:" not in log and "WARNING:" not in log, path

with (directory / "battles.csv").open() as f:
    rows = list(csv.DictReader(f, fieldnames=columns))
keys = set()
for row in rows:
    for key in columns[2:]:
        if key not in {"policy", "result"}:
            row[key] = int(row[key])
    keys.add(tuple(row[key] for key in columns[1:7]))
assert len(keys) == len(rows) == 8 * 84 * 2 * 4
assert set(range(1, 71)) == {r["stage"] for r in rows if not r["chapter"]}
assert {r["result"] for r in rows} <= {"win", "health", "moves", "limit"}

def subset(items=rows, **filters):
    return [r for r in items if all(r[k] == v for k, v in filters.items())]

def table(items):
    print("| Grupo | Casos | Victorias | Sin salud | Sin jugadas | Sin resolver | Salud final media | Jugadas medias |")
    print("|---|---:|---:|---:|---:|---:|---:|---:|")
    for title, part in items:
        count = Counter(r["result"] for r in part)
        pct = 100 * count["win"] / len(part)
        print(f'| {title} | {len(part)} | {count["win"]} ({pct:.1f} %) | {count["health"]} | {count["moves"]} | {count["limit"]} | {mean(r["health"] for r in part):.1f} | {mean(r["turns"] for r in part):.1f} |')
    print()

print("""# Rune & Roll 0.9.32 · Prueba de combate

Se ejecutaron 5376 encuentros aislados en la escena de Godot. Cada grupo cubre los 70 niveles y 14 nodos de combate repartidos entre los tres capítulos. Se repitió la misma semilla de cada encuentro para las ocho ramas, las dos dificultades y las cuatro estrategias. La dificultad normal es la más baja disponible.

## Resultados del jugador automático

El porcentaje incluye todos los intentos, también los que alcanzaron el límite de 230 decisiones de la simulación sin terminar. Una decisión puede ser una acción enemiga o una salvación. La columna de jugadas solo contabiliza las decisiones de movimiento del héroe. La salud final se expresa en puntos.
""")
auto = subset(policy="auto")
names = ["Ulf", "Hildur", "Theobald", "Elowen"]
for mode, label in enumerate(["Normal", "Difícil"]):
    data = subset(auto, hard=mode)
    print(f"### {label}\n")
    table([(name, subset(data, chapter=n)) for n, name in enumerate(["Niveles", "Capítulo 1", "Capítulo 2", "Capítulo 3"])])
    table([(name, subset(data, hero=name.lower())) for name in names])
    print("### Resultados por episodio en " + label + "\n")
    table([(f"Niveles {n + 1} a {n + 10}", [r for r in data if not r["chapter"] and n < r["stage"] <= n + 10]) for n in range(0, 70, 10)])
print("## Comparación de estrategias y dificultades\n")
table([(label + " · " + mode, subset(hard=h, policy=policy)) for h,mode in enumerate(["Normal", "Difícil"]) for policy,label in [("auto","Automática"),("attack","Espadas"),("defend","Defensa"),("random","Preferencia aleatoria")]])
print("""## Uso de poderes en automático

Se cuentan decisiones de uso de cada posición, agrupadas por rama. Los bloqueos se detectan cuando se gasta maná al recibir un ataque. Un cero en una posición indica que la estrategia no eligió ese poder. La prueba no calcula el valor de los poderes manuales que requieren señalar una casilla.

| Rama | Victorias de 168 | Primer poder | Segundo poder | Subclase | Definitivo | Bloqueos |
|---|---:|---:|---:|---:|---:|---:|""")
for hero,branches in zip(names,[["Berserker","Lobo"],["Vengadora","Protectora"],["Evocador","Abjurador"],["Cazadora","Guardián"]]):
    for b,branch in enumerate(branches):
        data = subset(auto,hero=hero.lower(),branch=b)
        print("|",hero,branch,"|",len(subset(data,result="win")),"|"," | ".join(str(sum(r[k] for r in data)) for k in columns[11:]+["blocks"]),"|")
print("""
## Cómo leer la prueba

Cada nodo arranca con salud completa, sin compras ni bonificaciones por derrotas. Historia usa niveles de héroe 3, 5 y 7. Las fases usan el nivel previsto por el generador con un mínimo de 3 para disponer de especialización. El héroe recibe Temple en nivel 2 y Fuerza en las siguientes elecciones de atributos. Se mantienen los atributos de entrada durante cada prueba. Las fases del río conservan su semilla propia.

Se juegan los turnos sobre el tablero real. Los cuatro perfiles comparten la selección automática de poderes. La estrategia de ataque busca espadas, la defensiva prioriza pociones y escudos, y la aleatoria sortea el símbolo preferido. El perfil automático usa la rutina del juego. No se sortea uniformemente entre todos los intercambios posibles.

Los resultados sirven para detectar dónde investigar. Una semilla por escenario, sin progresión continuada, tienda, reintentos ni todas las decisiones manuales, no permite estimar la probabilidad de victoria de una persona ni atribuir las diferencias a la fuerza intrínseca de cada héroe.

## Reproducción

Ejecuta `bash tools/comparar_combates.sh` desde el proyecto. El archivo `build/932/battles.csv` recoge cada intento, incluida la causa de derrota. Después ejecuta `python3 tools/resumir_combates.py` para regenerar estas tablas.
""")
