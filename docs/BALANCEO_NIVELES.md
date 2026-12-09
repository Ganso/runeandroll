# Balanceo del modo Combate por niveles (0.9.2)

## Objetivo de diseño
El modo **Combate por niveles** funciona como una campaña casual tipo *Candy Crush* justo después de los 8 pasos del tutorial, empezando en el **Nivel 1** (`CombatLevels.FIRST_PROCEDURAL = 1`) y organizado en episodios infinitos de 10 niveles con curva en diente de sierra (`respiro`, `normal`, `dificil`, `jefe`).

Respecto a la versión 0.8.4, en la **0.9.2** se añade la **4.ª runa definitiva** al alcanzar el Nv. 5 y se retrasa el ritmo de PX para que la 3.ª runa (subclase) llegue en torno a la fase 15 y la 4.ª runa en torno a la fase 30:
- **Progresión persistente por héroe (`progreso_niveles.json`, formato `v: 3`)**:
  - Cada héroe acumula sus propios PX y nivel entre niveles y sesiones (incluidos intentos fallidos), eligiendo subclase al llegar a Nv. 3 y Temple o Fuerza en los demás niveles; al llegar a Nv. 5 desbloquea además su runa definitiva.
  - Tabla de experiencia dedicada (`CombatLevels.LEVEL_XP`): `[0, 0, 900, 2500, 4000, 5300]` (equivale aproximadamente a Nv. 2 en fase 7, Nv. 3 en fase 15, Nv. 4 en fase 23 y Nv. 5 en fase 30).
  - Migración automática `v2 -> v3`: Acredita PX retroactivos (`cleared * 175`, hasta el máximo de tabla) al héroe activo manteniendo `level = 1` para que el jugador pueda elegir sus mejoras pendientes una a una.
- **Escalado de enemigos y presupuesto de movimientos**:
  - `hp_mult = 1.35 + 0.62 * log(1.0 + (lvl - 1) / 5.5) + 0.24 * d + (0.20 si lvl >= 30) + 0.008 * max(0, lvl - 30)`
  - Escalado progresivo de CA (`+1` cada 14 niveles, máx. `+3`), ataque (`+1` cada 14 niveles, máx. `+3` + `+1` en jefe desde nivel 20), bonificador de daño (`+1` cada 12 niveles + `+1` en difíciles/jefes desde nivel 18, máx. `+3`) e iniciativa (`0.32` a `0.45`).
  - Presupuesto de movimientos (`14` a `42`) ajustado al daño esperado por movimiento según el nivel estimado del héroe (`CombatLevels.expected_hero_level`).
  - Trampas desde el nivel 3 (`escarcha`), telarañas desde el nivel 5 y bombas desde el nivel 7.

## Simulador Monte Carlo realista (`tools/calibrar_niveles.gd`)
Se evaluaron **600 partidas por nivel y perfil** (`N = 150` por cada uno de los 4 héroes: Ulf, Hildur, Theobald y Elowen) modelando la progresión real del héroe (`expected_hero_level`), runa de subclase desde Nv. 3, runa definitiva desde Nv. 5, compras progresivas de tienda en los perfiles Casual y Óptimo, cascadas realistas (~28–40 % con ventaja por impulso), potenciadores y seguimiento de derrotas por PG (`Muerte PG%`):

| Nivel | Ep | Tag | Forma | Mov | HP Enem | Aleatorio | Casual | Muerte PG% | Óptimo |
|---:|---:|---|---|---:|---:|---:|---:|---:|---:|
| 1 | 1 | respiro | esquinas | 14 | 48 | 14.7% | 74.3% | 0.0% | 94.5% |
| 3 | 1 | normal | escudo | 14 | 51 | 6.2% | 58.5% | 0.0% | 91.2% |
| 5 | 1 | dificil | cruz | 20 | 86 | 0.5% | 36.3% | 3.0% | 80.0% |
| 7 | 1 | normal | esquinas | 20 | 91 | 2.8% | 47.7% | 4.5% | 86.7% |
| 10 | 1 | jefe | hueco | 24 | 114 | 0.3% | 16.3% | 44.8% | 81.5% |
| 11 | 2 | respiro | esquinas | 28 | 112 | 1.0% | 65.7% | 25.3% | 97.5% |
| 15 | 2 | dificil | cuadro8 | 19 | 110 | 0.0% | 34.0% | 12.8% | 90.3% |
| 18 | 2 | dificil | reloj | 21 | 124 | 0.0% | 18.7% | 45.2% | 69.3% |
| 20 | 2 | jefe | pilares | 25 | 140 | 0.0% | 6.8% | 85.7% | 74.8% |
| 25 | 3 | dificil | cuadro8 | 21 | 138 | 0.0% | 9.0% | 57.5% | 66.5% |
| 30 | 3 | jefe | cruz | 22 | 172 | 0.0% | 12.5% | 82.2% | 55.8% |
| 40 | 4 | jefe | hueco | 21 | 175 | 0.0% | 20.5% | 73.7% | 65.7% |
| 50 | 5 | jefe | reloj | 23 | 195 | 0.2% | 15.5% | 79.0% | 89.2% |
| 60 | 6 | jefe | escudo | 23 | 199 | 0.0% | 17.7% | 75.5% | 64.8% |

## Conclusiones
1. **Progresión con peso real**: Subir de nivel y elegir subclase (en torno a la fase 15) o desbloquear la runa definitiva (en torno a la fase 30) marca la diferencia sin trivializar los episodios avanzados.
2. **Curva de peligro sostenida**: En el perfil Casual, el jefe del Episodio 1 (Nivel 10, `16.3 %` de victorias y `44.8 %` de muertes por PG) y el del Episodio 2 (Nivel 20, `6.8 %` de victorias y `85.7 %` de muertes por PG) exigen combinar escudos, pociones, mejoras de tienda y runas.
3. **Diferenciación de perfiles**: Un jugador aleatorio cae al `0.5 %` en el Nivel 5 y al `0.0 %` a partir del Nivel 15, mientras que el jugador Óptimo mantiene entre `55.8 %` y `97.5 %`.

### Dificultad de combate

El menú de pausa permite elegir Normal (por defecto) o Difícil. Normal reduce a la mitad los PG de los enemigos y devuelve el daño de ataques y bombas al valor anterior a la versión 0.9.13; Difícil conserva el equilibrio posterior. La preferencia se guarda y entra en vigor en la siguiente oleada. El modo Casual es independiente.

**Publicación 0.9.18 (09-12-2026):** selector Normal/Difícil publicado en GitHub Releases y en los canales html5, android, linux, windows y mac de Itch.io. Google Play confirmó el código 918 en producción con estado `completed`; la disponibilidad efectiva depende de Google Play. Pasaron las pruebas headless, incluido el tutorial con los cuatro héroes. El APK declara cero permisos. Ficha de Itch actualizada en español e inglés.
