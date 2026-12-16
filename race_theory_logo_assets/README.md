# Race Theory: layered logo asset pack

The 14 transparent PNG layers were cut from the supplied orange-car logo. Hidden regions (the back of the track, parts of the trees, grass, wheel, flag and title outlines) were reconstructed to support independent animation. Small cut-edge fragments were cleaned. These are raster sprites, not newly traced SVGs; using the original visible pixels retains the original colors, lettering and low-poly artwork.

## Import into Godot 4

1. Extract the ZIP. Copy the entire `race_theory_logo_assets` folder into your Godot project's root directory (the directory containing `project.godot`). Keep the folder name, because the scene uses `res://race_theory_logo_assets/assets/` paths.
2. Open `RaceTheoryLogo.tscn` or instantiate it in the splash scene. It is a Node2D authored on a 1536 x 1024 reference canvas, with its origin at the top-left. Fit and center the root as a single unit; do not independently resize or position the sprites.
3. The scene is the final assembled pose. Add AnimationPlayer tracks to animate individual nodes, then return each to the exact original transform shown in the scene. `layout.json` contains every asset's original top-left, size, pivot, offset, layer order, and Godot node path.

## Animation guidance for the implementation agent

- Use the pre-positioned scene rather than regenerating the logo, replacing its lettering with a font, or using a different car model.
- Animate `Track` first (alpha/reveal); animate Environment children with individual scales or small vertical movements.
- Move the entire `Car` Node2D as a unit, including Body and both wheels. The wheels are perspective sprites; do not spin the entire tilted wheel ellipse around its center. Use a shader/texture animation for the wheel face or a subtle rotation during the entry.
- Animate `Dust` independently, as a trail or opacity burst, and optionally add matching dust particles. Its final position is the exact reference dust position.
- Animate `RaceText` and `TheoryText` separately, without changing their final positions or typography.
- Animate `Flag/Cloth` with a small UV or mesh deformation anchored at its pole-side edge; keep `Flag/Pole` rigid. Return the cloth to its original pose for the static end frame. A Sprite2D quad alone cannot provide fine vertex waves; use a subdivided mesh or UV sampling shader.
- Preserve explicit z_index values. For each animation, use the scene's existing positions as end positions. Use a single parent scaling transform for different screen sizes.

## Reference files

- `reference_logo.png`: original source artwork.
- `assembled_logo.png`: composition of the delivered PNG layers in their final positions.
- `layer_preview.jpg`: contact sheet of individual parts.
- `layout.json`: exact placement and pivot data.
- `RaceTheoryLogo.tscn`: ready-positioned Godot 4 scene, with car and flag grouped for animation.

The scene contains the asset composition only; it does not contain animation tracks or game-specific transitions. The assembled image was verified against the source and independently rebuilt from the cropped files. Godot is not installed in the generation environment, so runtime import was not tested. Some reconstructed hidden areas and cut edges are approximations, as they are not visible in the flattened source.
