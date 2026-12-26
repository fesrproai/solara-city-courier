class_name VehicleController
extends CharacterBody3D
## Reusable arcade-physics vehicle controller.
## To add a second (or third) drivable car:
##   1. Instantiate VehicleController in Main.gd (or add a node in Main.tscn).
##   2. Call setup_vehicle(label, body_color, accent_color, max_spd, is_van) before/after add_child.
##   3. Append it to Main's `vehicles` array — enter/exit, minimap, and chase cam pick it up automatically.

@export var vehicle_name: String = "Solara Coupe"
@export var max_speed: float = 22.0
@export var reverse_speed: float = 9.0
@export var acceleration: float = 14.5
@export var brake_decel: float = 22.0
@export var drag: float = 5.5
@export var steer_rate: float = 2.15

var is_driven: bool = false
var throttle_input: float = 0.0   # +1 gas, -1 brake/reverse
var steer_input: float = 0.0      # -1 left, +1 right
var demo_override: bool = false
var current_speed: float = 0.0    # signed m/s along forward (-Z)

var body_color: Color = Color(0.95, 0.62, 0.14)
var is_van_shape: bool = false
var _wheels: Array[MeshInstance3D] = []
var _spawn_transform: Transform3D

func setup_vehicle(v_name: String, color: Color, max_spd: float = 22.0, van: bool = false) -> void:
	vehicle_name = v_name
	body_color = color
	max_speed = max_spd
	is_van_shape = van

func _ready() -> void:
	_spawn_transform = global_transform
	_build_collision()
	_build_visuals()

func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.95, 1.45, 4.4 if is_van_shape else 4.1)
	col.shape = box
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

func _add_box(size: Vector3, pos: Vector3, color: Color, rough: float = 0.38, metal: float = 0.25, emission_e: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	mat.metallic = metal
	if emission_e > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_e
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi

func _build_visuals() -> void:
	var body_len := 4.4 if is_van_shape else 4.1
	# Chassis
	_add_box(Vector3(1.9, 0.72, body_len), Vector3(0.0, 0.72, 0.0), body_color, 0.35, 0.28)
	# Cabin
	if is_van_shape:
		_add_box(Vector3(1.82, 0.86, 3.2), Vector3(0.0, 1.48, 0.35), body_color.lightened(0.08), 0.38, 0.2)
		_add_box(Vector3(1.86, 0.42, 1.3), Vector3(0.0, 1.54, -0.72), Color(0.18, 0.30, 0.42), 0.2, 0.35)
	else:
		_add_box(Vector3(1.66, 0.56, 2.05), Vector3(0.0, 1.32, 0.25), Color(0.20, 0.30, 0.40), 0.22, 0.35)
		_add_box(Vector3(1.68, 0.12, 1.95), Vector3(0.0, 1.60, 0.25), body_color, 0.35, 0.28)
	# Headlights (-Z is forward) & Taillights (+Z)
	_add_box(Vector3(0.36, 0.18, 0.08), Vector3(-0.62, 0.76, -body_len * 0.5 - 0.02), Color(1.0, 0.96, 0.78), 0.2, 0.0, 1.6)
	_add_box(Vector3(0.36, 0.18, 0.08), Vector3(0.62, 0.76, -body_len * 0.5 - 0.02), Color(1.0, 0.96, 0.78), 0.2, 0.0, 1.6)
	_add_box(Vector3(0.42, 0.18, 0.08), Vector3(-0.60, 0.78, body_len * 0.5 + 0.02), Color(0.95, 0.18, 0.18), 0.3, 0.0, 1.1)
	_add_box(Vector3(0.42, 0.18, 0.08), Vector3(0.60, 0.78, body_len * 0.5 + 0.02), Color(0.95, 0.18, 0.18), 0.3, 0.0, 1.1)

	# Four wheels (rotating visual cylinders)
	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color(0.11, 0.12, 0.14)
	wheel_mat.roughness = 0.88
	var w_mesh := CylinderMesh.new()
	w_mesh.top_radius = 0.38
	w_mesh.bottom_radius = 0.38
	w_mesh.height = 0.28
	w_mesh.radial_segments = 12
	var w_offsets: Array[Vector3] = [
		Vector3(-0.96, 0.38, -1.32), Vector3(0.96, 0.38, -1.32),
		Vector3(-0.96, 0.38, 1.32), Vector3(0.96, 0.38, 1.32),
	]
	for wo in w_offsets:
		var wi := MeshInstance3D.new()
		wi.mesh = w_mesh
		wi.material_override = wheel_mat
		wi.rotation.z = PI * 0.5
		wi.position = wo
		add_child(wi)
		_wheels.append(wi)

func reset_to_spawn() -> void:
	global_transform = _spawn_transform
	current_speed = 0.0
	velocity = Vector3.ZERO

func get_speed_kmh() -> int:
	return int(round(absf(current_speed) * 3.6))

func get_safe_exit_position() -> Vector3:
	# Try left side, right side, behind, then above to avoid clipping into walls.
	var local_offsets: Array[Vector3] = [
		Vector3(-2.3, 0.3, 0.0),
		Vector3(2.3, 0.3, 0.0),
		Vector3(0.0, 0.3, 3.2),
		Vector3(0.0, 0.3, -3.2),
	]
	for off in local_offsets:
		var world_p := global_transform * off
		if absf(world_p.x) < 71.0 and absf(world_p.z) < 71.0:
			return Vector3(world_p.x, 0.25, world_p.z)
	return Vector3(global_position.x, 1.0, global_position.z)

func _physics_process(delta: float) -> void:
	var thr := throttle_input
	var str_i := steer_input
	if is_driven and not demo_override:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): thr = 1.0
		elif Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): thr = -1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): str_i = -1.0
		elif Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): str_i = 1.0

	if not is_driven:
		thr = 0.0
		str_i = 0.0

	if thr > 0.01:
		current_speed = minf(max_speed, current_speed + acceleration * thr * delta)
	elif thr < -0.01:
		if current_speed > 0.5:
			current_speed = maxf(0.0, current_speed + brake_decel * thr * delta)
		else:
			current_speed = maxf(-reverse_speed, current_speed + acceleration * 0.7 * thr * delta)
	else:
		if absf(current_speed) < drag * delta:
			current_speed = 0.0
		else:
			current_speed -= signf(current_speed) * drag * delta

	if absf(current_speed) > 0.25:
		var speed_factor := clampf(absf(current_speed) / 8.0, 0.35, 1.0)
		var dir_sign := 1.0 if current_speed >= 0.0 else -1.0
		rotation.y -= str_i * steer_rate * speed_factor * dir_sign * delta

	var forward := -global_transform.basis.z
	velocity.x = forward.x * current_speed
	velocity.z = forward.z * current_speed
	velocity.y = 0.0 if is_on_floor() else -18.0 * delta

	var prev_pos := global_position
	move_and_slide()
	if get_slide_collision_count() > 0:
		# Damp speed on wall/curb scrapes so cars bounce gently instead of sticking.
		var moved := Vector2(global_position.x - prev_pos.x, global_position.z - prev_pos.z).length()
		if moved < absf(current_speed) * delta * 0.3:
			current_speed *= 0.45

	# Rotate wheels proportionally to distance traveled
	var wheel_spin := (current_speed * delta) / 0.38
	for w in _wheels:
		w.rotation.x -= wheel_spin
