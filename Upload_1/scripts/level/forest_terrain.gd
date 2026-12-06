class_name ForestTerrain
extends StaticBody3D
## Uneven forest ground built from noise, with matching collision.
## Vertex colours tell the shader what to paint:
##   R = trail (packed dirt / gravel), G = grassy patch, B = flattened clearing.
## Height data is kept so other systems (grass, props, enemies) can sample it.

@export var size_m := 192           ## Width and depth in metres (1 sample per metre).
@export var height_scale := 5.0
@export var terrain_seed := 1337
@export var clearings: Array[Vector3] = [Vector3(0, 0, 0)]  ## x, z = centre, y = radius.
@export var trail_points: PackedVector2Array = PackedVector2Array()
@export var trail_width := 2.6

var samples := 0
var heights := PackedFloat32Array()
var _half := 0.0
var _noise := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _patch := FastNoiseLite.new()


func build(material: Material) -> void:
	collision_layer = 1
	collision_mask = 0
	samples = size_m + 1
	_half = size_m * 0.5

	_noise.seed = terrain_seed
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.011
	_noise.fractal_octaves = 4
	_detail.seed = terrain_seed + 7
	_detail.frequency = 0.09
	_patch.seed = terrain_seed + 21
	_patch.frequency = 0.035

	heights.resize(samples * samples)
	var colors := PackedColorArray()
	colors.resize(samples * samples)

	for zi in samples:
		for xi in samples:
			var x := xi - _half
			var z := zi - _half
			var h := _noise.get_noise_2d(x, z) * height_scale + _detail.get_noise_2d(x, z) * 0.35
			# Rise towards the edges so the level feels enclosed.
			var edge := maxf(absf(x), absf(z)) / _half
			h += smoothstep(0.72, 1.0, edge) * 14.0

			var flat := 0.0
			for c in clearings:
				var d := Vector2(x - c.x, z - c.z).length()
				flat = maxf(flat, 1.0 - smoothstep(c.y * 0.6, c.y, d))
			var trail := _trail_weight(x, z)
			flat = maxf(flat, trail * 0.6)
			var base := _noise.get_noise_2d(x * 0.25, z * 0.25) * height_scale * 0.3
			h = lerpf(h, base, flat)

			var grass := smoothstep(-0.1, 0.35, _patch.get_noise_2d(x, z)) * (1.0 - trail)
			heights[zi * samples + xi] = h
			colors[zi * samples + xi] = Color(trail, grass, flat, 1.0)

	_build_mesh(colors, material)
	_build_collision()


func _trail_weight(x: float, z: float) -> float:
	if trail_points.size() < 2:
		return 0.0
	var p := Vector2(x, z)
	var best := INF
	for i in trail_points.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, trail_points[i], trail_points[i + 1])
		best = minf(best, p.distance_to(q))
	return 1.0 - smoothstep(trail_width * 0.5, trail_width, best)


func _build_mesh(colors: PackedColorArray, material: Material) -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	verts.resize(samples * samples)
	normals.resize(samples * samples)
	uvs.resize(samples * samples)
	for zi in samples:
		for xi in samples:
			var i := zi * samples + xi
			verts[i] = Vector3(xi - _half, heights[i], zi - _half)
			var hl := _h(xi - 1, zi)
			var hr := _h(xi + 1, zi)
			var hd := _h(xi, zi - 1)
			var hu := _h(xi, zi + 1)
			normals[i] = Vector3(hl - hr, 2.0, hd - hu).normalized()
			uvs[i] = Vector2(xi, zi)
	for zi in samples - 1:
		for xi in samples - 1:
			var a := zi * samples + xi
			var b := a + 1
			var c := a + samples
			var d := c + 1
			idx.append(a)
			idx.append(b)
			idx.append(c)
			idx.append(b)
			idx.append(d)
			idx.append(c)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)

	var mi := MeshInstance3D.new()
	mi.name = "TerrainMesh"
	mi.mesh = mesh
	add_child(mi)


func _build_collision() -> void:
	var shape := HeightMapShape3D.new()
	shape.map_width = samples
	shape.map_depth = samples
	shape.map_data = heights
	var cs := CollisionShape3D.new()
	cs.name = "TerrainCollision"
	cs.shape = shape
	add_child(cs)


func _h(xi: int, zi: int) -> float:
	xi = clampi(xi, 0, samples - 1)
	zi = clampi(zi, 0, samples - 1)
	return heights[zi * samples + xi]


## Ground height at world x/z (terrain node assumed at origin).
func height_at(x: float, z: float) -> float:
	var fx := clampf(x + _half, 0.0, samples - 1.001)
	var fz := clampf(z + _half, 0.0, samples - 1.001)
	var xi := int(fx)
	var zi := int(fz)
	var tx := fx - xi
	var tz := fz - zi
	var h00 := _h(xi, zi)
	var h10 := _h(xi + 1, zi)
	var h01 := _h(xi, zi + 1)
	var h11 := _h(xi + 1, zi + 1)
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func normal_at(x: float, z: float) -> Vector3:
	return Vector3(height_at(x - 0.5, z) - height_at(x + 0.5, z), 1.0, height_at(x, z - 0.5) - height_at(x, z + 0.5)).normalized()


## 0..1 grass coverage at a point (for scattering).
func grass_at(x: float, z: float) -> float:
	return smoothstep(-0.1, 0.35, _patch.get_noise_2d(x, z)) * (1.0 - _trail_weight(x, z))


func trail_at(x: float, z: float) -> float:
	return _trail_weight(x, z)
