# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Godot 4.4 game project called "railrunner" - a first-person shooter with a complete weapon system and character controller. The project is built on the "Godot Simple FPS Weapon System Asset" and includes a state machine-based first-person controller.

## Development Commands

### Running the Game
- **Run in Editor**: Open `project.godot` in Godot Editor and press F5
- **Export Web Build**: Use export preset "Web" configured in `export_presets.cfg`
- **Export Windows Build**: Use export preset "Windows Desktop" configured in `export_presets.cfg`

### Project Configuration
- **Main Scene**: `TestWorld.tscn` (configured in `project.godot`)
- **Resolution**: 1920x1080 fullscreen mode
- **Input Actions**: Configured in `project.godot` with WASD movement, Space jump, Ctrl crouch, mouse shooting

## Code Architecture

### Core Systems

#### State Machine Architecture
- **Location**: `addons/PlayerCharacter/Scripts/StateMachine/`
- **Base Class**: `StateScript.gd` - All states inherit from this
- **State Manager**: `StateMachineScript.gd` - Handles transitions between states
- **Player States**: IdleState, WalkState, RunState, CrouchState, JumpState, InairState
- **Main Controller**: `PlayerCharacterScript.gd` - CharacterBody3D with movement parameters

#### Weapon System
- **Location**: `addons/Weapons/Scripts/`
- **Resource-Based**: Weapons defined using `WeaponResourcesScript.gd`
- **Main Manager**: `WeaponManagerScript.gd` - Handles weapon switching, shooting, reloading
- **Components**:
  - `ShootManagerScript.gd` - Shooting mechanics (hitscan/projectile)
  - `ReloadManagerScript.gd` - Reload system
  - `AmmunitionManagerScript.gd` - Ammo management
  - `AnimationManagerScript.gd` - Weapon animations
  - `WeaponSlotScript.gd` - Individual weapon instances

#### Target System
- **Location**: `addons/Targets/Scripts/`
- **Components**: `HitableBoxScript.gd`, `ShootingRangeTargetScript.gd`
- **Damage Numbers**: `DamageNumberScript.gd` (autoloaded globally)

#### Utilities
- **Audio Manager**: `addons/Misc/Scripts/AudioManagerScript.gd`
- **Particles Manager**: `addons/Misc/Scripts/ParticlesManagerScript.gd`
- **Map Spawners**: `addons/Maps/Scripts/SpawnerManagerScript.gd`

### Scene Structure
- **Main Menu**: `main_menu.tscn` with `main_menu.gd`
- **Test World**: `TestWorld.tscn` - Main gameplay scene
- **Player**: `addons/PlayerCharacter/Scenes/PlayerCharacterScene.tscn`
- **Weapons**: Individual scenes in `addons/Weapons/Scenes/`

### Input System
Input actions are defined in `project.godot`:
- Movement: `forward`, `backward`, `left`, `right`
- Actions: `jump`, `crouch`, `sprint`, `shoot`, `reload`, `zoom`
- Weapon switching: `weaponWheelUp`, `weaponWheelDown`

### Resource Management
- **Weapon Resources**: `.tres` files in `addons/Weapons/Resources/`
- **Materials**: `.tres` files for visual assets
- **3D Models**: `.fbx`, `.glb`, `.gltf` files with corresponding `.import` files

## Development Notes

### Adding New Weapons
1. Create weapon model as child of Node3D in weapon container
2. Add Marker3D for attack point
3. Attach `WeaponSlotScript.gd` with matching weapon ID
4. Create weapon resource using `WeaponResource` class
5. Add to WeaponManager's weapon resources and start weapons arrays

### State Machine Usage
- All player states inherit from `StateScript.gd`
- States communicate via signals to `StateMachineScript.gd`
- Transitions handled automatically based on state logic

### Asset Licensing
- Project uses MIT license
- Weapon models/textures are GPLv3 (demo only)
- Kenney Prototype Textures included
- Remove weapon assets (`addons/Weapons/Models/`, `addons/Weapons/Textures/`) for commercial use

### Required Setup
- Enable "DamageNumberScript" as autoload in Project Settings
- Input actions must match variable names in scripts exactly
- Weapon IDs must match between resource and slot script