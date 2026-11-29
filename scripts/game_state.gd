extends Node

## Core progression singleton: Barakah Meter, Noor, and the Hajj fund.
## The Intention System lives here too: secret good deeds count double.

signal barakah_changed(value: int, delta: int, reason: String)
signal noor_changed(value: int)
signal hajj_fund_changed(value: int, target: int)
signal deed_recorded(deed_id: String, secret: bool, points: int)

const HAJJ_TARGET := 5000
const SECRET_MULTIPLIER := 2
const SAVE_PATH := "user://barakah_save.cfg"

var barakah: int = 0
var noor: int = 0
var hajj_fund: int = 0
var prayers_on_time_streak: int = 0
var deeds: Array = []


func _ready() -> void:
	_load()


func add_barakah(amount: int, reason: String, secret: bool = false) -> void:
	if amount > 0 and secret:
		amount *= SECRET_MULTIPLIER
	barakah = maxi(0, barakah + amount)
	deeds.append({"reason": reason, "points": amount, "secret": secret})
	barakah_changed.emit(barakah, amount, reason)
	deed_recorded.emit(reason, secret, amount)
	_save()


func add_hajj_fund(coins: int) -> void:
	hajj_fund = maxi(0, hajj_fund + coins)
	hajj_fund_changed.emit(hajj_fund, HAJJ_TARGET)
	_save()


## on_time should come from PrayerClock.prayer_window_open() != ""
func record_prayer(on_time: bool) -> void:
	if on_time:
		prayers_on_time_streak += 1
		noor = mini(100, noor + 10)
		add_barakah(5, "Prayed %s on time" % PrayerClock.prayer_window_open(), false)
	else:
		prayers_on_time_streak = 0
		noor = maxi(0, noor - 5)
	noor_changed.emit(noor)
	_save()


func hajj_progress() -> float:
	return clampf(float(hajj_fund) / float(HAJJ_TARGET), 0.0, 1.0)


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "barakah", barakah)
	cfg.set_value("player", "noor", noor)
	cfg.set_value("player", "hajj_fund", hajj_fund)
	cfg.set_value("player", "streak", prayers_on_time_streak)
	cfg.set_value("player", "deeds", deeds)
	cfg.save(SAVE_PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	barakah = cfg.get_value("player", "barakah", 0)
	noor = cfg.get_value("player", "noor", 0)
	hajj_fund = cfg.get_value("player", "hajj_fund", 0)
	prayers_on_time_streak = cfg.get_value("player", "streak", 0)
	deeds = cfg.get_value("player", "deeds", [])
