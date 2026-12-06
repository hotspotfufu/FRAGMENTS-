class_name CameraRig
extends Node3D
## Third-person exploration camera.
## Follows the target smoothly, orbits with mouse or right stick, and pulls in
## when trees, rocks or wreckage get between it and ER3 (SpringArm3D).

@export var target: Node3D
@export var height := 1.6               ## Pivot height above the target's origin.
@export var shoulder_offset := 0.45     ## Slight over-the-shoulder framing.
@export var distance := 4.2
@export var follow_sharpness := 10.0
@export var mouse_sensitivity := 0.0025
@export var stick_sensitivity := 2.6    ## Radians per second at full tilt.
@export var invert_y := false
@export var min_pitch := deg_to_rad(-65.0)
@export var max_pitch := deg_to_rad(35.0)
@export var collision_mask_world := 1

var yaw := 0.0
var pitch := deg_to_rad(-14.0)
var camera: Camera3D
var _pitch_pivot: Node3D
var _arm: SpringArm3D
var _shake := 0.0


func _ready() -> void:
	top_level = true  # Move independently of the player so we can smooth.

	_pitch_pivot = Node3D.new()
	_pitch_pivot.name = "PitchPivot"
	add_child(_pitch_pivot)

	_arm = SpringArm3D.new()
	_arm.name = "SpringArm"
	_arm.spring_length = distance
	_arm.margin = 0.25
	_arm.collision_mask = collision_mask_world
	var probe := SphereShape3D.new()
	probe.radius = 0.3
	_arm.shape = probe
	_arm.position = Vector3(shoulder_offset, 0.0, 0.0)
	_pitch_pivot.add_child(_arm)

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = 70.0
	camera.near = 0.05
	camera.far = 400.0
	_arm.add_child(camera)
	camera.make_current()

	if target:
		global_position = target.global_position + Vector3.UP * height
		if target is CollisionObject3D:
			_arm.add_excluded_object((target as CollisionObject3D).get_rid())


func _unhandled_input(event: InputEvent) -> void:
	# Browsers only allow pointer lock after a click, so capture on click.
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := event as InputEventMouseMotion
		yaw -= m.relative.x * mouse_sensitivity
		pitch -= m.relative.y * mouse_sensitivity * (-1.0 if invert_y else 1.0)
		pitch = clampf(pitch, min_pitch, max_pitch)


func _process(delta: float) -> void:
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	yaw -= look.x * stick_sensitivity * delta
	pitch -= look.y * stick_sensitivity * delta * (-1.0 if invert_y else 1.0)
	pitch = clampf(pitch, min_pitch, max_pitch)

	if target:
		var goal := target.global_position + Vector3.UP * height
		global_position = global_position.lerp(goal, 1.0 - exp(-follow_sharpness * delta))

	rotation = Vector3(0.0, yaw, 0.0)
	_pitch_pivot.rotation = Vector3(pitch, 0.0, 0.0)

	# Small camera shake, used later for impacts and the crash.
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 1.8)
		var a := _shake * _shake * 0.15
		camera.h_offset = randf_range(-a, a)
		camera.v_offset = randf_range(-a, a)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


## Change follow height/distance smoothly when ER3 changes form.
func set_framing(new_height: float, new_distance: float) -> void:
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "height", new_height, 0.8)
	tw.tween_property(_arm, "spring_length", new_distance, 0.8)


func add_shake(amount: float) -> void:
	_shake = clampf(_shake + amount, 0.0, 1.0)


## Flat forward/right vectors for camera-relative movement.
func flat_basis() -> Basis:
	return Basis(Vector3.UP, yaw)
