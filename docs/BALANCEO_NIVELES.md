# Balanceo del modo Combate por niveles (0.8.4)

## Objetivo de diseño
El modo **Combate por niveles** funciona como una campaña casual tipo *Candy Crush* justo después de los 8 pasos del tutorial, empezando en el **Nivel 1** (`CombatLevels.FIRST_PROCEDURAL = 1`) y organizado en episodios infinitos de 10 niveles con curva en diente de sierra (`respiro`, `normal`, `dificil`, `jefe`).

Respecto a la versión 0.8.1 (donde el nivel del héroe estaba fijado por episodio y los PX no se acumulaban ni guardaban), en la **0.8.4** se introduce progresión real por héroe y un rebalanceo completo:
- **Progresión persistente por héroe (`progreso_niveles.json`, formato `v: 3`)**:
  - Cada héroe acumula sus propios PX y nivel entre niveles y sesiones (incluidos intentos fallidos), eligiendo subclase al llegar a Nv. 3 y Temple o Fuerza en los demás niveles.
  - Tabla de experiencia dedicada (`CombatLevels.LEVEL_XP`): `[0, 0, 600, 1600, 3200, 5500]` (equivale aproximadamente a Nv. 2 en nivel 4, Nv. 3 en nivel 9, Nv. 4 en nivel 17 y Nv. 5 en nivel 28).
  - Migración automática `v2 -> v3`: Acredita PX retroactivos (`cleared * 175`, hasta el máximo de tabla) al héroe activo manteniendo `level = 1` para que el jugador pueda elegir sus mejoras pendientes una a una.
- **Escalado de enemigos y presupuesto de movimientos**:
  - `hp_mult = 1.35 + 0.62 * log(1.0 + (lvl - 1) / 5.5) + 0.24 * d + (0.20 si lvl >= 28) + 0.008 * max(0, lvl - 28)`
  - Escalado progresivo de CA (`+1` cada 14 niveles, máx. `+3`), ataque (`+1` cada 14 niveles, máx. `+3` + `+1` en jefe desde nivel 20), bonificador de daño (`+1` cada 12 niveles + `+1` en difíciles/jefes desde nivel 18, máx. `+3`) e iniciativa (`0.32` a `0.45`).
  - Presupuesto de movimientos (`14` a `42`) ajustado al daño esperado por movimiento según el nivel estimado del héroe (`CombatLevels.expected_hero_level`).
  - Trampas desde el nivel 3 (`escarcha`), telarañas desde el nivel 5 y bombas desde el nivel 7.

## Simulador Monte Carlo realista (`tools/calibrar_niveles.gd`)
Se evaluaron **600 partidas por nivel y perfil** (`N = 150` por cada uno de los 4 héroes: Ulf, Hildur, Theobald y Elowen) modelando la progresión real del héroe (`expected_hero_level`), runa de subclase desde Nv. 3, compras progresivas de tienda en los perfiles Casual y Óptimo, cascadas realistas (~28–40 % con ventaja por impulso), potenciadores y seguimiento de derrotas por PG (`Muerte PG%`):

| Nivel | Ep | Tag | Forma | Mov | HP Enem | Aleatorio | Casual | Muerte PG% | Óptimo |
|---:|---:|---|---|---:|---:|---:|---:|---:|---:|
| 1 | 1 | respiro | esquinas | 14 | 48 | 14.7% | 74.3% | 0.0% | 94.5% |
| 3 | 1 | normal | escudo | 14 | 51 | 6.2% | 58.5% | 0.0% | 91.2% |
| 5 | 1 | dificil | cruz | 17 | 86 | 0.8% | 30.3% | 2.7% | 76.3% |
| 7 | 1 | normal | esquinas | 20 | 91 | 1.5% | 48.2% | 3.0% | 89.5% |
| 10 | 1 | jefe | hueco | 22 | 114 | 0.0% | 20.0% | 38.8% | 80.8% |
| 11 | 2 | respiro | esquinas | 25 | 112 | 2.3% | 73.7% | 13.2% | 98.7% |
| 15 | 2 | dificil | cuadro8 | 19 | 110 | 0.0% | 34.3% | 14.3% | 88.2% |
| 18 | 2 | dificil | reloj | 19 | 124 | 0.0% | 17.0% | 23.5% | 69.0% |
| 20 | 2 | jefe | pilares | 23 | 140 | 0.0% | 8.5% | 69.8% | 83.3% |
| 25 | 3 | dificil | cuadro8 | 21 | 138 | 0.0% | 8.2% | 56.8% | 69.7% |
| 30 | 3 | jefe | cruz | 22 | 173 | 0.0% | 10.3% | 83.0% | 53.7% |
| 40 | 4 | jefe | hueco | 21 | 176 | 0.0% | 16.8% | 77.0% | 63.8% |
| 50 | 5 | jefe | reloj | 23 | 196 | 0.0% | 13.8% | 79.7% | 87.7% |
| 60 | 6 | jefe | escudo | 23 | 201 | 0.0% | 16.5% | 76.5% | 65.2% |

## Conclusiones
1. **Progresión con peso real**: Subir de nivel y elegir subclase o mejoras de tienda marca la diferencia sin trivializar los episodios avanzados.
2. **Curva de peligro sostenida**: En el perfil Casual, el jefe del Episodio 1 (Nivel 10, `20.0 %` de victorias y `38.8 %` de muertes por PG) y el del Episodio 2 (Nivel 20, `8.5 %` de victorias y `69.8 %` de muertes por PG) exigen combinar escudos, pociones y runas.
3. **Diferenciación de perfiles**: Un jugador aleatorio cae al `0.8 %` en el Nivel 5 y al `0.0 %` a partir del Nivel 15, mientras que el jugador Óptimo mantiene entre `53.7 %` y `98.7 %`.
