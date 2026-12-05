extends SceneTree
## Generator scen (uruchamiany raz, bez edytora):
##   godot --headless --path . --script res://tools/build_scenes.gd -- settings
##   godot --headless --path . --script res://tools/build_scenes.gd -- scenes
## Po wygenerowaniu wszystko edytujesz już normalnie w edytorze Godota.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if "settings" in args:
		_settings()
	else:
		_build_player()
		_build_boss()
		_build_arena()
		_build_hud()
		_build_main()
	quit()


# ================================================================ ustawienia

func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e


func _mouse(b: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = b
	return e


func _joy_btn(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e


func _joy_axis(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	return e


func _action(name: String, events: Array, deadzone: float = 0.2) -> void:
	ProjectSettings.set_setting("input/" + name, {"deadzone": deadzone, "events": events})


func _settings() -> void:
	_action("move_forward", [_key(KEY_W), _key(KEY_UP), _joy_axis(JOY_AXIS_LEFT_Y, -1.0)])
	_action("move_back", [_key(KEY_S), _key(KEY_DOWN), _joy_axis(JOY_AXIS_LEFT_Y, 1.0)])
	_action("move_left", [_key(KEY_A), _key(KEY_LEFT), _joy_axis(JOY_AXIS_LEFT_X, -1.0)])
	_action("move_right", [_key(KEY_D), _key(KEY_RIGHT), _joy_axis(JOY_AXIS_LEFT_X, 1.0)])
	_action("attack", [_key(KEY_J), _mouse(MOUSE_BUTTON_LEFT), _joy_btn(JOY_BUTTON_RIGHT_SHOULDER)], 0.5)
	_action("heavy", [_key(KEY_K), _mouse(MOUSE_BUTTON_RIGHT), _joy_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)], 0.5)
	_action("roll", [_key(KEY_SPACE), _key(KEY_SHIFT), _joy_btn(JOY_BUTTON_B)], 0.5)
	_action("heal", [_key(KEY_E), _key(KEY_R), _joy_btn(JOY_BUTTON_X)], 0.5)
	_action("lock_on", [_key(KEY_Q), _key(KEY_TAB), _mouse(MOUSE_BUTTON_MIDDLE), _joy_btn(JOY_BUTTON_RIGHT_STICK)], 0.5)
	ProjectSettings.set_setting("autoload/Sfx", "*res://scripts/sfx.gd")
	ProjectSettings.save()
	print("settings saved")


# ================================================================ pomocnicze

func _mat(c: Color, metal: float = 0.0, rough: float = 0.75, flashable: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if flashable:
		m.emission_enabled = true
		m.emission = Color.BLACK
	return m


func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


func _node(parent: Node, n: String, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> Node3D:
	var x := Node3D.new()
	x.name = n
	x.position = pos
	x.rotation = rot
	parent.add_child(x)
	return x


func _mesh(parent: Node, n: String, mesh: Mesh, m: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _box(parent: Node, n: String, size: Vector3, m: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, n, b, m, pos, rot)


func _sphere(parent: Node, n: String, r: float, m: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, seg: int = 16) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = maxi(4, seg / 2)
	return _mesh(parent, n, s, m, pos, Vector3.ZERO, scl)


func _capsule(parent: Node, n: String, r: float, h: float, m: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 14
	c.rings = 4
	return _mesh(parent, n, c, m, pos, rot)


func _cyl(parent: Node, n: String, top: float, bottom: float, h: float, m: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, seg: int = 16) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return _mesh(parent, n, c, m, pos, rot)


func _own(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		if c.scene_file_path == "":
			_own(c, owner_node)


func _save(root: Node, path: String) -> void:
	_own(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		push_error("pack failed " + path)
	err = ResourceSaver.save(ps, path)
	print("saved ", path, " err=", err)
	root.free()


# ================================================================ rycerz

func _build_player() -> void:
	var root := CharacterBody3D.new()
	root.name = "Player"
	root.set_script(load("res://scripts/player.gd"))
	root.collision_layer = 2
	root.collision_mask = 1 | 4
	root.floor_snap_length = 0.3

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.85
	col.shape = cap
	col.position = Vector3(0, 0.925, 0)
	root.add_child(col)

	var armor := _mat(Color(0.62, 0.64, 0.69), 0.85, 0.32)
	var armor_dark := _mat(Color(0.24, 0.25, 0.29), 0.7, 0.45)
	var cloth := _mat(Color(0.5, 0.06, 0.07), 0.0, 0.85)
	var cloth_dark := _mat(Color(0.3, 0.04, 0.05), 0.0, 0.9)
	var gold := _mat(Color(0.85, 0.66, 0.28), 0.9, 0.3)
	var leather := _mat(Color(0.3, 0.18, 0.1), 0.0, 0.8)
	var steel := _mat(Color(0.86, 0.88, 0.92), 0.95, 0.18)
	var black := _mat(Color(0.03, 0.03, 0.04), 0.0, 0.6)
	var shield_mat := _mat(Color(0.18, 0.2, 0.3), 0.6, 0.5)
	var glow := _glow(Color(1.0, 0.85, 0.55), 3.0)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(1.0, 0.85, 0.55, 0.35)
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var flask_mat := _glow(Color(1.0, 0.55, 0.15), 3.0)

	var model := Node3D.new()
	model.name = "Model"
	model.set_script(load("res://scripts/knight_model.gd"))
	root.add_child(model)

	var body := _node(model, "Body", Vector3(0, 0.55, 0))
	var hips := _node(body, "Hips", Vector3(0, 0.4, 0))
	_box(hips, "Torso", Vector3(0.52, 0.62, 0.32), armor, Vector3(0, 0.31, 0))
	_box(hips, "ChestPlate", Vector3(0.44, 0.36, 0.06), armor_dark, Vector3(0, 0.4, -0.17))
	_box(hips, "Emblem", Vector3(0.08, 0.2, 0.02), gold, Vector3(0, 0.42, -0.205))
	_box(hips, "Belt", Vector3(0.55, 0.09, 0.35), leather, Vector3(0, 0.02, 0))
	_box(hips, "Buckle", Vector3(0.09, 0.07, 0.02), gold, Vector3(0, 0.02, -0.185))
	_box(hips, "Tabard", Vector3(0.34, 0.44, 0.04), cloth, Vector3(0, -0.14, -0.17))
	_sphere(hips, "PauldronL", 0.16, armor, Vector3(-0.32, 0.56, 0), Vector3(1.0, 0.7, 1.0))
	_sphere(hips, "PauldronR", 0.16, armor, Vector3(0.32, 0.56, 0), Vector3(1.0, 0.7, 1.0))

	var head := _node(hips, "Head", Vector3(0, 0.62, 0))
	_cyl(head, "Neck", 0.08, 0.09, 0.12, armor_dark, Vector3(0, 0.02, 0))
	_sphere(head, "Helmet", 0.17, armor, Vector3(0, 0.17, 0), Vector3(1.0, 1.15, 1.08))
	_box(head, "Visor", Vector3(0.24, 0.045, 0.05), black, Vector3(0, 0.17, -0.165))
	_box(head, "Nasal", Vector3(0.035, 0.14, 0.04), armor_dark, Vector3(0, 0.12, -0.18))
	_box(head, "Crest", Vector3(0.035, 0.08, 0.3), gold, Vector3(0, 0.36, 0.0))
	_box(head, "Plume", Vector3(0.05, 0.14, 0.34), cloth, Vector3(0, 0.45, 0.05), Vector3(0.25, 0, 0))

	var cape := _node(hips, "Cape", Vector3(0, 0.56, 0.17), Vector3(0.15, 0, 0))
	_box(cape, "CapeMesh", Vector3(0.5, 1.05, 0.03), cloth_dark, Vector3(0, -0.52, 0.02))

	var arm_l := _node(hips, "ArmL", Vector3(-0.33, 0.48, 0))
	_capsule(arm_l, "UpperArm", 0.08, 0.64, armor, Vector3(0, -0.3, 0))
	_sphere(arm_l, "Fist", 0.075, armor_dark, Vector3(0, -0.6, 0))
	_box(arm_l, "Shield", Vector3(0.06, 0.66, 0.5), shield_mat, Vector3(-0.11, -0.38, 0))
	_box(arm_l, "ShieldRim", Vector3(0.05, 0.7, 0.54), gold, Vector3(-0.09, -0.38, 0))
	_sphere(arm_l, "ShieldBoss", 0.07, gold, Vector3(-0.15, -0.38, 0))
	var flask := _sphere(arm_l, "Flask", 0.065, flask_mat, Vector3(0.0, -0.66, -0.04))
	flask.visible = false

	var arm_r := _node(hips, "ArmR", Vector3(0.33, 0.48, 0))
	_capsule(arm_r, "UpperArm", 0.08, 0.64, armor, Vector3(0, -0.3, 0))
	_sphere(arm_r, "Fist", 0.075, armor_dark, Vector3(0, -0.6, 0))
	var wrist := _node(arm_r, "WristR", Vector3(0, -0.6, 0))
	_sphere(wrist, "Pommel", 0.04, gold, Vector3(0, 0.12, 0))
	_cyl(wrist, "Grip", 0.026, 0.026, 0.2, leather, Vector3(0, 0.02, 0))
	_box(wrist, "Guard", Vector3(0.28, 0.045, 0.06), gold, Vector3(0, -0.09, 0))
	_box(wrist, "Blade", Vector3(0.075, 1.0, 0.022), steel, Vector3(0, -0.6, 0))
	_box(wrist, "Fuller", Vector3(0.02, 0.8, 0.026), armor_dark, Vector3(0, -0.55, 0))
	var g := _box(wrist, "Glow", Vector3(0.16, 1.06, 0.06), glow, Vector3(0, -0.6, 0))
	g.visible = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for side in [-1, 1]:
		var leg := _node(body, "LegL" if side < 0 else "LegR", Vector3(0.13 * side, 0.42, 0))
		_capsule(leg, "Thigh", 0.095, 0.56, armor_dark, Vector3(0, -0.25, 0))
		_capsule(leg, "Shin", 0.09, 0.5, armor, Vector3(0, -0.65, 0))
		_box(leg, "Boot", Vector3(0.16, 0.11, 0.28), armor_dark, Vector3(0, -0.88, -0.05))

	var lantern := OmniLight3D.new()
	lantern.name = "Lantern"
	lantern.position = Vector3(0, 2.4, 0.8)
	lantern.light_color = Color(1.0, 0.85, 0.65)
	lantern.light_energy = 0.9
	lantern.omni_range = 5.0
	root.add_child(lantern)

	_save(root, "res://scenes/player.tscn")


# ================================================================ boss

func _build_boss() -> void:
	var root := CharacterBody3D.new()
	root.name = "Boss"
	root.set_script(load("res://scripts/boss.gd"))
	root.collision_layer = 4
	root.collision_mask = 1 | 2

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap := CapsuleShape3D.new()
	cap.radius = 1.25
	cap.height = 4.4
	col.shape = cap
	col.position = Vector3(0, 2.2, 0)
	root.add_child(col)

	var skin := _mat(Color(0.3, 0.27, 0.26), 0.0, 0.85, true)
	var armor := _mat(Color(0.36, 0.24, 0.16), 0.65, 0.5, true)
	var iron := _mat(Color(0.16, 0.16, 0.18), 0.75, 0.45, true)
	var cloth := _mat(Color(0.22, 0.08, 0.06), 0.0, 0.95, true)
	var bone := _mat(Color(0.72, 0.67, 0.58), 0.0, 0.6, true)
	var wood := _mat(Color(0.28, 0.18, 0.1), 0.0, 0.8, true)
	var eye := _glow(Color(1.0, 0.55, 0.15), 4.0)
	var rune := _glow(Color(1.0, 0.55, 0.15), 1.0)

	var model := Node3D.new()
	model.name = "Model"
	model.set_script(load("res://scripts/boss_model.gd"))
	model.set("eye_material", eye)
	model.set("rune_material", rune)
	root.add_child(model)

	var body := _node(model, "Body")
	var pelvis := _node(body, "Pelvis", Vector3(0, 2.0, 0))
	_box(pelvis, "Hips", Vector3(1.35, 0.55, 0.95), iron, Vector3(0, 0.05, 0))
	_box(pelvis, "ClothFront", Vector3(0.9, 1.0, 0.06), cloth, Vector3(0, -0.5, -0.48))
	_box(pelvis, "ClothBack", Vector3(1.0, 1.1, 0.06), cloth, Vector3(0, -0.55, 0.48))

	var torso := _node(pelvis, "Torso", Vector3(0, 0.2, 0))
	_sphere(torso, "Belly", 0.75, skin, Vector3(0, 0.45, 0), Vector3(1.1, 0.9, 0.85))
	var chest := CylinderMesh.new()
	chest.top_radius = 1.0
	chest.bottom_radius = 0.72
	chest.height = 1.2
	chest.radial_segments = 14
	chest.rings = 1
	_mesh(torso, "Chest", chest, armor, Vector3(0, 1.1, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.62))
	_box(torso, "Collar", Vector3(1.3, 0.22, 0.75), iron, Vector3(0, 1.72, 0))
	var core := TorusMesh.new()
	core.inner_radius = 0.13
	core.outer_radius = 0.22
	core.rings = 20
	core.ring_segments = 8
	_mesh(torso, "Core", core, rune, Vector3(0, 1.15, -0.55), Vector3(PI / 2.0, 0, 0))
	_sphere(torso, "CoreGem", 0.08, rune, Vector3(0, 1.15, -0.56), Vector3(1, 1, 0.5), 8)
	for side in [-1, 1]:
		_sphere(torso, "Pauldron" + ("L" if side < 0 else "R"), 0.58, armor, Vector3(1.05 * side, 1.58, 0), Vector3(1.0, 0.78, 1.0))
		_cyl(torso, "Spike" + ("L" if side < 0 else "R"), 0.0, 0.14, 0.6, bone, Vector3(1.2 * side, 2.0, 0), Vector3(0, 0, -0.35 * side), 8)

	var head := _node(torso, "Head", Vector3(0, 1.85, -0.15))
	_sphere(head, "Skull", 0.42, skin, Vector3(0, 0.25, 0), Vector3(1.0, 1.05, 1.1))
	_cyl(head, "Helm", 0.4, 0.47, 0.36, iron, Vector3(0, 0.44, 0.02), Vector3.ZERO, 12)
	_box(head, "Brow", Vector3(0.7, 0.1, 0.12), iron, Vector3(0, 0.34, -0.38))
	_box(head, "Jaw", Vector3(0.56, 0.26, 0.42), skin, Vector3(0, -0.02, -0.16))
	_sphere(head, "EyeL", 0.07, eye, Vector3(-0.15, 0.26, -0.4), Vector3.ONE, 8)
	_sphere(head, "EyeR", 0.07, eye, Vector3(0.15, 0.26, -0.4), Vector3.ONE, 8)
	for side in [-1, 1]:
		_cyl(head, "Horn" + ("L" if side < 0 else "R"), 0.0, 0.13, 0.95, bone, Vector3(0.42 * side, 0.68, 0.05), Vector3(-0.25, 0, -0.65 * side), 8)
	var eye_light := OmniLight3D.new()
	eye_light.name = "EyeLight"
	eye_light.position = Vector3(0, 0.25, -0.75)
	eye_light.light_color = Color(1.0, 0.55, 0.15)
	eye_light.omni_range = 3.5
	eye_light.light_energy = 1.0
	head.add_child(eye_light)

	for side in [-1, 1]:
		var arm := _node(torso, "ArmL" if side < 0 else "ArmR", Vector3(1.15 * side, 1.5, 0))
		_capsule(arm, "UpperArm", 0.31, 1.1, skin, Vector3(0, -0.5, 0))
		_capsule(arm, "Forearm", 0.33, 0.95, skin, Vector3(0, -1.35, 0))
		_cyl(arm, "Bracer", 0.37, 0.37, 0.5, armor, Vector3(0, -1.32, 0), Vector3.ZERO, 12)
		_sphere(arm, "Fist", 0.32, skin, Vector3(0, -1.85, 0))
		if side > 0:
			var wrist := _node(arm, "WristR", Vector3(0, -1.85, 0))
			_cyl(wrist, "Handle", 0.09, 0.09, 2.7, wood, Vector3(0, -1.0, 0), Vector3.ZERO, 10)
			_box(wrist, "HammerHead", Vector3(0.78, 0.78, 1.45), iron, Vector3(0, -2.35, 0))
			_box(wrist, "HammerBand", Vector3(0.82, 0.18, 1.48), rune, Vector3(0, -2.35, 0))
			_box(wrist, "HammerCapF", Vector3(0.9, 0.9, 0.12), armor, Vector3(0, -2.35, -0.72))
			_box(wrist, "HammerCapB", Vector3(0.9, 0.9, 0.12), armor, Vector3(0, -2.35, 0.72))

	var embers := CPUParticles3D.new()
	embers.name = "Embers"
	embers.position = Vector3(0, 1.0, 0)
	embers.emitting = false
	embers.amount = 40
	embers.lifetime = 1.6
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 1.3
	embers.direction = Vector3.UP
	embers.spread = 30.0
	embers.initial_velocity_min = 0.5
	embers.initial_velocity_max = 1.5
	embers.gravity = Vector3(0, 1.5, 0)
	var em := SphereMesh.new()
	em.radius = 0.04
	em.height = 0.08
	em.radial_segments = 4
	em.rings = 2
	var emat := _glow(Color(1.0, 0.35, 0.08), 4.0)
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.material = emat
	embers.mesh = em
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	torso.add_child(embers)

	for side in [-1, 1]:
		var leg := _node(body, "LegL" if side < 0 else "LegR", Vector3(0.55 * side, 2.0, 0))
		_capsule(leg, "Thigh", 0.43, 1.25, skin, Vector3(0, -0.55, 0))
		_cyl(leg, "Greave", 0.41, 0.37, 0.95, armor, Vector3(0, -1.42, 0), Vector3.ZERO, 12)
		_box(leg, "Foot", Vector3(0.62, 0.36, 0.95), iron, Vector3(0, -1.83, -0.15))

	_save(root, "res://scenes/boss.tscn")


# ================================================================ arena

func _build_arena() -> void:
	var root := Node3D.new()
	root.name = "Arena"
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234

	# niebo, mgła, światło otoczenia
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.05, 0.06, 0.11)
	sky_mat.sky_horizon_color = Color(0.32, 0.2, 0.17)
	sky_mat.ground_bottom_color = Color(0.03, 0.03, 0.04)
	sky_mat.ground_horizon_color = Color(0.25, 0.16, 0.14)
	sky_mat.sun_angle_max = 1.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.42, 0.55)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.22, 0.16, 0.15)
	env.fog_density = 0.02
	env.fog_sky_affect = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	we.environment = env
	root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Moonlight"
	sun.rotation = Vector3(deg_to_rad(-52), deg_to_rad(-35), 0)
	sun.light_color = Color(0.78, 0.82, 1.0)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	root.add_child(sun)

	# podłoga
	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.collision_layer = 1
	root.add_child(floor_body)
	var fcol := CollisionShape3D.new()
	fcol.name = "CollisionShape3D"
	fcol.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(fcol)

	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = 0.02
	noise.seed = 3
	var ntex := NoiseTexture2D.new()
	ntex.width = 256
	ntex.height = 256
	ntex.seamless = true
	ntex.noise = noise
	var grad := Gradient.new()
	grad.set_color(0, Color(0.11, 0.1, 0.1))
	grad.set_color(1, Color(0.27, 0.25, 0.24))
	ntex.color_ramp = grad
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = ntex
	stone.roughness = 0.95
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3(0.18, 0.18, 0.18)
	var nmap := NoiseTexture2D.new()
	nmap.width = 256
	nmap.height = 256
	nmap.seamless = true
	nmap.as_normal_map = true
	nmap.bump_strength = 6.0
	nmap.noise = noise
	stone.normal_enabled = true
	stone.normal_texture = nmap
	stone.normal_scale = 0.6

	var disk := CylinderMesh.new()
	disk.top_radius = 20.0
	disk.bottom_radius = 20.5
	disk.height = 0.6
	disk.radial_segments = 64
	_mesh(floor_body, "FloorMesh", disk, stone, Vector3(0, -0.3, 0))

	var outer := CylinderMesh.new()
	outer.top_radius = 90.0
	outer.bottom_radius = 90.0
	outer.height = 0.2
	outer.radial_segments = 32
	var ground_far := _mat(Color(0.08, 0.07, 0.07), 0.0, 1.0)
	_mesh(root, "OuterGround", outer, ground_far, Vector3(0, -1.2, 0))

	var line_mat := _mat(Color(0.12, 0.11, 0.11), 0.0, 1.0)
	var rune_mat := _glow(Color(1.0, 0.45, 0.12), 0.6)
	for r in [[7.6, 8.0, line_mat], [13.6, 14.0, line_mat], [2.7, 2.95, rune_mat], [19.4, 20.0, line_mat]]:
		var t := TorusMesh.new()
		t.inner_radius = r[0]
		t.outer_radius = r[1]
		t.rings = 64
		t.ring_segments = 6
		_mesh(root, "Ring%d" % int(r[0]), t, r[2], Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(1.0, 0.12, 1.0))

	# kolumny i ruiny wokół
	var pillar_mat := _mat(Color(0.46, 0.43, 0.41), 0.0, 0.9)
	pillar_mat.albedo_texture = ntex
	pillar_mat.uv1_triplanar = true
	pillar_mat.uv1_scale = Vector3(0.3, 0.3, 0.3)
	var ruins := _node(root, "Ruins")
	for i in 14:
		var ang := TAU * float(i) / 14.0 + 0.1
		var pos := Vector3(sin(ang) * 21.5, 0, cos(ang) * 21.5)
		var h := rng.randf_range(3.0, 10.0)
		if i % 4 == 1:
			h = rng.randf_range(1.2, 2.5)
		var p := _node(ruins, "Pillar%d" % i, pos)
		_box(p, "Base", Vector3(2.2, 0.6, 2.2), pillar_mat, Vector3(0, 0.3, 0))
		_cyl(p, "Shaft", 0.85, 0.95, h, pillar_mat, Vector3(0, h * 0.5 + 0.5, 0), Vector3.ZERO, 12)
		if h > 7.0:
			_box(p, "Capital", Vector3(2.0, 0.5, 2.0), pillar_mat, Vector3(0, h + 0.7, 0))
		elif h > 2.6:
			_box(p, "Broken", Vector3(1.4, 0.7, 1.2), pillar_mat, Vector3(0.2, h + 0.6, 0.1), Vector3(0.3, ang, 0.4))
	for i in 26:
		var ang := TAU * float(i) / 26.0
		var rr := rng.randf_range(23.5, 25.0)
		var hh := rng.randf_range(1.0, 3.5)
		_box(ruins, "Wall%d" % i, Vector3(5.8, hh, 1.2), pillar_mat, Vector3(sin(ang) * rr, hh * 0.5 - 0.2, cos(ang) * rr), Vector3(0, ang, rng.randf_range(-0.05, 0.05)))
	for i in 18:
		var ang := rng.randf() * TAU
		var rr := rng.randf_range(18.8, 20.5)
		var s := rng.randf_range(0.4, 1.1)
		_box(ruins, "Rubble%d" % i, Vector3(s, s * 0.7, s * 1.2), pillar_mat, Vector3(sin(ang) * rr, s * 0.3, cos(ang) * rr), Vector3(rng.randf(), rng.randf() * 3.0, rng.randf()))

	# odległe góry
	var mountain_mat := _mat(Color(0.06, 0.06, 0.08), 0.0, 1.0)
	var far := _node(root, "Mountains")
	for i in 16:
		var ang := TAU * float(i) / 16.0 + rng.randf_range(-0.1, 0.1)
		var rr := rng.randf_range(75.0, 95.0)
		var hh := rng.randf_range(10.0, 26.0)
		_cyl(far, "Peak%d" % i, rng.randf_range(0.5, 3.0), rng.randf_range(12.0, 20.0), hh, mountain_mat, Vector3(sin(ang) * rr, hh * 0.5 - 2.0, cos(ang) * rr), Vector3.ZERO, 7)

	# koksowniki z ogniem
	var brazier_mat := _mat(Color(0.2, 0.18, 0.17), 0.7, 0.5)
	var fire_mesh := SphereMesh.new()
	fire_mesh.radius = 0.12
	fire_mesh.height = 0.24
	fire_mesh.radial_segments = 6
	fire_mesh.rings = 3
	var fire_mat := _glow(Color(1.0, 0.5, 0.12), 5.0)
	fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire_mesh.material = fire_mat
	var fire_curve := Curve.new()
	fire_curve.add_point(Vector2(0, 1))
	fire_curve.add_point(Vector2(1, 0))
	for i in 4:
		var ang := TAU * float(i) / 4.0 + PI / 4.0
		var b := _node(root, "Brazier%d" % i, Vector3(sin(ang) * 18.3, 0, cos(ang) * 18.3))
		_cyl(b, "Stand", 0.12, 0.25, 1.3, brazier_mat, Vector3(0, 0.65, 0), Vector3.ZERO, 8)
		_cyl(b, "Bowl", 0.6, 0.3, 0.35, brazier_mat, Vector3(0, 1.4, 0), Vector3.ZERO, 12)
		var light := OmniLight3D.new()
		light.name = "FireLight"
		light.position = Vector3(0, 2.2, 0)
		light.light_color = Color(1.0, 0.55, 0.22)
		light.light_energy = 2.4
		light.omni_range = 10.0
		b.add_child(light)
		var fire := CPUParticles3D.new()
		fire.name = "Fire"
		fire.position = Vector3(0, 1.6, 0)
		fire.amount = 24
		fire.lifetime = 0.8
		fire.mesh = fire_mesh
		fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		fire.emission_sphere_radius = 0.25
		fire.direction = Vector3.UP
		fire.spread = 15.0
		fire.initial_velocity_min = 0.8
		fire.initial_velocity_max = 1.6
		fire.gravity = Vector3(0, 1.0, 0)
		fire.scale_amount_min = 0.8
		fire.scale_amount_max = 1.6
		fire.scale_amount_curve = fire_curve
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(fire)

	# unoszące się iskry
	var motes := CPUParticles3D.new()
	motes.name = "Embers"
	motes.position = Vector3(0, 3, 0)
	motes.amount = 70
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(22, 3, 22)
	motes.direction = Vector3(0.3, 1, 0)
	motes.spread = 40.0
	motes.initial_velocity_min = 0.2
	motes.initial_velocity_max = 0.6
	motes.gravity = Vector3(0, 0.15, 0)
	var mm := SphereMesh.new()
	mm.radius = 0.035
	mm.height = 0.07
	mm.radial_segments = 4
	mm.rings = 2
	var mmat := _glow(Color(1.0, 0.45, 0.15), 3.0)
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.material = mmat
	motes.mesh = mm
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(motes)

	_save(root, "res://scenes/arena.tscn")


# ================================================================ HUD

func _label(parent: Node, n: String, text: String, size: int, col: Color, a_top: float, a_bottom: float, o_top: float, o_bottom: float, outline: int = 6) -> Label:
	var l := Label.new()
	l.name = n
	l.text = text
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = a_top
	l.anchor_bottom = a_bottom
	l.offset_left = 20.0
	l.offset_right = -20.0
	l.offset_top = o_top
	l.offset_bottom = o_bottom
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	parent.add_child(l)
	return l


func _build_hud() -> void:
	var root := CanvasLayer.new()
	root.name = "HUD"
	var hud := Control.new()
	hud.name = "HUDRoot"
	hud.set_script(load("res://scripts/hud.gd"))
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)

	_label(hud, "Title", "STRAŻNIK RUIN", 86, Color(0.93, 0.86, 0.72), 0.0, 0.0, 70.0, 190.0, 10)
	_label(hud, "TitleSub", "Dotknij ekranu, aby rozpocząć walkę", 28, Color(0.9, 0.85, 0.78), 0.0, 0.0, 190.0, 240.0)
	_label(hud, "Hint", "", 19, Color(0.82, 0.8, 0.76), 1.0, 1.0, -130.0, -30.0, 5)
	_label(hud, "Message", "", 96, Color(0.72, 0.05, 0.05), 0.5, 0.5, -110.0, 20.0, 12)
	_label(hud, "SubMessage", "", 26, Color(0.9, 0.88, 0.84), 0.5, 0.5, 30.0, 140.0)
	var rot := _label(hud, "RotateHint", "Obróć telefon poziomo", 34, Color(1, 1, 1), 0.0, 1.0, 0.0, 0.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.05, 0.92)
	rot.add_theme_stylebox_override("normal", sb)
	rot.offset_left = 0.0
	rot.offset_right = 0.0
	rot.visible = false

	var touch := Control.new()
	touch.name = "TouchControls"
	touch.set_script(load("res://scripts/touch_controls.gd"))
	touch.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(touch)
	# napis obrotu ma być nad przyciskami
	root.move_child(hud, -1)

	_save(root, "res://scenes/hud.tscn")


# ================================================================ main

func _build_main() -> void:
	var root := Node3D.new()
	root.name = "Main"
	root.set_script(load("res://scripts/main.gd"))

	var arena: Node = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)

	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	player.position = Vector3(0, 0, 7)
	root.add_child(player)

	var boss: Node3D = load("res://scenes/boss.tscn").instantiate()
	boss.position = Vector3(0, 0, -5)
	boss.rotation = Vector3(0, PI, 0)
	root.add_child(boss)

	var rig := Node3D.new()
	rig.name = "CameraRig"
	rig.set_script(load("res://scripts/camera_rig.gd"))
	root.add_child(rig)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.fov = 62.0
	cam.far = 300.0
	cam.position = Vector3(0, 4, 14)
	rig.add_child(cam)

	var fx := Node3D.new()
	fx.name = "FX"
	fx.set_script(load("res://scripts/fx.gd"))
	root.add_child(fx)

	var hud: Node = load("res://scenes/hud.tscn").instantiate()
	root.add_child(hud)

	_save(root, "res://scenes/main.tscn")
