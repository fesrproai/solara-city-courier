class_name MinimapUI
extends Control
## Custom 2D minimap showing roads, buildings, parked vehicles, player heading, and mission marker.

var world_half: float = 76.0
var building_rects: Array[Rect2] = []
var vehicles: Array[VehicleController] = []
var actor_pos: Vector3 = Vector3.ZERO
var actor_yaw: float = 0.0
var mission_pos: Vector3 = Vector3.ZERO
var mission_label: String = "A"
var mission_active: bool = true
var mission_is_dropoff: bool = false
var _pulse: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(156, 156)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_pulse += delta
	queue_redraw()

func _world_to_map(wx: float, wz: float) -> Vector2:
	var pad := 8.0
	var w := size.x - pad * 2.0
	var h := size.y - pad * 2.0
	var nx := (wx + world_half) / (world_half * 2.0)
	var nz := (wz + world_half) / (world_half * 2.0)
	return Vector2(pad + nx * w, pad + nz * h)

func _draw() -> void:
	# Background frame
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.10, 0.16, 0.88), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.45, 0.68, 0.86, 0.90), false, 2.0)

	# Roads (gray bands along x/z in {-60, 0, 60})
	var road_col := Color(0.24, 0.27, 0.32, 1.0)
	for rc in [-60.0, 0.0, 60.0]:
		var p1 := _world_to_map(rc - 6.0, -74.0)
		var p2 := _world_to_map(rc + 6.0, 74.0)
		draw_rect(Rect2(p1, p2 - p1), road_col, true)
		var q1 := _world_to_map(-74.0, rc - 6.0)
		var q2 := _world_to_map(74.0, rc + 6.0)
		draw_rect(Rect2(q1, q2 - q1), road_col, true)

	# Buildings
	var b_col := Color(0.55, 0.52, 0.48, 0.95)
	for r in building_rects:
		var a := _world_to_map(r.position.x, r.position.y)
		var b := _world_to_map(r.end.x, r.end.y)
		draw_rect(Rect2(a, b - a), b_col, true)

	# Parked / available vehicles
	for v in vehicles:
		if v == null:
			continue
		var vp := _world_to_map(v.global_position.x, v.global_position.z)
		draw_circle(vp, 3.3, v.body_color)

	# Pulsing mission marker (A amber or B green)
	if mission_active:
		var mp := _world_to_map(mission_pos.x, mission_pos.z)
		var m_col := Color(0.18, 0.94, 0.52) if mission_is_dropoff else Color(1.0, 0.80, 0.16)
		var ring_r := 6.0 + sin(_pulse * 5.0) * 2.0
		draw_arc(mp, ring_r, 0.0, TAU, 18, m_col, 2.0)
		draw_circle(mp, 4.0, m_col)

	# Player / car directional arrow
	var pp := _world_to_map(actor_pos.x, actor_pos.z)
	var fwd := Vector2(-sin(actor_yaw), -cos(actor_yaw))
	var side := Vector2(-fwd.y, fwd.x)
	var tri := PackedVector2Array([
		pp + fwd * 7.5,
		pp - fwd * 5.0 + side * 4.5,
		pp - fwd * 5.0 - side * 4.5,
	])
	draw_colored_polygon(tri, Color(1.0, 1.0, 1.0))
	draw_circle(pp, 2.2, Color(0.95, 0.35, 0.24))
