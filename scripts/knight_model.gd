extends Node3D
## Proceduralne animacje rycerza zbudowanego z prostych brył.
## Jeśli podmienisz model na własny (np. z Mixamo), zastąp ten skrypt AnimationPlayerem
## i odczytuj stan z player.state / player.state_time / player.current_attack.

@onready var body: Node3D = $Body
@onready var hips: Node3D = $Body/Hips
@onready var head: Node3D = $Body/Hips/Head
@onready var cape: Node3D = $Body/Hips/Cape
@onready var arm_r: Node3D = $Body/Hips/ArmR
@onready var wrist_r: Node3D = $Body/Hips/ArmR/WristR
@onready var arm_l: Node3D = $Body/Hips/ArmL
@onready var flask: Node3D = $Body/Hips/ArmL/Flask
@onready var glow: Node3D = $Body/Hips/ArmR/WristR/Glow
@onready var leg_l: Node3D = $Body/LegL
@onready var leg_r: Node3D = $Body/LegR

const BODY_Y := 0.55

const REST := {
	"arm_r": Vector3(0.35, -0.15, 0.1), "wrist_r": Vector3(0.95, 0.0, 0.0),
	"arm_l": Vector3(0.65, 0.35, -0.1), "hips": Vector3.ZERO, "body_y": BODY_Y,
}

## Pozy ataków: [zamach, koniec ciosu]
const ATTACK_POSES := {
	"slash_r": [
		{"arm_r": Vector3(1.45, -1.9, 0.0), "wrist_r": Vector3(0.15, 0.0, 0.0), "arm_l": Vector3(0.3, 0.6, -0.2), "hips": Vector3(0.0, -0.45, 0.0), "body_y": BODY_Y - 0.03},
		{"arm_r": Vector3(1.45, 1.3, 0.0), "wrist_r": Vector3(0.15, 0.0, 0.0), "arm_l": Vector3(0.3, 0.6, -0.2), "hips": Vector3(0.0, 0.4, 0.0), "body_y": BODY_Y - 0.05},
	],
	"slash_l": [
		{"arm_r": Vector3(1.45, 1.5, 0.0), "wrist_r": Vector3(0.15, 0.0, 0.0), "arm_l": Vector3(0.3, 0.6, -0.2), "hips": Vector3(0.0, 0.4, 0.0), "body_y": BODY_Y - 0.03},
		{"arm_r": Vector3(1.45, -1.6, 0.0), "wrist_r": Vector3(0.15, 0.0, 0.0), "arm_l": Vector3(0.3, 0.6, -0.2), "hips": Vector3(0.0, -0.4, 0.0), "body_y": BODY_Y - 0.05},
	],
	"overhead": [
		{"arm_r": Vector3(3.3, -0.2, 0.0), "wrist_r": Vector3(0.2, 0.0, 0.0), "arm_l": Vector3(0.3, 0.5, -0.2), "hips": Vector3(0.15, 0.0, 0.0), "body_y": BODY_Y},
		{"arm_r": Vector3(0.9, -0.1, 0.0), "wrist_r": Vector3(0.5, 0.0, 0.0), "arm_l": Vector3(0.3, 0.5, -0.2), "hips": Vector3(-0.25, 0.0, 0.0), "body_y": BODY_Y - 0.08},
	],
	"heavy": [
		{"arm_r": Vector3(3.6, -0.4, 0.0), "wrist_r": Vector3(0.3, 0.0, 0.0), "arm_l": Vector3(0.2, 0.7, -0.3), "hips": Vector3(0.25, -0.2, 0.0), "body_y": BODY_Y - 0.08},
		{"arm_r": Vector3(0.7, -0.1, 0.0), "wrist_r": Vector3(0.75, 0.0, 0.0), "arm_l": Vector3(0.2, 0.7, -0.3), "hips": Vector3(-0.35, 0.1, 0.0), "body_y": BODY_Y - 0.12},
	],
}

var walk_phase := 0.0
var _last_attack_anim := ""
var _swing_sfx_done := false


func animate(p, delta: float) -> void:
	var pose: Dictionary = REST.duplicate()
	var leg_swing := 0.0
	var body_rot_x := 0.0
	var direct_body_rot := false
	var rate := 30.0
	glow.visible = false
	flask.visible = false

	match p.state:
		p.State.FREE:
			var amt: float = clampf(p.move_amount, 0.0, 1.2)
			walk_phase += delta * (4.0 + 7.0 * amt)
			leg_swing = sin(walk_phase) * 0.65 * amt
			pose["body_y"] = BODY_Y + absf(sin(walk_phase)) * 0.05 * amt
			pose["hips"] = Vector3(-0.1 * amt, sin(walk_phase) * 0.08 * amt, 0.0)
			pose["arm_l"] = REST["arm_l"] + Vector3(sin(walk_phase) * 0.15 * amt, 0.0, 0.0)
			pose["arm_r"] = REST["arm_r"] + Vector3(-sin(walk_phase) * 0.2 * amt, 0.0, 0.0)
			# oddychanie
			pose["body_y"] += sin(Time.get_ticks_msec() * 0.003) * 0.01
		p.State.ATTACK:
			pose = _attack_pose(p)
			rate = 45.0
		p.State.ROLL:
			var t: float = clampf(p.state_time / p.roll_duration, 0.0, 1.0)
			var rt := clampf(t / 0.85, 0.0, 1.0)
			body_rot_x = -TAU * (rt * rt * (3.0 - 2.0 * rt))
			direct_body_rot = true
			pose["body_y"] = BODY_Y - 0.22 * sin(PI * t)
			pose["arm_r"] = Vector3(1.2, -0.2, 0.3)
			pose["wrist_r"] = Vector3(0.4, 0.0, 0.0)
			pose["arm_l"] = Vector3(1.2, 0.3, -0.3)
			leg_swing = 0.0
			rate = 40.0
		p.State.HEAL:
			flask.visible = true
			pose["arm_l"] = Vector3(2.5, 0.55, 0.2)
			pose["hips"] = Vector3(0.08, 0.0, 0.0)
		p.State.HURT:
			var k: float = clampf(1.0 - p.state_time / maxf(p.hurt_duration, 0.01), 0.0, 1.0)
			pose["hips"] = Vector3(0.45 * k, 0.0, 0.0)
			pose["arm_l"] = Vector3(0.9, 0.2, -0.4)
			pose["body_y"] = BODY_Y - 0.06 * k
		p.State.DEAD:
			var dt: float = clampf(p.state_time / 0.9, 0.0, 1.0)
			body_rot_x = 1.45 * (dt * dt)
			pose["body_y"] = lerpf(BODY_Y, 0.22, dt)
			pose["arm_r"] = Vector3(2.4, -0.4, 0.6)
			pose["arm_l"] = Vector3(2.4, 0.4, -0.6)
			pose["wrist_r"] = Vector3(0.0, 0.0, 0.0)
			leg_swing = -0.2

	var k := clampf(1.0 - exp(-rate * delta), 0.0, 1.0)
	arm_r.rotation = _lerp_rot(arm_r.rotation, pose["arm_r"], k)
	wrist_r.rotation = _lerp_rot(wrist_r.rotation, pose["wrist_r"], k)
	arm_l.rotation = _lerp_rot(arm_l.rotation, pose["arm_l"], k)
	hips.rotation = _lerp_rot(hips.rotation, pose["hips"], k)
	body.position.y = lerpf(body.position.y, pose["body_y"], k)
	if direct_body_rot:
		body.rotation.x = body_rot_x
	else:
		body.rotation.x = lerp_angle(body.rotation.x, body_rot_x, k)
	var tuck := 0.0
	if p.state == p.State.ROLL:
		tuck = 1.3 * sin(PI * clampf(p.state_time / p.roll_duration, 0.0, 1.0))
	leg_l.rotation.x = lerp_angle(leg_l.rotation.x, leg_swing + tuck, k)
	leg_r.rotation.x = lerp_angle(leg_r.rotation.x, -leg_swing + tuck, k)
	# peleryna faluje w ruchu
	var cape_target := 0.15 + clampf(p.move_amount, 0.0, 1.0) * 0.45 + (0.6 if p.state == p.State.ROLL else 0.0)
	cape.rotation.x = lerp_angle(cape.rotation.x, cape_target + sin(Time.get_ticks_msec() * 0.006) * 0.04, k * 0.5)


func _attack_pose(p) -> Dictionary:
	var a: Dictionary = p.current_attack
	var anim: String = a.get("anim", "slash_r")
	var poses: Array = ATTACK_POSES.get(anim, ATTACK_POSES["slash_r"])
	var windup: float = a["windup"]
	var active: float = a["active"]
	var recover: float = a["recover"]
	var t: float = p.state_time
	if t < windup:
		_swing_sfx_done = false
		var u := clampf(t / windup, 0.0, 1.0)
		return _mix(REST, poses[0], 1.0 - pow(1.0 - u, 2.0))
	elif t < windup + active:
		glow.visible = true
		if not _swing_sfx_done:
			_swing_sfx_done = true
			Sfx.play("swing", -3.0 if anim != "heavy" else 0.0, 0.1)
		var u := clampf((t - windup) / active, 0.0, 1.0)
		return _mix(poses[0], poses[1], u * u * (3.0 - 2.0 * u))
	else:
		var u := clampf((t - windup - active) / recover, 0.0, 1.0)
		u = clampf((u - 0.3) / 0.7, 0.0, 1.0)
		return _mix(poses[1], REST, u * u)


func _mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for key in a.keys():
		out[key] = lerp(a[key], b.get(key, a[key]), w)
	return out


func _lerp_rot(from: Vector3, to: Vector3, k: float) -> Vector3:
	return Vector3(lerp_angle(from.x, to.x, k), lerp_angle(from.y, to.y, k), lerp_angle(from.z, to.z, k))
