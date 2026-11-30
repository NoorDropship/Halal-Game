extends Node

## Adaptive quality: samples the framerate after a short warm-up and steps
## the 3D render scale down until the game runs smoothly on this device.
## Pressing Q in game cycles tiers manually and disables auto mode.

signal quality_changed(tier_name: String, auto: bool)

const TIERS := [
	{"name": "High", "scale": 1.0, "drop_below": 30.0},
	{"name": "Medium", "scale": 0.7, "drop_below": 18.0},
	{"name": "Low", "scale": 0.5, "drop_below": 10.0},
	{"name": "Potato", "scale": 0.35, "drop_below": 0.0},
]
const CHECK_INTERVAL := 2.0
const WARMUP_SECONDS := 8.0

var current_tier: int = 0
var auto_mode: bool = true

var _timer: float = 0.0
var _warmup: float = WARMUP_SECONDS


func _process(delta: float) -> void:
	if _warmup > 0.0:
		_warmup -= delta
		return
	_timer += delta
	if _timer >= CHECK_INTERVAL:
		_timer = 0.0
		if auto_mode:
			_auto_adjust()


func _auto_adjust() -> void:
	var fps := Engine.get_frames_per_second()
	while current_tier < TIERS.size() - 1 and fps < TIERS[current_tier]["drop_below"]:
		_apply_tier(current_tier + 1)


## Q key: step down manually; wrapping past the last tier returns to auto High.
func cycle_tier() -> void:
	if current_tier >= TIERS.size() - 1:
		auto_mode = true
		_apply_tier(0)
	else:
		auto_mode = false
		_apply_tier(current_tier + 1)


func tier_name() -> String:
	return TIERS[current_tier]["name"]


func _apply_tier(tier: int) -> void:
	current_tier = clampi(tier, 0, TIERS.size() - 1)
	get_viewport().scaling_3d_scale = TIERS[current_tier]["scale"]
	quality_changed.emit(TIERS[current_tier]["name"], auto_mode)
