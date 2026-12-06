extends Node3D
## Mission 1 — The Crash Site. Stage 1 build: the playable forest test area.
## Builds the world in code so the layout is easy to read and change:
## lighting/fog, terrain, grass, rocks, trees, the abandoned house, and ER3.
## Later stages add: crash wreck + opening, collectibles, scanning, androids, HUD.

# --- Layout (metres). +X east, -Z north. ---
const CRASH_SITE := Vector3(0, 0, 0)
const EAST_CLEARING := Vector3(-26, 0, 16)
const HOUSE_SITE := Vector3(44, 0, -40)
const LANDMARK_SITE := Vector3(-34, 0, -58)     # Distant landmark (stage 3).
const TRAIL := [
	Vector2(3, -6), Vector2(11, -20), Vector2(6, -34), Vector2(17, -47),
	Vector2(33, -50), Vector2(44, -40),
]
const TRAIL_TO_LANDMARK := [Vector2(6, -34), Vector2(-6, -46), Vector2(-22, -54), Vector2(-34, -58)]

var terrain: ForestTerrain
var player: ER3Player
var _help: Label
var _fps: Label
var _asset_report: Label

## Key assets checked at startup; any that fail are listed on screen in red.
const KEY_ASSETS := [
	"res://assets/characters/er3_landing_suit.glb",
	"res://assets/characters/er3_core.glb",
	"res://assets/environment/props/house_in_the_woods.glb",
	"res://assets/environment/props/vegetation_mix.glb",
	"res://assets/environment/grass/grass_varD_lod1.fbx",
	"res://assets/environment/grass/grass_albedo_alpha.png",
	"res://assets/textures/terrain/slope_in_the_forest_albedo.jpg",
	"res://assets/textures/rock/mossy_forest_boulder_wc1kedt_albedo.jpg",
]


func _ready() -> void:
	_build_environment()

	terrain = ForestTerrain.new()
	terrain.name = "Terrain"
	terrain.clearings = [
		Vector3(CRASH_SITE.x, 16.0, CRASH_SITE.z),
		Vector3(EAST_CLEARING.x, 11.0, EAST_CLEARING.z),
		Vector3(HOUSE_SITE.x, 15.0, HOUSE_SITE.z),
		Vector3(LANDMARK_SITE.x, 10.0, LANDMARK_SITE.z),
	]
	var pts := PackedVector2Array(TRAIL)
	pts.append_array(PackedVector2Array(TRAIL_TO_LANDMARK))
	terrain.trail_points = pts
	add_child(terrain)
	terrain.build(_ground_material())

	var grass := GrassField.new()
	grass.name = "Grass"
	grass.keep_clear = [Vector3(CRASH_SITE.x, 7.0, CRASH_SITE.z), Vector3(HOUSE_SITE.x, 9.0, HOUSE_SITE.z)]
	add_child(grass)
	grass.build(terrain)

	var props := ForestProps.new()
	props.name = "Props"
	add_child(props)
	props.setup(terrain)
	_place_props(props)

	player = ER3Player.new()
	player.name = "ER3"
	add_child(player)
	var spawn := Vector3(CRASH_SITE.x + 2.0, terrain.height_at(CRASH_SITE.x + 2.0, CRASH_SITE.z + 4.0) + 0.5, CRASH_SITE.z + 4.0)
	player.global_position = spawn
	player.set_spawn_point(spawn)

	_build_debug_ui()


func _process(_delta: float) -> void:
	if _fps:
		_fps.text = "%s  |  %d fps  |  form: %s" % [BuildInfo.LABEL, Engine.get_frames_per_second(), "Landing suit" if player.form == ER3Player.Form.LANDING_SUIT else "Core"]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_toggle_help") and _help:
		_help.visible = not _help.visible
	if event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.42, 0.52, 0.58)
	sky_mat.sky_horizon_color = Color(0.72, 0.74, 0.68)
	sky_mat.ground_horizon_color = Color(0.45, 0.47, 0.4)
	sky_mat.ground_bottom_color = Color(0.17, 0.18, 0.14)
	sky_mat.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	# Muted, slightly hazy forest air. Depth fog works in the browser renderer.
	env.fog_enabled = true
	env.fog_light_color = Color(0.6, 0.64, 0.56)
	env.fog_density = 0.018
	env.fog_sky_affect = 0.6
	env.fog_sun_scatter = 0.25
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.88
	env.adjustment_contrast = 1.05

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Low, warm sun so light rakes through the trees.
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.9, 0.74)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 40.0
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 2.0
	sun.rotation_degrees = Vector3(-38.0, -32.0, 0.0)
	add_child(sun)


func _ground_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/forest_ground.gdshader")
	m.set_shader_parameter("floor_albedo", load("res://assets/textures/terrain/slope_in_the_forest_albedo.jpg"))
	m.set_shader_parameter("grass_albedo", load("res://assets/textures/terrain/ground_scan_8k_032_albedo.jpg"))
	m.set_shader_parameter("trail_albedo", load("res://assets/textures/terrain/rock_gravel_ground_modules_scan_albedo.jpg"))
	m.set_shader_parameter("detail_normal", load("res://assets/textures/terrain/mossy_rocky_ground_rhkwy_normal.jpg"))
	return m


func _place_props(p: ForestProps) -> void:
	# --- Crash site: rocks thrown about, the ground churned up. (Wreck comes in stage 3.)
	p.place_scan("mossy_forest_boulder_wc1kedt", 9.0, 7.0, 3.2)
	p.place_scan("forest_european_broadleaf_ground_rock_s_01_xlpgfgm", -7.0, -6.0, 4.0, -1.0, 0.4)
	p.place_scan("mossy_rocky_ground_rhkwy", -11.0, 5.0, 5.0, -1.0, 0.5, false)
	p.place_scan("nordic_forest_cluster_rock_small_xjijdiz", 13.0, -4.0, 3.5)

	# --- Fallen-trees-and-rocks area along the trail (hiding spots for later).
	p.place_scan("forest_european_broadleaf_rock_l_06_xlnkecr", 17.0, -30.0, 6.0)
	p.place_scan("mossy_rocks_tjmudcfda", 1.0, -26.0, 5.5, -1.0, 0.4)
	p.place_scan("forest_european_broadleaf_cluster_rock_s_01_xlrjaet", 22.0, -41.0, 4.5)
	p.place_scan("mossy_stump_ti3mdirda", 9.0, -40.0, 2.2)
	p.place_scan("mossy_stump_ti3mdirda", -4.0, -14.0, 1.8)
	p.place_scan("forest_european_broadleaf_ground_root_s_xlridbe", 14.0, -14.0, 4.0, -1.0, 0.5, false)

	# --- East clearing (quiet exploration pocket).
	p.place_scan("nordic_forest_cluster_medium_xisgcic", -33.0, 22.0, 6.5)
	p.place_scan("mossy_forest_boulder_wc1kedt", -19.0, 21.0, 2.4)

	# --- Cliff edge behind the house; the landmark route climbs past it.
	p.place_scan("forest_european_broadleaf_cliff_s_01_xlpoffs", 58.0, -55.0, 14.0, deg_to_rad(200.0), 0.3)
	p.place_scan("forest_european_broadleaf_cliff_s_01_xlpoffs", -46.0, -66.0, 12.0, deg_to_rad(40.0), 0.3)

	# --- The abandoned house (human remnant).
	p.place_model("res://assets/environment/props/house_in_the_woods.glb", HOUSE_SITE.x, HOUSE_SITE.z, 22.0, deg_to_rad(-30.0), 0.6)

	# --- Plant clusters around clearings.
	for spot in [Vector2(-6, 10), Vector2(10, 12), Vector2(-22, 10), Vector2(36, -34), Vector2(-30, -50)]:
		p.place_model("res://assets/environment/props/vegetation_mix.glb", spot.x, spot.y, 3.2, randf() * TAU, 0.05, false, false)

	# --- Trees: stand-ins until real tree models arrive. Kept off clearings and trails.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var placed := 0
	var tries := 0
	while placed < 110 and tries < 3000:
		tries += 1
		var x := rng.randf_range(-78.0, 78.0)
		var z := rng.randf_range(-78.0, 78.0)
		if terrain.trail_at(x, z) > 0.05:
			continue
		var blocked := false
		for c in terrain.clearings:
			if Vector2(x - c.x, z - c.z).length() < c.y * 0.9:
				blocked = true
				break
		if blocked:
			continue
		p.add_tree(x, z, rng.randf_range(14.0, 24.0), 0.04)
		placed += 1
	p.finish_trees()
	# Fallen trunks near the trail: cover to hide behind later.
	p.place_log(5.0, -19.0, 11.0, 0.6)
	p.place_log(20.0, -36.0, 9.0, -0.9)
	p.place_log(-12.0, -40.0, 10.0, 0.2)


func _build_debug_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_fps = Label.new()
	_fps.position = Vector2(12, 8)
	_fps.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0, 0.8))
	layer.add_child(_fps)
	_help = Label.new()
	_help.position = Vector2(12, 34)
	_help.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0, 0.85))
	_help.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_help.text = "STAGE 1 TEST BUILD\n" \
		+ "Click to capture mouse  |  Esc releases it\n" \
		+ "WASD / left stick: move     Shift / R1 / L3: run\n" \
		+ "Mouse / right stick: camera\n" \
		+ "T: preview transformation (suit <-> core)\n" \
		+ "H: hide this help"
	layer.add_child(_help)

	# Asset check: shows in red exactly which files could not be loaded.
	var failed: Array[String] = []
	for path in KEY_ASSETS:
		var exists := ResourceLoader.exists(path)
		var res: Resource = load(path) if exists else null
		if res == null:
			failed.append("%s  (%s)" % [path.get_file(), "not in build" if not exists else "failed to load"])
			push_error("Asset check failed: " + path)
	_asset_report = Label.new()
	_asset_report.position = Vector2(12, 200)
	_asset_report.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3) if not failed.is_empty() else Color(0.5, 1.0, 0.6))
	_asset_report.text = ("MISSING ASSETS:\n" + "\n".join(PackedStringArray(failed))) if not failed.is_empty() else "All key assets loaded"
	layer.add_child(_asset_report)
