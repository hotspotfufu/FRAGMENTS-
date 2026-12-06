class_name ER3BodyAnimator
extends RefCounted
## Placeholder animation for ER3 until the models are rigged.
## Moves the whole body: idle "breathing", walking bob and sway, a lean into
## speed and turns. The landing suit moves heavier and slower than the core form.
## When rigged models with real animations arrive, an AnimationTree replaces this.

var body: Node3D           ## The node we move (sits between facing and the mesh).
var heavy := true          ## Landing suit = heavy, core = light.

var _time := 0.0
var _phase := 0.0
var _speed_ratio := 0.0
var _lean := 0.0
var _roll := 0.0
var _land_dip := 0.0


func setup(target: Node3D, is_heavy: bool) -> void:
	body = target
	heavy = is_heavy


## speed: current horizontal speed. max_speed: run speed. turn_rate: rad/s of
## facing change (signed). grounded: on the floor this frame.
func update(delta: float, speed: float, max_speed: float, turn_rate: float, grounded: bool) -> void:
	if body == null:
		return
	_time += delta
	var ratio := clampf(speed / maxf(max_speed, 0.01), 0.0, 1.0)
	_speed_ratio = lerpf(_speed_ratio, ratio, 1.0 - exp(-8.0 * delta))

	# Steps per second: heavy suit plods, core form is quick.
	var step_rate := (1.6 if heavy else 2.2) + _speed_ratio * (1.4 if heavy else 2.0)
	if speed > 0.15:
		_phase += delta * step_rate * TAU * 0.5

	var bob_amp := (0.07 if heavy else 0.045) * _speed_ratio
	var bob := absf(sin(_phase)) * bob_amp
	var breathe := sin(_time * (1.3 if heavy else 1.8)) * (0.012 if heavy else 0.008) * (1.0 - _speed_ratio)

	# Lean forward with speed, bank into turns (negative X tips forward).
	var lean_target := -_speed_ratio * (0.10 if heavy else 0.16)
	_lean = lerpf(_lean, lean_target, 1.0 - exp(-6.0 * delta))
	var roll_target := clampf(-turn_rate * 0.05 * _speed_ratio, -0.18, 0.18)
	roll_target += sin(_phase) * (0.05 if heavy else 0.03) * _speed_ratio
	_roll = lerpf(_roll, roll_target, 1.0 - exp(-7.0 * delta))

	_land_dip = lerpf(_land_dip, 0.0, 1.0 - exp(-6.0 * delta))

	body.position.y = bob + breathe - _land_dip
	body.rotation = Vector3(_lean, 0.0, _roll)


## Call when ER3 lands from a fall to sink briefly.
func land(impact: float) -> void:
	_land_dip = clampf(impact * 0.02, 0.0, 0.25 if heavy else 0.12)
