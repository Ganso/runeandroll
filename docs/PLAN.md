# Rune & Roll · Estado del proyecto

La versión publicada es 0.9.37. La candidata 0.9.40 añade créditos y licencias sin conexión en español e inglés. En Casual, el menú de pausa espera a que Godot termine de notificar el paso a segundo plano. La [prueba de escena](../tests/test_casual_e2e.gd) reproduce dos avisos seguidos y comprueba el panel y el tablero.

## Qué probar antes de la 1.0

- Cargar partidas anteriores de Casual, Historia y Combate y continuar hasta el siguiente guardado.
- Completar los finales de modo y revisar controles táctiles, texto grande y ayudas en ambos idiomas.
- Medir los tiempos de carga y la fluidez en Android y escritorio.

## Por dónde empezar

| Si quieres cambiar… | Consulta |
|---|---|
| Una tirada o una regla | [Guía del dado](DADO.md) y [reglas](../scripts/reglas/reglas.gd) |
| Un héroe o un combate | [Diseño](GDD.md) y [balance](BALANCEO.md) |
| Los puzles y su bienvenida | [Casual](PLAN_MODO_CASUAL.md) |
| Un menú o una ayuda | [Interfaz](INTERFAZ.md) y [pruebas](AYUDAS_Y_PRUEBAS.md) |

Para ejecutar el juego y las pruebas, sigue el [README](../README.md). El proyecto incluye los recursos que necesita Godot. Las herramientas de producción y publicación del estudio son independientes.
