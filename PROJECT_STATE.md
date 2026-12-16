# PROJECT_STATE.md

## Estado
Proyecto Godot 4 creado: supervivencia 3D por oleadas con contenido procedural y guardado local.

## Arquitectura y stack
- Godot 4.3+ / GDScript; escena principal `Main.tscn` y módulos en `scripts/`.
- Contenido 3D generado por código, preparado para reemplazo futuro con escenas GLB/GLTF.
- Render Compatibility, ventana horizontal y joystick táctil para Android/iOS; teclado para PC.

## Funcionalidades
- Menú, selección de mapas y 40 personajes con desbloqueo por monedas.
- Arena 3D, movimiento, armas automáticas, enemigos, XP, niveles, mejoras, drops y jefes.
- Rondas hasta 50, modo infinito y economía persistente.
- Joystick/pause táctil, HUD y guía de exportación PC/Android/iOS.

## Pendiente
- Importar en Godot 4.3+ y exportar cada plataforma con sus SDK, plantillas y firmas locales.

## Cambios de esta sesión
- Añadidos `project.godot`, `Main.tscn`, `README.md` y scripts de juego, datos y joystick táctil.

