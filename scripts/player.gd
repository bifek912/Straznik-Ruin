class_name Player
extends CharacterBody3D
## Rycerz gracza: ruch, rolka z nietykalnością, combo mieczem, mocny atak, leczenie.

signal hp_changed(value: float, max_value: float)
signal stamina_changed(value: float, max_value: float)
signal flasks_changed(count: int)
signal hit_landed(pos: Vector3, damage: float, heavy: bool)
signal got_hurt(damage: float, heavy: bool)
signal died

enum State { FREE, ATTACK, ROLL, HEAL, HURT, DEAD }

@export_group("Statystyki")
@export var max_hp: float = 100.0
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 42.0
@export var stamina_regen_delay: float = 0.55

@export_group("Ruch")
@export var move_speed: float = 4.8
@export var locked_move_speed: float = 4.0
@export var turn_rate: float = 14.0
@export var gravity: float = 24.0
@export var arena_radius: float = 18.5

@export_group("Unik (rolka)")
@export var roll_cost: float = 20.0
@export var roll_duration: float = 0.6
@export var roll_distance: float = 4.8
@export var roll_iframes_start: float = 0.03
@export var roll_iframes_end: float = 0.43

@export_group("Leczenie")
@export var flasks_max: int = 4
@export var flask_heal: float = 45.0
@export var heal_duration: float = 1.15

## Combo lekkich ataków (3 ciosy). reach = zasięg w metrach, arc = połowa kąta trafienia.
var light_attacks: Array[Dictionary] = [
	{"anim": "slash_r", "windup": 0.16, "active": 0.14, "recover": 0.36, "damage": 32.0, "poise": 22.0, "stamina": 16.0, "lunge": 1.8, "reach": 2.7, "arc": 75.0},
	{"anim": "slash_l", "windup": 0.13, "active": 0.14, "recover": 0.38, "damage": 32.0, "poise": 22.0, "stamina": 16.0, "lunge": 1.6, "reach": 2.7, "arc": 75.0},
	{"anim": "overhead", "windup": 0.26, "active": 0.15, "recover": 0.5, "damage": 50.0, "poise": 35.0, "stamina": 22.0, "lunge": 2.4, "reach": 2.9, "arc": 55.0},
]
var heavy_attack: Dictionary = {"anim": "heavy", "windup": 0.5, "active": 0.16, "recover": 0.55, "damage": 88.0, "poise": 70.0, "stamina": 32.0, "lunge": 2.8, "reach": 3.0, "arc": 55.0}

var hp: float
var stamina: float
var flasks: int
var state: State = State.FREE
var state_time: float = 0.0
var current_attack: Dictionary = {}
var combo_index: int = 0
var combo_grace: float = 0.0
var attack_hit_done: bool = false
var queued_action: String = ""
var queued_time: float = 0.0
var roll_dir: Vector3 = Vector3.FORWARD
var hurt_duration: float = 0.45
var invuln_time: float = 0.0
var regen_wait: float = 0.0
var heal_applied: bool = false
var knockback: Vector3 = Vector3.ZERO
var input_enabled: bool = false
var move_amount: float = 0.0

var lock_target = null  # boss (ustawiany przez main.gd)
var camera_rig = null   # CameraRig

@onready var model: Node3D = $Model


func _ready() -> void:
	hp = max_hp
	stamina = max_stamina
	flasks = flasks_max
	add_to_group("player")


func is_dead() -> bool:
	return state == State.DEAD


func is_invulnerable() -> bool:
	if invuln_time > 0.0:
		return true
	return state == State.ROLL and state_time >= roll_iframes_start and state_time <= roll_iframes_end


func _physics_process(delta: float) -> void:
	state_time += delta
	invuln_time = maxf(0.0, invuln_time - delta)
	combo_grace = maxf(0.0, combo_grace - delta)
	_read_input(delta)

	match state:
		State.FREE:
			_update_free(delta)
		State.ATTACK:
			_update_attack(delta)
		State.ROLL:
			_update_roll(delta)
		State.HEAL:
			_update_heal(delta)
		State.HURT:
			_update_hurt(delta)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)

	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= gravity * delta
	move_and_slide()
	_clamp_to_arena()
	_update_stamina(delta)
	if model and model.has_method("animate"):
		model.animate(self, delta)


# ---------------------------------------------------------------- wejście

func _read_input(delta: float) -> void:
	queued_time -= delta
	if queued_time <= 0.0:
		queued_action = ""
	if not input_enabled or state == State.DEAD:
		return
	for action in ["attack", "heavy", "roll", "heal"]:
		if Input.is_action_just_pressed(action):
			queued_action = action
			queued_time = 0.4


func get_move_input() -> Vector3:
	if not input_enabled:
		return Vector3.ZERO
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw: float = 0.0
	if camera_rig:
		yaw = camera_rig.yaw
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var dir := right * v.x + forward * (-v.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	return dir


func _try_consume_queue() -> bool:
	if queued_action == "":
		return false
	var action := queued_action
	match action:
		"attack":
			if stamina <= 0.0:
				return false
			var idx := 0
			if combo_grace > 0.0 or (state == State.ATTACK and current_attack.get("anim", "") != "heavy"):
				idx = (combo_index + 1) % light_attacks.size()
			if state == State.ROLL:
				idx = 0
			_start_attack(light_attacks[idx], idx)
		"heavy":
			if stamina <= 0.0:
				return false
			_start_attack(heavy_attack, -1)
		"roll":
			if stamina <= 0.0:
				return false
			_start_roll()
		"heal":
			if flasks <= 0:
				queued_action = ""
				return false
			_start_heal()
	queued_action = ""
	return true


# ---------------------------------------------------------------- stany

func _set_state(s: State) -> void:
	state = s
	state_time = 0.0


func _update_free(delta: float) -> void:
	if _try_consume_queue():
		return
	var dir := get_move_input()
	var locked := _lock_active()
	var spd := locked_move_speed if locked else move_speed
	var target_vel := dir * spd
	var accel := 22.0
	velocity.x = move_toward(velocity.x, target_vel.x, accel * delta * spd)
	velocity.z = move_toward(velocity.z, target_vel.z, accel * delta * spd)
	move_amount = Vector2(velocity.x, velocity.z).length() / move_speed
	if locked:
		_face(lock_target.global_position - global_position, turn_rate, delta)
	elif dir.length() > 0.1:
		_face(dir, turn_rate, delta)


func _start_attack(a: Dictionary, idx: int) -> void:
	current_attack = a
	if idx >= 0:
		combo_index = idx
	_set_state(State.ATTACK)
	attack_hit_done = false
	_spend(a["stamina"])
	# od razu ustaw się w stronę celu / wychylenia gałki
	var dir := get_move_input()
	if _lock_active():
		_face(lock_target.global_position - global_position, 60.0, 1.0)
	elif dir.length() > 0.2:
		_face(dir, 60.0, 1.0)
	elif lock_target and is_instance_valid(lock_target) and lock_target.has_method("is_alive") and lock_target.is_alive():
		# lekka pomoc w celowaniu nawet bez namierzania
		var to: Vector3 = lock_target.global_position - global_position
		to.y = 0.0
		if to.length() < 6.0 and _forward().angle_to(to.normalized()) < deg_to_rad(70.0):
			_face(to, 60.0, 1.0)


func _update_attack(delta: float) -> void:
	var a := current_attack
	var windup: float = a["windup"]
	var active_end: float = windup + float(a["active"])
	var total: float = active_end + float(a["recover"])
	var t := state_time
	move_amount = 0.0

	if t < windup:
		if _lock_active():
			_face(lock_target.global_position - global_position, 10.0, delta)
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
	elif t < active_end + 0.05:
		var lunge: float = a["lunge"]
		var close := false
		if lock_target and is_instance_valid(lock_target) and lock_target.has_method("is_alive") and lock_target.is_alive():
			var to: Vector3 = lock_target.global_position - global_position
			to.y = 0.0
			close = to.length() - float(lock_target.get("hit_radius")) < 1.4
		var v := Vector3.ZERO if close else _forward() * (lunge / (float(a["active"]) + 0.05))
		velocity.x = v.x
		velocity.z = v.z
		if t >= windup and not attack_hit_done:
			_check_hit(a)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
		# po części odpoczynku można łączyć ciosy albo zrobić unik
		if t >= active_end + float(a["recover"]) * 0.3:
			if _try_consume_queue():
				return

	if t >= total:
		combo_grace = 0.3 if a["anim"] != "heavy" else 0.0
		_set_state(State.FREE)


func _check_hit(a: Dictionary) -> void:
	var enemies: Array = get_tree().get_nodes_in_group("enemies")
	for e in enemies:
		if not e.has_method("is_alive") or not e.is_alive():
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var dist: float = to.length() - float(e.get("hit_radius"))
		if dist > float(a["reach"]):
			continue
		var ang := rad_to_deg(_forward().angle_to(to.normalized())) if to.length() > 0.01 else 0.0
		if ang > float(a["arc"]) and dist > 0.4:
			continue
		attack_hit_done = true
		var hit_pos: Vector3 = e.global_position + Vector3(0, 1.6, 0) - to.normalized() * float(e.get("hit_radius"))
		e.take_hit(float(a["damage"]), float(a["poise"]), global_position)
		hit_landed.emit(hit_pos, float(a["damage"]), a["anim"] == "heavy" or a["anim"] == "overhead")
		return


func _start_roll() -> void:
	_spend(roll_cost)
	var dir := get_move_input()
	if dir.length() < 0.2:
		dir = -_forward()
	roll_dir = dir.normalized()
	_face(roll_dir, 60.0, 1.0)
	_set_state(State.ROLL)
	Sfx.play("roll", -4.0)


func _update_roll(_delta: float) -> void:
	var t := clampf(state_time / roll_duration, 0.0, 1.0)
	var spd := 2.0 * roll_distance / roll_duration * (1.0 - t) * 0.92 + 0.6
	velocity.x = roll_dir.x * spd
	velocity.z = roll_dir.z * spd
	move_amount = 0.0
	if state_time >= roll_duration - 0.12:
		if _try_consume_queue():
			return
	if state_time >= roll_duration:
		_set_state(State.FREE)


func _start_heal() -> void:
	flasks -= 1
	flasks_changed.emit(flasks)
	heal_applied = false
	_set_state(State.HEAL)


func _update_heal(delta: float) -> void:
	var dir := get_move_input()
	velocity.x = move_toward(velocity.x, dir.x * 1.3, 20.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * 1.3, 20.0 * delta)
	move_amount = Vector2(velocity.x, velocity.z).length() / move_speed
	if _lock_active():
		_face(lock_target.global_position - global_position, 8.0, delta)
	if not heal_applied and state_time >= heal_duration * 0.55:
		heal_applied = true
		hp = minf(max_hp, hp + flask_heal)
		hp_changed.emit(hp, max_hp)
		Sfx.play("heal", -2.0)
	if state_time >= heal_duration:
		_set_state(State.FREE)


func _update_hurt(delta: float) -> void:
	knockback = knockback.move_toward(Vector3.ZERO, 18.0 * delta)
	velocity.x = knockback.x
	velocity.z = knockback.z
	move_amount = 0.0
	if state_time >= hurt_duration:
		_set_state(State.FREE)


# ---------------------------------------------------------------- obrażenia

## Zwraca true, jeśli cios trafił (false = nietykalność w trakcie rolki).
func take_hit(damage: float, from_pos: Vector3, knock: float = 6.0, heavy: bool = false) -> bool:
	if state == State.DEAD or is_invulnerable():
		return false
	hp = maxf(0.0, hp - damage)
	hp_changed.emit(hp, max_hp)
	invuln_time = 0.5
	var away := global_position - from_pos
	away.y = 0.0
	if away.length() < 0.01:
		away = -_forward()
	away = away.normalized()
	knockback = away * knock * (1.4 if heavy else 1.0)
	queued_action = ""
	got_hurt.emit(damage, heavy)
	if hp <= 0.0:
		_die()
		return true
	_face(-away, 60.0, 1.0)
	hurt_duration = 0.8 if heavy else 0.42
	_set_state(State.HURT)
	Sfx.play("hurt", 0.0)
	return true


## Odepchnięcie bez obrażeń (np. ryk bossa).
func push(force: Vector3) -> void:
	if state == State.DEAD:
		return
	knockback = force
	hurt_duration = 0.55
	_set_state(State.HURT)


func _die() -> void:
	_set_state(State.DEAD)
	velocity = Vector3(knockback.x, 0.0, knockback.z) * 0.6
	input_enabled = false
	Sfx.play("death", 0.0)
	died.emit()


# ---------------------------------------------------------------- pomocnicze

func _lock_active() -> bool:
	if camera_rig == null or not camera_rig.locked:
		return false
	return lock_target != null and is_instance_valid(lock_target) and lock_target.has_method("is_alive") and lock_target.is_alive()


func _forward() -> Vector3:
	var f := -global_basis.z
	f.y = 0.0
	return f.normalized()


func _face(dir: Vector3, rate: float, delta: float) -> void:
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(1.0 - exp(-rate * delta), 0.0, 1.0))


func _spend(cost: float) -> void:
	stamina = maxf(0.0, stamina - cost)
	regen_wait = stamina_regen_delay
	stamina_changed.emit(stamina, max_stamina)


func _update_stamina(delta: float) -> void:
	if state == State.ATTACK or state == State.ROLL or state == State.DEAD:
		return
	if regen_wait > 0.0:
		regen_wait -= delta
		return
	if stamina < max_stamina:
		var rate := stamina_regen * (0.5 if state == State.HEAL else 1.0)
		stamina = minf(max_stamina, stamina + rate * delta)
		stamina_changed.emit(stamina, max_stamina)


func _clamp_to_arena() -> void:
	var flat := Vector2(global_position.x, global_position.z)
	if flat.length() > arena_radius:
		flat = flat.normalized() * arena_radius
		global_position.x = flat.x
		global_position.z = flat.y
