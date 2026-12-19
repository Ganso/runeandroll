# Informe de cambios al planning de marketing de Rune & Roll (MiroFish `qwen2.5:14b`)

**Fecha:** 19 de diciembre de 2026  
**Base comparada:**
- **Planning anterior:** [`play/TEXTOS_CAMPANA_0931.md`](play/TEXTOS_CAMPANA_0931.md) y Shorts de `tools/video/montar_shorts_0931.py`.
- **Nuevo sistema:** 126 respuestas de agentes escépticos en MiroFish (`sim_9a354374fe56`, `qwen2.5:14b`, [`ESTRATEGIA_MARKETING_MIROFISH.md`](ESTRATEGIA_MARKETING_MIROFISH.md)).

---

## 1. Resumen ejecutivo: qué ha cambiado realmente

El planning anterior ya era sólido en producto y enlaces, pero **usaba el mismo mensaje en todos los canales** y abusaba de la etiqueta **«Anti-F2P» / «Zero monetization»** como gancho principal. El sistema de MiroFish + entrevistas obligó a corregir **5 puntos clave**:

| Eje | Planning anterior | Nuevo enfoque (tras MiroFish) | Motivo detectado |
|---|---|---|---|
| **Ángulo por canal** | Mismo discurso (Match-3 + d20 + 0 anuncios + navegador) en `r/playmygame`, `r/puzzlegames` y `r/soloboardgaming` | **3 mensajes distintos** según el subreddit/plataforma | Un mismo titular que entusiasma a RPG espanta a casual y viceversa |
| **Etiqueta principal** | **«Match-3 RPG»** | **«Puzzle RPG» / «Dice Battler»** (combinado con Match-3 solo donde encaje) | «Match-3» a secas activa prejuicio móvil en Reddit |
| **Discurso ético** | Titular frontal **«NO ADS · NO ENERGY» / «Anti-F2P»** | Hechos secos en el cuerpo (*«Free, offline, no internet permission»*) | «Anti-F2P» suena defensivo/comercial en Itch.io y *«too good to be true»* en móvil |
| **Expectativa *Single-Player*** | Implícito (solo *«solo»* en un título) | **Explícito en todos los canales**: *«100 % single-player, no PvP/leaderboards»* | Varios agentes penalizaron la falta de PvP/rankings al descubrirlo después |
| **Foco de Shorts y vídeos largos** | 3 Shorts genéricos (`d20_hook`, `antif2p`, `casual_boss`) + tráiler | Shorts de **1 mecánica/sinergia concreta en los 2 primeros segundos** + **devlogs honestos** en largo | Los agentes ignoran tutoriales planos y listas de runas sin contexto |

---

## 2. Cambios concretos recomendados antes de publicar

### A. Posts de Reddit (`TEXTOS_CAMPANA_0931.md`)
1. **`r/playmygame`:**
   - **Mantener** la propuesta de navegador sin descarga, pero **bajar el tono promocional** y aclarar en la primera línea que es *100 % single-player offline* y un proyecto indie en solitario.
   - **Cambiar** «Match-3 RPG» → **«Solo Puzzle RPG»** y **quitar** «100% free» repetido como reclamo publicitario; añadir un dato verificable (*«no internet permission on Android»*).
2. **`r/soloboardgaming` / `r/roguelikes` / `r/RPG`:**
   - **Priorizar** el ángulo **Tactical d20 / Dice Battler** y explicar cómo las **runas mitigan el azar del dado** (la mayor duda de este nicho).
   - **Omitir** el énfasis en *«Play in browser in 3 seconds»* como titular principal (devaluaba el juego ante fans de RPG); dejar el enlace de Itch.io al final como opción cómoda.
3. **`r/puzzlegames` / `r/Match3Games` / `r/offlinegaming`:**
   - **Priorizar** *Casual Mode (at your own pace)*, *offline* y *sin anuncios ni energía*, **sin** mencionar jerga técnica de rol (CA, modificadores) en los dos primeros párrafos.

### B. Nueva tanda de Shorts en Remotion (`~/codigo/geesebumps-shorts`)
- **Mantener** el zoom anclado abajo (combate fijo) y el bucle cíclico.
- **Reemplazar** Shorts de mensaje genérico por micro-historias de **15–22 s**:
  1. *1 Combo → Natural 20* (acción en el segundo 0).
  2. *Una sinergia de runa explicada con resultado real* (Ulf o Theobald).
  3. *Tip rápido de Modo Casual sin presión*.
  4. *Cómo romper escarcha/telarañas/bombas en 1 jugada*.
  5. *Mini-devlog de 20 s sobre la física del d20 o el diseño de tableros*.

### C. Vídeos largos (nueva línea que no estaba en el planning)
- Incorporar **1–2 devlogs honestos** (3–8 min) explicando cómo un desarrollador en solitario equilibra el azar del d20 con el puzzle y por qué diseñó el Modo Casual a raíz de feedback real. Es el formato que mejor convierte al jugador escéptico en jugador fiel.

---

## 3. Cómo validar en el mundo real (sin quedarse solo en simulación)
MiroFish ha servido para **podar malos mensajes y anticipar objeciones a coste 0 €**, pero el juez final son los datos reales:
1. Publicar **1 post adaptado por semana** (`r/playmygame` → `r/soloboardgaming` → `r/puzzlegames`).
2. Medir **clics reales a `geese-bumps.itch.io/runeandroll`** y retención en los **3 primeros segundos** de los nuevos Shorts en YouTube Studio.
3. Cualquier objeción real nueva que aparezca en comentarios se vuelve a meter en `seed_runeandroll_v2.md` para iterar en minutos.
