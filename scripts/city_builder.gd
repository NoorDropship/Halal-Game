extends Node3D

## Runtime builder for Old Town: instanced sandstone buildings around a plaza
## with the Grand Mosque (dome + minarets), fountain, market stalls, lamps and
## palms. Static low-poly geometry, few draw calls — sized for software
## rendering while keeping the golden, stylized look.

const SANDSTONE_COLORS := [
	Color(0.85, 0.73, 0.55),
	Color(0.80, 0.66, 0.47),
	Color(0.89, 0.78, 0.62),
	Color(0.76, 0.61, 0.42),
]
const DOOR_COLOR := Color(0.35, 0.24, 0.16)
const DOME_COLOR := Color(0.85, 0.68, 0.25)
const WATER_COLOR := Color(0.25, 0.55, 0.65)
const AWNING_COLORS := [Color(0.75, 0.25, 0.2), Color(0.3, 0.55, 0.3), Color(0.9, 0.85, 0.75)]
const LAMP_GLOW := Color(1.0, 0.85, 0.55)
const QUADRANT_RADIUS := 58.0
const PROP_SCENES := {
	"palm_tall": "res://assets/kenney/nature/tree_palmTall.glb",
	"palm_short": "res://assets/kenney/nature/tree_palmShort.glb",
	"column": "res://assets/kenney/nature/statue_column.glb",
	"fountain": "res://assets/kenney/fantasy-town/fountain-round.glb",
	"cart": "res://assets/kenney/fantasy-town/cart-high.glb",
	"fruit": "res://assets/kenney/mini-market/display-fruit.glb",
	"bread": "res://assets/kenney/mini-market/display-bread.glb",
	"crate": "res://assets/kenney/pirate/crate.glb",
	"barrel": "res://assets/kenney/pirate/barrel.glb",
}

var _specs: Array = []
var _doors: Array = []
var _windows: Array = []
var _window_mat: StandardMaterial3D
var _quadrant_nodes := {}


func _ready() -> void:
	_tint_ground()
	_layout_buildings()
	_instance_buildings()
	_build_colliders()
	_build_mosque()
	_build_fountain()
	_build_market()
	_build_lamps()
	_build_palms()
	_build_props()
	print("Old Town built: %d buildings" % _specs.size())


func _quadrant_of(pos: Vector3) -> int:
	return (2 if pos.x >= 0.0 else 0) + (1 if pos.z >= 0.0 else 0)


func _process(_delta: float) -> void:
	if _window_mat != null:
		_window_mat.emission_energy_multiplier = clampf(1.0 - PrayerClock.daylight(), 0.0, 1.0) * 2.5
	var player := get_node_or_null("../Player") as Node3D
	if player == null:
		return
	var ppos := player.global_position
	for quadrant in _quadrant_nodes:
		var qx := 26.0 if quadrant >= 2 else -26.0
		var qz := 26.0 if quadrant % 2 == 1 else -26.0
		var visible := Vector2(ppos.x - qx, ppos.z - qz).length() < QUADRANT_RADIUS
		if not visible:
			visible = Vector2(ppos.x, ppos.z).length() < 24.0
		for node in _quadrant_nodes[quadrant]:
			(node as Node3D).visible = visible


func _tint_ground() -> void:
	var ground_mesh := get_node("../Ground/GroundMesh") as MeshInstance3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.72, 0.55)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.15
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.width = 128
	tex.height = 128
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(8, 8, 8)
	mat.roughness = 1.0
	ground_mesh.material_override = mat


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	return m


func _height_for(x: int, z: int) -> float:
	var h := absi(x * 31 + z * 17) % 6
	return 4.0 + float(h) * 1.1


func _color_index_for(x: int, z: int) -> int:
	return absi(x * 13 + z * 7) % SANDSTONE_COLORS.size()


func _add_building(pos: Vector3, size: Vector3) -> void:
	var ci := _color_index_for(int(pos.x), int(pos.z))
	_specs.append({"pos": pos, "size": size, "color": ci})
	_add_door_spec(pos, size)
	_add_window_specs(pos, size)


func _add_window_specs(pos: Vector3, size: Vector3) -> void:
	var dir := Vector3(-pos.x, 0.0, -pos.z).normalized()
	var rows := int(size.y / 2.2)
	if rows < 1:
		return
	var facade_offset: Vector3
	var horizontal: Vector3
	if absf(dir.z) >= absf(dir.x):
		var s := signf(dir.z)
		facade_offset = Vector3(0, 0, s * (size.z * 0.5 + 0.08))
		horizontal = Vector3(1, 0, 0)
	else:
		var s := signf(dir.x)
		facade_offset = Vector3(s * (size.x * 0.5 + 0.08), 0, 0)
		horizontal = Vector3(0, 0, 1)
	for row in rows:
		var wy := 1.7 + float(row) * 2.0
		if wy > size.y - 0.6:
			break
		for col in [-1.6, 1.6]:
			var wpos := pos + facade_offset + horizontal * float(col) + Vector3(0, wy, 0)
			var wsize: Vector3 = Vector3(0.9, 1.2, 0.12) if absf(horizontal.x) > 0.0 else Vector3(0.12, 1.2, 0.9)
			_windows.append({"pos": wpos, "size": wsize})


func _add_door_spec(pos: Vector3, size: Vector3) -> void:
	var dir := Vector3(-pos.x, 0.0, -pos.z).normalized()
	var door_pos: Vector3
	var door_size: Vector3
	if absf(dir.z) >= absf(dir.x):
		var s := signf(dir.z)
		door_pos = Vector3(pos.x, 0.0, pos.z + s * (size.z * 0.5 + 0.15))
		door_size = Vector3(1.2, 2.2, 0.3)
	else:
		var s := signf(dir.x)
		door_pos = Vector3(pos.x + s * (size.x * 0.5 + 0.15), 0.0, pos.z)
		door_size = Vector3(0.3, 2.2, 1.2)
	_doors.append({"pos": door_pos, "size": door_size})


func _layout_buildings() -> void:
	for x in range(-52, 53, 9):
		if absi(x) < 18:
			continue
		_add_building(Vector3(x, 0, -12), Vector3(7, _height_for(x, -12), 9))
		_add_building(Vector3(x, 0, 12), Vector3(7, _height_for(x, 12), 9))
	for z in range(21, 53, 9):
		_add_building(Vector3(-12, 0, z), Vector3(9, _height_for(-12, z), 7))
		_add_building(Vector3(12, 0, z), Vector3(9, _height_for(12, z), 7))
	for x in range(-46, 47, 18):
		if absi(x) < 18:
			continue
		_add_building(Vector3(x, 0, -26), Vector3(13, _height_for(x, -26), 10))
		_add_building(Vector3(x, 0, 26), Vector3(13, _height_for(x, 26), 10))


func _instance_buildings() -> void:
	var all: Array = []
	all.append_array(_specs)
	for d in _doors:
		var dd: Dictionary = d.duplicate()
		dd["color"] = -1
		all.append(dd)
	var groups := {}
	for spec in all:
		var key := "%d_%d" % [spec["color"], _quadrant_of(spec["pos"])]
		var arr: Array = groups.get(key, [])
		arr.append(spec)
		groups[key] = arr
	for key in groups:
		var parts: PackedStringArray = String(key).split("_")
		var color_index := int(parts[0])
		var quadrant := int(parts[1])
		var color: Color = DOOR_COLOR if color_index == -1 else SANDSTONE_COLORS[color_index]
		var mmi := _spawn_multimesh_box(groups[key], color)
		_register_quadrant(quadrant, mmi)
	_window_mat = _mat(Color(0.15, 0.2, 0.28))
	_window_mat.emission_enabled = true
	_window_mat.emission = Color(1.0, 0.8, 0.45)
	_window_mat.emission_energy_multiplier = 0.0
	_spawn_multimesh_box(_windows, Color(0.15, 0.2, 0.28), Color(0, 0, 0), _window_mat)


func _register_quadrant(quadrant: int, node: Node3D) -> void:
	var arr: Array = _quadrant_nodes.get(quadrant, [])
	arr.append(node)
	_quadrant_nodes[quadrant] = arr


func _spawn_multimesh_box(entries: Array, color: Color, emission := Color(0, 0, 0), mat_override: StandardMaterial3D = null) -> MultiMeshInstance3D:
	if entries.is_empty():
		return null
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mat := _mat(color)
	if mat_override != null:
		mat = mat_override
	if emission != Color(0, 0, 0) and mat_override == null:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = 2.0
	box.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	mm.instance_count = entries.size()
	for i in entries.size():
		var e: Dictionary = entries[i]
		var size: Vector3 = e["size"]
		var pos: Vector3 = e["pos"]
		var origin := Vector3(pos.x, pos.y + size.y * 0.5, pos.z)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(size), origin))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	return mmi


func _build_colliders() -> void:
	for spec in _specs:
		var size: Vector3 = spec["size"]
		var pos: Vector3 = spec["pos"]
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		body.position = Vector3(pos.x, size.y * 0.5, pos.z)
		add_child(body)


func _add_box(pos: Vector3, size: Vector3, color: Color, collide := false) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _mat(color)
	mi.mesh = bm
	mi.position = pos
	add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		body.position = pos
		add_child(body)


func _add_sphere(pos: Vector3, radius: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.material = _mat(color)
	mi.mesh = sm
	mi.position = pos
	add_child(mi)


func _add_cylinder(pos: Vector3, r_top: float, r_bottom: float, height: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bottom
	cm.height = height
	cm.material = _mat(color)
	mi.mesh = cm
	mi.position = pos
	add_child(mi)


func _build_mosque() -> void:
	_add_box(Vector3(0, 4, -32), Vector3(22, 8, 16), SANDSTONE_COLORS[0], true)
	_add_box(Vector3(0, 2.2, -23.9), Vector3(4, 4.4, 0.4), DOOR_COLOR)
	_add_sphere(Vector3(0, 10.6, -32), 4.5, DOME_COLOR)
	_add_sphere(Vector3(0, 13.4, -32), 0.35, DOME_COLOR)
	for mx in [-13.0, 13.0]:
		_add_cylinder(Vector3(mx, 6.5, -32), 0.9, 1.0, 13.0, SANDSTONE_COLORS[2])
		_add_sphere(Vector3(mx, 13.4, -32), 0.8, DOME_COLOR)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.0, 13.0, 2.0)
		cs.shape = bs
		body.add_child(cs)
		body.position = Vector3(mx, 6.5, -32)
		add_child(body)


func _add_prop(key: String, pos: Vector3, prop_scale: float, rot_y := 0.0, collide_size := Vector3.ZERO) -> void:
	var packed: PackedScene = load(PROP_SCENES[key])
	if packed == null:
		return
	var inst: Node3D = packed.instantiate()
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = Vector3.ONE * prop_scale
	add_child(inst)
	_register_quadrant(_quadrant_of(pos), inst)
	if collide_size != Vector3.ZERO:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = collide_size
		cs.shape = bs
		body.add_child(cs)
		body.position = Vector3(pos.x, collide_size.y * 0.5, pos.z)
		add_child(body)


func _build_fountain() -> void:
	_add_prop("fountain", Vector3(0, 0, 0), 3.2)
	_add_cylinder(Vector3(0, 0.6, 0), 2.8, 2.8, 0.2, WATER_COLOR)
	_add_cylinder(Vector3(0, 1.4, 0), 0.3, 0.4, 1.4, SANDSTONE_COLORS[2])
	_add_sphere(Vector3(0, 2.3, 0), 0.45, WATER_COLOR)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 3.4
	sh.height = 1.0
	cs.shape = sh
	body.add_child(cs)
	body.position = Vector3(0, 0.5, 0)
	add_child(body)


func _build_market() -> void:
	var xs := [-10.0, -5.0, 5.0, 10.0]
	for i in xs.size():
		var x: float = xs[i]
		_add_box(Vector3(x, 0.5, 7.5), Vector3(2.4, 1.0, 1.2), Color(0.5, 0.38, 0.28), true)
		var awn := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.9, 0.1, 1.7)
		bm.material = _mat(AWNING_COLORS[i % AWNING_COLORS.size()])
		awn.mesh = bm
		awn.position = Vector3(x, 2.3, 7.5)
		add_child(awn)


func _build_lamps() -> void:
	var positions: Array = []
	for angle in range(0, 360, 60):
		var rad := deg_to_rad(float(angle))
		positions.append(Vector3(cos(rad) * 10.0, 0.0, sin(rad) * 10.0))
	for x in range(-45, 46, 22):
		positions.append(Vector3(float(x), 0.0, -4.5))
		positions.append(Vector3(float(x), 0.0, 4.5))
	var poles: Array = []
	var orbs: Array = []
	for p in positions:
		poles.append({"pos": p, "size": Vector3(0.16, 3.0, 0.16)})
		orbs.append({"pos": Vector3(p.x, 3.0, p.z), "size": Vector3(0.45, 0.45, 0.45)})
	_spawn_multimesh_box(poles, Color(0.25, 0.25, 0.28))
	_spawn_multimesh_box(orbs, Color(1.0, 0.95, 0.8), LAMP_GLOW)


func _build_palms() -> void:
	var spots := [
		Vector3(-8, 0, -8), Vector3(8, 0, -8), Vector3(-8, 0, 8),
		Vector3(8, 0, 8), Vector3(-15, 0, -2), Vector3(15, 0, 2),
	]
	for i in spots.size():
		var key := "palm_tall" if i % 2 == 0 else "palm_short"
		_add_prop(key, spots[i], 4.0, float(i) * 1.3, Vector3(0.8, 5.0, 0.8))


func _build_props() -> void:
	for cx in [-9.0, -5.0, 5.0, 9.0]:
		_add_prop("column", Vector3(cx, 0, -22.2), 5.5, 0.0, Vector3(1.2, 5.5, 1.2))
	_add_prop("cart", Vector3(-13.0, 0, 4.2), 2.2, 0.5, Vector3(1.5, 1.9, 3.1))
	_add_prop("cart", Vector3(13.0, 0, 4.2), 2.2, -0.5, Vector3(1.5, 1.9, 3.1))
	_add_prop("fruit", Vector3(-8.5, 0, 5.9), 1.6)
	_add_prop("bread", Vector3(-5.5, 0, 5.9), 1.6)
	_add_prop("fruit", Vector3(5.5, 0, 5.9), 1.6, 1.0)
	_add_prop("bread", Vector3(8.5, 0, 5.9), 1.6, 1.0)
	_add_prop("crate", Vector3(-11.5, 0, 9.4), 1.4, 0.4, Vector3(1.5, 1.1, 1.8))
	_add_prop("barrel", Vector3(-3.0, 0, 9.6), 1.2, 0.0, Vector3(1.5, 1.4, 1.5))
	_add_prop("barrel", Vector3(3.0, 0, 9.6), 1.2, 1.0, Vector3(1.5, 1.4, 1.5))
	_add_prop("crate", Vector3(11.5, 0, 9.4), 1.4, 0.9, Vector3(1.5, 1.1, 1.8))


func door_positions() -> Array:
	var out: Array = []
	for d in _doors:
		out.append(d["pos"])
	return out
