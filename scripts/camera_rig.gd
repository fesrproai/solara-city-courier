class_name CameraRig
extends Camera3D
## Smooth third-person orbit camera on foot (touch-drag rotatable)
## and speed-responsive chase camera while driving a vehicle.

var target_node: Node3D
var is_driving: bool = false
var orbit_yaw: float = 0.0
var orbit_pitch: float = 0.34
var smooth_pos: Vector3 = Vector3(0, 6, 12)
var smooth_look: Vector3 = Vector3.ZERO

func add_drag_delta(delta: Vector2) -> void:
	orbit_yaw -= delta.x * 0.0055
	orbit_pitch = clampf(orbit_pitch + delta.y * 0.0038, 0.14, 0.85)

func snap_to_target() -> void:
	if target_node == null:
		return
	var goal := _compute_desired_pos()
	smooth_pos = goal
	smooth_look = target_node.global_position + Vector3(0.0, 1.4, 0.0)
	global_position = smooth_pos
	look_at(smooth_look, Vector3.UP)

func _compute_desired_pos() -> Vector3:
	var focus := target_node.global_position
	if is_driving:
		var v := target_node as VehicleController
		var spd_boost := 0.0
		if v != null:
			spd_boost = clampf(absf(v.current_speed) * 0.12, 0.0, 2.8)
		var back := target_node.global_transform.basis.z
		return focus + back * (9.2 + spd_boost) + Vector3(0.0, 4.4 + spd_boost * 0.25, 0.0)
	else:
		var dist := 7.6
		var horiz := cos(orbit_pitch) * dist
		var vert := sin(orbit_pitch) * dist + 1.8
		return focus + Vector3(sin(orbit_yaw) * horiz, vert, cos(orbit_yaw) * horiz)

func _physics_process(delta: float) -> void:
	if target_node == null:
		return
	var desired_pos := _compute_desired_pos()
	var desired_look := target_node.global_position + Vector3(0.0, 1.35, 0.0)
	if is_driving:
		desired_look += (-target_node.global_transform.basis.z) * 3.5

	var follow_rate := 7.0 if is_driving else 9.0
	smooth_pos = smooth_pos.lerp(desired_pos, minf(1.0, follow_rate * delta))
	smooth_look = smooth_look.lerp(desired_look, minf(1.0, 11.0 * delta))
	global_position = smooth_pos
	if smooth_pos.distance_squared_to(smooth_look) > 0.04:
		look_at(smooth_look, Vector3.UP)
