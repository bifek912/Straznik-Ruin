class_name Boss
extends CharacterBody3D
## Boss: wybiera ataki z BossAttacks.LIST, ma dwie fazy, poise (przewrócenie) i skok.

signal hp_changed(value: float, max_value: float)
signal phase_changed(phase: int)
signal impact(pos: Vector3, strength: float)
signal staggered
signal died

enum State { DORMANT, AWAKEN, IDLE, CHASE, ATTACK, STAGGER, ROAR, DEAD }

@export var display_name: String = "Gorgath, Strażnik Ruin"
@export var max_hp: float = 2400.0
@export var walk_speed: float = 2.4
@export var turn_speed_deg: float = 150.0
## Ile "naporu" musi przyjąć, zanim padnie na kolano (okno na mocne ciosy).
@export var poise_max: float = 260.0
@export_range(0.0, 1.0) var phase2_threshold: float = 0.5
@export var phase2_speed: float = 1.12
@export var phase2_damage: float = 1.15
@export var hit_radius: float = 1.3
@export var arena_radius: float = 17.5
@export var damage_multiplier: float = 1.0
@export var stagger_duration: float = 2.3

var hp: float
var state: State = State.DORMANT
var state_time: float = 0.0
var phase: int = 1
var poise: float
var poise_wait: float = 0.0
var target = null   # Player
var fx = null       # FX (spawner efektów)

var attack_name: String = ""
var attack: Dictionary = {}
var attack_t: float = 0.0
var last_attack: String = ""
var hits_done: Array = []
var impact_done: bool = false
var shockwave_done: bool = false
var swing_sfx_done: bool = false
var cooldowns: Dictionary = {}
var gap: float = 1.0
var think_timer: float = 0.0
var pending_roar: bool = false
var roar_pushed: bool = false

var jump_from: Vector3 = Vector3.ZERO
var jump_to: Vector3 = Vector3.ZERO
var jump_started: bool = false
var airborne: bool = false

@onready var model: Node3D = $Model
@onready var collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	hp = max_hp
	poise = poise_max
	add_to_group("enemies")


func is_alive() -> bool:
	return state != State.DEAD


func is_fighting() -> bool:
	return state != State.DORMANT and state != State.DEAD


func awaken() -> void:
	if state != State.DORMANT:
		return
	_set_state(State.AWAKEN)


func _set_state(s: State) -> void:
	state = s
	state_time = 0.0


func _speed_mul() -> float:
	return phase2_speed if phase >= 2 else 1.0


func _target_alive() -> bool:
	return target != null and is_instance_valid(target) and not target.is_dead()


# ---------------------------------------------------------------- pętla

func _physics_process(delta: float) -> void:
	state_time += delta
	for k in cooldowns.keys():
		cooldowns[k] = float(cooldowns[k]) - delta
	if poise_wait > 0.0:
		poise_wait -= delta
	elif poise < poise_max:
		poise = minf(poise_max, poise + 30.0 * delta)

	velocity.x = 0.0
	velocity.z = 0.0
	match state:
		State.DORMANT:
			pass
		State.AWAKEN:
			if state_time > 0.9 and not roar_pushed:
				roar_pushed = true
				Sfx.play("roar", 2.0)
				impact.emit(global_position, 0.7)
			if state_time >= 2.6:
				_enter_idle(0.3)
		State.IDLE:
			_update_idle(delta)
		State.CHASE:
			_update_chase(delta)
		State.ATTACK:
			_update_attack(delta)
		State.STAGGER:
			if state_time >= stagger_duration:
				_enter_idle(0.15)
		State.ROAR:
			_update_roar()
		State.DEAD:
			pass

	if not airborne:
		velocity.y = 0.0
		move_and_slide()
		global_position.y = 0.0
		_clamp_to_arena()
	if model and model.has_method("animate"):
		model.animate(self, delta)


func _update_idle(delta: float) -> void:
	if not _target_alive():
		return
	var to := _flat_to_target()
	_turn_toward(to, turn_speed_deg * 0.8, delta)
	if to.length() > 4.5:
		var v := to.normalized() * walk_speed * 0.6 * _speed_mul()
		velocity.x = v.x
		velocity.z = v.z
	gap -= delta
	if gap <= 0.0:
		var n := _choose_attack()
		if n != "":
			_start_attack(n)
		else:
			_set_state(State.CHASE)


func _update_chase(delta: float) -> void:
	if not _target_alive():
		_enter_idle(1.0)
		return
	var to := _flat_to_target()
	_turn_toward(to, turn_speed_deg, delta)
	if to.length() > 3.0:
		var v := _forward() * walk_speed * _speed_mul()
		velocity.x = v.x
		velocity.z = v.z
	think_timer -= delta
	if think_timer <= 0.0:
		think_timer = 0.25
		var n := _choose_attack()
		if n != "":
			_start_attack(n)


func _enter_idle(g: float) -> void:
	_set_state(State.IDLE)
	gap = g
	if pending_roar:
		pending_roar = false
		_start_roar()


func _choose_attack() -> String:
	var to := _flat_to_target()
	var d := to.length()
	var ang := rad_to_deg(_forward().angle_to(to.normalized())) if d > 0.01 else 0.0
	var options: Array = []
	var total := 0.0
	for n in BossAttacks.LIST:
		var a: Dictionary = BossAttacks.LIST[n]
		if a.get("followup_only", false):
			continue
		if int(a.get("phase", 1)) > phase:
			continue
		if d < float(a.get("min_range", 0.0)) or d > float(a.get("max_range", 99.0)):
			continue
		if float(cooldowns.get(n, 0.0)) > 0.0:
			continue
		var w: float = a.get("weight", 1.0)
		if n == "stomp":
			w *= 4.0 if ang > 100.0 else (0.3 if ang < 60.0 else 1.0)
		if n == last_attack:
			w *= 0.45
		options.append([n, w])
		total += w
	if options.is_empty():
		return ""
	var r := randf() * total
	for o in options:
		r -= float(o[1])
		if r <= 0.0:
			return o[0]
	return options[-1][0]


func _start_attack(n: String) -> void:
	attack_name = n
	attack = BossAttacks.LIST[n]
	attack_t = 0.0
	_set_state(State.ATTACK)
	hits_done.clear()
	for _h in attack.get("hits", []):
		hits_done.append(false)
	impact_done = false
	shockwave_done = false
	swing_sfx_done = false
	jump_started = false
	cooldowns[n] = attack.get("cooldown", 0.0)
	last_attack = n
	if n == "charge" or n == "jump":
		Sfx.play("growl", -2.0, 0.1)


func _update_attack(delta: float) -> void:
	attack_t += delta * _speed_mul()
	var a := attack
	var w: float = a["windup"]
	var act_end: float = w + float(a["active"])
	var total: float = act_end + float(a["recover"])
	var to := _flat_to_target()

	if attack_t < w * float(a.get("track", 0.8)) and _target_alive():
		_turn_toward(to, turn_speed_deg * 1.1, delta)

	# krok w przód przy ciosach
	var step: float = a.get("step", 0.0)
	if step > 0.0 and attack_t > w * 0.6 and attack_t < act_end and to.length() > 3.2:
		var v := _forward() * step * _speed_mul()
		velocity.x = v.x
		velocity.z = v.z

	# szarża
	var dash: float = a.get("dash", 0.0)
	if dash > 0.0 and attack_t >= w and attack_t < act_end:
		if _target_alive():
			_turn_toward(to, float(a.get("homing", 30.0)), delta)
		var v := _forward() * dash
		velocity.x = v.x
		velocity.z = v.z
		var next_pos := Vector2(global_position.x, global_position.z) + Vector2(v.x, v.z) * delta * 6.0
		if next_pos.length() > arena_radius - 0.5:
			attack_t = act_end  # dobiegł do ściany areny
			impact.emit(global_position + _forward() * 1.5, 0.6)

	if a.get("jump", false):
		_update_jump(w, act_end)

	if not swing_sfx_done and attack_t >= w - 0.05 and not a.get("jump", false):
		swing_sfx_done = true
		Sfx.play("whoosh", 0.0, 0.08)

	# strefy obrażeń
	var hits: Array = a.get("hits", [])
	for i in hits.size():
		if hits_done[i]:
			continue
		var h: Dictionary = hits[i]
		if attack_t >= float(h["t0"]) and attack_t <= float(h["t1"]):
			if _hit_check(h):
				hits_done[i] = true

	if a.has("impact_at") and not impact_done and attack_t >= float(a["impact_at"]):
		impact_done = true
		impact.emit(_impact_pos(a), float(a.get("impact_strength", 1.0)))
		Sfx.play("slam", 2.0, 0.08)

	if a.has("shockwave") and not shockwave_done:
		var s: Dictionary = a["shockwave"]
		if attack_t >= float(s["at"]):
			shockwave_done = true
			if phase >= int(s.get("min_phase", 1)) and fx:
				fx.spawn_shockwave(_impact_pos(a), s, target, damage_multiplier * (phase2_damage if phase >= 2 else 1.0))

	if attack_t >= total:
		_finish_attack()


func _update_jump(w: float, act_end: float) -> void:
	if attack_t < w:
		return
	if not jump_started:
		jump_started = true
		airborne = true
		jump_from = global_position
		var tp: Vector3 = target.global_position if _target_alive() else global_position
		tp.y = 0.0
		var flat := Vector2(tp.x, tp.z)
		if flat.length() > arena_radius - 1.0:
			flat = flat.normalized() * (arena_radius - 1.0)
		jump_to = Vector3(flat.x, 0.0, flat.y)
		collision.disabled = true
		if fx:
			var dur: float = (act_end - w) / _speed_mul()
			fx.spawn_indicator(jump_to, 4.2, dur)
		Sfx.play("whoosh", 2.0, 0.05)
	var p := clampf((attack_t - w) / (act_end - w), 0.0, 1.0)
	if p < 1.0:
		var e := p * p * (3.0 - 2.0 * p)
		global_position = jump_from.lerp(jump_to, e) + Vector3(0.0, 7.0 * sin(PI * p), 0.0)
		var dir := jump_to - jump_from
		dir.y = 0.0
		if dir.length() > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 0.2)
	elif airborne:
		airborne = false
		global_position = jump_to
		collision.disabled = false
		# wypchnij gracza spod bossa
		if _target_alive():
			var away: Vector3 = target.global_position - global_position
			away.y = 0.0
			if away.length() < 2.4:
				if away.length() < 0.05:
					away = Vector3.BACK
				target.global_position += away.normalized() * (2.5 - away.length())


func _finish_attack() -> void:
	if airborne:
		airborne = false
		collision.disabled = false
		global_position.y = 0.0
	if pending_roar:
		_enter_idle(0.0)
		return
	var nexts: Dictionary = attack.get("next", {})
	if _target_alive():
		for n in nexts:
			var chances: Array = nexts[n]
			if randf() < float(chances[mini(phase - 1, chances.size() - 1)]):
				_start_attack(n)
				return
	if phase >= 2:
		_enter_idle(randf_range(0.2, 0.75))
	else:
		_enter_idle(randf_range(0.6, 1.3))


func _impact_pos(a: Dictionary) -> Vector3:
	if a.get("jump", false):
		return jump_to
	var p: Vector3 = global_transform * (a.get("impact_offset", Vector3.ZERO) as Vector3)
	p.y = 0.0
	return p


func _hit_check(h: Dictionary) -> bool:
	if not _target_alive():
		return true
	var tp: Vector3 = target.global_position
	var hit := false
	var from := global_position
	match h["shape"]:
		"circle":
			var c: Vector3 = global_transform * (h["offset"] as Vector3)
			from = c
			hit = Vector2(tp.x - c.x, tp.z - c.z).length() <= float(h["radius"]) + 0.3
		"self":
			hit = _flat_to_target().length() <= float(h["radius"]) + 0.3
		"cone":
			var to := _flat_to_target()
			if to.length() <= float(h["radius"]):
				hit = to.length() < hit_radius + 0.6 or rad_to_deg(_forward().angle_to(to.normalized())) <= float(h["half_angle"])
		"contact":
			hit = _flat_to_target().length() <= float(h["radius"])
		"land":
			from = jump_to
			hit = Vector2(tp.x - jump_to.x, tp.z - jump_to.z).length() <= float(h["radius"])
	if not hit:
		return false
	var dmg: float = float(h["damage"]) * damage_multiplier * (phase2_damage if phase >= 2 else 1.0)
	return target.take_hit(dmg, from, float(h.get("knock", 6.0)), bool(h.get("heavy", false)))


# ---------------------------------------------------------------- obrażenia

func take_hit(damage: float, poise_damage: float, _from_pos: Vector3) -> void:
	if state == State.DEAD or state == State.DORMANT:
		return
	if state == State.STAGGER:
		damage *= 1.5
	hp = maxf(0.0, hp - damage)
	hp_changed.emit(hp, max_hp)
	if model and model.has_method("hit_flash"):
		model.hit_flash()
	Sfx.play("hit", 0.0, 0.12)
	if hp <= 0.0:
		_die()
		return
	if phase == 1 and hp <= max_hp * phase2_threshold:
		if airborne:
			pending_roar = true
		else:
			_start_roar()
		return
	if state != State.STAGGER and state != State.ROAR and state != State.AWAKEN:
		poise -= poise_damage
		poise_wait = 3.0
		if poise <= 0.0 and not airborne:
			poise = poise_max
			_set_state(State.STAGGER)
			staggered.emit()
			Sfx.play("growl", 0.0, 0.05)


func _start_roar() -> void:
	_set_state(State.ROAR)
	roar_pushed = false
	poise = poise_max


func _update_roar() -> void:
	if state_time >= 0.7 and not roar_pushed:
		roar_pushed = true
		phase = 2
		phase_changed.emit(phase)
		Sfx.play("roar", 3.0)
		impact.emit(global_position, 1.2)
		if _target_alive():
			var away := -_flat_to_target()
			if away.length() < 7.0:
				target.push(away.normalized() * 10.0)
	if state_time >= 2.5:
		_enter_idle(0.2)


func _die() -> void:
	_set_state(State.DEAD)
	airborne = false
	global_position.y = 0.0
	collision.disabled = true
	remove_from_group("enemies")
	Sfx.play("boss_death", 2.0)
	died.emit()


# ---------------------------------------------------------------- pomocnicze

func _flat_to_target() -> Vector3:
	if target == null:
		return -global_basis.z
	var v: Vector3 = target.global_position - global_position
	v.y = 0.0
	return v


func _forward() -> Vector3:
	var f := -global_basis.z
	f.y = 0.0
	return f.normalized()


func _turn_toward(dir: Vector3, max_deg_per_s: float, delta: float) -> void:
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	var want := atan2(-dir.x, -dir.z)
	var diff := wrapf(want - rotation.y, -PI, PI)
	var step := deg_to_rad(max_deg_per_s) * delta
	rotation.y += clampf(diff, -step, step)


func _clamp_to_arena() -> void:
	var flat := Vector2(global_position.x, global_position.z)
	if flat.length() > arena_radius:
		flat = flat.normalized() * arena_radius
		global_position.x = flat.x
		global_position.z = flat.y
