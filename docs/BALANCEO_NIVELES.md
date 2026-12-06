# Balanceo del modo Combate por niveles (0.8.4)

## Objetivo de diseño
El modo **Combate por niveles** funciona como una campaña casual tipo *Candy Crush* justo después de los 8 pasos del tutorial, empezando en el **Nivel 1** (`CombatLevels.FIRST_PROCEDURAL = 1`) y organizado en episodios infinitos de 10 niveles con curva en diente de sierra (`respiro`, `normal`, `dificil`, `jefe`).

Respecto a la versión 0.8.1 (donde el nivel del héroe estaba fijado por episodio y los PX no se acumulaban ni guardaban), en la **0.8.4** se introduce progresión real por héroe y un rebalanceo completo:
- **Progresión persistente por héroe (`progreso_niveles.json`, formato `v: 3`)**:
  - Cada héroe acumula sus propios PX y nivel entre niveles y sesiones (incluidos intentos fallidos), eligiendo subclase al llegar a Nv. 3 y Temple o Fuerza en los demás niveles.
  - Tabla de experiencia dedicada (`CombatLevels.LEVEL_XP`): `[0, 0, 600, 1600, 3200, 5500]` (equivale aproximadamente a Nv. 2 en nivel 4, Nv. 3 en nivel 9, Nv. 4 en nivel 17 y Nv. 5 en nivel 28).
  - Migración automática `v2 -> v3`: Acredita PX retroactivos (`cleared * 175`, hasta el máximo de tabla) al héroe activo manteniendo `level = 1` para que el jugador pueda elegir sus mejoras pendientes una a una.
- **Escalado de enemigos y presupuesto de movimientos**:
  - `hp_mult = 1.08 + 0.46 * log(1.0 + (lvl - 1) / 6.5) + 0.18 * d + (0.12 si lvl >= 28) + 0.005 * max(0, lvl - 28)`
  - Escalado progresivo de CA (`+1` cada 14 niveles, máx. `+3`), ataque (`+1` cada 14 niveles, máx. `+3` + `+1` en jefe desde nivel 20), bonificador de daño (`+1` cada 12 niveles + `+1` en difíciles/jefes desde nivel 18, máx. `+3`) e iniciativa (`0.32` a `0.45`).
  - Presupuesto de movimientos (`13` a `38`) ajustado al daño esperado por movimiento según el nivel estimado del héroe (`CombatLevels.expected_hero_level`).
  - Trampas desde el nivel 3 (`escarcha`), telarañas desde el nivel 5 y bombas desde el nivel 7.

## Simulador Monte Carlo realista (`tools/calibrar_niveles.gd`)
Se evaluaron **600 partidas por nivel y perfil** (`N = 150` por cada uno de los 4 héroes: Ulf, Hildur, Theobald y Elowen) modelando la progresión real del héroe (`expected_hero_level`), runa de subclase desde Nv. 3, compras progresivas de tienda en los perfiles Casual y Óptimo, cascadas realistas (~28–40 % con ventaja por impulso), potenciadores y seguimiento de derrotas por PG (`Muerte PG%`):

| Nivel | Ep | Tag | Forma | Mov | HP Enem | Aleatorio | Casual | Muerte PG% | Óptimo |
|---:|---:|---|---|---:|---:|---:|---:|---:|---:|
| 1 | 1 | respiro | esquinas | 13 | 38 | 25.8% | 82.0% | 0.0% | 96.5% |
| 3 | 1 | normal | escudo | 13 | 40 | 15.7% | 74.5% | 0.0% | 93.2% |
| 5 | 1 | dificil | cruz | 14 | 65 | 2.2% | 42.8% | 1.2% | 82.0% |
| 7 | 1 | normal | esquinas | 17 | 69 | 6.2% | 59.5% | 1.5% | 92.0% |
| 10 | 1 | jefe | hueco | 18 | 86 | 0.3% | 32.8% | 28.5% | 88.8% |
| 11 | 2 | respiro | esquinas | 21 | 87 | 5.2% | 80.2% | 8.3% | 99.8% |
| 15 | 2 | dificil | cuadro8 | 16 | 83 | 0.3% | 51.3% | 5.2% | 92.3% |
| 18 | 2 | dificil | reloj | 16 | 94 | 0.0% | 30.0% | 16.2% | 82.5% |
| 20 | 2 | jefe | pilares | 19 | 105 | 0.0% | 19.2% | 55.2% | 76.5% |
| 25 | 3 | dificil | cuadro8 | 17 | 102 | 0.0% | 22.0% | 43.3% | 82.3% |
| 30 | 3 | jefe | cruz | 18 | 128 | 0.3% | 23.2% | 70.5% | 71.8% |
| 40 | 4 | jefe | hueco | 17 | 129 | 0.0% | 35.2% | 58.7% | 80.8% |
| 50 | 5 | jefe | reloj | 19 | 143 | 0.0% | 31.3% | 63.0% | 94.0% |
| 60 | 6 | jefe | escudo | 19 | 146 | 0.2% | 31.7% | 61.8% | 84.3% |

## Conclusiones
1. **Progresión con peso real**: Subir de nivel y elegir subclase o mejoras de tienda marca la diferencia sin trivializar los episodios avanzados.
2. **Curva de peligro sostenida**: En el perfil Casual, el jefe del Episodio 1 (Nivel 10, `32.8 %` de victorias y `28.5 %` de muertes por PG) y el del Episodio 2 (Nivel 20, `19.2 %` de victorias y `55.2 %` de muertes por PG) exigen combinar escudos, pociones y runas.
3. **Diferenciación de perfiles**: Un jugador aleatorio cae al `2.2 %` en el Nivel 5 y al `0.0–0.3 %` a partir del Nivel 10, mientras que el jugador Óptimo mantiene entre `71.8 %` y `99.8 %`.
