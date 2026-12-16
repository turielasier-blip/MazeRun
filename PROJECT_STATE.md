# PROJECT_STATE.md

## Estado
- Ashfall: Rift Survivors se reconstruyó desde cero como juego 2D para Godot 4.
- Arte de arena, personajes, enemigos y efectos generado por GDScript; sin dependencias externas.

## Sistemas
- 40 operativos, 10 biomas, 10 perfiles de armas, ocho tipos de enemigos y jefes escalables.
- Movimiento teclado/táctil, autoataque, XP, mejoras, drops, moneda persistente, pausa y derrota.
- Reintentar una partida cierra la capa de derrota antes de reiniciar.
- Desenlace al completar la ronda 50: menú o modo infinito desde ronda 51.

## Validación y entrega
- Godot 4.7.2: escaneo headless del editor y arranque headless de 20 frames sin errores de GDScript.
- La revisión interactiva quedó pendiente: la instancia del editor abierta conservaba una versión antigua en memoria y no se pudo refrescar desde Computer Use.
- El ZIP autónomo se regenera tras validar; conserva assets opcionales para no perder arte existente.

## Archivos
- `Main.tscn`, `project.godot`, `scripts/game.gd`, `scripts/game_data.gd`, `README.md`, `AGENTS.md`, `PROJECT_STATE.md`, `.gitignore`, `assets/README.md`, `MazeRun-Godot.zip`.

