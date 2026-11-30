extends Node3D

## Spawns the townsfolk of Old Town and gives each a home, a workplace and an
## evening market spot, chosen from the buildings the CityBuilder laid out.

const NPC_COUNT := 12
const ROBE_COLORS := [
	Color(0.92, 0.90, 0.85),
	Color(0.75, 0.70, 0.60),
	Color(0.50, 0.55, 0.60),
	Color(0.65, 0.50, 0.40),
	Color(0.85, 0.82, 0.72),
]
const HIJAB_COLORS := [
	Color(0.30, 0.35, 0.40),
	Color(0.50, 0.30, 0.35),
	Color(0.85, 0.80, 0.70),
	Color(0.35, 0.45, 0.35),
]
const SKIN_TONE := Color(0.72, 0.55, 0.42)
const PLAZA_SPOTS := [
	Vector3(-6, 0, 4), Vector3(6, 0, 4), Vector3(-6, 0, -4),
	Vector3(6, 0, -4), Vector3(0, 0, 8), Vector3(-10, 0, 0),
]


func _ready() -> void:
	_spawn.call_deferred()


func _spawn() -> void:
	var city := get_node_or_null("../CityBuilder")
	var doors: Array = []
	if city != null:
		doors = city.door_positions()

	var rng := RandomNumberGenerator.new()
	rng.seed = 20260929

	for i in NPC_COUNT:
		var home: Vector3 = doors[rng.randi_range(0, doors.size() - 1)] if not doors.is_empty() else PLAZA_SPOTS[i % PLAZA_SPOTS.size()]
		var work: Vector3 = doors[rng.randi_range(0, doors.size() - 1)] if not doors.is_empty() else PLAZA_SPOTS[(i + 1) % PLAZA_SPOTS.size()]
		var market: Vector3 = PLAZA_SPOTS[rng.randi_range(0, PLAZA_SPOTS.size() - 1)]
		var npc := _make_npc(rng, i % 2 == 0)
		npc.position = home + Vector3(rng.randf_range(-0.5, 0.5), 0.1, rng.randf_range(-0.5, 0.5))
		npc.home_pos = home
		npc.work_pos = work
		npc.market_pos = market
		add_child(npc)

	print("Townsfolk spawned: %d" % NPC_COUNT)


func _make_npc(rng: RandomNumberGenerator, female: bool) -> CharacterBody3D:
	var npc := CharacterBody3D.new()
	npc.set_script(load("res://scripts/npc.gd"))

	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	mesh.position = Vector3(0, 0.85, 0)
	var body := CapsuleMesh.new()
	body.radius = 0.3
	body.height = 1.5
	body.material = _mat(ROBE_COLORS[rng.randi_range(0, ROBE_COLORS.size() - 1)])
	mesh.mesh = body

	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	if female:
		sphere.material = _mat(HIJAB_COLORS[rng.randi_range(0, HIJAB_COLORS.size() - 1)])
	else:
		sphere.material = _mat(SKIN_TONE)
	head.position = Vector3(0, 0.95, 0)
	head.mesh = sphere
	mesh.add_child(head)

	npc.add_child(mesh)

	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.5
	cs.position = Vector3(0, 0.75, 0)
	cs.shape = shape
	npc.add_child(cs)
	return npc


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	return m
