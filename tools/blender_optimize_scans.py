"""
Make the scanned forest assets light enough for the game (and the browser build).

Each raw scan is 1-4 million triangles and 100-340 MB. This script, for every
scan it finds:
  1. imports the .glb
  2. reduces it to a triangle budget (Decimate modifier)
  3. shrinks its textures to 1024 px
  4. exports a small .glb into the game's assets/environment/scans_game/ folder

The game picks these files up automatically; until they exist it uses stand-in rocks.

HOW TO RUN (Blender 4.x, no add-ons needed):
  blender --background --python blender_optimize_scans.py -- <folder with raw scans> <game project folder>

Example (Windows):
  "C:\\Program Files\\Blender Foundation\\Blender 4.4\\blender.exe" --background ^
     --python tools\\blender_optimize_scans.py -- C:\\Users\\me\\Downloads\\scans C:\\Games\\the_last_encounter

Each scan takes roughly 1-5 minutes. Big ones need ~8-16 GB of RAM.
"""
import os
import sys

import bpy

# file name (without _raw.glb / .glb) -> triangle budget for the game version
BUDGETS = {
    "mossy_forest_boulder_wc1kedt": 6000,
    "mossy_rocks_tjmudcfda": 8000,
    "mossy_rocky_ground_rhkwy": 6000,
    "mossy_stump_ti3mdirda": 6000,
    "nordic_forest_cluster_medium_xisgcic": 9000,
    "nordic_forest_cluster_rock_small_xjijdiz": 6000,
    "forest_european_broadleaf_cliff_s_01_xlpoffs": 12000,
    "forest_european_broadleaf_cluster_rock_s_01_xlrjaet": 8000,
    "forest_european_broadleaf_ground_rock_s_01_xlpgfgm": 6000,
    "forest_european_broadleaf_ground_root_s_xlridbe": 8000,
    "forest_european_broadleaf_rock_l_06_xlnkecr": 10000,
    "icelandic_terrain_tadvf": 20000,
    "slope_in_the_forest": 20000,
    "stone_steps_in_mountains_forest": 8000,
    "rock_gravel_ground_modules_scan": 8000,
    "grass_dig_hole": 8000,
    "ground_scan_8k_032": 6000,
}
TEXTURE_SIZE = 1024


def clean_name(filename: str) -> str:
    base = os.path.splitext(os.path.basename(filename))[0]
    return base[:-4] if base.endswith("_raw") else base


def triangle_count(objs) -> int:
    n = 0
    for o in objs:
        if o.type == "MESH":
            n += sum(len(p.vertices) - 2 for p in o.data.polygons)
    return n


def process(src: str, out_dir: str) -> None:
    name = clean_name(src)
    budget = BUDGETS.get(name, 8000)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not meshes:
        print(f"  ! {name}: no meshes, skipped")
        return
    before = triangle_count(meshes)

    for o in meshes:
        share = triangle_count([o]) / max(before, 1)
        target = max(300, int(budget * share))
        ratio = min(1.0, target / max(triangle_count([o]), 1))
        if ratio < 1.0:
            mod = o.modifiers.new("Decimate", "DECIMATE")
            mod.decimate_type = "COLLAPSE"
            mod.ratio = ratio
            mod.use_collapse_triangulate = True
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier=mod.name)

    for img in bpy.data.images:
        if img.size[0] > TEXTURE_SIZE or img.size[1] > TEXTURE_SIZE:
            s = TEXTURE_SIZE / max(img.size)
            img.scale(max(1, int(img.size[0] * s)), max(1, int(img.size[1] * s)))

    after = triangle_count(meshes)
    out = os.path.join(out_dir, name + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=out,
        export_format="GLB",
        export_image_format="JPEG",
        export_jpeg_quality=85,
        export_apply=True,
    )
    mb = os.path.getsize(out) / 1e6
    print(f"  ok {name}: {before:,} -> {after:,} triangles, {mb:.1f} MB")


def main() -> None:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if len(argv) < 2:
        print(__doc__)
        sys.exit(1)
    src_dir, project = argv[0], argv[1]
    out_dir = os.path.join(project, "assets", "environment", "scans_game")
    os.makedirs(out_dir, exist_ok=True)
    files = sorted(f for f in os.listdir(src_dir) if f.lower().endswith(".glb") and clean_name(f) in BUDGETS)
    print(f"Found {len(files)} scans in {src_dir}")
    for f in files:
        print(f"- {f}")
        try:
            process(os.path.join(src_dir, f), out_dir)
        except Exception as e:  # keep going with the rest
            print(f"  ! failed: {e}")
    print("Done. Open the project in Godot; the new scans import automatically.")


main()
