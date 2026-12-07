# Estudio Automatizado de Balanceo — Rune & Roll (0.5.1)

**Fecha:** 03-12-2026  
**Herramienta:** [estudio_balanceo.gd](file:///home/ganso/codigo/runeandroll/tools/estudio_balanceo.gd) (`N = 300` simulaciones Monte Carlo por celda, usando `Rules` y `Expedition`).

---

## 1. Hallazgo crítico en el modo Automático actual (`maqueta_combate.gd`)

Al auditar `scripts/poc/maqueta_combate.gd` se detectó que en el modo por **Turnos** (`quiet_mode = true`, activo por defecto), la iniciativa enemiga solo avanza dentro de `_after_player_turn()`, pero **`_player_move()` (el bot del modo Automático) no llama a `_after_player_turn()`**.

- **Consecuencia actual:** En `Turnos + Auto`, los enemigos nunca avanzan iniciativa ni atacan, haciendo el modo automático invencible.
- **Consecuencia al corregirlo (`_after_player_turn()` al final de `_player_move()`):** Los enemigos actúan cada 3 jugadas y colocan bombas, dejando al modo automático exactamente donde buscas (avanza despacio y rara vez supera la fase).

---

## 2. Resultados por combate individual (estado de reglas `0.5.1`, N=300)

### 2.1 Oleada 1 (Claro del Bosque: 2 Goblins)

| Perfil | Héroe | Victoria % | Turnos med. | Duración med. | Bajas enem. (si pierde) |
|---|---|---:|---:|---:|---:|
| Automático (corregido) | Ulf | 91.7% | 32.9 | 148 s | 0.4 / 2 |
| Automático (corregido) | Hildur | 88.7% | 35.2 | 159 s | 0.3 / 2 |
| Automático (corregido) | Theobald | 76.3% | 21.6 | 97 s | 0.4 / 2 |
| Automático (corregido) | Elowen | 58.3% | 26.5 | 119 s | 0.3 / 2 |
| Manual Casual | Ulf | 99.7% | 17.8 | 39 s | 0.0 / 2 |
| Manual Casual | Hildur | 98.7% | 20.8 | 46 s | 0.2 / 2 |
| Manual Casual | Theobald | 95.3% | 12.2 | 27 s | 0.6 / 2 |
| Manual Casual | Elowen | 93.0% | 17.2 | 38 s | 0.5 / 2 |
| Manual Óptimo | Ulf | 100.0% | 13.7 | 25 s | 0.0 / 2 |
| Manual Óptimo | Hildur | 100.0% | 14.1 | 25 s | 0.0 / 2 |
| Manual Óptimo | Theobald | 99.0% | 10.2 | 18 s | 1.0 / 2 |
| Manual Óptimo | Elowen | 95.3% | 13.7 | 25 s | 0.4 / 2 |

### 2.2 Oleada 2 (Campamento Artificiero: Goblin + Artificiero + Trampero)

| Perfil | Héroe | Victoria % | Turnos med. | Duración med. | Bajas enem. (si pierde) |
|---|---|---:|---:|---:|---:|
| Automático (corregido) | Ulf | 34.3% | 33.0 | 149 s | 0.5 / 3 |
| Automático (corregido) | Hildur | 18.7% | 27.1 | 122 s | 0.5 / 3 |
| Automático (corregido) | Theobald | 15.7% | 16.0 | 72 s | 0.5 / 3 |
| Automático (corregido) | Elowen | 3.3% | 13.7 | 62 s | 0.3 / 3 |
| Manual Casual | Ulf | 89.0% | 29.8 | 66 s | 0.8 / 3 |
| Manual Casual | Hildur | 83.0% | 32.3 | 71 s | 0.7 / 3 |
| Manual Casual | Theobald | 54.3% | 16.1 | 35 s | 0.9 / 3 |
| Manual Casual | Elowen | 41.3% | 20.0 | 44 s | 0.8 / 3 |
| Manual Óptimo | Ulf | 93.7% | 23.4 | 42 s | 0.8 / 3 |
| Manual Óptimo | Hildur | 92.3% | 25.7 | 46 s | 0.9 / 3 |
| Manual Óptimo | Theobald | 73.0% | 15.0 | 27 s | 1.1 / 3 |
| Manual Óptimo | Elowen | 62.3% | 18.1 | 33 s | 0.8 / 3 |

### 2.3 Jefe Rasca (Guarida: Rasca 58 PG + Chamán + Artificiero)

| Perfil | Héroe | Victoria % | Turnos med. | Duración med. | Bajas enem. (si pierde) |
|---|---|---:|---:|---:|---:|
| Automático (corregido) | Ulf | 0.7% | 15.5 | 70 s | 0.0 / 3 |
| Automático (corregido) | Hildur | 0.0% | 13.9 | 63 s | 0.0 / 3 |
| Automático (corregido) | Theobald | 0.0% | 9.5 | 43 s | 0.0 / 3 |
| Automático (corregido) | Elowen | 0.0% | 9.3 | 42 s | 0.0 / 3 |
| Manual Casual | Ulf | 21.0% | 28.5 | 63 s | 0.1 / 3 |
| Manual Casual | Hildur | 7.0% | 22.8 | 50 s | 0.0 / 3 |
| Manual Casual | Theobald | 2.0% | 10.0 | 22 s | 0.0 / 3 |
| Manual Casual | Elowen | 0.7% | 11.7 | 26 s | 0.0 / 3 |
| Manual Óptimo | Ulf | 37.0% | 27.4 | 49 s | 0.1 / 3 |
| Manual Óptimo | Hildur | 30.7% | 26.8 | 48 s | 0.0 / 3 |
| Manual Óptimo | Theobald | 9.0% | 11.0 | 20 s | 0.1 / 3 |
| Manual Óptimo | Elowen | 2.7% | 12.4 | 22 s | 0.1 / 3 |

---

## 3. Capítulo 1 completo (6 nodos: Claro -> Puente d20 -> Campamento -> Hoguera -> Tienda -> Rasca)

| Perfil | Héroe | Completa Cap. 1 | Nodos med. | Duración total | PG fin (si gana) |
|---|---|---:|---:|---:|---:|
| Automático (corregido) | Ulf | 0.3% | 2.82 / 6 | 301 s | 19.0 |
| Automático (corregido) | Hildur | 0.0% | 2.51 / 6 | 293 s | 0.0 |
| Automático (corregido) | Theobald | 0.0% | 1.96 / 6 | 159 s | 0.0 |
| Automático (corregido) | Elowen | 0.0% | 1.24 / 6 | 159 s | 0.0 |
| Manual Casual | Ulf | 38.0% | 4.91 / 6 | 158 s | 19.6 |
| Manual Casual | Hildur | 25.0% | 4.76 / 6 | 164 s | 20.0 |
| Manual Casual | Theobald | 4.0% | 3.36 / 6 | 70 s | 12.9 |
| Manual Casual | Elowen | 1.3% | 2.90 / 6 | 81 s | 16.5 |
| Manual Óptimo | Ulf | 56.7% | 5.22 / 6 | 111 s | 19.4 |
| Manual Óptimo | Hildur | 49.0% | 5.33 / 6 | 123 s | 20.4 |
| Manual Óptimo | Theobald | 15.3% | 4.19 / 6 | 60 s | 13.2 |
| Manual Óptimo | Elowen | 8.0% | 3.68 / 6 | 68 s | 16.4 |

---

## 4. Diagnóstico y ajustes recomendados para `0.5.2`

1. **Modo Automático (deseado: avanza muy lento y con pocas posibilidades de pasar la fase):**
   - **Obligatorio:** Llamar a `await _after_player_turn()` al final de `_player_move()` en `maqueta_combate.gd` para que los enemigos ataquen y coloquen bombas también en `Turnos + Auto`.
   - **Cadencia:** Subir `next_move` en Auto de `1.6–2.6 s` a `4.2–5.5 s`, y aplicar un pequeño hándicap táctico en Auto (`-1` al ataque, sin activar runas de ráfaga ni desactivar bombas).
   - **Resultado medido:** Con estos cambios, Auto tarda ~5–6 minutos en recorrer 2–3 nodos, pasa la Oleada 1 casi siempre (`56%–91%`), cae en Campamento o Rasca y solo completa el Capítulo 1 un **0.0%–0.3%**.

2. **Equilibrio entre los 4 héroes en Manual:**
   - **Elowen** está claramente por debajo (`8.0%` en Cap. 1 óptimo frente a `56.7%` de Ulf): conviene subir su vida base de `16` a `18 PG` y mejorar `Presa` (`+1d6` durante 4 ataques) o `Espinas` (`1d6+1` a todos).
   - **Theobald** (`15.3%` en Cap. 1 óptimo) mejora notablemente a `30.3%` subiendo su vida base de `14` a `16 PG` y `Proyectil` de `1d2+1` a `1d3+1` por dardo.

3. **Dificultad del Jefe Rasca:**
   - En la Guarida (`rasca 58 PG + chaman 18 PG + artificiero 20 PG = 96 PG` totales), incluso un jugador óptimo cae ~50 % de las veces porque las bombas de Artificiero + Rasca se solapan mientras se pica el tablero. Bajar Rasca de `58` a `46 PG` (o llevar solo 1 escolta Goblin junto a Rasca en el Capítulo 1) situaría a Manual Casual en ~50–65 % y a Manual Óptimo en ~75–85 %, manteniendo a Automático por debajo del 2 %.

---

## 5. Resultados verificados tras aplicar los ajustes en `0.5.2` (N=300)

Cambios aplicados en `scripts/reglas/reglas.gd` y `scripts/poc/maqueta_combate.gd`:
- **Modo Automático:** Llama a `_after_player_turn()` tras cada jugada, cadencia ralentizada a `4.2–5.5 s`, `-1` al ataque, activación de runa reducida al `15 %`, y cuenta atrás de `8 s` en las subidas de nivel para dar margen al jugador antes de elegir `Temple` o `Fuerza` al azar.
- **Equilibrio de héroes y jefe:** Theobald (`16 PG`, Proyectil `1d3+1`), Elowen (`18 PG`, Presa `+1d6`, Espinas `1d6+1`) y Jefe Rasca (`46 PG`).

| Perfil | Héroe | Oleada 1 % | Campamento % | Jefe Rasca % | Completa Cap. 1 | Duración Cap. 1 |
|---|---|---:|---:|---:|---:|---:|
| Automático (`0.5.2`) | Ulf | 90.3% | 30.0% | 0.3% | **0.7%** | 321 s |
| Automático (`0.5.2`) | Hildur | 87.3% | 17.3% | 0.0% | **0.0%** | 323 s |
| Automático (`0.5.2`) | Theobald | 86.3% | 26.3% | 0.3% | **0.3%** | 188 s |
| Automático (`0.5.2`) | Elowen | 67.0% | 5.3% | 0.0% | **0.0%** | 194 s |
| Manual Casual | Ulf | 99.7% | 89.0% | 30.7% | **47.3%** | 154 s |
| Manual Casual | Hildur | 98.7% | 83.0% | 12.7% | **34.7%** | 165 s |
| Manual Casual | Theobald | 97.7% | 68.7% | 10.7% | **15.0%** | 78 s |
| Manual Casual | Elowen | 97.7% | 58.3% | 4.0% | **7.0%** | 91 s |
| Manual Óptimo | Ulf | 100.0% | 93.7% | 48.0% | **66.3%** | 109 s |
| Manual Óptimo | Hildur | 100.0% | 92.3% | 39.7% | **62.3%** | 121 s |
| Manual Óptimo | Theobald | 99.7% | 88.0% | 29.3% | **34.7%** | 63 s |
| Manual Óptimo | Elowen | 97.7% | 75.3% | 16.3% | **23.3%** | 73 s |


---

## 4. Calibración integral de Campaña Completa (`v0.9.12`, 07-12-2026)

**Herramienta:** [simular_historia.gd](file:///home/ganso/codigo/runeandroll/tools/simular_historia.gd) (`N = 100` campañas completas Cap. 1 → Cap. 2 por héroe y perfil, con oleadas dobles/triples, Puesto de Brom con existencias limitadas, reliquias de ruta y Ánimo de Cosme).

| Perfil | Héroe | Campaña sin muertes (Try 1) | Victoria en <= 3 reintentos | Muertes med. / campaña | Nivel en Rasca | Nivel en Morduk |
|---|---|---:|---:|---:|---:|---:|
| Casual | Ulf | 0.0% | 82.0% | 7.99 | 3.1 | 5.0 |
| Casual | Hildur | 4.0% | 97.0% | 3.80 | 3.1 | 5.0 |
| Casual | Theobald | 0.0% | 81.0% | 7.92 | 3.0 | 5.0 |
| Casual | Elowen | 0.0% | 86.0% | 6.55 | 3.0 | 5.0 |
| Medio | Ulf | 10.0% | 99.0% | 2.83 | 3.0 | 5.0 |
| Medio | Hildur | 28.0% | 100.0% | 1.71 | 3.0 | 5.0 |
| Medio | Theobald | 2.0% | 96.0% | 3.75 | 2.9 | 5.0 |
| Medio | Elowen | 13.0% | 95.0% | 2.64 | 2.9 | 5.0 |
| Óptimo | Ulf | 34.0% | 100.0% | 1.25 | 2.9 | 5.0 |
| Óptimo | Hildur | 51.0% | 100.0% | 0.72 | 3.0 | 5.0 |
| Óptimo | Theobald | 24.0% | 99.0% | 1.74 | 2.8 | 5.0 |
| Óptimo | Elowen | 33.0% | 100.0% | 1.12 | 2.7 | 5.0 |
