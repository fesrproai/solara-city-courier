extends Node3D
## Entry scene orchestrator for Solara Block Courier.
## Wires together CityBuilder, PlayerController, VehicleController instances,
## CameraRig, MissionManager, NpcPedestrian loops, TrafficCar loops, and HudController.

var city_builder: CityBuilder
var player: PlayerController
var camera_rig: CameraRig
var mission_manager: MissionManager
var hud: HudController
var vehicles: Array[VehicleController] = []
var active_vehicle: VehicleController = null
var npcs: Array[NpcPedestrian] = []
var traffic: Array[TrafficCar] = []

const ENTER_DISTANCE: float = 5.2

func _ready() -> void:
	_setup_lighting_and_sky()
	_setup_city()
	_setup_player_and_vehicles()
	_setup_mission()
	_setup_ambient_life()
	_setup_camera_and_hud()
	_maybe_start_demo_director()

func _setup_lighting_and_sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.28, 0.56, 0.88)
	sky_mat.sky_horizon_color = Color(0.76, 0.86, 0.94)
	sky_mat.ground_bottom_color = Color(0.22, 0.28, 0.34)
	sky_mat.ground_horizon_color = Color(0.64, 0.72, 0.78)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.84, 0.94)
	env.fog_density = 0.0028

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 36.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)

func _setup_city() -> void:
	city_builder = CityBuilder.new()
	city_builder.name = "City"
	add_child(city_builder)
	city_builder.build_city()

func _setup_player_and_vehicles() -> void:
	player = PlayerController.new()
	player.name = "Player"
	player.position = Vector3(14.0, 0.15, -9.0)
	add_child(player)

	# Vehicle 1: Solara Coupe (amber sporty coupe parked beside player spawn)
	var coupe := VehicleController.new()
	coupe.name = "SolaraCoupe"
	coupe.setup_vehicle("Solara Coupe", Color(0.95, 0.62, 0.14), 22.0, false)
	coupe.position = Vector3(8.0, 0.05, -3.0)
	coupe.rotation.y = PI * 0.5  # Facing West (-X) toward Marker A
	add_child(coupe)
	vehicles.append(coupe)

	# Vehicle 2: Courier Van (teal delivery van demonstrating reusable vehicle class)
	var van := VehicleController.new()
	van.name = "CourierVan"
	van.setup_vehicle("Courier Van", Color(0.16, 0.68, 0.62), 18.0, true)
	van.position = Vector3(-16.0, 0.05, 3.0)
	van.rotation.y = -PI * 0.5  # Facing East (+X)
	add_child(van)
	vehicles.append(van)

func _setup_mission() -> void:
	mission_manager = MissionManager.new()
	mission_manager.name = "MissionManager"
	add_child(mission_manager)

func _setup_ambient_life() -> void:
	var dynamic_actors: Array[Node3D] = [player]
	for v in vehicles:
		dynamic_actors.append(v)

	# 8 sidewalk pedestrians walking cleanly around block promenades
	var ped_loops := [
		[Vector3(-8, 0.12, -8), Vector3(-8, 0.12, -52), Vector3(-52, 0.12, -52), Vector3(-52, 0.12, -8)],
		[Vector3(-52, 0.12, -8), Vector3(-8, 0.12, -8), Vector3(-8, 0.12, -52), Vector3(-52, 0.12, -52)],
		[Vector3(8, 0.12, -8), Vector3(52, 0.12, -8), Vector3(52, 0.12, -52), Vector3(8, 0.12, -52)],
		[Vector3(52, 0.12, -16), Vector3(8, 0.12, -16), Vector3(8, 0.12, -8), Vector3(52, 0.12, -8)],
		[Vector3(-8, 0.12, 8), Vector3(-8, 0.12, 52), Vector3(-52, 0.12, 52), Vector3(-52, 0.12, 8)],
		[Vector3(-52, 0.12, 52), Vector3(-8, 0.12, 52), Vector3(-8, 0.12, 8), Vector3(-52, 0.12, 8)],
		[Vector3(8, 0.12, 8), Vector3(52, 0.12, 8), Vector3(52, 0.12, 52), Vector3(8, 0.12, 52)],
		[Vector3(52, 0.12, 52), Vector3(52, 0.12, 8), Vector3(8, 0.12, 8), Vector3(8, 0.12, 52)],
	]
	var ped_colors := [
		Color(0.28, 0.56, 0.84), Color(0.84, 0.36, 0.44), Color(0.32, 0.72, 0.48), Color(0.76, 0.54, 0.86),
		Color(0.92, 0.62, 0.24), Color(0.24, 0.68, 0.74), Color(0.68, 0.38, 0.32), Color(0.46, 0.52, 0.78),
	]
	for i in range(ped_loops.size()):
		var pts: Array[Vector3] = []
		for p in ped_loops[i]:
			pts.append(p)
		var ped := NpcPedestrian.new()
		ped.setup_pedestrian(pts, ped_colors[i], 1.7 + float(i % 3) * 0.35, dynamic_actors)
		add_child(ped)
		npcs.append(ped)

	# 4 ambient traffic cars on wide outer ring avenues (staying clear of player spawn & Marker A/B stops)
	var traffic_obstacles: Array[Node3D] = []
	traffic_obstacles.append_array(dynamic_actors)

	var outer_cw: Array[Vector3] = [
		Vector3(63.0, 0.0, -63.0), Vector3(63.0, 0.0, 63.0),
		Vector3(-63.0, 0.0, 63.0), Vector3(-63.0, 0.0, -63.0),
	]
	var outer_ccw: Array[Vector3] = [
		Vector3(-57.0, 0.0, -57.0), Vector3(-57.0, 0.0, 57.0),
		Vector3(57.0, 0.0, 57.0), Vector3(57.0, 0.0, -57.0),
	]
	var t_colors := [Color(0.26, 0.48, 0.78), Color(0.78, 0.30, 0.30), Color(0.86, 0.86, 0.88), Color(0.32, 0.58, 0.44)]
	for i in range(4):
		var tc := TrafficCar.new()
		var base_loop := outer_cw if (i % 2 == 0) else outer_ccw
		var shifted: Array[Vector3] = []
		for k in range(base_loop.size()):
			shifted.append(base_loop[(k + i) % base_loop.size()])
		traffic_obstacles.append(tc)
		tc.setup_traffic(shifted, t_colors[i], 9.0 + float(i) * 0.8, traffic_obstacles)
		add_child(tc)
		traffic.append(tc)

func _setup_camera_and_hud() -> void:
	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	camera_rig.target_node = player
	camera_rig.orbit_yaw = 0.65
	camera_rig.current = true
	add_child(camera_rig)
	camera_rig.snap_to_target()

	hud = HudController.new()
	hud.name = "HUD"
	add_child(hud)
	hud.minimap.building_rects = city_builder.building_rects
	hud.minimap.vehicles = vehicles
	hud.camera_drag_callback = func(rel: Vector2): camera_rig.add_drag_delta(rel)
	hud.enter_exit_pressed.connect(try_enter_or_exit_vehicle)
	hud.restart_pressed.connect(restart_mission_and_actors)
	hud.unstuck_pressed.connect(restart_mission_and_actors)

func _maybe_start_demo_director() -> void:
	var args := OS.get_cmdline_user_args()
	if "--demo-tour" in args:
		var dd := DemoDirector.new()
		dd.main_ref = self
		add_child(dd)

func _find_nearest_vehicle() -> VehicleController:
	var best: VehicleController = null
	var best_d := ENTER_DISTANCE
	for v in vehicles:
		var d := player.global_position.distance_to(v.global_position)
		if d < best_d:
			best_d = d
			best = v
	return best

func try_enter_or_exit_vehicle() -> void:
	if active_vehicle != null:
		# Exit current vehicle
		var exit_pos := active_vehicle.get_safe_exit_position()
		active_vehicle.is_driven = false
		active_vehicle = null
		player.global_position = exit_pos
		player.set_active(true)
		camera_rig.is_driving = false
		camera_rig.target_node = player
		hud.set_driving_mode(false)
	else:
		var nearest := _find_nearest_vehicle()
		if nearest != null:
			active_vehicle = nearest
			active_vehicle.is_driven = true
			player.set_active(false)
			camera_rig.is_driving = true
			camera_rig.target_node = active_vehicle
			hud.set_driving_mode(true)

func restart_mission_and_actors() -> void:
	if active_vehicle != null:
		active_vehicle.is_driven = false
		active_vehicle = null
	for v in vehicles:
		v.reset_to_spawn()
	player.reset_to_spawn()
	player.set_active(true)
	camera_rig.is_driving = false
	camera_rig.target_node = player
	camera_rig.snap_to_target()
	hud.set_driving_mode(false)
	mission_manager.start_mission(0)

func _physics_process(delta: float) -> void:
	var actor: Node3D = active_vehicle if active_vehicle != null else player
	player.camera_yaw = camera_rig.orbit_yaw

	if not player.demo_override:
		player.move_input = hud.joy_vector
		player.is_running = hud.run_toggled
	if active_vehicle != null and not active_vehicle.demo_override:
		active_vehicle.throttle_input = hud.drive_throttle
		active_vehicle.steer_input = hud.drive_steer

	if active_vehicle == null:
		hud.set_can_enter_car(_find_nearest_vehicle() != null)

	mission_manager.update_mission(delta, actor.global_position)

	var state_text := "ON FOOT"
	if active_vehicle != null:
		state_text = "DRIVING %s · %d km/h" % [active_vehicle.vehicle_name, active_vehicle.get_speed_kmh()]
	hud.update_hud(mission_manager.get_objective_text(), mission_manager.time_remaining, state_text)

	# Minimap sync
	hud.minimap.actor_pos = actor.global_position
	hud.minimap.actor_yaw = actor.rotation.y
	hud.minimap.mission_pos = mission_manager.get_active_marker_pos()
	hud.minimap.mission_label = mission_manager.get_active_marker_label()
	hud.minimap.mission_active = (mission_manager.state == MissionManager.State.GO_TO_PICKUP or mission_manager.state == MissionManager.State.DELIVER)
	hud.minimap.mission_is_dropoff = (mission_manager.state == MissionManager.State.DELIVER)
