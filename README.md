# Voopo City

Una aventura de supervivencia retro 2D de ficción. Prototipo 0.1.

- Primera misión: hablar con dantek202, recuperar tres cajas en la ciudad y regresar al refugio.
- Tienda de dantek202, PedroPony, killermidasyt y Ankor, inventario, monedas, salud, hambre, stamina.
- Réferi patrulla la ciudad y persigue al jugador cuando lo detecta. Captura con pérdida de parte del inventario.
- Texturas de los personajes a partir de los PNG de referencia suministrados por el creador del proyecto.
- Juego offline, sin cuentas ni servicios externos.

## iOS
La acción **Build Voopo City IPA** compila una app para iOS 15+ arm64. Descarga el artefacto, extrae VoopoCity.ipa e instálalo con SideStore. No requiere JIT. El juego usa una vista web local a pantalla completa; las mecánicas son multiplataforma.

## Controles
Joystick para moverse, ACCIÓN para hablar, recoger y pasar al refugio, CORRER para sprint, COMER para usar raciones, ◆ para activar cristales y ✚ para botiquines. En PC (vista web local): WASD/flechas, E, Shift, F, Q, H y Esc.

## Pruebas
`node tests/simulation.test.cjs`. Prototipo, no un juego terminado. Arte y mapa simplificados respecto a los bocetos.
