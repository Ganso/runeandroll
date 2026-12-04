# Estudio de Balanceo: Modo Combate por Niveles (`0.8.0`)

**Fecha:** 04-12-2026  
**Generador:** [niveles_combate.gd](file:///home/ganso/codigo/runeandroll/scripts/sim/niveles_combate.gd) (`CombatLevels`)  
**Herramienta:** [calibrar_niveles.gd](file:///home/ganso/codigo/runeandroll/tools/calibrar_niveles.gd) (`N = 150` simulaciones por héroe × perfil × nivel = `600` partidas por nivel y perfil)

---

## 1. Diseño de progresión (estilo Dulce Voltaje)

A partir del final del tutorial de 8 pasos (**Nivel 9** en adelante), el modo **Combate por niveles** genera niveles infinitos deterministas por semilla (`n * 1000003 + 17`) en episodios de **10 niveles**:

- **Curva en diente de sierra por episodio (`idx = (n - 9) % 10`)**:
  - `idx == 0` → **Respiro** (inicio accesible del episodio, 5 colores en el Ep. 1).
  - `idx in [4, 7]` → **Difícil** (pico táctico con más trampas/bombas y límite de movimientos ajustado).
  - `idx == 9` → **Jefe** (siempre incluye a **Rasca** con escoltas, fase 2 y bombas).
  - Resto → **Normal**.
- **Desbloqueo progresivo con todos los enemigos actuales**:
  - `Nivel 9+`: Goblin, Araña, Trampero, Chamán y rotación de las formas de tablero sin repetir consecutivas.
  - `Nivel 11+`: Trampas iniciales de **Escarcha**.
  - `Nivel 13+`: **Esqueleto** (con reanimación) y **Telarañas** iniciales.
  - `Nivel 15+`: **Artificiero** y **Bombas** iniciales con mecha.
  - `Nivel 18, 28, 38…`: **Jefe Rasca**.
- **Por qué ya no es trivial**: Se añade **límite de movimientos** (`14–33` según la vida rival y la etiqueta del nivel), avance de iniciativa enemiga por turno (`init_step = 0.32–0.42`) y trampas iniciales, obligando a priorizar objetivos, desactivar bombas y gestionar Escudos/Pociones/Runas.

---

## 2. Hallazgo durante la calibración (`Antes` vs `Después`)

- **Primera pasada (`total_hp / 4.3` movimientos, `hp_mult` lineal sin tope):** En tablero de 6 colores el daño medio real por jugada es ~`2.55` (no `4.3`), por lo que a partir del nivel 18 incluso el bot `Óptimo` caía al `0 %–14 %` por falta de movimientos.
- **Ajuste aplicado:** Presupuesto de movimientos calibrado sobre `total_hp / 2.55 * holgura` (`1.26` respiro, `1.04` normal, `0.92` difícil, `0.96` jefe), escalado asintótico de `hp_mult` (`0.78..1.22`) y cadencia enemiga `0.32..0.42`.

---

## 3. Resultados finales verificados (N = 600 por perfil y nivel)

| Nivel | Ep. | Etiqueta | Forma | Mov. | PG Enem. | Aleatorio | Casual | Óptimo |
|---:|---:|---|---|---:|---:|---:|---:|---:|
| 9 | 1 | `respiro` | `esquinas` | 14 | 28 | 33.5 % | **79.2 %** | **96.3 %** |
| 11 | 1 | `normal` | `esquinas` | 14 | 30 | 22.3 % | **71.3 %** | **93.0 %** |
| 13 | 1 | `dificil` | `puente` | 16 | 43 | 7.0 % | **37.7 %** | **75.3 %** |
| 15 | 1 | `normal` | `cuadro8` | 16 | 40 | 9.8 % | **48.8 %** | **86.8 %** |
| 18 | 1 | `jefe` | `reloj` | 19 | 50 | 2.5 % | **15.7 %** | **74.0 %** |
| 19 | 2 | `respiro` | `esquinas` | 15 | 30 | 32.5 % | **81.8 %** | **96.5 %** |
| 23 | 2 | `dificil` | `hueco` | 20 | 55 | 1.7 % | **17.7 %** | **74.2 %** |
| 28 | 2 | `jefe` | `escudo` | 27 | 72 | 0.0 % | **5.0 %** | **53.7 %** |
| 29 | 3 | `respiro` | `pilares` | 25 | 50 | 18.8 % | **65.5 %** | **94.8 %** |
| 33 | 3 | `dificil` | `pilares` | 18 | 50 | 6.8 % | **36.7 %** | **84.2 %** |
| 38 | 3 | `jefe` | `escudo` | 29 | 76 | 0.2 % | **4.0 %** | **43.3 %** |
| 48 | 4 | `jefe` | `cuadro8` | 31 | 82 | 0.5 % | **4.7 %** | **42.8 %** |
| 59 | 6 | `respiro` | `hueco` | 31 | 62 | 20.0 % | **59.5 %** | **89.2 %** |
| 63 | 6 | `dificil` | `hueco` | 22 | 62 | 5.0 % | **27.2 %** | **82.7 %** |
| 68 | 6 | `jefe` | `esquinas` | 33 | 87 | 0.2 % | **3.2 %** | **38.2 %** |

**Conclusión:** Jugar al azar fracasa (`0–7 %` en niveles difíciles/jefes), un jugador casual avanza con ritmo cómodo en respiros/normales (`49–82 %`) y siente presión real en picos difíciles, y jugar tácticamente (objetivos prioritarios, bombas, runas y combos de 4+) logra un **38 %–96 %** estable incluso en el episodio 6.
