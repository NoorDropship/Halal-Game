extends Node3D

## Vertical slice scene: flat Old Town ground, the sun driven by PrayerClock,
## HUD, the Lost Wallet quest, prayer participation, and the game-over state.

const WALLET_RETURN_BARAKAH := 15
const WALLET_RETURN_REWARD := 20
const WALLET_KEEP_BARAKAH := -15
const WALLET_KEEP_COINS := 100
const WALLET_KEEP_BAD_DEEDS := 30
const INTERACT_RANGE := 2.5

@onready var sun: DirectionalLight3D = $Sun
@onready var player: CharacterBody3D = $Player
@onready var wallet: Node3D = $Wallet
@onready var hud: Label = $UI/HUD
@onready var banner: Label = $UI/Banner
@onready var prompt: Label = $UI/Prompt
@onready var choice: Label = $UI/Choice
@onready var game_over_label: Label = $UI/GameOver
@onready var quality_label: Label = $UI/QualityLabel

var wallet_taken := false
var _banner_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	PrayerClock.adhan_called.connect(_on_adhan)
	GameState.barakah_changed.connect(_on_stats_changed)
	GameState.noor_changed.connect(_on_stats_changed)
	GameState.hajj_fund_changed.connect(_on_stats_changed)
	GameState.bad_deeds_changed.connect(_on_stats_changed)
	GameState.game_over.connect(_on_game_over)
	QualityManager.quality_changed.connect(_on_quality_changed)
	_on_quality_changed(QualityManager.tier_name(), QualityManager.auto_mode)
	_update_hud()


func _on_stats_changed(_a: int = 0, _b: int = 0, _c: String = "") -> void:
	_update_hud()


func _on_quality_changed(tier_name: String, auto: bool) -> void:
	var mode := "auto" if auto else "manual"
	quality_label.text = "Quality: %s [%s]  (Q to change)" % [tier_name, mode]
	sun.shadow_enabled = tier_name == "High"


func _on_game_over() -> void:
	choice.visible = false
	prompt.text = ""
	banner.text = ""
	game_over_label.visible = true
	get_tree().paused = true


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
	if game_over_label.visible:
		if event.keycode == KEY_R:
			GameState.reset_bad_deeds()
			get_tree().paused = false
			get_tree().reload_current_scene()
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
	elif event.keycode == KEY_Q:
		QualityManager.cycle_tier()


func _update_sun() -> void:
	var day := PrayerClock.daylight()
	sun.rotation_degrees = Vector3(lerpf(170.0, 10.0, day), -30.0, 0.0)
	sun.light_energy = clampf(sin(day * PI) * 1.1, 0.15, 1.1)
	var edge := clampf(absf(day - 0.5) * 2.0, 0.0, 1.0)
	sun.light_color = Color(1.0, 1.0, 1.0).lerp(Color(1.0, 0.72, 0.45), edge)


func _update_wallet_prompt() -> void:
	if wallet_taken or choice.visible or game_over_label.visible:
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
		GameState.add_bad_deeds(WALLET_KEEP_BAD_DEEDS, "Kept what is not yours")
		_show_banner("No one saw. But you know.")


func _update_hud() -> void:
	var window_text := ""
	var open_prayer := PrayerClock.prayer_window_open()
	if open_prayer != "":
		window_text = "   [prayer time: %s]" % open_prayer
	hud.text = "Barakah: %d   Noor: %d%%   Bad deeds: %d / %d   FPS: %d\nTime: %s%s   Hajj fund: %d / %d" % [
		GameState.barakah,
		GameState.noor,
		GameState.bad_deeds,
		GameState.BAD_DEED_LIMIT,
		Engine.get_frames_per_second(),
		PrayerClock.clock_text(),
		window_text,
		GameState.hajj_fund,
		GameState.HAJJ_TARGET,
	]
