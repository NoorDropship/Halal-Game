extends Node

## City time-of-day and the five daily prayers.
## One in-game day passes in day_length_minutes of real time.
## Each prayer time fires the adhan signal; a window after it allows on-time prayer.

signal adhan_called(prayer_name: String)
signal minute_passed(time_hours: float)

const PRAYER_TIMES := {
	"Fajr": 5.1,
	"Dhuhr": 12.25,
	"Asr": 15.75,
	"Maghrib": 18.4,
	"Isha": 19.75,
}
const PRAYER_WINDOW_HOURS := 0.5

@export var day_length_minutes: float = 12.0

var time_hours: float = 8.0

var _last_prayer := ""


func _process(delta: float) -> void:
	var prev := time_hours
	time_hours = fmod(time_hours + delta * 24.0 / (day_length_minutes * 60.0), 24.0)
	if time_hours < prev:
		_last_prayer = ""
	minute_passed.emit(time_hours)
	for prayer_name in PRAYER_TIMES:
		if _crossed(prev, time_hours, PRAYER_TIMES[prayer_name]) and prayer_name != _last_prayer:
			_last_prayer = prayer_name
			adhan_called.emit(prayer_name)


func _crossed(prev: float, cur: float, target: float) -> bool:
	if cur >= prev:
		return prev < target and cur >= target
	return target >= prev or target < cur


## Returns the name of the prayer whose window is currently open, or "".
func prayer_window_open() -> String:
	var t := time_hours
	for prayer_name in PRAYER_TIMES:
		var start: float = PRAYER_TIMES[prayer_name]
		var end := fmod(start + PRAYER_WINDOW_HOURS, 24.0)
		if end > start:
			if t >= start and t < end:
				return prayer_name
		elif t >= start or t < end:
			return prayer_name
	return ""


func clock_text() -> String:
	var h := int(time_hours)
	var m := int(fmod(time_hours, 1.0) * 60.0)
	return "%02d:%02d" % [h, m]


## 0.0 at night, 1.0 at solar noon. Useful for sun position and golden-hour visuals.
func daylight() -> float:
	return clampf((time_hours - 6.0) / 12.0, 0.0, 1.0)
