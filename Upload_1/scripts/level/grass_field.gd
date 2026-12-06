class_name GrassField
extends Node3D
## Scatters the scanned dry-grass clumps (slBm1, 6 variations) over the terrain.
## Uses the LOD1 clumps (1-5k triangles). Split into chunks so chunks beyond
## `draw_distance` are skipped entirely; fog hides the edge.
## TODO (polish stage): camera-facing billboard cards (LOD2) for far grass.
## Tuned for the browser: keep `density` modest.

const VARIANTS := ["A", "B", "C", "D", "E", "F"]
## Relative frequency. D and B are the lightest meshes, so they carry the field.
const WEIGHTS := {"A": 0.06, "B": 0.26, "C": 0.12, "D": 0.36, "E": 0.05, "F": 0.15}

@export var area_half := 90.0
@export var chunk_size := 24.0
@export var density := 0.045                ## Clumps per square metre where grass is full.
@export var draw_distance := 32.0
@export var min_height := 0.45
@export var max_height := 0.95
@export var keep_clear: Array[Vector3] = [] ## x, z, radius: no grass (crash crater, paths into buildings).
@export var rng_seed := 9

var terrain: ForestTerrain


func build(target_terrain: ForestTerrain) -> void:
	terrain = target_terrain
	var near_mat := _material("res://assets/environment/grass/grass_albedo_alpha.png", "res://assets/environment/grass/grass_normal.jpg")

	# Load each variation's mesh and how tall it is natively.
	var near_meshes := {}
	for v in VARIANTS:
		var near := _load_mesh("res://assets/environment/grass/grass_var%s_lod1.fbx" % v)
		if near.is_empty():
			push_warning("Grass variant %s missing, skipped" % v)
			continue
		near_meshes[v] = near

	if near_meshes.is_empty():
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var chunks := int(ceil(area_half * 2.0 / chunk_size))
	for cz in chunks:
		for cx in chunks:
			var x0 := -area_half + cx * chunk_size
			var z0 := -area_half + cz * chunk_size
			var per_variant := {}
			for v in near_meshes.keys():
				per_variant[v] = []
			var attempts := int(chunk_size * chunk_size * density)
			for i in attempts:
				var x := x0 + rng.randf() * chunk_size
				var z := z0 + rng.randf() * chunk_size
				var cover := terrain.grass_at(x, z)
				if rng.randf() > cover * 0.9 + 0.08:
					continue
				if _blocked(x, z):
					continue
				var v: String = _pick(rng, near_meshes.keys())
				var y := terrain.height_at(x, z)
				var h := rng.randf_range(min_height, max_height) * lerpf(0.75, 1.0, cover)
				(per_variant[v] as Array).append([Vector3(x, y - 0.03, z), rng.randf() * TAU, h])
			for v in per_variant.keys():
				var items: Array = per_variant[v]
				if items.is_empty():
					continue
				var centre := Vector3(x0 + chunk_size * 0.5, terrain.height_at(x0 + chunk_size * 0.5, z0 + chunk_size * 0.5), z0 + chunk_size * 0.5)
				_add_multimesh(near_meshes[v], items, near_mat, centre)


func _pick(rng: RandomNumberGenerator, available: Array) -> String:
	var total := 0.0
	for v in available:
		total += float(WEIGHTS[v])
	var r := rng.randf() * total
	for v in available:
		r -= float(WEIGHTS[v])
		if r <= 0.0:
			return v
	return available[0]


func _blocked(x: float, z: float) -> bool:
	for c in keep_clear:
		if Vector2(x - c.x, z - c.z).length() < c.y:
			return true
	return false


## Returns {mesh, base (Transform3D), height} or {} if the file is missing.
func _load_mesh(path: String) -> Dictionary:
	if not ResourceLoader.exists(path):
		return {}
	var packed := load(path) as PackedScene
	if packed == null:
		return {}
	var root := packed.instantiate() as Node3D
	var mi := ModelFit.find_first_mesh(root)
	if mi == null:
		root.free()
		return {}
	var base := ModelFit.relative_transform(mi, root)
	var box: AABB = base * mi.mesh.get_aabb()
	var result := {"mesh": mi.mesh, "base": base, "height": maxf(box.size.y, 0.001), "bottom": box.position.y}
	root.free()
	return result


func _add_multimesh(data: Dictionary, items: Array, mat: Material, centre: Vector3) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = data["mesh"]
	mm.instance_count = items.size()
	var native_h: float = data["height"]
	var base: Transform3D = data["base"]
	var bottom: float = data["bottom"]
	for i in items.size():
		var it: Array = items[i]
		var pos: Vector3 = it[0] - centre
		var s: float = float(it[2]) / native_h
		var b := Basis(Vector3.UP, float(it[1])).scaled(Vector3.ONE * s)
		var xf := Transform3D(b, pos - b * Vector3(0.0, bottom, 0.0)) * base
		mm.set_instance_transform(i, xf)

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.position = centre
	# Chunk centre to camera; add half a chunk so edge clumps don't pop early.
	mmi.visibility_range_end = draw_distance + chunk_size * 0.5
	mmi.visibility_range_end_margin = 4.0
	add_child(mmi)


func _material(albedo: String, normal: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/grass_wind.gdshader")
	m.set_shader_parameter("albedo_tex", load(albedo))
	m.set_shader_parameter("normal_tex", load(normal))
	m.set_shader_parameter("clump_height", 0.8)
	m.set_shader_parameter("tint", Color(0.96, 0.98, 0.9))
	return m
