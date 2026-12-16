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
- **Input actions** (defined in `project.godot`): `forward` (W/Up), `back` (S/Down), `left` (A/Left), `right` (D/Right), `bounce` (Space), `camera_toggle` (C), `pause` (Esc).

## UI Design Guidelines

Follow these rules whenever creating or editing menus, overlays, or HUD elements:

- **Minimal, high-contrast visual style**:
  - Use clean translucent dark pills (`Color(0.06, 0.07, 0.09, 0.52)`–`0.72`, `corner_radius = 8`–`10`) or borderless floating text with subtle drop shadows over the bright 3D world.
  - **Buttons**: Normal state uses a clean dark translucent pill with white text; hover/focus inverts cleanly to solid white (`Color(1, 1, 1, 0.96)`) with dark text (`Color(0.08, 0.09, 0.12, 1)`).
  - **No "AI-slop" dashboard clutter**: Do NOT add dark-slate SaaS cards with drop shadows, thick `3px`/`5px` colored accent left/top border stripes, decorative divider bars/rules, `•` bullet-separated metadata strings, or fake stat/rating tags (e.g. `POWER: FAST`).
- **No unsolicited control hints**: Do NOT add keybind hints or "Press X to..." prompts (`[C]`, `[Esc]`, `Press '?'...`) to menus or the HUD unless explicitly requested.
- **Natural copy & restraint**: Use clean Title Case for labels and buttons (no all-caps shouting unless it's a compact unit/gear like `km/h` or `N`/`D`/`R`). Only display HUD data that is live and useful.
- **Non-intrusive HUD input**: Set `mouse_filter = MOUSE_FILTER_IGNORE` on HUD containers/overlays and `focus_mode = FOCUS_NONE` on any gameplay HUD controls so driving input is never intercepted.
