extends Node3D

var suit_closeup: bool = false
var suit: Node3D
var cam: Camera3D
var audio: ProxpAudio
var font_disp: Font
var font_mono: Font
var strobe: SpotLight3D
var t: float = 0.0

func _ready() -> void:
	_load_fonts()
	audio = ProxpAudio.new()
	add_child(audio)
	audio.play_music("res://assets/audio/title_rising_game.mp3")
	_build_world()
	_build_ui()
	GameState.mark_web("suit" if suit_closeup else "title")

func _load_fonts() -> void:
	if ResourceLoader.exists("res://assets/fonts/BigShouldersDisplay.ttf"):
		font_disp = load("res://assets/fonts/BigShouldersDisplay.ttf")
	if ResourceLoader.exists("res://assets/fonts/IBMPlexMono-Regular.ttf"):
		font_mono = load("res://assets/fonts/IBMPlexMono-Regular.ttf")

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.04, 0.035, 0.03)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.22, 0.2, 0.18)
	e.ambient_light_energy = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.12, 0.09, 0.07)
	e.fog_density = 0.018
	e.glow_enabled = true
	e.glow_intensity = 0.25
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_color = Color(1.0, 0.86, 0.7)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	add_child(sun)

	# industrial showcase bay
	ProxpGeom.box(self, Vector3(0, -0.1, 0), Vector3(18, 0.2, 14), ProxpMats.dark_steel())
	ProxpGeom.box(self, Vector3(0, 4.2, -6.8), Vector3(18, 8.6, 0.3), ProxpMats.concrete())
	ProxpGeom.box(self, Vector3(-8.8, 4.2, 0), Vector3(0.3, 8.6, 14), ProxpMats.industrial_metal())
	ProxpGeom.box(self, Vector3(8.8, 4.2, 0), Vector3(0.3, 8.6, 14), ProxpMats.industrial_metal())
	ProxpGeom.box(self, Vector3(0, 8.4, 0), Vector3(18, 0.25, 14), ProxpMats.dark_steel())
	ProxpGeom.stairs(self, Vector3(-6.5, 0, 3.2), 8, Vector3(2.2, 0.28, 0.42), Vector3(0, 0, -0.42), ProxpMats.industrial_metal())
	ProxpGeom.catwalk(self, Vector3(-4.2, 2.3, -1.4), Vector3(5.5, 0.12, 1.4), ProxpMats.dark_steel(), ProxpMats.gunmetal())
	ProxpGeom.cyl(self, Vector3(5.5, 2.2, -4.5), 0.18, 4.4, ProxpMats.rust(), true, Vector3(0, 0, 90))
	ProxpGeom.spawn_prop(self, "res://assets/props/crate.glb", Vector3(5.6, 0, -2.4), 1.1, 20)
	ProxpGeom.spawn_prop(self, "res://assets/props/barrel.glb", Vector3(6.2, 0, -1.5), 1.0, -10)
	ProxpGeom.spawn_prop(self, "res://assets/props/server_rack.glb", Vector3(-6.6, 0, -4.8), 2.1, 90)

	ProxpGeom.omni(self, Vector3(0.4, 3.2, 2.2), Color(1.0, 0.9, 0.78), 4.4, 12.0, true)
	ProxpGeom.omni(self, Vector3(-2.4, 2.0, 2.4), Color(0.75, 0.82, 0.95), 2.4, 8.0)
	ProxpGeom.omni(self, Vector3(2.2, 1.6, 1.6), Color(0.95, 0.95, 1.0), 2.0, 6.0)
	strobe = ProxpGeom.spot(self, Vector3(2.5, 6.5, 2.0), Color(0.9, 0.15, 0.1), 4.0, 14.0, 28.0)
	strobe.look_at(Vector3(0, 1.2, 0), Vector3.UP)

	suit = ProxpUtil.load_model("res://assets/models/pro_suit.glb")
	if suit:
		add_child(suit)
		ProxpUtil.fit_height(suit, 1.9)
		ProxpUtil.sit_on_ground(suit)
		suit.position = Vector3(0.4, suit.position.y, 0.2)
		suit.rotation_degrees.y = 18
		ProxpMats.dress_tree(suit, "suit")
		ProxpUtil.play_anim(suit, ["idle"])
	else:
		ProxpGeom.cyl(self, Vector3(0.4, 0.95, 0.2), 0.35, 1.9, ProxpMats.chrome())

	# metallic cannon on a plinth, kept off the close-up so the suit stays the subject
	if not suit_closeup:
		var cannon := ProxpUtil.load_model("res://assets/models/pro_cannon.glb")
		if cannon:
			add_child(cannon)
			ProxpUtil.fit_height(cannon, 0.55)
			cannon.position = Vector3(1.7, 0.85, 1.1)
			cannon.rotation_degrees = Vector3(0, -30, 12)
			ProxpMats.dress_tree(cannon, "cannon")
			ProxpGeom.box(self, Vector3(1.7, 0.35, 1.1), Vector3(0.7, 0.7, 0.7), ProxpMats.gunmetal())

	cam = Camera3D.new()
	cam.current = true
	cam.fov = 50.0 if suit_closeup else 55.0
	add_child(cam)
	_place_cam()

func _place_cam() -> void:
	if suit_closeup:
		cam.position = Vector3(1.35, 1.28, 1.85)
		cam.look_at(Vector3(0.4, 1.2, 0.15), Vector3.UP)
	else:
		cam.position = Vector3(2.8, 1.55, 3.6)
		cam.look_at(Vector3(0.35, 1.15, 0.15), Vector3.UP)

func _process(delta: float) -> void:
	t += delta
	if suit and not suit_closeup:
		suit.rotation_degrees.y = 18.0 + sin(t * 0.35) * 16.0
	if strobe:
		strobe.rotation_degrees.y = t * 70.0
		strobe.light_energy = 2.0 + absf(sin(t * 6.0)) * 5.0
	if suit_closeup:
		cam.position.x = 1.55 + sin(t * 0.25) * 0.08

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	# poster wash
	var wash := ColorRect.new()
	wash.color = Color(0.04, 0.035, 0.03, 0.28 if not suit_closeup else 0.08)
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(wash)

	var kicker := _lbl("PANDEMONIUM INC.  ·  BLACK SITE RECOVERY", 14, Color(0.95, 0.66, 0.0))
	kicker.position = Vector2(40, 28)
	root.add_child(kicker)

	var title := _lbl("proxp", 92, Color(0.93, 0.89, 0.82), true)
	title.position = Vector2(36, 52)
	root.add_child(title)
	var sub := _lbl("PRO EXPERIMENTAL PROJECT", 26, Color(0.95, 0.66, 0.0), true)
	sub.position = Vector2(42, 150)
	root.add_child(sub)
	var blurb := _lbl("Sgt. Protagonist. Metallic armor. Three sectors.\nBreach the works. Take the roof. Kill the altar.", 15, Color(0.77, 0.73, 0.66))
	blurb.position = Vector2(42, 190)
	root.add_child(blurb)

	if suit_closeup:
		var cap := _lbl("METALLIC PBR SUIT  ·  NO BODY GLOW", 16, Color(0.85, 0.86, 0.88))
		cap.position = Vector2(42, 250)
		root.add_child(cap)
		_btn(root, "BACK TO TITLE", Vector2(42, 300), func():
			GameState.qa = "title"
			get_tree().reload_current_scene()
		)
		return

	_btn(root, "START CAMPAIGN", Vector2(42, 260), func(): GameState.start_level(1, true))
	_btn(root, "LEVEL 1  ·  BREACH", Vector2(42, 312), func(): GameState.start_level(1, false))
	_btn(root, "LEVEL 2  ·  THE ROOF", Vector2(42, 364), func(): GameState.start_level(2, false))
	_btn(root, "LEVEL 3  ·  THE SANCTUM", Vector2(42, 416), func(): GameState.start_level(3, false))
	_btn(root, "SUIT SHOWCASE", Vector2(42, 468), func():
		GameState.qa = "suit"
		get_tree().reload_current_scene()
	)

	var foot := _lbl("WASD MOVE   MOUSE LOOK   SPACE JUMP   SHIFT DASH   1-4 / Q WEAPONS   CLICK FIRE\nTOUCH: LEFT STICK  ·  RIGHT DRAG LOOK  ·  FIRE / JUMP / DASH / WPN", 12, Color(0.55, 0.5, 0.44))
	foot.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	foot.offset_left = 42
	foot.offset_top = -70
	foot.offset_right = 900
	foot.offset_bottom = -20
	root.add_child(foot)

func _lbl(text: String, size: int, color: Color, display: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if display and font_disp:
		l.add_theme_font_override("font", font_disp)
	elif font_mono:
		l.add_theme_font_override("font", font_mono)
	return l

func _btn(parent: Control, text: String, pos: Vector2, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(320, 42)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 20)
	if font_disp:
		b.add_theme_font_override("font", font_disp)
	b.pressed.connect(func():
		audio.play("ui")
		cb.call()
	)
	parent.add_child(b)
