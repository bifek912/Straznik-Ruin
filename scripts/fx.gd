extends Node3D
## Efekty: iskry, kurz, znaczniki na ziemi, fale uderzeniowe.

const MARKER_SHADER := preload("res://shaders/ground_marker.gdshader")
const GroundIndicator := preload("res://scripts/ground_indicator.gd")
const Shockwave := preload("res://scripts/shockwave.gd")

var _spark_mesh: SphereMesh
var _dust_mesh: SphereMesh
var _heal_mesh: SphereMesh
var _curve: Curve


func _ready() -> void:
	_spark_mesh = _make_mesh(0.05, Color(1.0, 0.75, 0.35), true)
	_dust_mesh = _make_mesh(0.22, Color(0.4, 0.36, 0.33, 0.45), false)
	var dm: StandardMaterial3D = _dust_mesh.material
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_heal_mesh = _make_mesh(0.06, Color(1.0, 0.8, 0.35), true)
	_curve = Curve.new()
	_curve.add_point(Vector2(0.0, 1.0))
	_curve.add_point(Vector2(1.0, 0.0))


func _make_mesh(r: float, c: Color, glow: bool) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.albedo_color = c
	m.material = mat
	return m


func _burst(pos: Vector3, mesh: Mesh, amount: int, lifetime: float, vmin: float, vmax: float, grav: float, dir: Vector3, spread: float, scale_min: float = 1.0, scale_max: float = 1.0) -> void:
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = lifetime
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.gravity = Vector3(0.0, grav, 0.0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.scale_amount_min = scale_min
	p.scale_amount_max = scale_max
	p.scale_amount_curve = _curve
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(lifetime + 0.3, false).timeout.connect(p.queue_free)


func sparks(pos: Vector3, big: bool = false) -> void:
	_burst(pos, _spark_mesh, 30 if big else 18, 0.45, 3.0, 8.0 if big else 6.0, -12.0, Vector3.UP, 180.0, 0.6, 1.4)


func dust(pos: Vector3, strength: float = 1.0) -> void:
	var p := Vector3(pos.x, 0.15, pos.z)
	_burst(p, _dust_mesh, int(14 + 14 * strength), 0.8, 2.0, 5.0 * strength, 1.0, Vector3.UP, 85.0, 0.5, 1.2 * strength)
	_burst(p, _spark_mesh, int(8 * strength), 0.6, 2.0, 6.0, -10.0, Vector3.UP, 60.0)


func heal(pos: Vector3) -> void:
	_burst(pos + Vector3(0.0, 0.6, 0.0), _heal_mesh, 22, 0.9, 0.6, 1.8, 2.5, Vector3.UP, 70.0)


func spawn_indicator(pos: Vector3, radius: float, duration: float, color: Color = Color(1.0, 0.18, 0.05, 0.75)) -> Node3D:
	var g := GroundIndicator.new()
	g.setup(radius, duration, color, MARKER_SHADER)
	add_child(g)
	g.global_position = Vector3(pos.x, 0.06, pos.z)
	return g


func spawn_shockwave(center: Vector3, def: Dictionary, target, mult: float) -> void:
	var s := Shockwave.new()
	s.setup(center, def, target, mult, MARKER_SHADER)
	add_child(s)


## Rozgrzewka shaderów (żeby nie było przycięcia przy pierwszym efekcie w przeglądarce).
func warmup(at: Vector3) -> void:
	var p := Vector3(at.x, -1.5, at.z)
	sparks(p)
	dust(p)
	heal(p)
	var g := spawn_indicator(p, 1.0, 0.2)
	g.global_position.y = -1.0
