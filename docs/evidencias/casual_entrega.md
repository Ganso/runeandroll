# Entrega de Casual

Las láminas de [selección](casual-comparativas/) conservan los originales. Se exportaron catorce recortes de las variantes elegidas a `assets/ui/menu_casual.png` y `assets/ui/casual/`. Selección por orden de tanda: A/A/B, A/A/B, B/A/B/B, C/C/A/A.

El recorrido headless de Casual verifica la bienvenida del modo, las marcas de la primera jugada, el guardado del tablero y el desbloqueo tras una victoria. La prueba de menú recorrió los cinco pasos de Cosme, guardó su marcador en un perfil temporal y abrió Casual con el botón real. Se verificaron también los recursos en una lámina de inspección.

La comparación diferencial registró 889 estados y acciones idénticos. Las pruebas de niveles hicieron 1706 comprobaciones en una muestra de 800 niveles. Las de tablero hicieron 2545 comprobaciones y 480 jugadas del bot. Las 11 pruebas headless y el validador de 121 claves ES/EN pasaron con un perfil aislado. El test de escena se ejecuta con el audio silenciado para evitar avisos del mezclador al salir en headless.

En este entorno Xvfb no pudo enlazar el socket para renderizar capturas. Quedan por validar el aspecto en el juego renderizado, el manejo en Android físico, la persistencia en Web. El NAS se montó en modo de solo lectura y los originales se conservan en el repositorio.

La muestra de calibración compara 160 partidas completas con el mismo bot y las mismas semillas mediante `python3 tools/comparar_casual.py --calibrar`. Las dos versiones coincidieron en todos los resultados y puntuaciones. Victorias por grupo: Inicial 39/40, normal 15/24, difícil 31/48, muy difícil 12/24 y respiro 17/24. Estas tasas describen la muestra, no la dificultad para jugadores humanos.
