# TheDoomRooms

A retro-style first-person shooter built with Godot 4, featuring:

## Features

- **Retro pixel-art style** - 320x240 viewport scaled to larger resolutions
- **Classic FPS gameplay** - First-person movement with mouse look
- **Finger gun shooting** - Custom PNG-based weapon animations
- **Enemy AI** - Enemies that move, attack, and die with visual effects
- **Dynamic enemy spawning** - New enemies spawn after kills
- **GridMap level design** - Modular tile-based level construction
- **Wall collision detection** - Bullets can't pass through walls
- **Spawn effects** - Visual particle effects when enemies appear

## Controls

- **WASD** - Movement
- **Mouse** - Look around
- **Space** - Jump
- **Left Click** - Shoot
- **Escape** - Quit
- **R** - Restart

## Technical Details

- Built with **Godot 4.5**
- Uses **CharacterBody3D** for player physics
- **RayCast3D** collision detection for shooting
- **GridMap** with custom **MeshLibrary** tileset for level design
- **AnimatedSprite2D** for weapon animations
- **GPUParticles3D** for visual effects
- Resolution-adaptive UI scaling

## Development

The game features a clean, modular architecture:
- `player.gd` - Player controller and shooting mechanics
- `enemy.gd` - Enemy AI and health system  
- `enemy_spawner.gd` - Dynamic enemy spawning on floor tiles
- `world.gd` - Game world management
- Custom PNG sprites for finger gun animations

Perfect for retro FPS enthusiasts and game development learning!