# Ashfall: Rift Survivors

Juego 2D de supervivencia por oleadas hecho desde cero en Godot 4. La arena, las criaturas, los personajes, los efectos y la interfaz se dibujan con GDScript; no necesita complementos ni recursos externos.

## Abrir y jugar

1. Descomprime `MazeRun-Godot.zip`.
2. En Godot 4, pulsa **Importar** y selecciona `project.godot`.
3. Pulsa **F5** para iniciar.
4. Muévete con **WASD** o flechas. El personaje ataca automáticamente; mantén el clic izquierdo para apuntar. En pantalla táctil, arrastra a la izquierda para moverte y toca a la derecha para apuntar. Pulsa **Esc** para pausar.

## Contenido

- 40 operativos con armas distintivas, estadísticas con ventajas y desventajas y desbloqueos persistentes.
- 10 biomas con paletas, motivos de suelo y decoración propios.
- Ocho arquetipos de enemigos, jefes cada cinco oleadas y escalado por oleada y nivel.
- XP, cartas de mejora, armas acumulables, daño crítico, retroceso, efectos de impacto y números de daño.
- Drops configurables en `scripts/game_data.gd`: imán, bomba, doble XP, doble oro y curación. El perfil se guarda en `user://ashfall_profile.cfg`.
- Al terminar la ronda 50, elige salir al menú o continuar desde la ronda 51 en modo infinito.

## Archivos

- `project.godot`: configuración de Godot 4.
- `Main.tscn`: escena de entrada.
- `scripts/game.gd`: interfaz, movimiento, combate, oleadas, efectos y economía.
- `scripts/game_data.gd`: catálogos de personajes, armas, biomas, enemigos, mejoras y porcentajes de drops.

El arte del juego se dibuja en tiempo real. El ZIP conserva `assets/` como material gráfico opcional; la partida y los menús no dependen de esos recursos.

