# The Last Encounter: Mission 1 (The Crash Site)

This is the Godot **4.7** project. It uses the **Compatibility** renderer, so the game looks the same in the editor as it does in the browser on itch.io.

## Stage 1: what's in this build

| Feature | Status |
|---|---|
| ER3, playable in third person, in both forms (landing suit and core) | Written, **not yet run** |
| Camera that orbits with the mouse or right stick and pulls in when blocked | Written, **not yet run** |
| Keyboard + mouse and gamepad controls | Written, **not yet run** |
| Uneven forest ground painted with your scanned ground textures, plus a winding trail and clearings | Written, **not yet run** |
| Your dry-grass scans scattered across the ground, with wind sway | Written, **not yet run** |
| Your rocks, stump, roots and cliffs placed in the level (stand-in shapes until the optimised scans exist) | Written, **not yet run** |
| The house in the woods, and the plant clusters | Written, **not yet run** |
| Stand-in trees (no tree models have been supplied yet) | Written, **not yet run** |
| Debug key T to preview the suit-to-core transformation | Written, **not yet run** |

"Not yet run" means that Godot wasn't available where this was built. **Your first run is the test.** Tell me anything that looks or feels wrong.

## Run it

1. Install **Godot 4.7.x** (the standard build, not .NET) from godotengine.org.
2. In Godot: **Import**, then pick this folder's `project.godot`, then **Import & Edit**.
   The first import takes a few minutes, because Godot converts every model and texture.
3. Press **F5** (Play).

**Controls**

- Click the window to capture the mouse. Esc releases it.
- WASD or the left stick moves ER3. Shift, R1 or L3 runs.
- Mouse or the right stick turns the camera.
- T previews the transformation. H hides the help text.

**Things to check on your first run**

- Does ER3 face the way he walks? If he moves backwards, select the ER3 node while the game runs, or tell me, and I'll flip `model_faces_positive_z`.
- Is ER3 the right size next to the house and trees?
- Does the camera feel good, and does it stop going through rocks?
- What is the FPS? It's shown in the top-left corner.

## Make the scans game-ready (recommended)

The raw scans are 1 to 4 million triangles each, which is far too heavy. Until they're optimised, the level uses stand-in rocks that wear the same scanned textures.

You'll need Blender 4.x. Put the raw scan .glb files in one folder, then run:

```
blender --background --python tools/blender_optimize_scans.py -- "<folder with raw scans>" "<this project folder>"
```

The script writes small versions to `assets/environment/scans_game/`. The level uses them automatically the next time you press Play.

## Put it on itch.io (browser)

1. Go to **Editor > Manage Export Templates > Download and Install**.
2. Go to **Project > Export > Add... > Web**. Leave **Thread Support** off. That way itch doesn't need any special settings.
3. Click **Export Project**, export to an empty folder as `index.html`, and **zip the contents of that folder**.
4. On itch.io: create a new project, set **Kind** to *HTML*, upload the zip, and tick **"This file will be played in the browser"**. Set the viewport to 1280 × 720 and turn on the fullscreen button.

## Project layout

```
scenes/main.tscn                 Starts Mission 1
scripts/autoload/input_setup.gd  All controls (keyboard, mouse, gamepad)
scripts/player/                  ER3 controller, camera, stand-in animation
scripts/level/                   Terrain, grass, props, Mission 1 layout
scripts/util/model_fit.gd        Auto-sizes imported models
shaders/                         Forest ground and wind-blown grass
assets/                          Characters, androids, environment (web-sized)
tools/                           Blender scan optimiser, texture shrinker
```

## Credits and licences: check before publishing

- **Bot Blast** android: by *oscar_creativo* (Sketchfab/Fab). Check its licence. Most free models require a credit line in the game.
- **Mecha** android, the **scanned rocks, ground and cliffs**, the **house**, the **vegetation mix** and the **slBm1 grass**: check each one's licence on the site you downloaded it from.
- **ER3**: generated in Higgsfield.

## Next stages

2. The crash opening (spacecraft wreck, wake-up sequence, vision distortion), and the full level layout with the landmark.
3. Collectibles (components, memory sticks, memory fragments) and the interaction prompt.
4. Scanning.
5. Androids: patrol, detection, investigation, pursuit, attack and search.
6. Stealth, damage, system integrity and restarting.
7. HUD, inventory and sound.
8. The transformation as a story moment, then polish.
