class_name NpcPedestrian
extends Node3D
## Ambient sidewalk pedestrian walking a closed waypoint loop.
## Pauses smoothly if the player or a vehicle is directly ahead.

var waypoints: Array[Vector3] = []
var walk_speed: float = 1.9
var shirt_color: Color = Color(0.26, 0.56, 0.78)
var actor_refs: Array[Node3D] = []

var _wp_idx: int = 0
var _walk_phase: float = 0.0
var _left_leg: Node3D
var _right_leg: Node3D

func setup_pedestrian(pts: Array[Vector3], color: Color, spd: float, actors: Array[Node3D]) -> void:
	waypoints = pts
	shirt_color = color
	walk_speed = spd
	actor_refs = actors
	if waypoints.size() > 0:
		position = waypoints[0]
		_wp_idx = 1 % waypoints.size()

func _ready() -> void:
	_part(self, Vector3(0.42, 0.56, 0.24), Vector3(0.0, 0.98, 0.0), shirt_color)
	_part(self, Vector3(0.30, 0.30, 0.30), Vector3(0.0, 1.44, 0.0), Color(0.92, 0.76, 0.62))
	_left_leg = Node3D.new()
	_left_leg.position = Vector3(-0.12, 0.68, 0.0)
	add_child(_left_leg)
	_part(_left_leg, Vector3(0.15, 0.62, 0.16), Vector3(0.0, -0.31, 0.0), Color(0.20, 0.22, 0.28))
	_right_leg = Node3D.new()
	_right_leg.position = Vector3(0.12, 0.68, 0.0)
	add_child(_right_leg)
	_part(_right_leg, Vector3(0.15, 0.62, 0.16), Vector3(0.0, -0.31, 0.0), Color(0.20, 0.22, 0.28))

func _part(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)

func _is_blocked(forward: Vector3) -> bool:
	for a in actor_refs:
		if a == null or not a.visible:
			continue
		var diff := a.global_position - global_position
		diff.y = 0.0
		var dist := diff.length()
		if dist < 2.6 and dist > 0.05:
			if forward.dot(diff / dist) > 0.45:
				return true
	return false

func _physics_process(delta: float) -> void:
	if waypoints.is_empty():
		return
	var target := waypoints[_wp_idx]
	var to_t := target - position
	to_t.y = 0.0
	var dist := to_t.length()
	if dist < 0.4:
		_wp_idx = (_wp_idx + 1) % waypoints.size()
		return
	var dir := to_t / dist
	if _is_blocked(dir):
		return
	position += dir * walk_speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, 9.0 * delta))
	_walk_phase += delta * 6.5
	var swing := sin(_walk_phase) * 0.35
	_left_leg.rotation.x = swing
	_right_leg.rotation.x = -swing
