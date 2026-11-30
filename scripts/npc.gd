extends CharacterBody3D

## A townsfolk with a daily routine: sleeps at home, works during the day,
## strolls the evening market, and pauses to pray during adhan windows.

const WALK_SPEED := 1.7
const GRAVITY := 9.8

var home_pos := Vector3.ZERO
var work_pos := Vector3.ZERO
var market_pos := Vector3.ZERO

var _bob_time := 0.0

@onready var mesh: MeshInstance3D = $Mesh


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var target := _current_target()
	var to_target := target - global_position
	to_target.y = 0.0
	if to_target.length() > 0.6:
		var dir := to_target.normalized()
		velocity.x = dir.x * WALK_SPEED
		velocity.z = dir.z * WALK_SPEED
		mesh.rotation.y = lerp_angle(mesh.rotation.y, atan2(dir.x, dir.z), 0.15)
		_bob_time += delta * 9.0
		mesh.position.y = 0.85 + absf(sin(_bob_time)) * 0.06
	else:
		velocity.x = move_toward(velocity.x, 0.0, WALK_SPEED)
		velocity.z = move_toward(velocity.z, 0.0, WALK_SPEED)
		mesh.position.y = 0.85
	move_and_slide()


func _current_target() -> Vector3:
	if PrayerClock.prayer_window_open() != "":
		return global_position
	var t: float = PrayerClock.time_hours
	if t < 5.5 or t >= 21.0:
		return home_pos
	if t >= 17.0:
		return market_pos
	return work_pos
