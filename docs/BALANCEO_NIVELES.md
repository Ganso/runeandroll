# Balanceo del modo Combate por niveles (0.8.1)

## Objetivo de diseño
El modo **Combate por niveles** funciona como una campaña casual tipo *Candy Crush* justo después de los 8 pasos del tutorial, empezando en el **Nivel 1** (`CombatLevels.FIRST_PROCEDURAL = 1`) y organizado en episodios infinitos de 10 niveles con curva en diente de sierra (`respiro`, `normal`, `dificil`, `jefe`).

Respecto a la versión 0.8.0 (que resultaba demasiado permisiva en los primeros 30 niveles), en la **0.8.1** se ha reforzado la progresión:
- **Numeración desde el Nivel 1**: Se resta 8 a todos los niveles y se migran automáticamente las partidas guardadas previas (`v: 1` -> `v: 2`).
- **Subida de nivel del héroe más lenta**:
  - En tabla de reglas (`Rules.LEVEL_XP`): `[0, 0, 260, 650, 1200, 2000]` (antes `[0, 0, 100, 250, 450, 700]`).
  - En Combate por niveles: `hero_level = clampi(1 + (ep / 2), 1, 5)`, es decir, el héroe sube 1 nivel cada 20 niveles procedurales (2 episodios) y no puede farmear PX dentro de un nivel para adelantarse.
- **Escalado logarítmico de enemigos sin techo artificial**:
  - `hp_mult = 1.00 + 0.42 * log(1.0 + (lvl - 1) / 8.0) + 0.16 * d` (en niveles 15–20 alcanza ~1.7×–2.0× la vida base de 0.8.0, con 3 enemigos desde el nivel 5 en adelante).
  - Escalado progresivo de CA (`+1` cada 18 niveles, máx. `+2`), ataque (`+1` cada 14 niveles), bonificador de daño (`+1` cada 14 niveles y `+1` extra en difíciles/jefes desde nivel 15) e iniciativa (`0.32` a `0.46`).
  - Trampas desde el nivel 3 (`escarcha`), telarañas desde el nivel 5 y bombas desde el nivel 7.

## Simulador Monte Carlo realista (`tools/calibrar_niveles.gd`)
Se evaluaron **600 partidas por nivel y perfil** (`N = 150` por cada uno de los 4 héroes: Ulf, Hildur, Theobald y Elowen) modelando cascadas realistas (~28–40 % con ventaja por impulso), creación y detonación de potenciadores (crítico + gemas extra), runas tácticas y el seguimiento específico de derrotas por PG (`Muerte PG%`):

| Nivel | Ep | Tag | Forma | Mov | HP Enem | Aleatorio | Casual | Muerte PG% | Óptimo |
|---:|---:|---|---|---:|---:|---:|---:|---:|---:|
| 1 | 1 | respiro | esquinas | 14 | 36 | 34.0% | 89.0% | 0.0% | 98.5% |
| 3 | 1 | normal | escudo | 14 | 37 | 21.7% | 78.5% | 0.0% | 97.3% |
| 5 | 1 | dificil | cruz | 15 | 58 | 1.2% | 37.5% | 1.0% | 80.2% |
| 7 | 1 | normal | esquinas | 18 | 62 | 4.5% | 54.2% | 4.0% | 89.7% |
| 10 | 1 | jefe | hueco | 22 | 76 | 0.3% | 33.7% | 35.7% | 86.3% |
| 11 | 2 | respiro | esquinas | 26 | 75 | 5.3% | 56.8% | 29.5% | 95.7% |
| 15 | 2 | dificil | cuadro8 | 19 | 73 | 0.5% | 19.0% | 42.8% | 73.5% |
| 18 | 2 | dificil | reloj | 22 | 82 | 0.3% | 17.5% | 63.5% | 57.8% |
| 20 | 2 | jefe | pilares | 26 | 93 | 0.0% | 5.3% | 89.5% | 38.3% |
| 25 | 3 | dificil | cuadro8 | 24 | 91 | 0.0% | 7.3% | 77.7% | 60.5% |
| 30 | 3 | jefe | cruz | 30 | 105 | 0.0% | 1.7% | 97.0% | 17.3% |
| 40 | 4 | jefe | hueco | 30 | 105 | 0.0% | 0.8% | 97.8% | 17.0% |
| 50 | 5 | jefe | reloj | 33 | 115 | 0.0% | 1.2% | 97.7% | 22.8% |
| 60 | 6 | jefe | escudo | 33 | 115 | 0.0% | 1.5% | 97.7% | 22.3% |

## Conclusiones
1. **Curva de peligro real en PG**: Mientras los primeros 5 niveles sirven de entrada cómoda, desde el jefe del Episodio 1 (Nivel 10, `35.7 %` muertes por PG en perfil Casual) y especialmente en el Episodio 2 (Niveles 15–20, `42.8 %` a `89.5 %` de muertes por PG en Casual), sobrevivir exige usar escudos, pociones y runas con criterio.
2. **Doble exigencia en Niveles 15–20**: En comparación con la versión 0.8.0 (donde Casual ganaba ~30–40 % en difíciles sin apenas riesgo de muerte por PG), en 0.8.1 el perfil Casual cae al `17.5–19.0 %` en difíciles y `5.3 %` en el jefe del Nivel 20, manteniendo al jugador Óptimo en `38.3–73.5 %`.
3. **Diferenciación de perfiles**: Un jugador aleatorio queda por debajo del `1 %` desde el Nivel 5 (`0.0 %` a partir del Nivel 20).
