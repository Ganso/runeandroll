# Rune & Roll · Estado del proyecto

La versión **0.9.45** está preparada para cinco plataformas (código abierto bajo licencia [MIT](../LICENSE), disponible en GitHub, Itch.io y Google Play). Incluye los modos Casual, Historia y Combate (80 niveles y modo infinito), créditos y licencias sin conexión en español e inglés, y el manejo de pausa en segundo plano en Casual.

## 0.9.45 · Guía de enemigos

En Casual, si ya no puedes intercambiar dos piezas, la pista te muestra qué pieza especial puedes tocar aunque tenga poco alcance.

Los nueve hechiceros de Las doce mareas, El cielo sumergido y Combate por niveles tienen modelos, animaciones y símbolos propios. Abre la guía desde la ayuda del combate o mantén pulsado al rival. El botón de [Ventajas y retos](LIGA.md) sigue dentro del selector de niveles.

El generador tridimensional se ejecuta desde la raíz con Python, NumPy, Numba y Pillow. La primera orden produce los fotogramas. La segunda crea los símbolos. Los originales se guardan en `tools/arte/generado/bestiario`. Las pruebas de lectura usan una carpeta temporal para evitar cambios en una partida personal.

```sh
~/.local/bin/carga_segura python3 tools/arte/bestiario.py --render
~/.local/bin/carga_segura python3 tools/arte/bestiario.py --sigils
bash tools/arte/respaldar.sh
~/.local/bin/carga_segura ~/bin/godot-4-fp --headless --import
XDG_DATA_HOME=$(mktemp -d /tmp/rr-nav-XXXXXXXX) ~/bin/godot-4-fp --headless --script tests/test_bestiario.gd
bash tools/export_android.sh build/dist/runeandroll-0.9.45-viaje-android.apk "Android Viaje"
```

## 0.9.44 · El cielo sumergido y la Liga

Versión local de Viaje. Tras la duodécima marea se abre un mapa de diez lugares. El nuevo capítulo introduce Órbita. La Liga usa el progreso previo de Combate y tiene ocho episodios antes del recorrido infinito. Las decisiones de héroe se guardan por separado en Historia y Combate. Las partidas anteriores conservan sus estrellas, niveles y especialidades.

Se puede empezar directamente desde Opciones → Trucos → Historia · Capítulo 5 o Combate · Nivel 80. Los atajos avanzan la partida guardada. Para probar con otra instalación usa el paquete Android Viaje y exporta primero tu partida desde Opciones → Partidas.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/rr-nav-XXXXXXXX) godot --headless --script tests/test_cielo.gd
bash tools/export_android.sh build/dist/runeandroll-0.9.44-viaje-android.apk "Android Viaje"
```

## 0.9.43 · Las doce mareas

La [guía de aprendizaje](AYUDAS_Y_PRUEBAS.md) explica qué controla el jugador y qué resuelve el juego. En Historia puedes comparar las rutas, girar poleas y pedir pistas sin perder monedas. La edición local de viaje tiene un identificador distinto del de Google Play. El formato de partida se conserva.

La campaña continúa tras el molino. Las [reglas de Historia](GDD.md#82-expediciones) cubren la magia rival, el Repique, las pesas y la reconstrucción de niveles. El acceso desde Opciones → Trucos → Historia · Capítulo 4 mantiene el recorrido anterior y prepara al héroe al menos a nivel 5.

El preset Android Viaje instala un paquete independiente. Para copiar una partida, exporta el código desde Opciones → Partidas en el juego de origen e impórtalo en el de destino. Revisa los tres modos antes de confirmar. Los dos paquetes funcionan sin conexión y mantienen guardados separados.

Para medir el recorrido largo con el piloto automático, usa un perfil desechable y una frecuencia fija. Cuenta las esperas, las animaciones y los reintentos. Omite el tiempo que dedicaría una persona a leer o a pensar.

```sh
XDG_DATA_HOME=$(mktemp -d /tmp/rr-nav-XXXXXXXX) godot --headless --script tests/test_mareas.gd
XDG_DATA_HOME=$(mktemp -d /tmp/rr-nav-XXXXXXXX) godot --headless --fixed-fps 12 --script tools/medir_mareas.gd
bash tools/export_android.sh build/dist/runeandroll-0.9.43-viaje-android.apk "Android Viaje"
```

## Qué queda pendiente antes de la 1.0

- Completar las pruebas de carga de partidas anteriores en Casual, Historia y Combate hasta el siguiente guardado.
- Revisar finales de modo, controles táctiles, texto grande y ayudas en ambos idiomas.
- Medir tiempos de carga y fluidez en Android y escritorio.

## Por dónde empezar

| Si quieres cambiar… | Consulta |
|---|---|
| Una tirada o una regla | [Guía del dado](DADO.md) y [reglas](../scripts/reglas/reglas.gd) |
| Un héroe o un combate | [Diseño](GDD.md) y [balance](BALANCEO.md) |
| Un menú o una ayuda | [Interfaz](INTERFAZ.md) y [pruebas](AYUDAS_Y_PRUEBAS.md) |
| Producción local y contenedores | [PRODUCCION.md](PRODUCCION.md) |

Para ejecutar el juego y las pruebas, sigue el [README](../README.md). El proyecto incluye los recursos que necesita Godot.

En la prueba del 28 de diciembre, Ulf salió con nivel 5 y alcanzó el 8 en la segunda marea. La semilla 9231 completó las doce mareas por el dique, la bóveda y el mercado sin comprar mejoras. Fueron 72 combates y 48 reintentos de oleada en 18 323 segundos simulados. La duración varía al usar los atajos, las animaciones rápidas, la tienda o el modo por turnos.
