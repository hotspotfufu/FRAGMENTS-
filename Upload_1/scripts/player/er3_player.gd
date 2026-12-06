class_name ER3Player
extends CharacterBody3D
## ER3, the only playable character in Mission 1.
## Two forms share this controller:
##   LANDING_SUIT - the big white suit he crashes in. Heavy, slower, steadier.
##   CORE         - his slimmer true form after shedding the suit. Quick and agile.

signal form_changed(new_form: int)
signal landed(impact_speed: float)

enum Form { LANDING_SUIT, CORE }

const SUIT_MODEL := "res://assets/characters/er3_landing_suit.glb"
const CORE_MODEL := "res://assets/characters/er3_core.glb"

## Tuning per form. Speeds in m/s, accelerations in m/s^2, turn in 1/s.
const STATS := {
	Form.LANDING_SUIT: {
		"height": 2.35, "radius": 0.55,
		"walk": 2.4, "run": 4.6, "accel": 9.0, "decel": 12.0, "turn": 6.0,
		"cam_height": 2.05, "cam_distance": 4.8,
	},
	Form.CORE: {
		"height": 1.85, "radius": 0.36,
		"walk": 3.2, "run": 7.2, "accel": 18.0, "decel": 22.0, "turn": 12.0,
		"cam_height": 1.6, "cam_distance": 4.0,
	},
}

@export var form: Form = Form.LANDING_SUIT
## Meshy/Higgsfield exports face +Z; Godot's forward is -Z. Turn off if ER3 walks backwards.
@export var model_faces_positive_z := true
@export var gravity := 22.0
@export var controls_enabled := true

var camera_rig: CameraRig
var animator := ER3BodyAnimator.new()

var _collider: CollisionShape3D
var _facing: Node3D      # Yaw toward movement direction.
var _body_motion: Node3D # Procedural animation offsets.
var _model: Node3D       # The imported mesh.
var _facing_yaw := 0.0
var _turn_rate := 0.0
var _was_on_floor := true
var _fall_speed := 0.0
var _spawn_point := Vector3.ZERO
var _transforming := false


func _ready() -> void:
	collision_layer = 1 << 1   # layer 2: player
	collision_mask = 1         # collide with world
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(48.0)
	floor_stop_on_slope = true
	_spawn_point = global_position

	_collider = CollisionShape3D.new()
	_collider.name = "Collider"
	add_child(_collider)

	_facing = Node3D.new()
	_facing.name = "Facing"
	add_child(_facing)
	_body_motion = Node3D.new()
	_body_motion.name = "BodyMotion"
	_facing.add_child(_body_motion)

	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	camera_rig.target = self
	add_child(camera_rig)

	_apply_form(form, false)


func _physics_process(delta: float) -> void:
	var s: Dictionary = STATS[form]
	var input := Vector2.ZERO
	if controls_enabled and not _transforming:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")

	# Camera-relative direction on the ground plane.
	var dir := camera_rig.flat_basis() * Vector3(input.x, 0.0, input.y)
	dir.y = 0.0
	var amount := minf(input.length(), 1.0)
	var sprinting := Input.is_action_pressed("sprint") and amount > 0.5
	var top_speed: float = (s["run"] if sprinting else s["walk"])
	var desired := dir.normalized() * top_speed * amount if amount > 0.05 else Vector3.ZERO

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var rate: float = s["accel"] if desired.length() >= horizontal.length() else s["decel"]
	horizontal = horizontal.move_toward(desired, rate * delta)

	var vertical := velocity.y
	if is_on_floor():
		vertical = -0.5
	else:
		vertical -= gravity * delta
		_fall_speed = maxf(_fall_speed, -vertical)

	velocity = horizontal + Vector3.UP * vertical
	move_and_slide()

	# Landing feedback.
	if is_on_floor() and not _was_on_floor:
		animator.land(_fall_speed)
		landed.emit(_fall_speed)
		if _fall_speed > 6.0:
			camera_rig.add_shake(clampf(_fall_speed / 20.0, 0.1, 0.6))
		_fall_speed = 0.0
	_was_on_floor = is_on_floor()

	# Face the direction of travel.
	var prev_yaw := _facing_yaw
	if horizontal.length() > 0.25:
		var target_yaw := atan2(-horizontal.x, -horizontal.z)
		_facing_yaw = lerp_angle(_facing_yaw, target_yaw, 1.0 - exp(-float(s["turn"]) * delta))
	_facing.rotation.y = _facing_yaw
	_turn_rate = wrapf(_facing_yaw - prev_yaw, -PI, PI) / maxf(delta, 0.0001)

	animator.update(delta, horizontal.length(), s["run"], _turn_rate, is_on_floor())

	# Safety net: fell out of the world.
	if global_position.y < -60.0:
		respawn()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_transform") and OS.is_debug_build():
		transform_to(Form.CORE if form == Form.LANDING_SUIT else Form.LANDING_SUIT)


## Switch form with a short effect. Mission 1 calls this once, when the
## enforcement androids first corner ER3. In debug builds, T previews it.
func transform_to(new_form: Form) -> void:
	if new_form == form or _transforming:
		return
	_transforming = true
	camera_rig.add_shake(0.45)

	var flash := OmniLight3D.new()
	flash.light_color = Color(0.55, 0.8, 1.0)
	flash.omni_range = 7.0
	flash.light_energy = 0.0
	flash.position = Vector3.UP * 1.2
	add_child(flash)

	var tw := create_tween()
	tw.tween_property(flash, "light_energy", 6.0, 0.35)
	tw.parallel().tween_property(_body_motion, "scale", Vector3(1.08, 0.9, 1.08), 0.35)
	tw.tween_callback(func() -> void: _apply_form(new_form, true))
	tw.tween_property(_body_motion, "scale", Vector3.ONE, 0.4).from(Vector3(0.85, 1.12, 0.85)).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(flash, "light_energy", 0.0, 0.6)
	tw.tween_callback(func() -> void:
		flash.queue_free()
		_transforming = false)


func respawn() -> void:
	global_position = _spawn_point
	velocity = Vector3.ZERO


func set_spawn_point(p: Vector3) -> void:
	_spawn_point = p


func _apply_form(new_form: Form, announce: bool) -> void:
	form = new_form
	var s: Dictionary = STATS[form]

	var capsule := CapsuleShape3D.new()
	capsule.radius = s["radius"]
	capsule.height = s["height"]
	_collider.shape = capsule
	_collider.position = Vector3.UP * float(s["height"]) * 0.5

	if _model:
		_model.queue_free()
		_model = null
	var path := SUIT_MODEL if form == Form.LANDING_SUIT else CORE_MODEL
	var packed := load(path) as PackedScene
	if packed:
		_model = packed.instantiate() as Node3D
	if _model == null:
		push_error("ER3 model failed to load: %s (showing stand-in capsule)" % path)
		_model = _placeholder_body(s["height"], s["radius"])
	_model.name = "Model"
	_body_motion.add_child(_model)
	ModelFit.fit_to_height(_model, s["height"], PI if model_faces_positive_z else 0.0)

	animator.setup(_body_motion, form == Form.LANDING_SUIT)
	camera_rig.set_framing(s["cam_height"], s["cam_distance"])
	if announce:
		form_changed.emit(form)


func _placeholder_body(h: float, r: float) -> Node3D:
	var mi := MeshInstance3D.new()
	var m := CapsuleMesh.new()
	m.height = h
	m.radius = r
	mi.mesh = m
	return mi
