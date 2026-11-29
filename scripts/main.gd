extends Node3D

## Vertical slice scene: flat Old Town ground, the sun driven by PrayerClock,
## HUD, the Lost Wallet quest, and prayer participation.

const WALLET_RETURN_BARAKAH := 15
const WALLET_RETURN_REWARD := 20
const WALLET_KEEP_BARAKAH := -15
const WALLET_KEEP_COINS := 100
const INTERACT_RANGE := 2.5

@onready var sun: DirectionalLight3D = $Sun
@onready var player: CharacterBody3D = $Player
@onready var wallet: Node3D = $Wallet
@onready var hud: Label = $UI/HUD
@onready var banner: Label = $UI/Banner
@onready var prompt: Label = $UI/Prompt
@onready var choice: Label = $UI/Choice

var wallet_taken := false
var _banner_timer := 0.0


func _ready() -> void:
	PrayerClock.adhan_called.connect(_on_adhan)
	GameState.barakah_changed.connect(_on_stats_changed)
	GameState.noor_changed.connect(_on_stats_changed)
	GameState.hajj_fund_changed.connect(_on_stats_changed)
	_update_hud()


func _on_stats_changed(_a: int = 0, _b: int = 0, _c: String = "") -> void:
	_update_hud()


func _on_adhan(prayer_name: String) -> void:
	_show_banner("Adhan: %s — press P to join the prayer" % prayer_name)


func _show_banner(text: String) -> void:
	banner.text = text
	_banner_timer = 6.0


func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner.text = ""
	_update_sun()
	_update_wallet_prompt()
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if choice.visible:
		if event.keycode == KEY_1:
			_resolve_wallet(true)
		elif event.keycode == KEY_2:
			_resolve_wallet(false)
	elif event.keycode == KEY_P:
		var open_prayer := PrayerClock.prayer_window_open()
		if open_prayer != "":
			GameState.record_prayer(true)
			_show_banner("You prayed %s. Calm fills your heart." % open_prayer)
		else:
			GameState.record_prayer(false)
			_show_banner("You prayed, though not in its time.")


func _update_sun() -> void:
	var day := PrayerClock.daylight()
	sun.rotation_degrees = Vector3(lerpf(170.0, 10.0, day), -30.0, 0.0)
	sun.light_energy = clampf(sin(day * PI) * 1.3, 0.05, 1.3)


func _update_wallet_prompt() -> void:
	if wallet_taken or choice.visible:
		prompt.text = ""
		return
	if player.global_position.distance_to(wallet.global_position) < INTERACT_RANGE:
		prompt.text = "A lost wallet lies here — press E to pick it up"
		if Input.is_key_pressed(KEY_E):
			wallet_taken = true
			choice.visible = true
			prompt.text = ""
	else:
		prompt.text = ""


func _resolve_wallet(returned: bool) -> void:
	choice.visible = false
	wallet.visible = false
	if returned:
		GameState.add_barakah(WALLET_RETURN_BARAKAH, "Returned a lost wallet", false)
		GameState.add_hajj_fund(WALLET_RETURN_REWARD)
		_show_banner("\"Barakallah — may Allah reward you,\" the owner smiles.")
	else:
		GameState.add_barakah(WALLET_KEEP_BARAKAH, "Kept what is not yours", false)
		GameState.add_hajj_fund(WALLET_KEEP_COINS)
		_show_banner("No one saw. But you know.")


func _update_hud() -> void:
	var window_text := ""
	var open_prayer := PrayerClock.prayer_window_open()
	if open_prayer != "":
		window_text = "   [prayer time: %s]" % open_prayer
	hud.text = "Barakah: %d   Noor: %d%%   Hajj fund: %d / %d   FPS: %d\nTime: %s%s" % [
		GameState.barakah,
		GameState.noor,
		GameState.hajj_fund,
		GameState.HAJJ_TARGET,
		Engine.get_frames_per_second(),
		PrayerClock.clock_text(),
		window_text,
	]
