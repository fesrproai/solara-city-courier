class_name CityBuilder
extends Node3D
## Procedurally generates an original 3x3 avenue city district (~156m x 156m playable bounds).
## Every surface uses a small shared StandardMaterial3D palette to keep mobile draw calls low.
## To add a building or prop: append an entry to BUILDINGS_DATA or call _add_tree / _add_lamp.

const ROAD_CENTERS: Array[float] = [-60.0, 0.0, 60.0]
const ROAD_HALF_WIDTH: float = 6.0
const WORLD_HALF_EXTENT: float = 76.0

# Building rectangles: [center_x, center_z, width_x, depth_z, height_y, color_key, awning_key]
const BUILDINGS_DATA: Array = [
	# NW Block (x in [-50..-10], z in [-50..-10])
	[-40.0, -40.0, 16.0, 14.0, 18.0, "terracotta", "cream"],
	[-21.0, -41.0, 14.0, 12.0, 24.0, "slate", "amber"],
	[-38.0, -21.0, 18.0, 12.0, 13.0, "sandstone", "teal"],
	[-20.0, -20.0, 12.0, 12.0, 15.0, "cream", "coral"],
	# NE Block (Central Solara Plaza — open park + 2 low pavilion buildings)
	[40.0, -40.0, 14.0, 14.0, 11.0, "sage", "amber"],
	[21.0, -41.0, 14.0, 11.0, 16.0, "terracotta", "cream"],
	# SW Block (Harbor Market district)
	[-40.0, 22.0, 16.0, 14.0, 15.0, "slate", "teal"],
	[-20.0, 22.0, 14.0, 14.0, 21.0, "cream", "amber"],
	[-40.0, 41.0, 14.0, 12.0, 10.0, "coral", "cream"],
	# SE Block (Waterfront offices & cafe)
	[21.0, 22.0, 14.0, 14.0, 20.0, "sandstone", "slate"],
	[40.0, 23.0, 16.0, 14.0, 27.0, "teal_bldg", "cream"],
	[22.0, 41.0, 16.0, 12.0, 12.0, "terracotta", "sage"],
]

# Minimap-readable building footprints (populated during build_city).
var building_rects: Array[Rect2] = []
var _mats: Dictionary = {}

func build_city() -> void:
	_init_materials()
	_build_ground_and_roads()
	_build_sidewalk_blocks()
	_build_buildings()
	_build_plaza_park()
	_build_streetlamps_and_trees()
	_build_perimeter_bounds()

func _make_mat(color: Color, roughness: float = 0.85, metallic: float = 0.0, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	return m

func _init_materials() -> void:
	_mats["asphalt"] = _make_mat(Color(0.18, 0.20, 0.23), 0.94)
	_mats["lane"] = _make_mat(Color(0.95, 0.82, 0.34), 0.80)
	_mats["stripe"] = _make_mat(Color(0.90, 0.92, 0.94), 0.82)
	_mats["sidewalk"] = _make_mat(Color(0.72, 0.72, 0.69), 0.90)
	_mats["grass"] = _make_mat(Color(0.30, 0.56, 0.31), 0.95)
	_mats["water"] = _make_mat(Color(0.18, 0.54, 0.70), 0.18, 0.15)
	_mats["window"] = _make_mat(Color(0.30, 0.48, 0.62), 0.25, 0.25)
	_mats["roof"] = _make_mat(Color(0.34, 0.36, 0.40), 0.90)
	_mats["dark_metal"] = _make_mat(Color(0.16, 0.18, 0.21), 0.55, 0.5)
	_mats["lamp_glow"] = _make_mat(Color(1.0, 0.93, 0.70), 0.3, 0.0, Color(1.0, 0.88, 0.55), 1.4)
	_mats["trunk"] = _make_mat(Color(0.40, 0.27, 0.18), 0.95)
	_mats["foliage"] = _make_mat(Color(0.24, 0.52, 0.26), 0.90)
	_mats["terracotta"] = _make_mat(Color(0.78, 0.42, 0.30), 0.82)
	_mats["coral"] = _make_mat(Color(0.84, 0.48, 0.42), 0.82)
	_mats["cream"] = _make_mat(Color(0.91, 0.87, 0.78), 0.84)
	_mats["sandstone"] = _make_mat(Color(0.82, 0.71, 0.54), 0.85)
	_mats["slate"] = _make_mat(Color(0.36, 0.44, 0.54), 0.76)
	_mats["sage"] = _make_mat(Color(0.53, 0.66, 0.55), 0.84)
	_mats["teal_bldg"] = _make_mat(Color(0.24, 0.52, 0.54), 0.78)
	_mats["teal"] = _make_mat(Color(0.19, 0.64, 0.60), 0.75)
	_mats["amber"] = _make_mat(Color(0.92, 0.64, 0.18), 0.72)

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, with_collider: bool = false, box_name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if box_name != "":
		mi.name = box_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if with_collider:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		body.position = pos
		parent.add_child(body)
	return mi

func _build_ground_and_roads() -> void:
	# Main asphalt base slab with ground collision.
	var ground := _add_box(self, Vector3(176.0, 1.0, 176.0), Vector3(0.0, -0.5, 0.0), _mats["asphalt"], true, "Ground")
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Dashed yellow centerlines along all X and Z avenues.
	for rc in ROAD_CENTERS:
		for x in range(-68, 70, 8):
			if absf(x) < 7.0 or absf(x - 60.0) < 7.0 or absf(x + 60.0) < 7.0:
				continue
			_add_box(self, Vector3(3.6, 0.02, 0.22), Vector3(float(x), 0.015, rc), _mats["lane"], false)
		for z in range(-68, 70, 8):
			if absf(z) < 7.0 or absf(z - 60.0) < 7.0 or absf(z + 60.0) < 7.0:
				continue
			_add_box(self, Vector3(0.22, 0.02, 3.6), Vector3(rc, 0.015, float(z)), _mats["lane"], false)

	# White crosswalks at all 9 intersections.
	for rx in ROAD_CENTERS:
		for rz in ROAD_CENTERS:
			for s in range(-4, 5, 2):
				var off := float(s) * 1.1
				_add_box(self, Vector3(2.2, 0.02, 0.55), Vector3(rx + off, 0.016, rz + 7.2), _mats["stripe"], false)
				_add_box(self, Vector3(2.2, 0.02, 0.55), Vector3(rx + off, 0.016, rz - 7.2), _mats["stripe"], false)
				_add_box(self, Vector3(0.55, 0.02, 2.2), Vector3(rx + 7.2, 0.016, rz + off), _mats["stripe"], false)
				_add_box(self, Vector3(0.55, 0.02, 2.2), Vector3(rx - 7.2, 0.016, rz + off), _mats["stripe"], false)

func _build_sidewalk_blocks() -> void:
	# 4 inner 48m x 48m raised sidewalk blocks (y top = 0.12m).
	var block_centers := [Vector2(-30, -30), Vector2(30, -30), Vector2(-30, 30), Vector2(30, 30)]
	for bc in block_centers:
		_add_box(self, Vector3(48.0, 0.12, 48.0), Vector3(bc.x, 0.06, bc.y), _mats["sidewalk"], true, "Sidewalk")
	# Outer sidewalks lining the district perimeter.
	_add_box(self, Vector3(160.0, 0.12, 8.0), Vector3(0.0, 0.06, -70.0), _mats["sidewalk"], true)
	_add_box(self, Vector3(160.0, 0.12, 8.0), Vector3(0.0, 0.06, 70.0), _mats["sidewalk"], true)
	_add_box(self, Vector3(8.0, 0.12, 132.0), Vector3(-70.0, 0.06, 0.0), _mats["sidewalk"], true)
	_add_box(self, Vector3(8.0, 0.12, 132.0), Vector3(70.0, 0.06, 0.0), _mats["sidewalk"], true)

func _build_buildings() -> void:
	var root := Node3D.new()
	root.name = "Buildings"
	add_child(root)

	for data in BUILDINGS_DATA:
		var cx: float = data[0]
		var cz: float = data[1]
		var wx: float = data[2]
		var dz: float = data[3]
		var hy: float = data[4]
		var wall_mat: Material = _mats[data[5]]
		var awning_mat: Material = _mats[data[6]]

		building_rects.append(Rect2(cx - wx * 0.5, cz - dz * 0.5, wx, dz))
		_add_box(root, Vector3(wx, hy, dz), Vector3(cx, hy * 0.5 + 0.12, cz), wall_mat, true)
		# Roof cap parapet
		_add_box(root, Vector3(wx + 0.5, 0.7, dz + 0.5), Vector3(cx, hy + 0.45, cz), _mats["roof"], false)
		# Rooftop penthouse / AC unit for skyline silhouette
		_add_box(root, Vector3(wx * 0.35, 1.8, dz * 0.35), Vector3(cx - wx * 0.16, hy + 1.6, cz), _mats["roof"], false)
		# Street-facing awning strip near ground floor
		_add_box(root, Vector3(wx + 0.8, 0.55, dz + 0.8), Vector3(cx, 3.6, cz), awning_mat, false)

		# Window horizontal glass bands (low draw-call alternative to dozens of individual panes)
		var floors := int(floor((hy - 5.0) / 3.4))
		for f in range(floors):
			var wy := 6.0 + float(f) * 3.4
			_add_box(root, Vector3(wx + 0.16, 1.4, dz * 0.82), Vector3(cx, wy, cz), _mats["window"], false)
			_add_box(root, Vector3(wx * 0.82, 1.4, dz + 0.16), Vector3(cx, wy, cz), _mats["window"], false)

func _build_plaza_park() -> void:
	# NE block open green park with shallow reflecting pool and benches.
	_add_box(self, Vector3(28.0, 0.08, 16.0), Vector3(28.0, 0.16, -21.0), _mats["grass"], false, "PlazaGrass")
	_add_box(self, Vector3(8.0, 0.25, 5.0), Vector3(28.0, 0.24, -21.0), _mats["sidewalk"], true, "FountainRim")
	_add_box(self, Vector3(6.6, 0.18, 3.6), Vector3(28.0, 0.30, -21.0), _mats["water"], false, "FountainWater")
	# Decorative sculpture column
	var col := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.65
	cm.height = 2.6
	col.mesh = cm
	col.material_override = _mats["amber"]
	col.position = Vector3(28.0, 1.5, -21.0)
	add_child(col)

func _add_tree(parent: Node3D, pos: Vector3, scale_f: float = 1.0) -> void:
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.22 * scale_f
	tm.bottom_radius = 0.32 * scale_f
	tm.height = 2.8 * scale_f
	trunk.mesh = tm
	trunk.material_override = _mats["trunk"]
	trunk.position = pos + Vector3(0.0, 1.4 * scale_f, 0.0)
	parent.add_child(trunk)

	var crown := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.65 * scale_f
	sm.height = 3.0 * scale_f
	sm.radial_segments = 10
	sm.rings = 6
	crown.mesh = sm
	crown.material_override = _mats["foliage"]
	crown.position = pos + Vector3(0.0, 3.4 * scale_f, 0.0)
	parent.add_child(crown)

func _add_lamp(parent: Node3D, pos: Vector3) -> void:
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.09
	pm.bottom_radius = 0.14
	pm.height = 5.4
	pole.mesh = pm
	pole.material_override = _mats["dark_metal"]
	pole.position = pos + Vector3(0.0, 2.7, 0.0)
	parent.add_child(pole)

	var head := _add_box(parent, Vector3(0.75, 0.24, 0.42), pos + Vector3(0.0, 5.45, 0.0), _mats["lamp_glow"], false)
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_streetlamps_and_trees() -> void:
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)

	var tree_spots: Array[Vector3] = [
		Vector3(18, 0.12, -14), Vector3(38, 0.12, -14),
		Vector3(18, 0.12, -28), Vector3(38, 0.12, -28),
		Vector3(-12, 0.12, -11), Vector3(-48, 0.12, -11),
		Vector3(-11, 0.12, 11), Vector3(11, 0.12, 11),
		Vector3(48, 0.12, 11), Vector3(42, 0.12, 42),
	]
	for t in tree_spots:
		_add_tree(props, t, 1.0)

	var lamp_spots: Array[Vector3] = [
		Vector3(-9, 0.12, -9), Vector3(9, 0.12, -9),
		Vector3(-9, 0.12, 9), Vector3(9, 0.12, 9),
		Vector3(-52, 0.12, -9), Vector3(52, 0.12, -9),
		Vector3(-52, 0.12, 9), Vector3(52, 0.12, 9),
		Vector3(-52, 0.12, 52), Vector3(52, 0.12, 52),
		Vector3(-52, 0.12, -52), Vector3(52, 0.12, -52),
	]
	for l in lamp_spots:
		_add_lamp(props, l)

func _build_perimeter_bounds() -> void:
	# Low concrete seawall curbs around the outer district edge so players cannot fall off the map.
	var wall_mat: Material = _mats["roof"]
	_add_box(self, Vector3(156.0, 1.4, 2.0), Vector3(0.0, 0.7, -75.0), wall_mat, true, "WallN")
	_add_box(self, Vector3(156.0, 1.4, 2.0), Vector3(0.0, 0.7, 75.0), wall_mat, true, "WallS")
	_add_box(self, Vector3(2.0, 1.4, 152.0), Vector3(-75.0, 0.7, 0.0), wall_mat, true, "WallW")
	_add_box(self, Vector3(2.0, 1.4, 152.0), Vector3(75.0, 0.7, 0.0), wall_mat, true, "WallE")
