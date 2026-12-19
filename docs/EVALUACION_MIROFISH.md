# Evaluación a fondo: MiroFish (`666ghj/MiroFish`) para la estrategia de marketing de Rune & Roll

**Fecha:** 19 de diciembre de 2026  
**Proyecto:** Rune & Roll (GeeseBumps)  
**Repositorio analizado:** `https://github.com/666ghj/MiroFish`

---

## 1. Qué es realmente MiroFish (arquitectura real del repo)

Frente a las páginas wrapper/landing como `mirofish.homes`, el proyecto real es el repositorio open-source **`666ghj/MiroFish`**, un **motor de simulación y predicción multiagente** (swarm intelligence):

1. **Construcción de grafo (`GraphRAG` / memoria temporal):** Extrae entidades, relaciones y contexto de tus documentos semilla (ficha del juego, propuesta de valor, competidores, análisis de reseñas) mediante **Zep Cloud** (`ZEP_API_KEY`).
2. **Creación del mundo y personas:** Genera agentes con perfiles, sesgos, memoria a largo plazo y reglas de comportamiento distintas.
3. **Simulación social en paralelo:** Los agentes interactúan en rondas tipo red social/foro (publican, responden, debaten y cambian de opinión). El propio README recomienda empezar con **menos de 40 rondas** por el alto consumo de tokens.
4. **Síntesis y entrevistas:** Incluye un `ReportAgent` que redacta el informe final de tendencias/objeciones, y permite **chatear individualmente con cada agente simulado** para preguntarle *por qué* rechazó o apoyó un mensaje.

### Requisitos técnicos del repo oficial
- **Frontend (`:3000`) + Backend Python (`:5001`)** (Node 18+, Python 3.11–3.12 + `uv`, o `docker compose up -d`).
- **API de LLM compatible con OpenAI SDK:** configurable con `LLM_BASE_URL`, `LLM_API_KEY` y `LLM_MODEL_NAME`.
- **Dependencia externa obligatoria:** **`ZEP_API_KEY`** (Zep Cloud tiene cuota gratuita mensual para uso ligero en `https://app.getzep.com/`).

> **Por qué no hemos levantado todavía el piloto:** el despliegue oficial de `666ghj/MiroFish` exige `ZEP_API_KEY` para construir el grafo y la memoria de agentes. En cuanto decidas crear la cuenta gratuita en Zep (o prefieras un piloto ligero 100 % local sin Zep), se puede desplegar en `~/docker/MiroFish/` en pocos minutos.

---

## 2. Evaluación honesta: ¿Sirve para Rune & Roll?

Rune & Roll tiene un perfil muy particular: **match-3 táctico + dados d20 3D + 0 anuncios / 0 energía / offline + jugable en navegador**. Su reto no es la calidad del producto, sino **cómo comunicarlo en 3 segundos** y **en qué comunidad entrar primero**.

### Dónde MiroFish SÍ aporta mucho valor
1. **Minería de objeciones (*objection mining*):** Antes de publicar en Reddit (`r/playmygame`, `r/puzzlegames`, `r/soloboardgaming`) o lanzar una tanda de Shorts, te dice qué te van a criticar: *«¿Otro match-3 de móvil?»*, *«¿Los dados añaden azar frustrante?»*, *«¿Tiene anuncios encubiertos?»*.
2. **Pruebas A/B de *hooks* y posicionamiento:** Puedes enfrentar tres mensajes distintos y observar qué sub-segmento de jugadores se entusiasma o se desconecta en cada uno.
3. **Detección de fricción en la ficha de Itch.io / Google Play:** Identificar si la palabra *«Match-3»* espanta a fans de RPG o si *«d20 RPG»* espanta a jugadores casuales.
4. **Entrevistar a los escépticos:** Poder preguntar a un agente simulado *«¿Qué habría hecho que pulsaras en el enlace de Itch.io?»* suele dar ideas de copy mucho más concretas que un prompt normal a un chatbot.

### Dónde MiroFish NO es fiable (trampas a evitar)
1. **No predice métricas reales:** No puede calcular CTR, retención D1 ni cómo responderán los algoritmos de Google Play, YouTube Shorts o los moderadores de Reddit.
2. **Sesgo de cortesía (*sycophancy*):** Si en el documento semilla dices *«es un juego buenísimo, pulido y sin anuncios»*, casi todos los LLMs tienden a simular agentes demasiado amables. Si no fuerzas **perfiles cínicos, cansados del spam indie y críticos con el azar**, el informe será autocomplaciente.
3. **No sustituye a una prueba real:** Sirve para **descartar malos ángulos antes de publicar** y afilar el copy; el juez final siguen siendo 3 posts reales y una tanda de Shorts.

---

## 3. Costes e infraestructura: Google Plus / OpenAI vs LLMs locales en `gansux-desktop`

### Aclaración clave sobre tus suscripciones actuales
- **Google AI Plus y ChatGPT Plus son suscripciones de interfaz web**: **no incluyen créditos de API gratuitos** para conectar herramientas externas como MiroFish.
- Si conectas una API de pago (OpenAI/Gemini/Qwen Cloud) por token, el propio README de MiroFish advierte: **`High consumption, try simulations with fewer than 40 rounds first`**. Un enjambre de decenas de agentes conversando durante 30–40 rondas multiplica rápidamente las llamadas y el coste.

### Tu ventaja competitiva: `gansux-desktop` en local
Tienes una **Radeon RX 6700 XT (12 GB VRAM)** con ROCm/Vulkan y toda tu infraestructura local lista (Ollama / Magnitude con Qwen4 35B-A3B Q6). Como `MiroFish` acepta cualquier endpoint compatible con OpenAI (`LLM_BASE_URL`):

| Enfoque | Coste | Velocidad | Calidad de debate | Recomendación |
|---|---|---|---|---|
| **Solo API de pago** | Medio–alto (escala rápido con rondas) | Muy rápida | Muy alta | Solo para corridas finales muy concretas |
| **Solo LLM local (12 GB VRAM)** | **0 €** (puede correr horas de noche) | Media (usar concurrencia baja) | Buena si los perfiles están bien escritos | **Ideal para iterar y probar muchos escenarios** |
| **Híbrido (recomendado)** | **Casi 0 €** | Buena | **Muy alta** | **Local para simular + modelo grande/Qwen4 para diseñar y sintetizar** |

### Arquitectura híbrida recomendada para tu PC
1. **Preparación del *seed brief* y auditoría anti-sesgo:** Usas tu modelo más fuerte (ChatGPT/Gemini en la web o Qwen4 35B-A3B local) para redactar un dossier **neutral y crudo** de Rune & Roll, incluyendo objeciones reales del género.
2. **Rondas de simulación (el trabajo pesado):** Apuntas `LLM_BASE_URL` a tu **servidor local** (Ollama o Magnitude) con un modelo rápido y obediente en JSON/rol, **<30–40 rondas**, concurrencia controlada para no saturar los 12 GB de VRAM, dejándolo correr de fondo o por la noche.
3. **Síntesis ejecutiva final:** Exportas las transcripciones/resúmenes y los pasas por **Qwen4 local** (o tu suscripción web de OpenAI/Google sin pagar API) para extraer los 3 mejores *hooks*, las 5 objeciones más repetidas y el plan de publicaciones.

---

## 4. Diseño concreto del piloto para Rune & Roll

Para que el piloto sea útil de verdad y no un juego artificial:

### A. Las 3 estrategias a enfrentar
1. **Ángulo A — «Tactical d20 RPG»:** Enfoque en dados 3D reales, críticos, CA, 4 héroes, 16 runas y 70 etapas. (Audiencia objetivo: `r/soloboardgaming`, `r/roguelites`, fans de rol).
2. **Ángulo B — «Anti-F2P Cozy Match-3»:** Enfoque en *0 anuncios, 0 energía, offline, modo Casual a tu ritmo*. (Audiencia objetivo: jugadores quemados de juegos tipo Candy Crush / Puzzle Quest).
3. **Ángulo C — «Zero-Friction Browser Play»:** Enfoque en *«Pruébalo ahora en tu navegador en 3 segundos sin descargar ni registrarte»*. (Audiencia objetivo: `r/playmygame`, `r/WebGames`, Itch.io).

### B. Perfiles obligatorios (mezcla realista con escépticos)
- 25 % **Jugador quemado por F2P** (desconfía de todo match-3 móvil; busca letra pequeña).
- 25 % **Purista de rol de mesa / roguelite** (le encantan los d20, pero teme que el match-3 sea superficial o demasiado aleatorio).
- 20 % **Jugador casual de móvil** (solo quiere desconectar 5 minutos sin leer muros de texto ni reglas de CA).
- 15 % **Usuario cínico / moderador de Reddit** (alérgico a la autopromoción; castiga cualquier frase con tono de anuncio o IA).
- 15 % **Explorador indie en Itch.io / YouTube Shorts** (decide en 2 segundos por lo visual y si es gratis en navegador).

### C. Cómo medir si el piloto funcionó
Un buen resultado del piloto no es *«a todos les gustó»*, sino obtener:
- **Ranking claro** de cuál de los 3 ángulos genera menos rechazo y más curiosidad de probar el enlace.
- **Lista de 5–8 objeciones concretas** que puedas responder en el primer comentario de Reddit, en el primer segundo de los Shorts o en la primera línea de Itch.io.
- **Ajustes reales** para probar en el mundo físico con 1 post de `r/playmygame`, 1 de `r/puzzlegames` y 3 Shorts de Remotion, midiendo clics reales a `geese-bumps.itch.io/runeandroll`.

---

## 5. Veredicto final

- **¿Merece la pena probar MiroFish?** **Sí, como laboratorio de pre-lanzamiento y *stress test* de mensajes**, no como bola de cristal mágica.
- **¿Cómo ejecutarlo con sentido en tu equipo?** **En modo híbrido con LLMs locales** (0 € en tokens para simular) + **cuenta gratuita de Zep Cloud** (`ZEP_API_KEY`) para la memoria/grafo del repo oficial `666ghj/MiroFish`.
- **Siguiente paso:**
  1. Si te parece bien, creas una API key gratuita en `https://app.getzep.com/` (no hace falta compartirla en el chat si prefieres pegarla en un `.env`).
  2. Montamos `~/docker/MiroFish/` apuntando `LLM_BASE_URL` a tu motor local.
  3. Lanzamos el piloto de 25–30 rondas comparando los 3 ángulos de Rune & Roll y contrastamos el ganador con métricas reales.
