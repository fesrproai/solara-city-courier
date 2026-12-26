class_name DemoDirector
extends Node
## Automated 70-second gameplay tour activated ONLY via `--demo-tour` CLI flag.
## Normal APK / editor gameplay is 100% manual player control.
## Writes real measured Godot Performance telemetry to JSON on completion.

var main_ref: Node
var _elapsed: float = 0.0
var _frame_count: int = 0
var _draw_call_sum: float = 0.0
var _prim_sum: float = 0.0
var _proc_ms_sum: float = 0.0
var _samples: int = 0
var _paused_once: bool = false
var _resumed_once: bool = false
var _entered_car: bool = false
var _exited_car: bool = false
var _done: bool = false
var _car_drive_target_idx: int = 0

const TOTAL_DURATION: float = 68.0
const DRIVE_PATH: Array[Vector3] = [
	Vector3(-32.0, 0.0, -3.0),  # Marker A pickup
	Vector3(-60.0, 0.0, -3.0),  # NW intersection
	Vector3(-60.0, 0.0, 57.0),  # SW intersection
	Vector3(48.0, 0.0, 57.0),   # Marker B dropoff
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _physics_process(delta: float) -> void:
	if _done or main_ref == null:
		return
	_elapsed += delta
	_frame_count += 1

	# Collect real Godot engine performance monitors after warm-up
	if _elapsed > 3.0 and _frame_count % 15 == 0:
		_draw_call_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_prim_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		_proc_ms_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_samples += 1

	var player: PlayerController = main_ref.player
	var coupe: VehicleController = main_ref.vehicles[0]
	var hud: HudController = main_ref.hud
	var cam: CameraRig = main_ref.camera_rig

	# Phase 1 (0..8s): Walk on foot toward the parked Solara Coupe while orbiting camera
	if _elapsed < 8.0:
		player.demo_override = true
		var to_car := coupe.global_position - player.global_position
		to_car.y = 0.0
		if to_car.length() > 3.0:
			var dir := to_car.normalized()
			player.is_running = _elapsed > 2.5
			var forward := Vector3(-sin(cam.orbit_yaw), 0.0, -cos(cam.orbit_yaw))
			var right := Vector3(cos(cam.orbit_yaw), 0.0, -sin(cam.orbit_yaw))
			player.move_input = Vector2(dir.dot(right), dir.dot(forward)).limit_length(1.0)
		else:
			player.move_input = Vector2.ZERO
		cam.orbit_yaw += delta * 0.25

	# Phase 2 (8..9.5s): Enter the Solara Coupe
	elif not _entered_car:
		player.move_input = Vector2.ZERO
		main_ref.try_enter_or_exit_vehicle()
		coupe.demo_override = true
		_entered_car = true

	# Phase 3 (9.5..52s): Drive route to Marker A -> Marker B completing delivery
	elif not _exited_car and _elapsed < 53.0:
		if _car_drive_target_idx < DRIVE_PATH.size():
			var target := DRIVE_PATH[_car_drive_target_idx]
			var to_t := target - coupe.global_position
			to_t.y = 0.0
			var dist := to_t.length()
			var advance_dist := 4.5 if _car_drive_target_idx < 3 else 4.0
			if dist < advance_dist:
				_car_drive_target_idx += 1
				if _car_drive_target_idx >= DRIVE_PATH.size():
					coupe.throttle_input = -1.0
					coupe.steer_input = 0.0
			else:
				var desired_dir := to_t / dist
				var fwd := -coupe.global_transform.basis.z
				fwd.y = 0.0
				fwd = fwd.normalized()
				var cross_y := fwd.cross(desired_dir).y
				var dot_v := fwd.dot(desired_dir)
				# Steer smoothly (+1 right, -1 left)
				var steer := clampf(-cross_y * 2.6, -1.0, 1.0)
				if dot_v < 0.0:
					steer = 1.0 if cross_y <= 0.0 else -1.0
				coupe.steer_input = steer
				coupe.throttle_input = 0.55 if (dot_v < 0.65 or dist < 12.0) else 0.92
		else:
			coupe.throttle_input = -1.0 if coupe.current_speed > 0.6 else 0.0
			coupe.steer_input = 0.0
			if _elapsed > 48.0 and absf(coupe.current_speed) < 1.0:
				main_ref.try_enter_or_exit_vehicle()
				_exited_car = true
				player.demo_override = true

	# Phase 4 (53..60s): Exit if still driving and walk on foot showcasing city intersection
	elif _elapsed < 60.0:
		if not _exited_car:
			main_ref.try_enter_or_exit_vehicle()
			_exited_car = true
			player.demo_override = true
		player.is_running = false
		player.move_input = Vector2(0.0, 0.5)
		cam.orbit_yaw -= delta * 0.30

	# Phase 5 (60..64s): Open Pause menu for 3.5s
	elif not _paused_once:
		player.move_input = Vector2.ZERO
		hud.toggle_pause(true)
		_paused_once = true

	elif _elapsed > 64.0 and not _resumed_once:
		hud.toggle_pause(false)
		_resumed_once = true

	# Phase 6 (64..68s): Final pan & write real telemetry
	elif _elapsed >= TOTAL_DURATION:
		_done = true
		var mission_mgr: MissionManager = main_ref.mission_manager
		var avg_draws := (_draw_call_sum / maxf(1.0, _samples))
		var avg_prims := (_prim_sum / maxf(1.0, _samples))
		var avg_proc_ms := (_proc_ms_sum / maxf(1.0, _samples))
		var telemetry := {
			"godot_version": Engine.get_version_info().get("string", "4.3"),
			"renderer": "gl_compatibility",
			"duration_seconds": snappedf(_elapsed, 0.01),
			"frames_simulated": _frame_count,
			"fixed_fps": 30,
			"avg_draw_calls": snappedf(avg_draws, 0.1),
			"avg_primitives": int(round(avg_prims)),
			"avg_process_ms": snappedf(avg_proc_ms, 0.01),
			"static_memory_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0), 0.01),
			"mission_state": mission_mgr.state,
			"mission_time_left": snappedf(mission_mgr.time_remaining, 0.1),
			"mission_completed": mission_mgr.state == MissionManager.State.SUCCESS,
		}
		var out_path := "d:/cash/solara-city-courier-dist/telemetry.json"
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(telemetry, "\t"))
			f.close()
		print("DEMO_TELEMETRY:", JSON.stringify(telemetry))
		get_tree().quit(0)
