extends Control
## Sterowanie dotykowe: pływająca gałka po lewej, przyciski po prawej, przeciąganie = kamera.
## Przyciski wciskają akcje z Input Map, więc gra działa tak samo jak z klawiatury.

signal camera_drag(relative: Vector2)
signal lock_pressed

const JOY_RADIUS := 92.0
const DEAD_ZONE := 0.12

var joy_index: int = -1
var joy_origin: Vector2 = Vector2.ZERO
var joy_pos: Vector2 = Vector2.ZERO
var cam_index: int = -1
var heal_count: int = 4
var locked: bool = true
var enabled: bool = true

## anchor: "br" = od prawego dolnego rogu, "tr" = od prawego górnego
var buttons: Array[Dictionary] = [
	{"action": "attack", "label": "ATAK", "r": 80.0, "off": Vector2(-150, -150), "anchor": "br", "idx": -1, "color": Color(0.95, 0.85, 0.7)},
	{"action": "roll", "label": "UNIK", "r": 66.0, "off": Vector2(-322, -104), "anchor": "br", "idx": -1, "color": Color(0.6, 0.85, 1.0)},
	{"action": "heavy", "label": "MOCNY", "r": 56.0, "off": Vector2(-112, -320), "anchor": "br", "idx": -1, "color": Color(1.0, 0.6, 0.4)},
	{"action": "heal", "label": "LECZ", "r": 46.0, "off": Vector2(-292, -268), "anchor": "br", "idx": -1, "color": Color(1.0, 0.75, 0.3)},
	{"action": "lock_on", "label": "CEL", "r": 40.0, "off": Vector2(-78, 132), "anchor": "tr", "idx": -1, "color": Color(1.0, 1.0, 1.0)},
]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visibility_changed.connect(_release_all)


func _btn_center(b: Dictionary) -> Vector2:
	var s := size
	var off: Vector2 = b["off"]
	if b["anchor"] == "tr":
		return Vector2(s.x + off.x, off.y)
	return s + off


func _input(event: InputEvent) -> void:
	if not visible or not enabled:
		return
	if event is InputEventScreenTouch:
		var pos: Vector2 = make_input_local(event).position
		if event.pressed:
			_on_press(event.index, pos)
		else:
			_on_release(event.index)
	elif event is InputEventScreenDrag:
		var pos: Vector2 = make_input_local(event).position
		_on_drag(event.index, pos, event.relative)


func _on_press(idx: int, pos: Vector2) -> void:
	for b in buttons:
		if b["idx"] == -1 and pos.distance_to(_btn_center(b)) <= float(b["r"]) * 1.2:
			b["idx"] = idx
			if b["action"] == "lock_on":
				lock_pressed.emit()
			else:
				Input.action_press(b["action"])
			queue_redraw()
			return
	if pos.x < size.x * 0.45 and joy_index == -1:
		joy_index = idx
		joy_origin = pos
		joy_pos = pos
		_update_joy()
		return
	if cam_index == -1:
		cam_index = idx


func _on_drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	if idx == joy_index:
		joy_pos = pos
		# gałka "płynie" za palcem, gdy wyjedzie za daleko
		var d := joy_pos - joy_origin
		if d.length() > JOY_RADIUS * 1.25:
			joy_origin = joy_pos - d.normalized() * JOY_RADIUS * 1.25
		_update_joy()
	elif idx == cam_index:
		camera_drag.emit(rel)


func _on_release(idx: int) -> void:
	if idx == joy_index:
		joy_index = -1
		_set_axis("move_left", "move_right", 0.0)
		_set_axis("move_forward", "move_back", 0.0)
		queue_redraw()
	if idx == cam_index:
		cam_index = -1
	for b in buttons:
		if b["idx"] == idx:
			b["idx"] = -1
			if b["action"] != "lock_on":
				Input.action_release(b["action"])
			queue_redraw()


func _update_joy() -> void:
	var v := (joy_pos - joy_origin) / JOY_RADIUS
	if v.length() > 1.0:
		v = v.normalized()
	if v.length() < DEAD_ZONE:
		v = Vector2.ZERO
	_set_axis("move_left", "move_right", v.x)
	_set_axis("move_forward", "move_back", v.y)
	queue_redraw()


func _set_axis(neg: String, pos: String, val: float) -> void:
	if val > 0.02:
		Input.action_press(pos, clampf(val, 0.0, 1.0))
		Input.action_release(neg)
	elif val < -0.02:
		Input.action_press(neg, clampf(-val, 0.0, 1.0))
		Input.action_release(pos)
	else:
		Input.action_release(neg)
		Input.action_release(pos)


func _release_all() -> void:
	joy_index = -1
	cam_index = -1
	for a in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_release(a)
	for b in buttons:
		if b["idx"] != -1 and b["action"] != "lock_on":
			Input.action_release(b["action"])
		b["idx"] = -1
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_release_all()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	# gałka
	var base := joy_origin if joy_index != -1 else Vector2(190, size.y - 175)
	var knob := base
	if joy_index != -1:
		var d := joy_pos - joy_origin
		if d.length() > JOY_RADIUS:
			d = d.normalized() * JOY_RADIUS
		knob = base + d
	var a := 0.32 if joy_index != -1 else 0.16
	draw_circle(base, JOY_RADIUS, Color(1, 1, 1, a * 0.35))
	draw_arc(base, JOY_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, a), 3.0, true)
	draw_circle(knob, 40.0, Color(1, 1, 1, a + 0.15))
	# przyciski
	for b in buttons:
		var c := _btn_center(b)
		var r: float = b["r"]
		var col: Color = b["color"]
		var pressed: bool = b["idx"] != -1
		var label: String = b["label"]
		var dim := 1.0
		if b["action"] == "heal":
			label = "LECZ %d" % heal_count
			if heal_count <= 0:
				dim = 0.4
		if b["action"] == "lock_on":
			label = "CEL"
			if not locked:
				dim = 0.6
		draw_circle(c, r, Color(0.05, 0.05, 0.08, (0.55 if pressed else 0.32) * dim))
		draw_arc(c, r, 0.0, TAU, 48, Color(col.r, col.g, col.b, (0.95 if pressed else 0.65) * dim), 3.0 if not pressed else 5.0, true)
		var fs := int(clampf(r * 0.36, 16.0, 26.0))
		var w := r * 2.0
		draw_string(font, c + Vector2(-r, fs * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color(col.r, col.g, col.b, 0.95 * dim))
