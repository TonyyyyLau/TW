extends Node3D
# BLACK DIRECTIVE: DECADES - Godot remake vertical slice
# Day 1: firing range + Ryan (skull mask), FP controls, shooting/reload/ADS, HUD, touch
var player: CharacterBody3D
var head: Node3D
var cam: Camera3D
var gun: Node3D
var yaw := 0.0
var pitch := 0.0
var ammo := 30
var reserve := 180
var reloading := 0.0
var ads := false
var score := 0
var hud: Label
var cross: Label
var targets: Array = []
var joy_vec := Vector2.ZERO
var firing := false
var fire_cd := 0.0
var mode := "menu"
var menu_layer: CanvasLayer
var menu_box: VBoxContainer
var hp := 100.0
var last_hurt := -99.0
var team_score := [0, 0]
var bots: Array = []
var city_built := false
var feed: Label
var feed_lines: Array = []
var elapsed := 0.0

func mat(c: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func box(parent: Node, pos: Vector3, size: Vector3, c: Color, rough := 0.9, metal := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat(c, rough, metal)
	mi.mesh = b
	mi.position = pos
	parent.add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	mi.add_child(sb)
	return mi

func _ready() -> void:
	# Lighting: heavy sun, cold sky
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.52, 0.60, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.52, 0.60)
	env.ambient_light_energy = 0.45
	env.fog_enabled = true
	env.fog_light_color = Color(0.55, 0.62, 0.68)
	env.fog_density = 0.003
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	add_child(we)
	_build_range()
	_build_player()
	_build_hud()
	_build_menu()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var args = OS.get_cmdline_user_args()
	if "--shot" in args: _deploy("range"); _shot()
	elif "--shot-city" in args: _deploy("city"); _shot_city()
	elif "--shot-menu" in args: _shot_menu()

func _build_range() -> void:
	# Ground asphalt dark
	box(self, Vector3(0, -0.1, 0), Vector3(80, 0.2, 80), Color(0.16, 0.17, 0.18))
	# Lane walls, backstop
	box(self, Vector3(0, 3, -32), Vector3(50, 6, 1.2), Color(0.32, 0.30, 0.28))
	box(self, Vector3(-14, 2, -10), Vector3(0.6, 4, 46), Color(0.28, 0.27, 0.26))
	box(self, Vector3(14, 2, -10), Vector3(0.6, 4, 46), Color(0.28, 0.27, 0.26))
	# Shooting benches / cover
	for i in range(5):
		box(self, Vector3(-8 + i * 4, 0.55, 6), Vector3(2.4, 1.1, 0.8), Color(0.22, 0.20, 0.18))
	# Sandbag rows (dark olive)
	for i in range(12):
		box(self, Vector3(-11 + i * 2, 0.35, -4), Vector3(1.8, 0.7, 0.9), Color(0.30, 0.32, 0.22))
	# Buildings backdrop with English fictional signs
	var signs = ["NORTHFIELD BANK", "HOTEL AURELIA", "AUTO PARTS", "CAFE MERIDIAN"]
	for i in range(4):
		var bx = -27 + i * 18
		var facades = ["Facade021A_1K-JPG_Color.jpg","Facade023A_1K-JPG_Color.jpg","Facade024A_1K-JPG_Color.jpg","Facade021A_1K-JPG_Color.jpg"]
		var bmi = box(self, Vector3(bx, 9, -42), Vector3(15, 18, 8), Color(0.7,0.68,0.64))
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = load("res://assets/" + facades[i])
		fm.albedo_color = Color(0.72,0.70,0.66)
		fm.roughness = 0.95
		fm.uv1_scale = Vector3(2,2,1)
		bmi.mesh.material = fm
		var sign := Label3D.new()
		sign.text = signs[i]
		sign.font_size = 160
		sign.pixel_size = 0.01
		sign.modulate = Color(0.9, 0.92, 0.9)
		sign.outline_size = 12
		sign.position = Vector3(bx, 13.5, -37.8)
		add_child(sign)
		# windows dark glass
		for wy in range(4):
			for wx in range(4):
				box(self, Vector3(bx - 5.4 + wx * 3.6, 4 + wy * 3.4, -37.9), Vector3(2.2, 2.0, 0.1), Color(0.08, 0.11, 0.14), 0.25, 0.4)
	# Targets at ranges
	for i in range(6):
		var t := Node3D.new()
		t.position = Vector3(-10 + i * 4, 0, -14 - (i % 3) * 6)
		add_child(t)
		box(t, Vector3(0, 0.6, 0), Vector3(0.15, 1.2, 0.15), Color(0.2, 0.2, 0.2))
		var plate = box(t, Vector3(0, 1.55, 0), Vector3(0.9, 1.1, 0.08), Color(0.55, 0.18, 0.14), 0.6, 0.3)
		plate.set_meta("target", true)
		targets.append(t)
	# Dark puddle (no white)
	var pud := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 3.2
	pm.bottom_radius = 3.2
	pm.height = 0.03
	pm.material = mat(Color(0.05, 0.07, 0.09), 0.12, 0.1)
	pud.mesh = pm
	pud.position = Vector3(5, 0.02, -1)
	pud.scale = Vector3(1.4, 1, 0.8)
	add_child(pud)
	_build_external()

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 1.0, 10)
	add_child(player)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	player.add_child(cs)
	head = Node3D.new()
	head.position = Vector3(0, 0.72, 0)
	player.add_child(head)
	cam = Camera3D.new()
	cam.fov = 75
	head.add_child(cam)
	# Ryan body (TP visible in mirror dummy beside range + FP arms/gun)
	_build_ryan(Vector3(-2.6, 0, 4.5), 3.35)
	# View gun MF rifle dark metal
	gun = Node3D.new()
	gun.position = Vector3(0.20, -0.20, -0.60)
	gun.scale = Vector3.ONE * 0.82
	cam.add_child(gun)
	box(gun, Vector3(0, 0, -0.25), Vector3(0.07, 0.11, 0.75), Color(0.07, 0.07, 0.08), 0.45, 0.6)
	box(gun, Vector3(0, -0.13, -0.12), Vector3(0.06, 0.22, 0.09), Color(0.09, 0.09, 0.10), 0.5, 0.5) # mag
	box(gun, Vector3(0, 0.09, -0.28), Vector3(0.05, 0.07, 0.16), Color(0.06, 0.06, 0.07), 0.4, 0.6) # optic
	box(gun, Vector3(-0.16, -0.10, -0.48), Vector3(0.09, 0.09, 0.22), Color(0.05, 0.05, 0.06)) # support glove
	box(gun, Vector3(0.05, -0.12, 0.02), Vector3(0.09, 0.09, 0.18), Color(0.05, 0.05, 0.06)) # grip glove

func _build_ryan(pos: Vector3, ry: float) -> void:
	# Ryan: black kit, grey-old skull mask (style kept, rebuilt), thick soldier
	var r := Node3D.new()
	r.position = pos
	r.rotation.y = ry
	add_child(r)
	var black = Color(0.06, 0.06, 0.07)
	box(r, Vector3(-0.16, 0.45, 0), Vector3(0.20, 0.9, 0.24), black) # legs
	box(r, Vector3(0.16, 0.45, 0), Vector3(0.20, 0.9, 0.24), black)
	box(r, Vector3(0, 1.18, 0), Vector3(0.56, 0.62, 0.34), black) # torso vest
	box(r, Vector3(0, 1.22, -0.22), Vector3(0.44, 0.42, 0.12), Color(0.10, 0.10, 0.11)) # plate
	box(r, Vector3(-0.38, 1.18, 0), Vector3(0.18, 0.62, 0.22), black) # arms
	box(r, Vector3(0.38, 1.18, 0), Vector3(0.18, 0.62, 0.22), black)
	# head + skull mask grey old, eye holes dark, teeth lines
	box(r, Vector3(0, 1.68, 0), Vector3(0.30, 0.36, 0.30), Color(0.13, 0.13, 0.12)) # hood
	box(r, Vector3(0, 1.66, -0.16), Vector3(0.26, 0.34, 0.05), Color(0.62, 0.60, 0.55), 0.75) # mask
	box(r, Vector3(-0.07, 1.72, -0.19), Vector3(0.07, 0.06, 0.02), Color(0.02, 0.02, 0.02))
	box(r, Vector3(0.07, 1.72, -0.19), Vector3(0.07, 0.06, 0.02), Color(0.02, 0.02, 0.02))
	for i in range(5):
		box(r, Vector3(-0.08 + i * 0.04, 1.54, -0.19), Vector3(0.015, 0.09, 0.02), Color(0.25, 0.24, 0.22))
	# NVG on forehead
	box(r, Vector3(0, 1.90, -0.14), Vector3(0.28, 0.10, 0.16), Color(0.08, 0.08, 0.09))
	var lbl := Label3D.new()
	lbl.text = "RYAN"
	lbl.font_size = 64
	lbl.modulate = Color(0, 1, 0.4)
	lbl.position = Vector3(0, 2.25, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	r.add_child(lbl)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(24, 16)
	hud.add_theme_font_size_override("font_size", 26)
	hud.add_theme_color_override("font_color", Color(0, 1, 0.4))
	layer.add_child(hud)
	cross = Label.new()
	cross.text = "+"
	cross.add_theme_font_size_override("font_size", 28)
	cross.add_theme_color_override("font_color", Color(0, 1, 0.4))
	cross.set_anchors_preset(Control.PRESET_CENTER)
	layer.add_child(cross)
	# Touch buttons (direct hit only)
	var names = [["FIRE", Vector2(1120, 520)], ["ADS", Vector2(980, 560)], ["RELOAD", Vector2(1120, 420)], ["JUMP", Vector2(980, 430)]]
	for n in names:
		var b := Button.new()
		b.text = n[0]
		b.position = n[1]
		b.size = Vector2(120, 80)
		b.modulate = Color(0.4, 1, 0.6, 0.75)
		layer.add_child(b)
		b.button_down.connect(_on_btn.bind(n[0], true))
		b.button_up.connect(_on_btn.bind(n[0], false))
	_update_hud()

func _on_btn(n: String, down: bool) -> void:
	if n == "FIRE": firing = down
	if n == "ADS": ads = down
	if n == "RELOAD" and down: _reload()
	if n == "JUMP" and down and player.is_on_floor(): player.velocity.y = 5.2

func _update_hud() -> void:
	hud.text = "BLACK DIRECTIVE: DECADES  [GODOT DAY2]\n%s  TEAM %d : %d  HP %d\nAMMO %d / %d   FPS %d" % [mode.to_upper(), team_score[0], team_score[1], int(hp), ammo, reserve, Engine.get_frames_per_second()]

func _reload() -> void:
	if reloading > 0 or ammo == 30 or reserve <= 0: return
	reloading = 1.9

func _shoot() -> void:
	if ammo <= 0:
		_reload()
		return
	ammo -= 1
	gun.position.z += 0.045
	pitch += 0.006
	var from = cam.global_position
	var to = from + -cam.global_transform.basis.z * 80.0
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.collider:
		var c = hit.collider
		if c.has_meta("bot"):
			_damage_bot(c.get_meta("bot"), 34.0, "RYAN")
		elif c.get_parent() and c.get_parent().has_meta("target"):
			score += 100
			c.get_parent().rotation.x = -1.2
			await get_tree().create_timer(1.2).timeout
			if is_instance_valid(c): c.get_parent().rotation.x = 0
	_update_hud()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * 0.0022
		pitch = clamp(pitch - e.relative.y * 0.0022, -1.35, 1.35)
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT: firing = e.pressed
		if e.button_index == MOUSE_BUTTON_RIGHT: ads = e.pressed
	if e is InputEventScreenDrag:
		if e.position.x > 640:
			yaw -= e.relative.x * 0.004
			pitch = clamp(pitch - e.relative.y * 0.004, -1.35, 1.35)
		else:
			joy_vec = (e.relative * 0.08).limit_length(1.0)
	if e is InputEventKey and e.pressed:
		if e.keycode == KEY_R: _reload()
		if e.keycode == KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	elapsed += delta
	if mode == "menu":
		return
	if hp < 100.0 and elapsed - last_hurt > 4.0:
		hp = min(100.0, hp + 22.0 * delta)
	_update_bots(delta)
	fire_cd -= delta
	if firing and fire_cd <= 0 and reloading <= 0:
		_shoot()
		fire_cd = 0.097 # ~620rpm
	if reloading > 0:
		reloading -= delta
		gun.rotation.x = sin(reloading * 3.0) * 0.35
		if reloading <= 0:
			var need = min(30 - ammo, reserve)
			ammo += need
			reserve -= need
			gun.rotation.x = 0
			_update_hud()
	player.rotation.y = yaw
	head.rotation.x = pitch
	cam.fov = lerpf(cam.fov, 52.0 if ads else 75.0, delta * 12)
	gun.position = gun.position.lerp(Vector3(0, -0.145, -0.45) if ads else Vector3(0.24, -0.22, -0.55), delta * 12)
	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W): input_dir.y -= 1
	if Input.is_key_pressed(KEY_S): input_dir.y += 1
	if Input.is_key_pressed(KEY_A): input_dir.x -= 1
	if Input.is_key_pressed(KEY_D): input_dir.x += 1
	input_dir += joy_vec
	var speed = 2.6 if ads else (6.2 if Input.is_key_pressed(KEY_SHIFT) else 4.4)
	var dir = (player.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y))
	dir.y = 0
	dir = dir.normalized() * speed if dir.length() > 0.01 else Vector3.ZERO
	player.velocity.x = dir.x
	player.velocity.z = dir.z
	if not player.is_on_floor(): player.velocity.y -= 18 * delta
	if Input.is_key_pressed(KEY_SPACE) and player.is_on_floor(): player.velocity.y = 5.2
	player.move_and_slide()
	if Engine.get_physics_frames() % 30 == 0: _update_hud()

func _notification(what):
	pass


func _glb(path: String, pos: Vector3, target_h: float, ry := 0.0) -> Node3D:
	var ps = load(path)
	if ps == null:
		push_warning("missing " + path)
		return null
	var n: Node3D = ps.instantiate()
	n.position = pos
	n.rotation.y = ry
	add_child(n)
	# auto scale by AABB height
	var aabb := AABB()
	var first := true
	var stack: Array = [n]
	while not stack.is_empty():
		var c = stack.pop_back()
		for ch in c.get_children(): stack.append(ch)
		if c is MeshInstance3D:
			var a: AABB = c.global_transform * c.get_aabb()
			if first: aabb = a; first = false
			else: aabb = aabb.merge(a)
	if not first and aabb.size.y > 0.01:
		var k = target_h / aabb.size.y
		n.scale = Vector3.ONE * k
		n.position.y = pos.y - aabb.position.y * k + pos.y * 0.0
		# ground: shift so min y at pos.y (approx, aabb measured pre-scale at pos)
		n.position.y = pos.y - (aabb.position.y - pos.y) * k
	return n

func _foliage(pos: Vector3, s: float, idx: int) -> void:
	var cols = ["foliage1.png", "foliage2.png"]
	var ops = ["Foliage001_1K-JPG_Opacity.jpg", "Foliage002_1K-JPG_Opacity.jpg"]
	for a in [0.0, PI/2.0]:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(s, s * 0.8)
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/" + cols[idx % 2])
		m.albedo_color = Color(0.42, 0.46, 0.30) # dark olive dry, no fresh green
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
		# opacity as alpha via texture is color jpg; use scissor on dark bg approximation
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
		q.material = m
		mi.mesh = q
		mi.position = pos + Vector3(0, s * 0.38, 0)
		mi.rotation.y = a + pos.x
		add_child(mi)

func _build_external() -> void:
	# External CC0 models (Mint / ambientCG), attribution in HUD credits
	_glb("res://assets/black-sedan.glb", Vector3(-9.5, 0, -8), 1.45, 0.35)
	_glb("res://assets/army-cargo-truck.glb", Vector3(10.5, 0, -18), 3.1, -0.2)
	_glb("res://assets/soldier-in-camouflage-uniform.glb", Vector3(2.8, 0, 4.5), 1.82, 3.35)
	_glb("res://assets/green-metal-dumpster.glb", Vector3(-12, 0, 2), 1.3, 0.4)
	_glb("res://assets/cast-iron-street-lamp.glb", Vector3(-12.5, 0, -14), 4.6, 0)
	_glb("res://assets/cast-iron-street-lamp.glb", Vector3(12.5, 0, -14), 4.6, 0)
	for i in range(4):
		_glb("res://assets/dovetail-wooden-crate.glb", Vector3(-11 + i * 1.3, 0, -22), 0.9, i * 0.4)
		_glb("res://assets/blue-steel-barrel.glb", Vector3(11.5, 0, -6 - i * 1.1), 0.92, i)
		_glb("res://assets/orange-traffic-cone.glb", Vector3(-6 + i * 4, 0, 8.5), 0.72, i * 0.7)
	for i in range(28):
		var x = -13.0 + float((i * 37) % 26)
		var z = -28.0 + float((i * 53) % 34)
		if abs(x) < 3.0 and z > 0: continue
		_foliage(Vector3(x, 0, z), 1.1 + float(i % 3) * 0.35, i)
	var cr := Label3D.new()
	cr.text = "ASSETS: MINT CC0 / AMBIENTCG CC0"
	cr.font_size = 48
	cr.pixel_size = 0.008
	cr.modulate = Color(0.75, 0.85, 0.75)
	cr.position = Vector3(0, 5.2, -31.2)
	add_child(cr)

func _shot() -> void:
	await get_tree().create_timer(1.5).timeout
	var img = get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/day15-range.png")
	get_tree().quit()


# ---------- DAY2: menu / campaign / multiplayer city 6v6 ----------
func _menu_btn(text: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(520, 54)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color(0, 1, 0.4))
	b.pressed.connect(fn)
	menu_box.add_child(b)
	return b

func _menu_title(t: String) -> void:
	for c in menu_box.get_children(): c.queue_free()
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", Color(0, 1, 0.4))
	menu_box.add_child(l)

func _build_menu() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 10
	add_child(menu_layer)
	var bg := ColorRect.new()
	bg.color = Color(0.016, 0.04, 0.024, 0.92)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(bg)
	menu_box = VBoxContainer.new()
	menu_box.position = Vector2(90, 70)
	menu_box.add_theme_constant_override("separation", 12)
	menu_layer.add_child(menu_box)
	_show_main_menu()

func _show_main_menu() -> void:
	_menu_title("BLACK DIRECTIVE: DECADES")
	_menu_btn("CAMPAIGN", _show_campaign)
	_menu_btn("MULTIPLAYER", _show_maps)
	_menu_btn("FIRING RANGE", func(): _deploy("range"))
	var l := Label.new()
	l.text = "GODOT DAY2 - WASD/MOUSE OR TOUCH - ASSETS MINT CC0 / AMBIENTCG CC0"
	l.add_theme_color_override("font_color", Color(0.6, 0.9, 0.7))
	menu_box.add_child(l)

func _show_campaign() -> void:
	_menu_title("CAMPAIGN")
	var chapters = ["DESCENT DAY", "ROUTINE INSPECTION", "RELAY STATION 7492-B", "DARK VALLEY", "NEON NOOSE", "DARK TIDE", "EYE OF DEATH", "SCORCHED CONVOY", "OVERTIME PAY"]
	for i in range(chapters.size()):
		var idx = i
		var label = chapters[i] + ("" if i == 0 else "  [IN PRODUCTION]")
		_menu_btn(label, func(): _deploy("range") if idx == 0 else _show_campaign())
	_menu_btn("BACK", _show_main_menu)

func _show_maps() -> void:
	_menu_title("MULTIPLAYER 6V6")
	_menu_btn("CITY STREET", func(): _deploy("city"))
	_menu_btn("FIRING RANGE", func(): _deploy("range"))
	_menu_btn("BORDER VILLAGE  [IN PRODUCTION]", _show_maps)
	_menu_btn("RAIN CARGO STATION  [IN PRODUCTION]", _show_maps)
	_menu_btn("OFFICE TOWER  [IN PRODUCTION]", _show_maps)
	_menu_btn("BACK", _show_main_menu)

func _deploy(m: String) -> void:
	mode = m
	menu_layer.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hp = 100.0
	if m == "city":
		if not city_built: _build_city()
		player.position = Vector3(200, 1.0, 26)
		yaw = 0.0
	else:
		player.position = Vector3(0, 1.0, 10)
		yaw = 0.0
	_update_hud()

func _feed_add(t: String) -> void:
	feed_lines.append(t)
	if feed_lines.size() > 4: feed_lines.pop_front()
	if feed: feed.text = "\n".join(feed_lines)

func _build_city() -> void:
	city_built = true
	var ox = 200.0
	box(self, Vector3(ox, -0.1, 0), Vector3(70, 0.2, 90), Color(0.14, 0.145, 0.15))
	# street buildings both sides, facades, fictional signs
	var signs = ["MERIDIAN HOTEL", "NORTHFIELD BANK", "AUTO PARTS", "CAFE MERIDIAN", "HOTEL AURELIA", "CITY CLINIC"]
	for i in range(6):
		var side = -1.0 if i % 2 == 0 else 1.0
		var bz = -32.0 + float(i / 2) * 30.0 + (8.0 if side > 0 else 0.0)
		var bx = ox + side * 22.0
		var bmi = box(self, Vector3(bx, 10, bz), Vector3(18, 20, 24), Color(0.66, 0.64, 0.60))
		var fm := StandardMaterial3D.new()
		fm.albedo_texture = load("res://assets/Facade0" + ["21A", "23A", "24A"][i % 3] + "_1K-JPG_Color.jpg")
		fm.albedo_color = Color(0.42, 0.41, 0.39)
		fm.roughness = 0.95
		fm.uv1_scale = Vector3(2, 2, 1)
		bmi.mesh.material = fm
		var sign := Label3D.new()
		sign.text = signs[i]
		sign.font_size = 96
		sign.pixel_size = 0.01
		sign.modulate = Color(0.9, 0.92, 0.9)
		sign.position = Vector3(bx - side * 9.2, 14, bz)
		sign.rotation.y = -side * PI / 2.0
		add_child(sign)
		for wy in range(4):
			for wz in range(4):
				box(self, Vector3(bx - side * 9.05, 3.5 + wy * 4.2, bz - 8.4 + wz * 5.6), Vector3(0.1, 2.4, 3.2), Color(0.07, 0.10, 0.13), 0.25, 0.4)
	# cover: cars, truck, dumpster, crates, barrels, sandbags, lamps
	_glb("res://assets/black-sedan.glb", Vector3(ox - 5, 0, -6), 1.45, 0.2)
	_glb("res://assets/black-sedan.glb", Vector3(ox + 6, 0, 12), 1.45, -0.4)
	_glb("res://assets/army-cargo-truck.glb", Vector3(ox + 4, 0, -22), 3.1, 0.1)
	_glb("res://assets/green-metal-dumpster.glb", Vector3(ox - 10, 0, 6), 1.3, 0.4)
	_glb("res://assets/cast-iron-street-lamp.glb", Vector3(ox - 11, 0, -14), 4.6, 0)
	_glb("res://assets/cast-iron-street-lamp.glb", Vector3(ox + 11, 0, 2), 4.6, 0)
	for i in range(5):
		_glb("res://assets/dovetail-wooden-crate.glb", Vector3(ox - 8 + i * 4.0, 0, -2 + (i % 2) * 14), 0.9, i * 0.5)
		_glb("res://assets/blue-steel-barrel.glb", Vector3(ox + 9, 0, -10 + i * 5.0), 0.92, i)
		box(self, Vector3(ox - 9 + i * 4.5, 0.35, 18 - (i % 2) * 30), Vector3(1.8, 0.7, 0.9), Color(0.30, 0.32, 0.22))
	for i in range(20):
		_foliage(Vector3(ox - 12.0 + float((i * 29) % 24), 0, -34.0 + float((i * 41) % 68)), 1.0, i)
	# end walls
	box(self, Vector3(ox, 3, -40), Vector3(60, 6, 1.2), Color(0.30, 0.29, 0.27))
	box(self, Vector3(ox, 3, 40), Vector3(60, 6, 1.2), Color(0.30, 0.29, 0.27))
	# 6v6: player + 5 allies vs 6 enemies, same brain both teams
	for i in range(5): _spawn_bot(0, Vector3(ox - 8 + i * 4.0, 0, 30))
	for i in range(6): _spawn_bot(1, Vector3(ox - 10 + i * 4.0, 0, -30))
	feed = Label.new()
	feed.position = Vector2(24, 110)
	feed.add_theme_font_size_override("font_size", 20)
	feed.add_theme_color_override("font_color", Color(0.85, 0.95, 0.85))
	hud.get_parent().add_child(feed)
	_feed_add("CITY STREET 6V6 - FIRST TO 60")

func _spawn_bot(team: int, pos: Vector3) -> void:
	var body := CharacterBody3D.new()
	body.position = pos + Vector3(0, 0.1, 0)
	add_child(body)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	body.add_child(cs)
	var ps = load("res://assets/soldier-in-camouflage-uniform.glb")
	var model: Node3D = ps.instantiate()
	body.add_child(model)
	# scale model to 1.82m by AABB
	var aabb := AABB()
	var first := true
	var stack: Array = [model]
	while not stack.is_empty():
		var c = stack.pop_back()
		for ch in c.get_children(): stack.append(ch)
		if c is MeshInstance3D:
			var a: AABB = c.global_transform * c.get_aabb()
			if first: aabb = a; first = false
			else: aabb = aabb.merge(a)
	if not first and aabb.size.y > 0.01:
		var k = 1.82 / aabb.size.y
		model.scale = Vector3.ONE * k
		model.position.y = -(aabb.position.y - pos.y) * k
	var lbl := Label3D.new()
	lbl.text = "ALLY" if team == 0 else "HOSTILE"
	lbl.font_size = 56
	lbl.modulate = Color(0.4, 0.75, 1.0) if team == 0 else Color(1.0, 0.25, 0.2)
	lbl.position = Vector3(0, 2.15, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	body.add_child(lbl)
	var bot = {"body": body, "team": team, "hp": 100.0, "cd": randf() * 0.8, "spawn": pos, "name": ("ALLY-%d" % bots.size()) if team == 0 else ("HOSTILE-%d" % bots.size())}
	body.set_meta("bot", bot)
	bots.append(bot)

func _los(from: Vector3, to: Vector3, exclude: Array) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = exclude
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty()

func _damage_bot(bot: Dictionary, dmg: float, by: String) -> void:
	if bot.hp <= 0: return
	bot.hp -= dmg
	if bot.hp <= 0:
		team_score[1 - bot.team] += 1
		_feed_add("%s DOWN %s  [%d:%d]" % [by, bot.name, team_score[0], team_score[1]])
		bot.body.position = bot.spawn + Vector3(0, 0.1, 0)
		bot.hp = 100.0
		_update_hud()

func _damage_player(dmg: float, by: String) -> void:
	hp -= dmg
	last_hurt = elapsed
	if hp <= 0:
		team_score[1] += 1
		_feed_add("%s DOWN RYAN  [%d:%d]" % [by, team_score[0], team_score[1]])
		player.position = Vector3(200, 1.0, 30)
		hp = 100.0
		ammo = 30
	_update_hud()

func _update_bots(delta: float) -> void:
	if mode != "city": return
	for bot in bots:
		var body: CharacterBody3D = bot.body
		# nearest visible enemy (player counts same as ally, no priority)
		var best_pos := Vector3.ZERO
		var best_dist := 55.0
		var best_bot = null
		var eye = body.global_position + Vector3(0, 1.6, 0)
		if bot.team == 1:
			var d = eye.distance_to(player.global_position + Vector3(0, 1.4, 0))
			if d < best_dist and _los(eye, player.global_position + Vector3(0, 1.4, 0), [body.get_rid()]):
				best_dist = d
				best_pos = player.global_position
				best_bot = "player"
		for other in bots:
			if other.team == bot.team: continue
			var op = other.body.global_position + Vector3(0, 1.4, 0)
			var d2 = eye.distance_to(op)
			if d2 < best_dist and _los(eye, op, [body.get_rid(), other.body.get_rid()]):
				best_dist = d2
				best_pos = other.body.global_position
				best_bot = other
		var goal: Vector3
		if best_bot != null:
			goal = best_pos
			body.rotation.y = lerp_angle(body.rotation.y, atan2(-(goal.x - body.global_position.x), -(goal.z - body.global_position.z)), delta * 6.0)
			bot.cd -= delta
			if bot.cd <= 0:
				bot.cd = 0.55 + randf() * 0.5
				if randf() < clamp(0.85 - best_dist * 0.012, 0.25, 0.8):
					if best_bot is String: _damage_player(9.0, bot.name)
					else: _damage_bot(best_bot, 12.0, bot.name)
			if best_dist < 14.0:
				body.velocity = Vector3.ZERO
				body.move_and_slide()
				continue
		else:
			goal = Vector3(200.0 + sin(elapsed * 0.3 + bots.find(bot)) * 8.0, 0, -28.0 if bot.team == 0 else 28.0)
		var dir = goal - body.global_position
		dir.y = 0
		if dir.length() > 1.2:
			dir = dir.normalized()
			body.rotation.y = lerp_angle(body.rotation.y, atan2(-dir.x, -dir.z), delta * 5.0)
			body.velocity.x = dir.x * 3.6
			body.velocity.z = dir.z * 3.6
		else:
			body.velocity.x = 0
			body.velocity.z = 0
		body.velocity.y = -4.0 if not body.is_on_floor() else -0.5
		body.move_and_slide()

func _shot_city() -> void:
	await get_tree().create_timer(6.0).timeout
	var img = get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/day2-city.png")
	print("DAY2 CITY bots=", bots.size(), " score=", team_score, " hp=", hp)
	get_tree().quit()

func _shot_menu() -> void:
	await get_tree().create_timer(1.5).timeout
	var img = get_viewport().get_texture().get_image()
	img.save_png("res://screenshots/day2-menu.png")
	get_tree().quit()
