# Cómo se hizo Rune & Roll · Making Rune & Roll

Javier Prieto desarrolla **Rune & Roll** en **Godot 4.7.2** y **GDScript**. El proyecto incluye las escenas, las reglas, los textos y los recursos que necesita el juego. Puedes modificar una regla y probarla con [el ejemplo del dado](DADO.md) sin instalar herramientas de generación.

## Equipo local y arquitectura de contenedores

En la producción se utilizan **Blender** y herramientas locales de IA ejecutadas en un equipo con GPU **AMD Radeon RX 6700 XT (12 GB VRAM)** mediante **contenedores Docker con ROCm**. Para compartir la VRAM sin saturarla, los contenedores se arrancan bajo demanda para su tanda de trabajo y se detienen al terminar:

| Contenedor / servicio | Función en la producción |
|---|---|
| **ComfyUI** | Generación de imágenes, retratos, fondos y apoyo visual. |
| **StableAudio (Stable Audio Open 1.0)** | Generación local de efectos de sonido. |
| **ACE-Step 1.5** | Generación local de música. |
| **VoiceStudio** | Síntesis local de voz para pruebas y apoyo. |
| **Magnitude (Qwen4 local)** | Modelo local usado bajo demanda para segundas revisiones de código, diagnóstico y diseño de pruebas. |

Parte del material procede de Notrunner, otro juego del autor. Los [scripts de audio](../tools/audio) documentan parte del proceso. Los pesos de los modelos y las tomas originales quedan fuera del repositorio.

La [licencia MIT](../LICENSE) cubre los derechos del autor sobre el código y los recursos propios. Si redistribuyes una copia, conserva el aviso de autoría y la licencia. Las fuentes DejaVu Sans y DejaVu Serif Bold mantienen sus [condiciones](../assets/legal/DejaVu.txt). El motor incluye sus propios [avisos](https://godotengine.org/license/). En la portada abre **Opciones → Código y créditos → Licencias** para leer los textos sin conexión.

---

## English

Javier Prieto develops **Rune & Roll** in **Godot 4.7.2** and **GDScript**. You can edit and run the game with the included assets. Try [changing a dice roll](DADO.md) without installing any generation tools.

Production uses **Blender** and local AI tools running on a workstation with an **AMD Radeon RX 6700 XT (12 GB VRAM)** via **on-demand Docker containers with ROCm**. To share VRAM cleanly, containers are started only for each batch and stopped afterwards:

- **ComfyUI**: Image, portrait, and background generation.
- **StableAudio (Stable Audio Open 1.0)**: Local sound effect generation.
- **ACE-Step 1.5**: Local music generation.
- **VoiceStudio**: Local voice synthesis for testing and supporting lines.
- **Magnitude (local Qwen4)**: Local model used on demand for secondary code reviews, diagnostics, and test design.

Some material comes from Notrunner by the same author. The [audio scripts](../tools/audio) document part of the process. Model weights and original takes remain outside the repository.

[MIT](../LICENSE) covers the author's rights in original code and assets. Keep the copyright and license notices when redistributing. DejaVu Sans and DejaVu Serif Bold retain their [own terms](../assets/legal/DejaVu.txt). See also [Godot's notices](https://godotengine.org/license/). The title screen options include offline credits and licenses.

## Las doce mareas

El mapa de las salinas, el interior del campanario y las escenas del carro y la barca se generaron localmente con FLUX.2 klein en ComfyUI. El archivo `tools/arte/encargos/mareas.json` conserva los prompts, las semillas y las dimensiones. Los tres rivales reutilizan las animaciones del cultista, el guardián y el caballero de la cripta con colores propios. Las pesas, las marcas de magia y el indicador del Repique se componen en Godot.
