class_name ForestProps
extends Node3D
## Places rocks, stumps, trees, the abandoned house and plant clusters.
## Rocks/stumps: uses the optimised scans from assets/environment/scans_game/
## when they exist (made by tools/blender_optimize_scans.py). Until then each
## falls back to a simple stand-in rock wearing the same scanned texture, so the
## level is playable either way.

const SCAN_DIR := "res://assets/environment/scans_game/"
const ROCK_TEX := "res://assets/textures/rock/"

var terrain: ForestTerrain
var _rng := RandomNumberGenerator.new()
var _materials := {}
var _bark: StandardMaterial3D
var _leaves: StandardMaterial3D


func setup(t: ForestTerrain, seed_value: int = 4) -> void:
	terrain = t
	_rng.seed = seed_value


## Place a scanned asset by name (file name without .glb).
## `size` = longest side in metres. `sink` pushes it into the ground a bit.
func place_scan(scan_name: String, x: float, z: float, size: float, yaw: float = -1.0, sink: float = 0.15, collide := true) -> Node3D:
	if yaw < 0.0:
		yaw = _rng.randf() * TAU
	var path := SCAN_DIR + scan_name + ".glb"
	var node: Node3D
	if ResourceLoader.exists(path):
		var holder := Node3D.new()
		var model := (load(path) as PackedScene).instantiate() as Node3D
		holder.add_child(model)
		ModelFit.fit_to_width(model, size)
		if collide:
			ModelFit.add_trimesh_collision(model)
		node = holder
	else:
		node = _standin_rock(scan_name, size, collide)
	node.name = scan_name
	add_child(node)
	var y := terrain.height_at(x, z)
	node.global_position = Vector3(x, y - sink * size * 0.3, z)
	node.rotation.y = yaw
	return node


## Simple stand-in trees until real tree models are added. Trunks wear the
## root/bark scan. All trunks share one MultiMesh and all canopy blobs another,
## so 100+ trees cost 2 draw calls (important for the browser build).
## Call add_tree() for each tree, then finish_trees() once.
var _trunk_xforms: Array[Transform3D] = []
var _canopy_xforms: Array[Transform3D] = []


func add_tree(x: float, z: float, height: float, lean: float = 0.0) -> void:
	var radius := height * _rng.randf_range(0.022, 0.032)
	var base := Vector3(x, terrain.height_at(x, z) - 0.3, z)
	var tilt := Basis.from_euler(Vector3(lean * _rng.randf_range(-1, 1), _rng.randf() * TAU, lean * _rng.randf_range(-1, 1)))
	# Unit trunk mesh is 1 m tall, radius 1 at the base: scale it per tree.
	_trunk_xforms.append(Transform3D(tilt * Basis.from_scale(Vector3(radius, height, radius)), base + tilt * Vector3(0, height * 0.5, 0)))
	for i in _rng.randi_range(3, 5):
		var r := height * _rng.randf_range(0.12, 0.2)
		var off := Vector3(_rng.randf_range(-1, 1) * r * 0.8, height * _rng.randf_range(0.8, 1.02), _rng.randf_range(-1, 1) * r * 0.8)
		_canopy_xforms.append(Transform3D(Basis.from_scale(Vector3(r, r * 0.75, r)), base + tilt * off))

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius * 1.1
	cyl.height = height
	cs.shape = cyl
	body.add_child(cs)
	add_child(body)
	body.global_transform = Transform3D(tilt, base + tilt * Vector3(0, height * 0.5, 0))


func finish_trees() -> void:
	_ensure_tree_materials()
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.5
	trunk.bottom_radius = 1.15
	trunk.height = 1.0
	trunk.radial_segments = 10
	trunk.rings = 2
	_add_batch(trunk, _bark, _trunk_xforms)
	var blob := SphereMesh.new()
	blob.radius = 1.0
	blob.height = 2.0
	blob.radial_segments = 10
	blob.rings = 6
	_add_batch(blob, _leaves, _canopy_xforms)
	_trunk_xforms.clear()
	_canopy_xforms.clear()


## A single fallen log lying on the ground (good cover to hide behind).
func place_log(x: float, z: float, length: float, yaw: float) -> Node3D:
	_ensure_tree_materials()
	var radius := length * 0.045
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = radius * 0.7
	m.bottom_radius = radius
	m.height = length
	m.radial_segments = 10
	mi.mesh = m
	mi.material_override = _bark
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = length
	cs.shape = cyl
	body.add_child(cs)
	add_child(body)
	body.global_position = Vector3(x, terrain.height_at(x, z) + radius * 0.6, z)
	body.rotation = Vector3(0.0, yaw, deg_to_rad(90.0))
	return body


func _ensure_tree_materials() -> void:
	if _bark != null:
		return
	_bark = _triplanar("forest_european_broadleaf_ground_root_s_xlridbe", 0.6, "res://assets/textures/terrain/")
	_bark.albedo_color = Color(0.62, 0.56, 0.5)
	_leaves = StandardMaterial3D.new()
	_leaves.albedo_color = Color(0.2, 0.27, 0.13)
	_leaves.roughness = 0.95


func _add_batch(mesh: Mesh, mat: Material, xforms: Array[Transform3D]) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)


## Any .glb prop, fitted to a width in metres, with optional collision.
func place_model(path: String, x: float, z: float, width: float, yaw: float, sink: float = 0.0, collide := true, shadows := true) -> Node3D:
	if not ResourceLoader.exists(path):
		push_warning("Missing model: " + path)
		return null
	var holder := Node3D.new()
	var model := (load(path) as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	ModelFit.fit_to_width(model, width)
	if collide:
		ModelFit.add_trimesh_collision(model)
	if not shadows:
		ModelFit.set_cast_shadows(model, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	add_child(holder)
	holder.global_position = Vector3(x, terrain.height_at(x, z) - sink, z)
	holder.rotation.y = yaw
	return holder


func _standin_rock(scan_name: String, size: float, collide: bool) -> Node3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var flat := 0.45 if (scan_name.contains("ground") or scan_name.contains("rocks")) else 0.7
	var mesh := _lumpy_mesh(size, flat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _rock_material(scan_name)
	body.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		cs.shape = mesh.create_convex_shape(true, true)
		body.add_child(cs)
	return body


func _lumpy_mesh(size: float, flatten: float) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 20
	sphere.rings = 12
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.seed = _rng.randi()
	noise.frequency = 2.2
	for i in verts.size():
		var v := verts[i]
		var n := v.normalized()
		var d := 1.0 + noise.get_noise_3dv(n) * 0.35
		v = n * 0.5 * d
		v.y *= flatten
		if v.y < 0.0:
			v.y *= 0.4  # Flatter base so it sits on the ground.
		verts[i] = v * size
	arrays[Mesh.ARRAY_VERTEX] = verts
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.generate_normals()
	return st.commit()


func _rock_material(scan_name: String) -> StandardMaterial3D:
	var key := scan_name
	if not ResourceLoader.exists(ROCK_TEX + key + "_albedo.jpg"):
		key = "mossy_forest_boulder_wc1kedt"
	if not _materials.has(key):
		_materials[key] = _triplanar(key, 0.35, ROCK_TEX)
	return _materials[key]


func _triplanar(key: String, scale: float, dir: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(dir + key + "_albedo.jpg")
	if ResourceLoader.exists(dir + key + "_normal.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(dir + key + "_normal.jpg")
	m.roughness = 0.95
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m
