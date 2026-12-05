extends Node3D
## Przebieg gry: ekran tytułowy -> walka -> śmierć / zwycięstwo -> powtórka.

enum GameState { TITLE, FIGHT, DEAD, WON }

## Zachowane między restartami sceny.
static var skip_title: bool = false
static var attempts: int = 1

@onready var player: Player = $Player
@onready var boss: Boss = $Boss
@onready var cam: CameraRig = $CameraRig
@onready var fx = $FX
@onready var hud = $HUD/HUDRoot
@onready var touch = $HUD/TouchControls

var state: GameState = GameState.TITLE
var state_time: float = 0.0
var fight_time: float = 0.0
var touch_mode: bool = false
var _hitstop_active: bool = false


func _ready() -> void:
	Engine.time_scale = 1.0
	touch_mode = DisplayServer.is_touchscreen_available()

	player.lock_target = boss
	player.camera_rig = cam
	boss.target = player
	boss.fx = fx
	cam.target = player
	cam.lock_target = boss
	hud.camera = cam.cam
	hud.lock_node = boss

	player.hp_changed.connect(hud.set_player_hp)
	player.stamina_changed.connect(hud.set_stamina)
	player.flasks_changed.connect(_on_flasks_changed)
	player.hit_landed.connect(_on_player_hit_landed)
	player.got_hurt.connect(_on_player_hurt)
	player.died.connect(_on_player_died)
	boss.hp_changed.connect(hud.set_boss_hp)
	boss.impact.connect(_on_boss_impact)
	boss.phase_changed.connect(_on_boss_phase)
	boss.staggered.connect(func(): cam.add_shake(0.4))
	boss.died.connect(_on_boss_died)
	touch.camera_drag.connect(func(rel: Vector2): cam.rotate_view(rel, cam.touch_sensitivity))
	touch.lock_pressed.connect(_toggle_lock)

	hud.set_player_hp(player.max_hp, player.max_hp)
	hud.set_stamina(player.max_stamina, player.max_stamina)
	hud.set_flasks(player.flasks_max)
	hud.set_boss(boss.display_name, boss.max_hp, boss.max_hp)
	touch.heal_count = player.flasks_max
	fx.warmup(boss.global_position)

	if skip_title:
		_start_fight()
	else:
		_enter_title()


func _enter_title() -> void:
	state = GameState.TITLE
	state_time = 0.0
	cam.mode = "orbit"
	touch.visible = false
	hud.show_title(true, touch_mode)


func _start_fight() -> void:
	state = GameState.FIGHT
	state_time = 0.0
	fight_time = 0.0
	hud.show_title(false, touch_mode)
	hud.show_bars = true
	cam.start_follow()
	touch.visible = touch_mode
	player.input_enabled = true
	boss.awaken()
	Sfx.play_music()
	get_tree().create_timer(1.0).timeout.connect(func(): hud.show_boss = true)
	if not touch_mode and not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	state_time += delta
	if state == GameState.FIGHT:
		fight_time += delta
	hud.lock_visible = state == GameState.FIGHT and cam.locked
	touch.locked = cam.locked


func _unhandled_input(event: InputEvent) -> void:
	var tap := false
	if event is InputEventScreenTouch and event.pressed:
		tap = true
	elif event is InputEventMouseButton and event.pressed:
		tap = true
	elif event is InputEventKey and event.pressed and not event.echo:
		tap = event.keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]

	match state:
		GameState.TITLE:
			if tap and state_time > 0.4:
				_start_fight()
		GameState.DEAD, GameState.WON:
			if tap and state_time > 2.8:
				_restart()
		GameState.FIGHT:
			if event.is_action_pressed("lock_on"):
				_toggle_lock()
			if event is InputEventMouseMotion and not touch_mode:
				if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
					cam.rotate_view(event.relative, cam.mouse_sensitivity)
			if event is InputEventMouseButton and event.pressed and not touch_mode and OS.has_feature("web"):
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _toggle_lock() -> void:
	cam.toggle_lock()


func _restart() -> void:
	skip_title = true
	attempts += 1
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- zdarzenia

func _on_flasks_changed(n: int) -> void:
	hud.set_flasks(n)
	touch.heal_count = n
	fx.heal(player.global_position)


func _on_player_hit_landed(pos: Vector3, _damage: float, heavy: bool) -> void:
	fx.sparks(pos, heavy)
	cam.add_shake(0.25 if heavy else 0.12)
	_hitstop(0.07 if heavy else 0.045)


func _on_player_hurt(_damage: float, heavy: bool) -> void:
	cam.add_shake(0.5 if heavy else 0.3)
	_hitstop(0.06)


func _on_boss_impact(pos: Vector3, strength: float) -> void:
	fx.dust(pos, strength)
	var d := player.global_position.distance_to(pos)
	cam.add_shake(strength * clampf(1.2 - d / 18.0, 0.25, 1.0))


func _on_boss_phase(_phase: int) -> void:
	cam.add_shake(1.0)


func _on_player_died() -> void:
	state = GameState.DEAD
	state_time = 0.0
	touch.visible = false
	hud.show_boss = false
	Sfx.fade_music(-30.0, 2.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await get_tree().create_timer(1.3).timeout
	var sub := "Dotknij ekranu, aby spróbować ponownie" if touch_mode else "Kliknij, aby spróbować ponownie"
	hud.show_message("ZGINĄŁEŚ", sub, Color(0.72, 0.05, 0.05), 2.0)


func _on_boss_died() -> void:
	state = GameState.WON
	state_time = 0.0
	player.input_enabled = false
	touch.visible = false
	hud.show_boss = false
	cam.locked = false
	Sfx.fade_music(-40.0, 2.5)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await get_tree().create_timer(1.8).timeout
	Sfx.play("victory", -2.0, 0.0)
	var t := int(fight_time)
	var info := "Czas walki: %d:%02d   •   Podejście: %d\n%s" % [t / 60, t % 60, attempts, "Dotknij ekranu, aby zagrać jeszcze raz" if touch_mode else "Kliknij, aby zagrać jeszcze raz"]
	hud.show_message("WRÓG POWALONY", info, Color(0.95, 0.78, 0.35), 2.0)


func _hitstop(duration: float) -> void:
	if _hitstop_active:
		return
	_hitstop_active = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false
