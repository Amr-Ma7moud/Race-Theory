# Racar — Starter Kit Racing (Godot 4)

Arcade 3D racing template built with Godot (`config/features=4.7`, `Forward Plus`, `Jolt Physics`).

## Project Structure

- `project.godot` — Engine config (`run/main_scene="res://scenes/main.tscn"`, viewport `1280x720`, `Jolt Physics`, input map).
- `scenes/`
  - `main.tscn` — Main level scene (GridMap track, `Vehicle`, `View` camera rig, environment).
  - `main-environment.tres` — WorldEnvironment / sky / lighting resource.
  - `vehicle.tscn` — Default 4-wheel arcade vehicle scene.
  - `vehicle-motorcycle.tscn` — Motorcycle variant scene.
- `scripts/`
  - `vehicle.gd` (`class_name Vehicle extends Node3D`) — Sphere-driven arcade vehicle physics and effects.
  - `vehicle-motorcycle.gd` (`extends Vehicle`) — Overrides `effect_body` and `effect_wheels` for motorcycle lean and fork steering.
  - `view.gd` (`extends Node3D`) — Smooth follow camera (`@export var target: Vehicle`) that zooms `Camera.position.z` between `10` and `20` based on `target.linear_speed`.
- `models/` — `.glb`/`.fbx` track tiles, decorations, `vehicle-truck-*.glb`, `vehicle-motorcycle.glb`, `Library/`, `Textures/`.
- `audio/` — `engine.ogg`, `engine-motorcycle.ogg`, `skid.ogg`, `impact.ogg`.
- `sprites/` — `smoke.png` (drift/trail particles).

## Architecture & Conventions

- **Sphere-based vehicle physics (`scripts/vehicle.gd`)**:
  - `$Sphere` (`RigidBody3D`) handles world collisions and movement; `$Container` holds the visual model and follows `sphere.position - Vector3(0, 0.65, 0)`.
  - `$Ground` (`RayCast3D`) detects ground contact and surface normals to orient `$Container` (`align_with_y`).
  - Input is only read when `raycast.is_colliding()`.
- **Custom vehicle model hierarchy**:
  - `Vehicle` expects `$Container/Model` with child `body` and optional `wheel-front-left`, `wheel-front-right`, `wheel-back-left`, `wheel-back-right`.
  - `vehicle-motorcycle.gd` expects `Container/Model/motorcycle` with `body`, `body/fork`, `wheel-front`, and `wheel-back`.
- **Input actions** (defined in `project.godot`): `forward` (W/Up), `back` (S/Down), `left` (A/Left), `right` (D/Right), `bounce` (Space).
