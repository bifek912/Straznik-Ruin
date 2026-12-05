class_name CameraRig
extends Node3D
## Kamera z trzeciej osoby z namierzaniem bossa (lock-on) i wstrząsami.

@export var distance: float = 6.4
@export var height: float = 2.9
## Przesunięcie kamery w bok (jak "zza ramienia"), żeby rycerz nie zasłaniał bossa.
@export var side_offset: float = 1.0
@export var pivot_height: float = 1.5
@export_range(0.0, 1.0) var lock_look_bias: float = 0.42
@export var touch_sensitivity: float = 0.007
@export var mouse_sensitivity: float = 0.004

var target: Node3D = null
var lock_target = null
var locked: bool = true
var yaw: float = 0.0
var pitch: float = -0.32
var shake: float = 0.0
var mode: String = "orbit"   # "orbit" = ekran tytułowy, "follow" = walka
var orbit_angle: float = 0.6
var _snap: bool = true

@onready var cam: Camera3D = $Camera3D


func _lock_ok() -> bool:
	return locked and lock_target != null and is_instance_valid(lock_target) and lock_target.is_alive()


func toggle_lock() -> void:
	if lock_target != null and lock_target.is_alive():
		locked = not locked
	else:
		locked = false


func rotate_view(rel: Vector2, sensitivity: float) -> void:
	if _lock_ok():
		return
	yaw -= rel.x * sensitivity
	pitch = clampf(pitch - rel.y * sensitivity, -1.0, 0.15)


func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)


func start_follow() -> void:
	mode = "follow"
	_snap = true
	if target and lock_target:
		var to: Vector3 = lock_target.global_position - target.global_position
		yaw = atan2(-to.x, -to.z)


func _process(delta: float) -> void:
	if mode == "orbit":
		orbit_angle += delta * 0.1
		var c := Vector3(0.0, 0.0, -3.0)
		cam.global_position = c + Vector3(sin(orbit_angle) * 13.0, 4.2, cos(orbit_angle) * 13.0)
		cam.look_at(c + Vector3(0.0, 2.0, 0.0))
		_apply_shake(delta)
		return
	if target == null:
		return

	var pivot := target.global_position + Vector3(0.0, pivot_height, 0.0)
	var lock := _lock_ok()
	var look: Vector3
	var desired: Vector3
	if lock:
		var to: Vector3 = lock_target.global_position - target.global_position
		to.y = 0.0
		var d := to.length()
		if d > 0.8:
			yaw = lerp_angle(yaw, atan2(-to.x, -to.z), clampf(1.0 - exp(-7.0 * delta), 0.0, 1.0))
		var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var close := clampf(5.0 - d, 0.0, 4.0)
		var dist := distance + close * 0.45
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		desired = pivot - fwd * dist + Vector3.UP * (height - 1.0 + close * 0.2) + right * side_offset
		var boss_chest: Vector3 = lock_target.global_position + Vector3(0.0, 2.4, 0.0)
		look = pivot.lerp(boss_chest, lock_look_bias) + right * side_offset * 0.55
		pitch = lerpf(pitch, -0.32, delta * 3.0)
	else:
		var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
		desired = pivot - fwd * distance * cos(pitch) + Vector3.UP * (distance * sin(-pitch) + 0.3)
		look = pivot + fwd * 1.5

	desired.y = maxf(desired.y, 0.4)
	if _snap:
		cam.global_position = desired
		_snap = false
	else:
		cam.global_position = cam.global_position.lerp(desired, clampf(1.0 - exp(-11.0 * delta), 0.0, 1.0))
	cam.look_at(look)
	_apply_shake(delta)


func _apply_shake(delta: float) -> void:
	if shake > 0.0:
		cam.h_offset = randf_range(-1.0, 1.0) * shake * 0.25
		cam.v_offset = randf_range(-1.0, 1.0) * shake * 0.25
		shake = maxf(0.0, shake - delta * 2.2)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
