class_name PlayerController
extends CharacterBody3D
## Third-person courier character on foot.
## Reads input from virtual joystick (mobile) or WASD/arrow keys (desktop fallback).
## Disabled automatically while driving a vehicle; re-enabled on exit.

const WALK_SPEED: float = 6.2
const RUN_SPEED: float = 10.5
const TURN_SPEED: float = 11.0
const GRAVITY: float = 22.0

var move_input: Vector2 = Vector2.ZERO
var is_running: bool = false
var camera_yaw: float = 0.0
var is_active: bool = true
var demo_override: bool = false

var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _visual_root: Node3D
var _walk_phase: float = 0.0
var _spawn_pos: Vector3

func _ready() -> void:
	_spawn_pos = global_position
	_build_collision()
	_build_visuals()

func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.65
	col.shape = cap
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

func _part(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.72
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build_visuals() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)

	# Stylized courier jacket (coral/orange), backpack (amber), dark pants, sneakers
	_part(_visual_root, Vector3(0.56, 0.64, 0.32), Vector3(0.0, 1.04, 0.0), Color(0.92, 0.38, 0.24))
	_part(_visual_root, Vector3(0.40, 0.42, 0.20), Vector3(0.0, 1.08, 0.24), Color(0.94, 0.72, 0.22)) # Courier pack
	_part(_visual_root, Vector3(0.36, 0.36, 0.36), Vector3(0.0, 1.56, 0.0), Color(0.95, 0.78, 0.64)) # Head
	_part(_visual_root, Vector3(0.40, 0.14, 0.42), Vector3(0.0, 1.72, -0.02), Color(0.14, 0.28, 0.44)) # Cap

	_left_arm = Node3D.new()
	_left_arm.position = Vector3(-0.37, 1.28, 0.0)
	_visual_root.add_child(_left_arm)
	_part(_left_arm, Vector3(0.16, 0.56, 0.16), Vector3(0.0, -0.24, 0.0), Color(0.86, 0.34, 0.22))

	_right_arm = Node3D.new()
	_right_arm.position = Vector3(0.37, 1.28, 0.0)
	_visual_root.add_child(_right_arm)
	_part(_right_arm, Vector3(0.16, 0.56, 0.16), Vector3(0.0, -0.24, 0.0), Color(0.86, 0.34, 0.22))

	_left_leg = Node3D.new()
	_left_leg.position = Vector3(-0.15, 0.72, 0.0)
	_visual_root.add_child(_left_leg)
	_part(_left_leg, Vector3(0.19, 0.66, 0.20), Vector3(0.0, -0.33, 0.0), Color(0.18, 0.23, 0.30))

	_right_leg = Node3D.new()
	_right_leg.position = Vector3(0.15, 0.72, 0.0)
	_visual_root.add_child(_right_leg)
	_part(_right_leg, Vector3(0.19, 0.66, 0.20), Vector3(0.0, -0.33, 0.0), Color(0.18, 0.23, 0.30))

func set_active(active: bool) -> void:
	is_active = active
	visible = active
	set_collision_layer_value(1, active)
	set_collision_mask_value(1, active)
	if not active:
		velocity = Vector3.ZERO

func reset_to_spawn() -> void:
	global_position = _spawn_pos
	velocity = Vector3.ZERO
	rotation.y = 0.0

func _physics_process(delta: float) -> void:
	if not is_active:
		return

	var input_vec := move_input
	if not demo_override and input_vec.length_squared() < 0.001:
		var kx := 0.0
		var ky := 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): kx -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): kx += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): ky += 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): ky -= 1.0
		input_vec = Vector2(kx, ky).limit_length(1.0)
		if Input.is_key_pressed(KEY_SHIFT):
			is_running = true

	var forward := Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw))
	var right := Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
	var move_dir := (right * input_vec.x + forward * input_vec.y)
	if move_dir.length_squared() > 1.0:
		move_dir = move_dir.normalized()

	var target_speed := RUN_SPEED if is_running else WALK_SPEED
	velocity.x = move_dir.x * target_speed
	velocity.z = move_dir.z * target_speed

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta

	move_and_slide()

	# Smooth facing + limb swing animation
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.25:
		var target_yaw := atan2(-move_dir.x, -move_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, TURN_SPEED * delta))
		_walk_phase += delta * (11.5 if is_running else 7.8)
		var swing := sin(_walk_phase) * (0.65 if is_running else 0.42)
		_left_arm.rotation.x = swing
		_right_arm.rotation.x = -swing
		_left_leg.rotation.x = -swing
		_right_leg.rotation.x = swing
	else:
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, 0.0, 10.0 * delta)
		_right_arm.rotation.x = lerpf(_right_arm.rotation.x, 0.0, 10.0 * delta)
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, 10.0 * delta)
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, 10.0 * delta)
