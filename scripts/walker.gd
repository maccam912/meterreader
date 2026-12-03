extends CharacterBody3D

signal step

var eye := Camera3D.new()
var touch_move := Vector2.ZERO
var touch_jog := false
var walking := false
var sensitivity := 1.0
var invert := false
var bob := true
var _pitch := 0.0
var _step_phase := 0.5


func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.24
	shape.height = 1.72
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.88
	add_child(collider)
	floor_snap_length = 0.18
	add_child(eye)
	eye.position.y = 1.56
	eye.near = 0.07
	eye.current = true


func place(at: Transform3D) -> void:
	transform = at
	_pitch = rotation.x
	rotation = Vector3(0, rotation.y, 0)
	eye.rotation.x = _pitch
	velocity = Vector3.ZERO
	_step_phase = 0.5


func set_walking(on: bool) -> void:
	walking = on
	touch_move = Vector2.ZERO
	touch_jog = false
	velocity = Vector3.ZERO


func look(delta: Vector2, is_touch: bool = false) -> void:
	if not walking:
		return
	var factor := (0.0048 if is_touch else 0.0026) * sensitivity
	rotate_y(-delta.x * factor)
	_pitch = clampf(_pitch + delta.y * factor * (1 if invert else -1), -1.3, 1.27)
	eye.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	if not walking:
		return
	var direction := touch_move + Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	direction = direction.limit_length()
	var speed := 4.5 if Input.is_key_pressed(KEY_SHIFT) or touch_jog else 2.7
	var wanted := transform.basis * Vector3(direction.x, 0, direction.y) * speed
	velocity.x = move_toward(velocity.x, wanted.x, 22 * delta)
	velocity.z = move_toward(velocity.z, wanted.z, 22 * delta)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 16 * delta
	move_and_slide()
	var travel_speed := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if is_on_floor() and travel_speed > 0.05:
		_step_phase += travel_speed * delta / (1.72 if speed > 3 else 1.38)
		if _step_phase >= 1.0:
			_step_phase = fmod(_step_phase, 1.0)
			step.emit()
	else:
		_step_phase = 0.5
	var amount := clampf(travel_speed / 2.7, 0.0, 1.0) * 0.021 if bob and is_on_floor() else 0.0
	eye.position.y = lerpf(eye.position.y, 1.56 - cos(_step_phase * TAU) * amount, minf(1, delta * 18))
