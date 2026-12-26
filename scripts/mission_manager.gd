class_name MissionManager
extends Node3D
## Data-driven delivery mission system.
## To add a second mission: append a new Dictionary to MISSIONS with
##   { id, title, marker_a (Vector3), marker_b (Vector3), time_limit (float) }
## and call start_mission(1) after Mission 0 finishes (or from a UI picker).

signal mission_state_changed(state: int, text: String, time_left: float)

enum State { GO_TO_PICKUP, DELIVER, SUCCESS, FAILED }

const MISSIONS: Array[Dictionary] = [
	{
		"id": "harbor_espresso",
		"title": "Harbor Espresso Run",
		"marker_a": Vector3(-32.0, 0.0, -3.0),
		"marker_b": Vector3(48.0, 0.0, 57.0),
		"time_limit": 90.0,
	},
	# Example Mission 2 (uncomment or expand to add more deliveries):
	# {
	#     "id": "plaza_parcel",
	#     "title": "Plaza Book Drop",
	#     "marker_a": Vector3(12.0, 0.0, -6.0),
	#     "marker_b": Vector3(-48.0, 0.0, 57.0),
	#     "time_limit": 75.0,
	# },
]

const TRIGGER_RADIUS: float = 5.2

var current_mission_index: int = 0
var state: int = State.GO_TO_PICKUP
var time_remaining: float = 90.0
var elapsed_since_pickup: float = 0.0

var _marker_a_node: Node3D
var _marker_b_node: Node3D
var _parcel_mesh: MeshInstance3D
var _pulse_time: float = 0.0

func _ready() -> void:
	_marker_a_node = _create_beacon(Color(1.0, 0.78, 0.14), true)
	_marker_b_node = _create_beacon(Color(0.18, 0.90, 0.48), false)
	add_child(_marker_a_node)
	add_child(_marker_b_node)
	start_mission(0)

func _create_beacon(color: Color, with_parcel: bool) -> Node3D:
	var root := Node3D.new()
	var cyl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.6
	cm.bottom_radius = 2.6
	cm.height = 5.0
	cm.radial_segments = 16
	cyl.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.34)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cyl.material_override = mat
	cyl.position = Vector3(0.0, 2.5, 0.0)
	root.add_child(cyl)

	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 3.0
	rm.bottom_radius = 3.0
	rm.height = 0.14
	rm.radial_segments = 20
	ring.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = color
	rmat.emission_enabled = true
	rmat.emission = color
	rmat.emission_energy_multiplier = 2.0
	ring.material_override = rmat
	ring.position = Vector3(0.0, 0.08, 0.0)
	root.add_child(ring)

	if with_parcel:
		var pm := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.15, 0.85, 1.15)
		pm.mesh = bm
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.86, 0.56, 0.24)
		pmat.emission_enabled = true
		pmat.emission = Color(0.95, 0.68, 0.25)
		pmat.emission_energy_multiplier = 0.55
		pm.material_override = pmat
		pm.position = Vector3(0.0, 1.4, 0.0)
		root.add_child(pm)
		_parcel_mesh = pm
	return root

func start_mission(index: int) -> void:
	current_mission_index = clampi(index, 0, MISSIONS.size() - 1)
	var m: Dictionary = MISSIONS[current_mission_index]
	state = State.GO_TO_PICKUP
	time_remaining = float(m["time_limit"])
	elapsed_since_pickup = 0.0
	_marker_a_node.position = m["marker_a"]
	_marker_b_node.position = m["marker_b"]
	_marker_a_node.visible = true
	_marker_b_node.visible = false
	emit_signal("mission_state_changed", state, get_objective_text(), time_remaining)

func get_active_marker_pos() -> Vector3:
	var m: Dictionary = MISSIONS[current_mission_index]
	if state == State.GO_TO_PICKUP:
		return m["marker_a"]
	return m["marker_b"]

func get_active_marker_label() -> String:
	return "A" if state == State.GO_TO_PICKUP else "B"

func get_objective_text() -> String:
	var m: Dictionary = MISSIONS[current_mission_index]
	match state:
		State.GO_TO_PICKUP:
			return "%s: Pick up package at Marker A" % m["title"]
		State.DELIVER:
			return "%s: Deliver package to Marker B" % m["title"]
		State.SUCCESS:
			return "DELIVERY COMPLETE! (%.1fs left)" % maxf(0.0, time_remaining)
		State.FAILED:
			return "TIME EXPIRED — Tap Restart to retry"
	return ""

func update_mission(delta: float, actor_pos: Vector3) -> void:
	_pulse_time += delta
	if _parcel_mesh != null and _marker_a_node.visible:
		_parcel_mesh.position.y = 1.45 + sin(_pulse_time * 3.0) * 0.25
		_parcel_mesh.rotation.y += delta * 1.4
	var pulse := 0.92 + sin(_pulse_time * 4.0) * 0.08
	_marker_a_node.scale = Vector3(pulse, 1.0, pulse)
	_marker_b_node.scale = Vector3(pulse, 1.0, pulse)

	var m: Dictionary = MISSIONS[current_mission_index]
	if state == State.GO_TO_PICKUP:
		var a: Vector3 = m["marker_a"]
		if Vector2(actor_pos.x - a.x, actor_pos.z - a.z).length() <= TRIGGER_RADIUS:
			state = State.DELIVER
			_marker_a_node.visible = false
			_marker_b_node.visible = true
			emit_signal("mission_state_changed", state, get_objective_text(), time_remaining)
	elif state == State.DELIVER:
		time_remaining -= delta
		elapsed_since_pickup += delta
		var b: Vector3 = m["marker_b"]
		if Vector2(actor_pos.x - b.x, actor_pos.z - b.z).length() <= TRIGGER_RADIUS:
			state = State.SUCCESS
			_marker_b_node.visible = false
			emit_signal("mission_state_changed", state, get_objective_text(), time_remaining)
		elif time_remaining <= 0.0:
			time_remaining = 0.0
			state = State.FAILED
			emit_signal("mission_state_changed", state, get_objective_text(), time_remaining)
