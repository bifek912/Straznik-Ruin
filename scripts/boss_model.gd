extends Node3D
## Proceduralne animacje bossa (olbrzym z młotem).
## Każdy atak z boss_attacks.gd ma tu swoją animację w _attack_pose().

@onready var body: Node3D = $Body
@onready var pelvis: Node3D = $Body/Pelvis
@onready var torso: Node3D = $Body/Pelvis/Torso
@onready var head: Node3D = $Body/Pelvis/Torso/Head
@onready var arm_r: Node3D = $Body/Pelvis/Torso/ArmR
@onready var wrist_r: Node3D = $Body/Pelvis/Torso/ArmR/WristR
@onready var arm_l: Node3D = $Body/Pelvis/Torso/ArmL
@onready var leg_l: Node3D = $Body/LegL
@onready var leg_r: Node3D = $Body/LegR
@onready var embers: CPUParticles3D = $Body/Pelvis/Torso/Embers
@onready var eye_light: OmniLight3D = $Body/Pelvis/Torso/Head/EyeLight

@export var eye_material: StandardMaterial3D
@export var rune_material: StandardMaterial3D

const REST := {
	"arm_r": Vector3(0.2, 0.0, 0.1), "wrist_r": Vector3(0.75, 0.0, 0.0), "arm_l": Vector3(0.15, 0.0, -0.15),
	"pelvis": Vector3.ZERO, "torso": Vector3(-0.12, 0.0, 0.0), "head": Vector3(0.1, 0.0, 0.0),
	"body_y": 0.0, "leg_l": 0.0, "leg_r": 0.0,
}
const KNEEL := {
	"arm_r": Vector3(0.35, 0.0, 0.15), "wrist_r": Vector3(0.2, 0.0, 0.0), "arm_l": Vector3(0.5, 0.0, -0.1),
	"pelvis": Vector3(-0.15, 0.0, 0.0), "torso": Vector3(-0.55, 0.0, 0.0), "head": Vector3(-0.25, 0.0, 0.0),
	"body_y": -0.95, "leg_l": 1.35, "leg_r": -0.35,
}
const ROAR := {
	"arm_r": Vector3(0.9, 0.0, 1.0), "wrist_r": Vector3(0.4, 0.0, 0.0), "arm_l": Vector3(0.9, 0.0, -1.0),
	"pelvis": Vector3.ZERO, "torso": Vector3(0.28, 0.0, 0.0), "head": Vector3(0.6, 0.0, 0.0),
	"body_y": -0.15, "leg_l": 0.25, "leg_r": -0.25,
}
const SLAM_TOP := {
	"arm_r": Vector3(3.4, -0.15, 0.0), "wrist_r": Vector3(0.3, 0.0, 0.0), "arm_l": Vector3(2.7, 0.25, 0.3),
	"pelvis": Vector3.ZERO, "torso": Vector3(0.25, 0.0, 0.0), "head": Vector3(0.2, 0.0, 0.0),
	"body_y": -0.05, "leg_l": 0.2, "leg_r": -0.2,
}
const SLAM_DOWN := {
	"arm_r": Vector3(1.3, -0.05, 0.0), "wrist_r": Vector3(0.1, 0.0, 0.0), "arm_l": Vector3(1.1, -0.3, 0.35),
	"pelvis": Vector3(-0.4, 0.0, 0.0), "torso": Vector3(-0.15, 0.0, 0.0), "head": Vector3(0.35, 0.0, 0.0),
	"body_y": -0.55, "leg_l": 0.55, "leg_r": -0.35,
}
const SWEEP_R := {
	"arm_r": Vector3(0.75, -1.6, 0.0), "wrist_r": Vector3(0.28, 0.0, 0.0), "arm_l": Vector3(0.6, 0.6, -0.3),
	"pelvis": Vector3.ZERO, "torso": Vector3(-0.1, -0.5, 0.0), "head": Vector3(0.1, 0.4, 0.0),
	"body_y": -0.35, "leg_l": 0.3, "leg_r": -0.3,
}
const SWEEP_L := {
	"arm_r": Vector3(0.75, 1.5, 0.0), "wrist_r": Vector3(0.28, 0.0, 0.0), "arm_l": Vector3(0.4, -0.3, -0.6),
	"pelvis": Vector3.ZERO, "torso": Vector3(-0.1, 0.55, 0.0), "head": Vector3(0.1, -0.45, 0.0),
	"body_y": -0.35, "leg_l": -0.3, "leg_r": 0.3,
}
const STOMP_UP := {
	"arm_r": Vector3(0.6, 0.0, 0.55), "wrist_r": Vector3(0.6, 0.0, 0.0), "arm_l": Vector3(0.6, 0.0, -0.55),
	"pelvis": Vector3.ZERO, "torso": Vector3(0.12, 0.0, 0.0), "head": Vector3(0.0, 0.0, 0.0),
	"body_y": 0.05, "leg_l": 0.0, "leg_r": 1.05,
}
const STOMP_DOWN := {
	"arm_r": Vector3(0.3, 0.0, 0.35), "wrist_r": Vector3(0.6, 0.0, 0.0), "arm_l": Vector3(0.3, 0.0, -0.35),
	"pelvis": Vector3.ZERO, "torso": Vector3(-0.25, 0.0, 0.0), "head": Vector3(0.2, 0.0, 0.0),
	"body_y": -0.3, "leg_l": 0.0, "leg_r": -0.1,
}
const CHARGE := {
	"arm_r": Vector3(-0.6, 0.0, 0.35), "wrist_r": Vector3(0.9, 0.0, 0.0), "arm_l": Vector3(-0.4, 0.0, -0.35),
	"pelvis": Vector3(-0.2, 0.0, 0.0), "torso": Vector3(-0.4, 0.0, 0.0), "head": Vector3(0.45, 0.0, 0.0),
	"body_y": -0.4, "leg_l": 0.0, "leg_r": 0.0,
}
const JUMP_CROUCH := {
	"arm_r": Vector3(-0.5, 0.0, 0.3), "wrist_r": Vector3(0.9, 0.0, 0.0), "arm_l": Vector3(-0.5, 0.0, -0.3),
	"pelvis": Vector3(-0.25, 0.0, 0.0), "torso": Vector3(-0.35, 0.0, 0.0), "head": Vector3(0.4, 0.0, 0.0),
	"body_y": -0.85, "leg_l": 0.7, "leg_r": 0.7,
}
const JUMP_AIR := {
	"arm_r": Vector3(3.2, 0.0, 0.1), "wrist_r": Vector3(0.3, 0.0, 0.0), "arm_l": Vector3(3.0, 0.0, -0.1),
	"pelvis": Vector3.ZERO, "torso": Vector3(0.2, 0.0, 0.0), "head": Vector3(-0.1, 0.0, 0.0),
	"body_y": 0.0, "leg_l": 0.6, "leg_r": -0.4,
}

var walk_phase := 0.0
var flash := 0.0
var _materials: Array[StandardMaterial3D] = []
var _eye_color := Color(1.0, 0.55, 0.15)


func _ready() -> void:
	_collect_materials(self)


func _collect_materials(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			var m = c.material_override
			if m is StandardMaterial3D and m != eye_material and m != rune_material and not _materials.has(m):
				_materials.append(m)
		_collect_materials(c)


func hit_flash() -> void:
	flash = 1.0


func animate(b, delta: float) -> void:
	var pose: Dictionary = REST.duplicate()
	var rate := 14.0
	var shake := 0.0
	var eye_energy := 4.0

	match b.state:
		b.State.DORMANT:
			pose = KNEEL.duplicate()
			pose["torso"] += Vector3(sin(Time.get_ticks_msec() * 0.0015) * 0.03, 0.0, 0.0)
			eye_energy = 0.4
			rate = 4.0
		b.State.AWAKEN:
			var t: float = b.state_time
			if t < 1.0:
				pose = _mix(KNEEL, REST, smoothstep(0.0, 1.0, t))
				eye_energy = lerpf(0.4, 5.0, t)
			elif t < 2.2:
				pose = ROAR.duplicate()
				shake = 0.03
				eye_energy = 7.0
			rate = 6.0
		b.State.IDLE, b.State.CHASE:
			var spd: float = Vector2(b.velocity.x, b.velocity.z).length()
			var amt := clampf(spd / 2.5, 0.0, 1.4)
			walk_phase += delta * (1.5 + 3.2 * amt)
			var s := sin(walk_phase)
			pose["leg_l"] = s * 0.45 * amt
			pose["leg_r"] = -s * 0.45 * amt
			pose["body_y"] = -absf(s) * 0.12 * amt - 0.05
			pose["torso"] = REST["torso"] + Vector3(0.0, s * 0.12 * amt, s * 0.04 * amt)
			pose["arm_l"] = REST["arm_l"] + Vector3(-s * 0.25 * amt, 0.0, 0.0)
			pose["arm_r"] = REST["arm_r"] + Vector3(s * 0.15 * amt, 0.0, 0.0)
			pose["torso"] += Vector3(sin(Time.get_ticks_msec() * 0.002) * 0.03, 0.0, 0.0)
			rate = 10.0
		b.State.ATTACK:
			pose = _attack_pose(b)
			rate = 30.0
		b.State.STAGGER:
			var t: float = b.state_time
			pose = KNEEL.duplicate()
			if t > 1.7:
				pose = _mix(KNEEL, REST, clampf((t - 1.7) / 0.6, 0.0, 1.0))
			pose["torso"] += Vector3(sin(t * 6.0) * 0.04, 0.0, 0.0)
			eye_energy = 1.2
			rate = 9.0
		b.State.ROAR:
			var t: float = b.state_time
			if t < 0.6:
				pose = _mix(REST, KNEEL, t / 0.6 * 0.5)
			elif t < 2.1:
				pose = ROAR.duplicate()
				shake = 0.04
				eye_energy = 9.0
			rate = 8.0
		b.State.DEAD:
			var t := clampf(b.state_time / 1.6, 0.0, 1.0)
			pose = KNEEL.duplicate()
			pose["pelvis"] = Vector3(-1.25 * smoothstep(0.35, 1.0, t), 0.0, 0.0)
			pose["body_y"] = lerpf(-0.95, -1.35, smoothstep(0.35, 1.0, t))
			pose["arm_r"] = Vector3(1.6, 0.0, 0.5)
			pose["arm_l"] = Vector3(1.6, 0.0, -0.5)
			pose["head"] = Vector3(-0.4, 0.0, 0.0)
			eye_energy = lerpf(3.0, 0.0, t)
			rate = 5.0

	var k := clampf(1.0 - exp(-rate * delta), 0.0, 1.0)
	arm_r.rotation = _lerp_rot(arm_r.rotation, pose["arm_r"], k)
	wrist_r.rotation = _lerp_rot(wrist_r.rotation, pose["wrist_r"], k)
	arm_l.rotation = _lerp_rot(arm_l.rotation, pose["arm_l"], k)
	pelvis.rotation = _lerp_rot(pelvis.rotation, pose["pelvis"], k)
	torso.rotation = _lerp_rot(torso.rotation, pose["torso"], k)
	head.rotation = _lerp_rot(head.rotation, pose["head"], k)
	body.position.y = lerpf(body.position.y, pose["body_y"], k)
	leg_l.rotation.x = lerp_angle(leg_l.rotation.x, pose["leg_l"], k)
	leg_r.rotation.x = lerp_angle(leg_r.rotation.x, pose["leg_r"], k)
	if shake > 0.0:
		body.position.x = randf_range(-shake, shake)
		body.position.z = randf_range(-shake, shake)
	else:
		body.position.x = lerpf(body.position.x, 0.0, k)
		body.position.z = lerpf(body.position.z, 0.0, k)

	# oczy, runy, żar fazy 2
	var phase2: bool = b.phase >= 2
	var target_col := Color(1.0, 0.12, 0.05) if phase2 else Color(1.0, 0.55, 0.15)
	_eye_color = _eye_color.lerp(target_col, k)
	if eye_material:
		eye_material.albedo_color = _eye_color
		eye_material.emission = _eye_color
		eye_material.emission_energy_multiplier = lerpf(eye_material.emission_energy_multiplier, eye_energy, k)
	if rune_material:
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.004)
		rune_material.emission = _eye_color
		rune_material.emission_energy_multiplier = (2.5 if phase2 else 0.8) * pulse * clampf(eye_energy / 4.0, 0.0, 1.5)
	if eye_light:
		eye_light.light_color = _eye_color
		eye_light.light_energy = clampf(eye_energy / 4.0, 0.0, 2.0) * (1.6 if phase2 else 0.9)
	if embers:
		embers.emitting = phase2 and b.state != b.State.DEAD

	# błysk po trafieniu
	if flash > 0.0:
		flash = maxf(0.0, flash - delta * 9.0)
		for m in _materials:
			m.emission = Color(1.0, 0.92, 0.85) * flash * 0.28


func _attack_pose(b) -> Dictionary:
	var a: Dictionary = b.attack
	var anim: String = a.get("anim", "slam")
	var w: float = a["windup"]
	var act: float = a["active"]
	var rec: float = a["recover"]
	var t: float = b.attack_t
	var u_w := clampf(t / w, 0.0, 1.0)
	var u_a := clampf((t - w) / act, 0.0, 1.0)
	var u_r := clampf((t - w - act) / rec, 0.0, 1.0)

	match anim:
		"slam", "delayed_slam":
			# młot spada w ostatnich 0.2 s zamachu, żeby trafić dokładnie w chwili ciosu
			var down := 0.2
			var rise := maxf(w - down, 0.01)
			if t < rise:
				var r := clampf(t / rise, 0.0, 1.0)
				if anim == "delayed_slam":
					var p := _mix(REST, SLAM_TOP, smoothstep(0.0, 0.35, r))
					if r > 0.35:
						var hold := smoothstep(0.35, 1.0, r)
						p["arm_r"] += Vector3(0.15 * hold + sin(t * 30.0) * 0.02, 0.0, 0.0)
						p["torso"] += Vector3(0.1 * hold, 0.0, 0.0)
					return p
				return _mix(REST, SLAM_TOP, 1.0 - pow(1.0 - r, 2.2))
			elif t < w:
				var u := clampf((t - rise) / down, 0.0, 1.0)
				return _mix(SLAM_TOP, SLAM_DOWN, u * u)
			elif t < w + act + rec * 0.5:
				return SLAM_DOWN.duplicate()
			else:
				return _mix(SLAM_DOWN, REST, smoothstep(0.0, 1.0, (t - w - act - rec * 0.5) / (rec * 0.5)))
		"sweep":
			if t < w:
				return _mix(REST, SWEEP_R, 1.0 - pow(1.0 - u_w, 2.0))
			elif t < w + act:
				return _mix(SWEEP_R, SWEEP_L, smoothstep(0.0, 1.0, u_a))
			else:
				return _mix(SWEEP_L, REST, smoothstep(0.5, 1.0, u_r))
		"sweep_back":
			if t < w:
				return _mix(SWEEP_L, SWEEP_L, 1.0)
			elif t < w + act:
				return _mix(SWEEP_L, SWEEP_R, smoothstep(0.0, 1.0, u_a))
			else:
				return _mix(SWEEP_R, REST, smoothstep(0.5, 1.0, u_r))
		"stomp":
			var down := 0.12
			if t < w - down:
				return _mix(REST, STOMP_UP, smoothstep(0.0, 1.0, t / maxf(w - down, 0.01)))
			elif t < w:
				return _mix(STOMP_UP, STOMP_DOWN, clampf((t - (w - down)) / down, 0.0, 1.0))
			elif t < w + act:
				return STOMP_DOWN.duplicate()
			else:
				return _mix(STOMP_DOWN, REST, smoothstep(0.4, 1.0, u_r))
		"charge":
			if t < w:
				return _mix(REST, CHARGE, smoothstep(0.0, 1.0, u_w))
			elif t < w + act:
				var p := CHARGE.duplicate()
				var s := sin(t * 16.0)
				p["leg_l"] = s * 0.8
				p["leg_r"] = -s * 0.8
				p["body_y"] = CHARGE["body_y"] - absf(s) * 0.15
				return p
			else:
				return _mix(CHARGE, REST, smoothstep(0.0, 1.0, u_r))
		"jump":
			if t < w:
				return _mix(REST, JUMP_CROUCH, smoothstep(0.0, 1.0, u_w))
			elif t < w + act:
				if u_a < 0.75:
					return _mix(JUMP_CROUCH, JUMP_AIR, smoothstep(0.0, 0.35, u_a))
				return _mix(JUMP_AIR, SLAM_DOWN, smoothstep(0.75, 1.0, u_a))
			else:
				return _mix(SLAM_DOWN, REST, smoothstep(0.5, 1.0, u_r))
	return REST.duplicate()


func _mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for key in a.keys():
		out[key] = lerp(a[key], b.get(key, a[key]), w)
	return out


func _lerp_rot(from: Vector3, to: Vector3, k: float) -> Vector3:
	return Vector3(lerp_angle(from.x, to.x, k), lerp_angle(from.y, to.y, k), lerp_angle(from.z, to.z, k))
