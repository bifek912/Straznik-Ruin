extends Control
## Interfejs: paski życia/wytrzymałości, pasek bossa, napisy (tytuł, śmierć, zwycięstwo).

@onready var title: Label = $Title
@onready var title_sub: Label = $TitleSub
@onready var hint: Label = $Hint
@onready var message: Label = $Message
@onready var sub_message: Label = $SubMessage
@onready var rotate_hint: Label = $RotateHint

var player_hp: float = 100.0
var player_max: float = 100.0
var stamina: float = 100.0
var stamina_max: float = 100.0
var flasks: int = 4
var boss_name: String = ""
var boss_hp: float = 1.0
var boss_max: float = 1.0
var boss_trail: float = 1.0
var boss_trail_wait: float = 0.0
var player_trail: float = 100.0
var boss_alpha: float = 0.0
var bars_alpha: float = 0.0
var show_boss: bool = false
var show_bars: bool = false
var damage_flash: float = 0.0
var camera: Camera3D = null
var lock_node = null
var lock_visible: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	message.modulate.a = 0.0
	sub_message.modulate.a = 0.0


func set_player_hp(v: float, m: float) -> void:
	if v < player_hp:
		damage_flash = 1.0
	player_hp = v
	player_max = m


func set_stamina(v: float, m: float) -> void:
	stamina = v
	stamina_max = m


func set_flasks(n: int) -> void:
	flasks = n


func set_boss(name_text: String, hp: float, max_hp: float) -> void:
	boss_name = name_text
	boss_hp = hp
	boss_max = max_hp
	boss_trail = hp


func set_boss_hp(v: float, m: float) -> void:
	boss_hp = v
	boss_max = m
	boss_trail_wait = 0.6


func show_title(on: bool, touch: bool) -> void:
	title.visible = on
	title_sub.visible = on
	hint.visible = on
	if touch:
		hint.text = "Lewy kciuk: ruch   •   ATAK / MOCNY: miecz   •   UNIK: rolka (chwilowa nietykalność)\nLECZ: flaszka   •   CEL: namierzanie   •   przeciągnij po prawej: kamera"
	else:
		hint.text = "WASD: ruch   •   LPM / J: atak   •   PPM / K: mocny atak   •   Spacja: rolka\nE: leczenie   •   Q / Tab: namierzanie   •   mysz: kamera (bez namierzania)"


func show_message(text: String, sub: String, col: Color, delay_sub: float = 1.2) -> void:
	message.text = text
	message.add_theme_color_override("font_color", col)
	sub_message.text = sub
	message.modulate.a = 0.0
	sub_message.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(message, "modulate:a", 1.0, 1.0)
	tw.tween_interval(maxf(0.0, delay_sub - 1.0))
	tw.tween_property(sub_message, "modulate:a", 1.0, 0.6)


func _process(delta: float) -> void:
	boss_alpha = move_toward(boss_alpha, 1.0 if show_boss else 0.0, delta * 1.5)
	bars_alpha = move_toward(bars_alpha, 1.0 if show_bars else 0.0, delta * 2.0)
	if boss_trail_wait > 0.0:
		boss_trail_wait -= delta
	elif boss_trail > boss_hp:
		boss_trail = maxf(boss_hp, boss_trail - boss_max * 0.3 * delta)
	if player_trail > player_hp:
		player_trail = maxf(player_hp, player_trail - player_max * 0.5 * delta)
	else:
		player_trail = player_hp
	damage_flash = maxf(0.0, damage_flash - delta * 2.5)
	rotate_hint.visible = size.y > size.x * 1.05
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var s := size
	# czerwony błysk po otrzymaniu ciosu + pulsowanie przy niskim HP
	var low := 0.0
	if show_bars and player_hp > 0.0 and player_hp < player_max * 0.3:
		low = (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)) * 0.12
	var red_a := damage_flash * 0.28 + low
	if red_a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.6, 0.0, 0.0, red_a))

	if bars_alpha > 0.0:
		var a := bars_alpha
		var x := 36.0
		var y := 30.0
		var hp_w := 300.0 * (player_max / 100.0)
		_bar(Rect2(x, y, hp_w, 16), player_hp / player_max, player_trail / player_max, Color(0.68, 0.08, 0.08), Color(0.95, 0.75, 0.3), a)
		_bar(Rect2(x, y + 24, 240.0 * (stamina_max / 100.0), 11), stamina / stamina_max, 0.0, Color(0.22, 0.62, 0.25), Color.TRANSPARENT, a)
		# flaszki
		for i in flasks:
			var fx := x + 10.0 + i * 24.0
			var fy := y + 52.0
			draw_circle(Vector2(fx, fy + 6), 8.0, Color(1.0, 0.6, 0.15, 0.9 * a))
			draw_rect(Rect2(fx - 3, fy - 8, 6, 8), Color(0.6, 0.5, 0.4, 0.9 * a))

	if boss_alpha > 0.0:
		var a := boss_alpha
		var w := minf(s.x * 0.62, 820.0)
		var bx := (s.x - w) * 0.5
		var by := s.y - 62.0
		draw_string(font, Vector2(bx, by - 12), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.92, 0.88, 0.8, a))
		_bar(Rect2(bx, by, w, 12), boss_hp / boss_max, boss_trail / boss_max, Color(0.62, 0.06, 0.04), Color(0.95, 0.78, 0.35), a)

	# znacznik namierzania na bossie
	if lock_visible and camera and lock_node and lock_node.is_alive():
		var p: Vector3 = lock_node.global_position + Vector3(0, 2.6, 0)
		if not camera.is_position_behind(p):
			var sp := camera.unproject_position(p)
			draw_circle(sp, 5.0, Color(1, 1, 1, 0.9))
			draw_arc(sp, 11.0, 0.0, TAU, 24, Color(1, 1, 1, 0.55), 2.0, true)


func _bar(r: Rect2, frac: float, trail: float, col: Color, trail_col: Color, a: float) -> void:
	draw_rect(r.grow(2.0), Color(0.0, 0.0, 0.0, 0.6 * a))
	draw_rect(r, Color(0.12, 0.1, 0.1, 0.85 * a))
	if trail > frac:
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(trail, 0.0, 1.0), r.size.y)), Color(trail_col.r, trail_col.g, trail_col.b, 0.85 * a))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), Color(col.r, col.g, col.b, a))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y * 0.35)), Color(1, 1, 1, 0.12 * a))
	draw_rect(r.grow(2.0), Color(0.75, 0.68, 0.55, 0.5 * a), false, 1.5)
