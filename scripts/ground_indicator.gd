extends MeshInstance3D
## Czerwone koło na ziemi pokazujące, gdzie spadnie cios. Wypełnia się aż do uderzenia.

var radius: float = 3.0
var duration: float = 1.0
var color: Color = Color(1.0, 0.18, 0.05, 0.75)
var _t: float = 0.0
var _mat: ShaderMaterial


func setup(r: float, d: float, c: Color, shader: Shader) -> void:
	radius = r
	duration = maxf(d, 0.05)
	color = c
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.0, 2.0)
	mesh = pm
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_mat.set_shader_parameter("color", color)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scale = Vector3(radius, 1.0, radius)


func _process(delta: float) -> void:
	_t += delta
	var u := clampf(_t / duration, 0.0, 1.0)
	_mat.set_shader_parameter("fill", u)
	if _t > duration:
		_mat.set_shader_parameter("fade", clampf(1.0 - (_t - duration) / 0.25, 0.0, 1.0))
	if _t > duration + 0.25:
		queue_free()
