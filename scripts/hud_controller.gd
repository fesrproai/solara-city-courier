class_name HudController
extends CanvasLayer
## Touch-friendly mobile HUD with virtual joystick, driving buttons,
## mission banner, timer, state/speed badge, minimap, and pause menu.

signal enter_exit_pressed
signal restart_pressed
signal unstuck_pressed
signal pause_toggled(paused: bool)

var joy_vector: Vector2 = Vector2.ZERO
var run_toggled: bool = false
var drive_throttle: float = 0.0
var drive_steer: float = 0.0
var is_driving: bool = false
var is_paused: bool = false
var can_enter_car: bool = false
var camera_drag_callback: Callable

var minimap: MinimapUI

var _mission_label: Label
var _timer_label: Label
var _state_label: Label
var _enter_btn: Button
var _run_btn: Button
var _joy_bg: Panel
var _joy_knob: Panel
var _drive_left: HBoxContainer
var _drive_right: HBoxContainer
var _pause_overlay: ColorRect
var _joy_touch_idx: int = -1
var _drag_touch_idx: int = -1
var _joy_center: Vector2 = Vector2.ZERO
var _joy_radius: float = 58.0
var _btn_left_held: bool = false
var _btn_right_held: bool = false
var _btn_gas_held: bool = false
var _btn_brake_held: bool = false

func _make_style(bg: Color, border: Color, radius: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	return sb

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_top_bar()
	_build_minimap()
	_build_foot_controls()
	_build_drive_controls()
	_build_action_buttons()
	_build_pause_menu()
	_sync_mode_visibility()

func _build_top_bar() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 16)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.11, 0.18, 0.86), Color(0.38, 0.64, 0.84, 0.85), 10))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	panel.add_child(vbox)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	vbox.add_child(row)

	_mission_label = Label.new()
	_mission_label.text = "Harbor Espresso Run: Pick up at A"
	_mission_label.add_theme_font_size_override("font_size", 18)
	_mission_label.add_theme_color_override("font_color", Color(0.98, 0.94, 0.80))
	row.add_child(_mission_label)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 20)
	vbox.add_child(row2)

	_timer_label = Label.new()
	_timer_label.text = "TIME 01:30"
	_timer_label.add_theme_font_size_override("font_size", 16)
	_timer_label.add_theme_color_override("font_color", Color(0.45, 0.92, 0.64))
	row2.add_child(_timer_label)

	_state_label = Label.new()
	_state_label.text = "ON FOOT"
	_state_label.add_theme_font_size_override("font_size", 16)
	_state_label.add_theme_color_override("font_color", Color(0.75, 0.88, 0.98))
	row2.add_child(_state_label)

func _build_minimap() -> void:
	minimap = MinimapUI.new()
	minimap.anchor_left = 1.0
	minimap.anchor_right = 1.0
	minimap.offset_left = -174
	minimap.offset_top = 16
	minimap.offset_right = -18
	minimap.offset_bottom = 172
	add_child(minimap)

func _build_foot_controls() -> void:
	_joy_bg = Panel.new()
	_joy_bg.size = Vector2(132, 132)
	_joy_bg.anchor_top = 1.0
	_joy_bg.anchor_bottom = 1.0
	_joy_bg.offset_left = 36
	_joy_bg.offset_top = -172
	_joy_bg.offset_right = 168
	_joy_bg.offset_bottom = -40
	_joy_bg.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.14, 0.22, 0.50), Color(0.72, 0.86, 0.96, 0.65), 66))
	_joy_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_joy_bg)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(54, 54)
	_joy_knob.position = Vector2(39, 39)
	_joy_knob.add_theme_stylebox_override("panel", _make_style(Color(0.95, 0.64, 0.20, 0.88), Color(1.0, 0.94, 0.78, 0.95), 27))
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_bg.add_child(_joy_knob)

func _make_hold_btn(label: String, bg: Color, sz: Vector2, on_down: Callable, on_up: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = sz
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_stylebox_override("normal", _make_style(bg, Color(1, 1, 1, 0.75), 14))
	b.add_theme_stylebox_override("pressed", _make_style(bg.lightened(0.22), Color(1, 1, 1, 0.95), 14))
	b.focus_mode = Control.FOCUS_NONE
	b.button_down.connect(on_down)
	b.button_up.connect(on_up)
	return b

func _build_drive_controls() -> void:
	_drive_left = HBoxContainer.new()
	_drive_left.anchor_top = 1.0
	_drive_left.anchor_bottom = 1.0
	_drive_left.offset_left = 32
	_drive_left.offset_top = -126
	_drive_left.offset_right = 248
	_drive_left.offset_bottom = -34
	_drive_left.add_theme_constant_override("separation", 14)
	add_child(_drive_left)

	_drive_left.add_child(_make_hold_btn("<", Color(0.14, 0.30, 0.48, 0.85), Vector2(96, 84), func(): _btn_left_held = true, func(): _btn_left_held = false))
	_drive_left.add_child(_make_hold_btn(">", Color(0.14, 0.30, 0.48, 0.85), Vector2(96, 84), func(): _btn_right_held = true, func(): _btn_right_held = false))

	_drive_right = HBoxContainer.new()
	_drive_right.anchor_left = 1.0
	_drive_right.anchor_right = 1.0
	_drive_right.anchor_top = 1.0
	_drive_right.anchor_bottom = 1.0
	_drive_right.offset_left = -252
	_drive_right.offset_top = -126
	_drive_right.offset_right = -30
	_drive_right.offset_bottom = -34
	_drive_right.add_theme_constant_override("separation", 14)
	add_child(_drive_right)

	_drive_right.add_child(_make_hold_btn("BRAKE", Color(0.68, 0.18, 0.18, 0.88), Vector2(98, 84), func(): _btn_brake_held = true, func(): _btn_brake_held = false))
	_drive_right.add_child(_make_hold_btn("GAS", Color(0.16, 0.62, 0.36, 0.88), Vector2(108, 84), func(): _btn_gas_held = true, func(): _btn_gas_held = false))

func _build_action_buttons() -> void:
	var pause_btn := Button.new()
	pause_btn.text = "II"
	pause_btn.anchor_left = 1.0
	pause_btn.anchor_right = 1.0
	pause_btn.offset_left = -236
	pause_btn.offset_top = 16
	pause_btn.offset_right = -186
	pause_btn.offset_bottom = 64
	pause_btn.add_theme_font_size_override("font_size", 18)
	pause_btn.add_theme_stylebox_override("normal", _make_style(Color(0.08, 0.14, 0.22, 0.88), Color(0.6, 0.8, 0.95, 0.85), 10))
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.pressed.connect(func(): toggle_pause())
	add_child(pause_btn)

	var restart_btn := Button.new()
	restart_btn.text = "RESTART"
	restart_btn.anchor_left = 1.0
	restart_btn.anchor_right = 1.0
	restart_btn.offset_left = -336
	restart_btn.offset_top = 16
	restart_btn.offset_right = -244
	restart_btn.offset_bottom = 64
	restart_btn.add_theme_font_size_override("font_size", 14)
	restart_btn.add_theme_stylebox_override("normal", _make_style(Color(0.18, 0.24, 0.32, 0.88), Color(0.95, 0.72, 0.25, 0.85), 10))
	restart_btn.focus_mode = Control.FOCUS_NONE
	restart_btn.pressed.connect(func(): emit_signal("restart_pressed"))
	add_child(restart_btn)

	_run_btn = Button.new()
	_run_btn.text = "RUN"
	_run_btn.anchor_left = 1.0
	_run_btn.anchor_right = 1.0
	_run_btn.anchor_top = 1.0
	_run_btn.anchor_bottom = 1.0
	_run_btn.offset_left = -126
	_run_btn.offset_top = -122
	_run_btn.offset_right = -30
	_run_btn.offset_bottom = -42
	_run_btn.add_theme_font_size_override("font_size", 18)
	_run_btn.add_theme_stylebox_override("normal", _make_style(Color(0.20, 0.42, 0.62, 0.86), Color(0.8, 0.9, 1.0, 0.85), 16))
	_run_btn.focus_mode = Control.FOCUS_NONE
	_run_btn.pressed.connect(func():
		run_toggled = not run_toggled
		_run_btn.text = "RUN ON" if run_toggled else "RUN"
	)
	add_child(_run_btn)

	_enter_btn = Button.new()
	_enter_btn.text = "ENTER CAR"
	_enter_btn.anchor_left = 1.0
	_enter_btn.anchor_right = 1.0
	_enter_btn.anchor_top = 1.0
	_enter_btn.anchor_bottom = 1.0
	_enter_btn.offset_left = -182
	_enter_btn.offset_top = -204
	_enter_btn.offset_right = -30
	_enter_btn.offset_bottom = -138
	_enter_btn.add_theme_font_size_override("font_size", 17)
	_enter_btn.add_theme_stylebox_override("normal", _make_style(Color(0.92, 0.56, 0.14, 0.94), Color(1.0, 0.94, 0.80, 0.95), 14))
	_enter_btn.focus_mode = Control.FOCUS_NONE
	_enter_btn.pressed.connect(func(): emit_signal("enter_exit_pressed"))
	add_child(_enter_btn)

func _build_pause_menu() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.color = Color(0.03, 0.06, 0.11, 0.78)
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_top = 0.5
	card.anchor_right = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -180
	card.offset_top = -135
	card.offset_right = 180
	card.offset_bottom = 135
	card.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.14, 0.22, 0.96), Color(0.95, 0.72, 0.25, 0.92), 16))
	_pause_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	v.add_child(title)

	var resume_b := Button.new()
	resume_b.text = "Resume"
	resume_b.custom_minimum_size = Vector2(260, 48)
	resume_b.pressed.connect(func(): toggle_pause(false))
	v.add_child(resume_b)

	var restart_b := Button.new()
	restart_b.text = "Restart Mission"
	restart_b.custom_minimum_size = Vector2(260, 48)
	restart_b.pressed.connect(func():
		toggle_pause(false)
		emit_signal("restart_pressed")
	)
	v.add_child(restart_b)

	var unstuck_b := Button.new()
	unstuck_b.text = "Unstuck Reset"
	unstuck_b.custom_minimum_size = Vector2(260, 48)
	unstuck_b.pressed.connect(func():
		toggle_pause(false)
		emit_signal("unstuck_pressed")
	)
	v.add_child(unstuck_b)

func toggle_pause(force_state = null) -> void:
	is_paused = (not is_paused) if force_state == null else bool(force_state)
	_pause_overlay.visible = is_paused
	get_tree().paused = is_paused
	emit_signal("pause_toggled", is_paused)

func set_driving_mode(driving: bool) -> void:
	is_driving = driving
	_btn_left_held = false
	_btn_right_held = false
	_btn_gas_held = false
	_btn_brake_held = false
	joy_vector = Vector2.ZERO
	_joy_knob.position = Vector2(39, 39)
	_sync_mode_visibility()

func set_can_enter_car(can_enter: bool) -> void:
	can_enter_car = can_enter
	_sync_mode_visibility()

func _sync_mode_visibility() -> void:
	_joy_bg.visible = not is_driving
	_run_btn.visible = not is_driving
	_drive_left.visible = is_driving
	_drive_right.visible = is_driving
	_enter_btn.visible = is_driving or can_enter_car
	_enter_btn.text = "EXIT CAR" if is_driving else "ENTER CAR"

func update_hud(objective: String, time_left: float, state_text: String) -> void:
	_mission_label.text = objective
	var secs := maxi(0, int(ceil(time_left)))
	_timer_label.text = "TIME %02d:%02d" % [secs / 60, secs % 60]
	_state_label.text = state_text

func _process(_delta: float) -> void:
	drive_steer = (1.0 if _btn_right_held else 0.0) - (1.0 if _btn_left_held else 0.0)
	drive_throttle = (1.0 if _btn_gas_held else 0.0) - (1.0 if _btn_brake_held else 0.0)

func _unhandled_input(event: InputEvent) -> void:
	if is_paused:
		return
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		var vp_w := get_viewport().get_visible_rect().size.x
		if te.pressed:
			if not is_driving and te.position.x < vp_w * 0.42 and _joy_touch_idx == -1:
				_joy_touch_idx = te.index
				_joy_center = _joy_bg.get_global_rect().get_center()
				_update_joy(te.position)
			elif te.position.x >= vp_w * 0.42 and _drag_touch_idx == -1:
				_drag_touch_idx = te.index
		else:
			if te.index == _joy_touch_idx:
				_joy_touch_idx = -1
				joy_vector = Vector2.ZERO
				_joy_knob.position = Vector2(39, 39)
			elif te.index == _drag_touch_idx:
				_drag_touch_idx = -1
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if de.index == _joy_touch_idx and not is_driving:
			_update_joy(de.position)
		elif de.index == _drag_touch_idx and camera_drag_callback.is_valid():
			camera_drag_callback.call(de.relative)

func _update_joy(touch_pos: Vector2) -> void:
	var offset := (touch_pos - _joy_center).limit_length(_joy_radius)
	joy_vector = Vector2(offset.x / _joy_radius, -offset.y / _joy_radius)
	_joy_knob.position = Vector2(39, 39) + offset
