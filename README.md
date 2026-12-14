# Voopo City

Aventura 2D de ficción. Prototipo **0.2**, aplicación iOS nativa hecha con Swift, UIKit y SpriteKit.

- Escenarios originales ilustrados de la ciudad y el refugio.
- NPCs con texturas suministradas por el creador, modelos 2D direccionales animados.
- Primera misión: hablar con dantek202, recuperar tres cajas y regresar al refugio.
- Tiendas, monedas, inventario, salud, hambre, energía y protección.
- Referi_ patrulla la ciudad, detecta y persigue. Baneo con pérdida parcial del inventario.
- Controles multitáctiles nativos, minimapa, partículas de lluvia y efectos de cristales; sin WebView, selección de texto, cuentas, red ni JIT.

## iOS
GitHub Actions **Build Voopo City IPA** compila para iOS 15+ arm64. Descarga el artefacto, extrae VoopoCity.ipa e instálalo con SideStore. El identificador se mantiene para actualizar la instalación de la versión 0.1.

## PC
La versión experimental anterior en HTML se conserva en Game/. La versión nueva de SpriteKit es específica para iOS; el modelo Swift de juego puede reutilizarse al adaptar el juego.

## Pruebas
`node tests/simulation.test.cjs` (versión web), `swiftc iOS/Model.swift tests/NativeModelTests.swift -o /tmp/voopo-tests && /tmp/voopo-tests` (versión nativa).
