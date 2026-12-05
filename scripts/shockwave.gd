extends MeshInstance3D
## Rozchodząca się fala uderzeniowa (faza 2). Przetocz się przez nią — rolka daje nietykalność.

var center: Vector3
var speed: float = 9.0
var max_radius: float = 16.0
var band: float = 1.0
var damage: float = 24.0
var target = null
var radius: float = 0.6
var _done: bool = false
var _mat: ShaderMaterial


func setup(c: Vector3, def: Dictionary, tgt, mult: float, shader: Shader) -> void:
	center = Vector3(c.x, 0.07, c.z)
	speed = def.get("speed", 9.0)
	max_radius = def.get("max_radius", 16.0)
	band = def.get("band", 1.0)
	damage = float(def.get("damage", 24.0)) * mult
	target = tgt
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.0, 2.0)
	mesh = pm
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_mat.set_shader_parameter("color", Color(1.0, 0.45, 0.1, 0.9))
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ready() -> void:
	global_position = center
	_apply()


func _physics_process(delta: float) -> void:
	radius += speed * delta
	if radius >= max_radius:
		queue_free()
		return
	_apply()
	if _done or target == null or not is_instance_valid(target) or target.is_dead():
		return
	var tp: Vector3 = target.global_position
	var d := Vector2(tp.x - center.x, tp.z - center.z).length()
	if absf(d - radius) <= band * 0.5 + 0.2:
		if target.take_hit(damage, center, 7.0, true):
			_done = true


func _apply() -> void:
	scale = Vector3(radius, 1.0, radius)
	_mat.set_shader_parameter("band", clampf(band / maxf(radius, 0.01), 0.0, 1.0))
	_mat.set_shader_parameter("fade", clampf((max_radius - radius) / 3.0, 0.0, 1.0))
