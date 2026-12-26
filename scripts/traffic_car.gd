class_name TrafficCar
extends Node3D
## Ambient street-lane traffic car following a closed street loop.
## Slows/stops smoothly if the player, driven car, or another traffic car is ahead.

var waypoints: Array[Vector3] = []
var cruise_speed: float = 9.5
var body_color: Color = Color(0.28, 0.46, 0.72)
var obstacle_refs: Array[Node3D] = []

var _wp_idx: int = 0
var _cur_speed: float = 0.0

func setup_traffic(pts: Array[Vector3], color: Color, spd: float, obstacles: Array[Node3D]) -> void:
	waypoints = pts
	body_color = color
	cruise_speed = spd
	obstacle_refs = obstacles
	if waypoints.size() > 0:
		position = waypoints[0]
		_wp_idx = 1 % waypoints.size()
		var dir := (waypoints[_wp_idx] - position)
		dir.y = 0.0
		if dir.length_squared() > 0.01:
			rotation.y = atan2(-dir.x, -dir.z)

func _ready() -> void:
	_add_box(Vector3(1.85, 0.70, 3.9), Vector3(0.0, 0.68, 0.0), body_color)
	_add_box(Vector3(1.56, 0.54, 1.95), Vector3(0.0, 1.28, 0.2), Color(0.20, 0.28, 0.36))
	_add_box(Vector3(1.58, 0.10, 1.85), Vector3(0.0, 1.54, 0.2), body_color)
	# Headlights (-Z forward) & Taillights (+Z)
	_add_box(Vector3(0.32, 0.16, 0.08), Vector3(-0.6, 0.72, -1.96), Color(1.0, 0.95, 0.78), true)
	_add_box(Vector3(0.32, 0.16, 0.08), Vector3(0.6, 0.72, -1.96), Color(1.0, 0.95, 0.78), true)
	_add_box(Vector3(0.36, 0.16, 0.08), Vector3(-0.58, 0.74, 1.96), Color(0.92, 0.16, 0.16), true)
	_add_box(Vector3(0.36, 0.16, 0.08), Vector3(0.58, 0.74, 1.96), Color(0.92, 0.16, 0.16), true)
	# Wheels
	var wm := CylinderMesh.new()
	wm.top_radius = 0.35
	wm.bottom_radius = 0.35
	wm.height = 0.26
	wm.radial_segments = 10
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.11, 0.12, 0.14)
	for wo in [Vector3(-0.92, 0.35, -1.2), Vector3(0.92, 0.35, -1.2), Vector3(-0.92, 0.35, 1.2), Vector3(0.92, 0.35, 1.2)]:
		var wi := MeshInstance3D.new()
		wi.mesh = wm
		wi.material_override = wmat
		wi.rotation.z = PI * 0.5
		wi.position = wo
		add_child(wi)

func _add_box(size: Vector3, pos: Vector3, color: Color, emissive: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.42
	if emissive:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.2
	mi.material_override = mat
	mi.position = pos
	add_child(mi)

func _has_obstacle_ahead(forward: Vector3) -> bool:
	for o in obstacle_refs:
		if o == null or o == self or not o.visible:
			continue
		var diff := o.global_position - global_position
		diff.y = 0.0
		var dist := diff.length()
		if dist < 7.8 and dist > 0.1:
			if forward.dot(diff / dist) > 0.65:
				return true
	return false

func _physics_process(delta: float) -> void:
	if waypoints.is_empty():
		return
	var target := waypoints[_wp_idx]
	var to_t := target - position
	to_t.y = 0.0
	var dist := to_t.length()
	if dist < 1.2:
		_wp_idx = (_wp_idx + 1) % waypoints.size()
		return
	var dir := to_t / dist
	var blocked := _has_obstacle_ahead(dir)
	var desired_spd := 0.0 if blocked else cruise_speed
	_cur_speed = lerpf(_cur_speed, desired_spd, minf(1.0, (7.0 if blocked else 3.0) * delta))
	position += dir * _cur_speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, 6.0 * delta))
