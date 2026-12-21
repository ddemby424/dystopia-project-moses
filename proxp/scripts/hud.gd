extends CanvasLayer
class_name ProxpHud

var player: ProxpPlayer
var health_bar: ColorRect
var health_lbl: Label
var weapon_lbl: Label
var ammo_lbl: Label
var heat_bar: ColorRect
var obj_lbl: Label
var hitmarker: Label
var pause_root: Control
var death_root: Control
var win_root: Control
var touch_root: Control
var sens_slider: HSlider
var touch_opt: OptionButton
var stick_base: ColorRect
var stick_knob: ColorRect
var look_id: int = -1
var stick_id: int = -1
var stick_origin: Vector2 = Vector2.ZERO
var paused: bool = false
var font_disp: Font
var font_mono: Font
var on_retry: Callable
var on_next: Callable
var on_title: Callable
var level_name: String = ""
var boss_bar: ColorRect
var boss_wrap: Control
var hit_t: float = 0.0

func setup(p: ProxpPlayer, title: String) -> void:
	player = p
	level_name = title
	layer = 20
	_load_fonts()
	_build()
	player.hit_enemy.connect(_on_hit)
	player.died.connect(_on_dead)

func _load_fonts() -> void:
	if ResourceLoader.exists("res://assets/fonts/BigShouldersDisplay.ttf"):
		font_disp = load("res://assets/fonts/BigShouldersDisplay.ttf")
	if ResourceLoader.exists("res://assets/fonts/IBMPlexMono-Regular.ttf"):
		font_mono = load("res://assets/fonts/IBMPlexMono-Regular.ttf")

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

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# crosshair
	var ch := _lbl("+", 22, Color(0.93, 0.89, 0.82))
	ch.set_anchors_preset(Control.PRESET_CENTER)
	ch.offset_left = -8
	ch.offset_top = -14
	root.add_child(ch)
	hitmarker = _lbl("×", 28, Color(0.95, 0.2, 0.15))
	hitmarker.set_anchors_preset(Control.PRESET_CENTER)
	hitmarker.offset_left = -10
	hitmarker.offset_top = -18
	hitmarker.visible = false
	root.add_child(hitmarker)

	health_lbl = _lbl("ARMOR 100", 16, Color(0.93, 0.89, 0.82))
	health_lbl.position = Vector2(24, 18)
	root.add_child(health_lbl)
	var hb := ColorRect.new()
	hb.color = Color(0.12, 0.1, 0.09, 0.8)
	hb.position = Vector2(24, 42)
	hb.size = Vector2(220, 10)
	root.add_child(hb)
	health_bar = ColorRect.new()
	health_bar.color = Color(0.78, 0.12, 0.12)
	health_bar.position = Vector2(24, 42)
	health_bar.size = Vector2(220, 10)
	root.add_child(health_bar)

	obj_lbl = _lbl(level_name, 15, Color(0.95, 0.66, 0.0))
	obj_lbl.position = Vector2(24, 60)
	root.add_child(obj_lbl)

	weapon_lbl = _lbl("PULSE", 22, Color(0.93, 0.89, 0.82), true)
	weapon_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	weapon_lbl.offset_left = 24
	weapon_lbl.offset_top = -78
	weapon_lbl.offset_right = 280
	weapon_lbl.offset_bottom = -48
	root.add_child(weapon_lbl)
	ammo_lbl = _lbl("", 14, Color(0.77, 0.73, 0.66))
	ammo_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ammo_lbl.offset_left = 24
	ammo_lbl.offset_top = -46
	ammo_lbl.offset_right = 320
	ammo_lbl.offset_bottom = -22
	root.add_child(ammo_lbl)
	heat_bar = ColorRect.new()
	heat_bar.color = Color(0.95, 0.66, 0.0)
	heat_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	heat_bar.offset_left = 24
	heat_bar.offset_top = -18
	heat_bar.offset_right = 24
	heat_bar.offset_bottom = -10
	root.add_child(heat_bar)

	boss_wrap = Control.new()
	boss_wrap.visible = false
	boss_wrap.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_wrap.offset_left = -180
	boss_wrap.offset_right = 180
	boss_wrap.offset_top = 18
	boss_wrap.offset_bottom = 48
	root.add_child(boss_wrap)
	var bl := _lbl("MINOTAUR", 14, Color(0.95, 0.3, 0.22))
	boss_wrap.add_child(bl)
	var bbg := ColorRect.new()
	bbg.color = Color(0.1, 0.08, 0.07, 0.85)
	bbg.position = Vector2(0, 20)
	bbg.size = Vector2(360, 10)
	boss_wrap.add_child(bbg)
	boss_bar = ColorRect.new()
	boss_bar.color = Color(0.78, 0.12, 0.12)
	boss_bar.position = Vector2(0, 20)
	boss_bar.size = Vector2(360, 10)
	boss_wrap.add_child(boss_bar)

	_build_touch(root)
	_build_pause(root)
	_build_end(root)

func _build_touch(root: Control) -> void:
	touch_root = Control.new()
	touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch_root.mouse_filter = Control.MOUSE_FILTER_STOP
	touch_root.visible = GameState.wants_touch()
	root.add_child(touch_root)

	stick_base = ColorRect.new()
	stick_base.color = Color(0.93, 0.89, 0.82, 0.12)
	stick_base.size = Vector2(140, 140)
	stick_base.position = Vector2(36, 0)
	stick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stick_base.offset_left = 36
	stick_base.offset_top = -190
	stick_base.offset_right = 176
	stick_base.offset_bottom = -50
	touch_root.add_child(stick_base)
	stick_knob = ColorRect.new()
	stick_knob.color = Color(0.95, 0.66, 0.0, 0.55)
	stick_knob.size = Vector2(56, 56)
	stick_knob.position = Vector2(42, 42)
	stick_base.add_child(stick_knob)

	_touch_btn(touch_root, "FIRE", Vector2(-150, -150), func(): player.fire_held = true, func(): player.fire_held = false)
	_touch_btn(touch_root, "JUMP", Vector2(-250, -90), func(): player.jump_queued = true, func(): pass)
	_touch_btn(touch_root, "DASH", Vector2(-150, -250), func(): player.dash_queued = true, func(): pass)
	_touch_btn(touch_root, "WPN", Vector2(-250, -200), func(): player.cycle_weapon(1), func(): pass)
	_touch_btn(touch_root, "II", Vector2(-70, 24), func(): toggle_pause(), func(): pass, true)

	touch_root.gui_input.connect(_on_touch_gui)

func _touch_btn(parent: Control, text: String, offset: Vector2, down: Callable, up: Callable, top: bool = false) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(84, 64)
	if top:
		b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		b.offset_left = offset.x
		b.offset_top = offset.y
		b.offset_right = offset.x + 64
		b.offset_bottom = offset.y + 48
	else:
		b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		b.offset_left = offset.x
		b.offset_top = offset.y
		b.offset_right = offset.x + 84
		b.offset_bottom = offset.y + 64
	b.add_theme_font_size_override("font_size", 16)
	if font_mono:
		b.add_theme_font_override("font", font_mono)
	b.button_down.connect(down)
	b.button_up.connect(up)
	parent.add_child(b)

func _on_touch_gui(event: InputEvent) -> void:
	var size := touch_root.size
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			if e.position.x < size.x * 0.42 and e.position.y > size.y * 0.45:
				stick_id = e.index
				stick_origin = e.position
			elif e.position.x > size.x * 0.42:
				look_id = e.index
		else:
			if e.index == stick_id:
				stick_id = -1
				player.move_touch = Vector2.ZERO
				stick_knob.position = Vector2(42, 42)
			if e.index == look_id:
				look_id = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == stick_id:
			var v := (d.position - stick_origin) / 70.0
			player.move_touch = v.limit_length(1.0)
			stick_knob.position = Vector2(42, 42) + player.move_touch * 40.0
		elif d.index == look_id:
			player.add_look(d.relative)

func _build_pause(root: Control) -> void:
	pause_root = Control.new()
	pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.visible = false
	pause_root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(pause_root)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.035, 0.03, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.add_child(dim)
	var title := _lbl("PAUSED", 48, Color(0.93, 0.89, 0.82), true)
	title.position = Vector2(48, 48)
	pause_root.add_child(title)
	var s := _lbl("LOOK SENSITIVITY", 14, Color(0.77, 0.73, 0.66))
	s.position = Vector2(48, 130)
	pause_root.add_child(s)
	sens_slider = HSlider.new()
	sens_slider.min_value = 0.0008
	sens_slider.max_value = 0.006
	sens_slider.step = 0.0001
	sens_slider.value = GameState.mouse_sens
	sens_slider.position = Vector2(48, 156)
	sens_slider.size = Vector2(280, 24)
	sens_slider.value_changed.connect(func(v): GameState.mouse_sens = v)
	pause_root.add_child(sens_slider)
	var t := _lbl("TOUCH CONTROLS", 14, Color(0.77, 0.73, 0.66))
	t.position = Vector2(48, 200)
	pause_root.add_child(t)
	touch_opt = OptionButton.new()
	touch_opt.add_item("AUTO", 0)
	touch_opt.add_item("ON", 1)
	touch_opt.add_item("OFF", 2)
	touch_opt.position = Vector2(48, 226)
	touch_opt.size = Vector2(180, 32)
	touch_opt.item_selected.connect(func(i):
		GameState.touch_mode = ["auto", "on", "off"][i]
		touch_root.visible = GameState.wants_touch()
	)
	pause_root.add_child(touch_opt)
	_menu_btn(pause_root, "RESUME", Vector2(48, 290), toggle_pause)
	_menu_btn(pause_root, "RETRY", Vector2(48, 340), func():
		get_tree().paused = false
		if on_retry.is_valid():
			on_retry.call()
	)
	_menu_btn(pause_root, "TITLE", Vector2(48, 390), func():
		get_tree().paused = false
		if on_title.is_valid():
			on_title.call()
	)

func _build_end(root: Control) -> void:
	death_root = _end_panel(root, "SUIT BREACH", "RETRY")
	win_root = _end_panel(root, "SECTOR CLEAR", "CONTINUE")

func _end_panel(root: Control, heading: String, action: String) -> Control:
	var p := Control.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.visible = false
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(p)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.03, 0.84)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.add_child(dim)
	var h := _lbl(heading, 52, Color(0.93, 0.89, 0.82), true)
	h.position = Vector2(48, 80)
	p.add_child(h)
	_menu_btn(p, action, Vector2(48, 180), func():
		if heading.begins_with("SUIT"):
			if on_retry.is_valid():
				on_retry.call()
		else:
			if on_next.is_valid():
				on_next.call()
	)
	_menu_btn(p, "TITLE", Vector2(48, 230), func():
		if on_title.is_valid():
			on_title.call()
	)
	return p

func _menu_btn(parent: Control, text: String, pos: Vector2, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(220, 40)
	b.add_theme_font_size_override("font_size", 18)
	if font_disp:
		b.add_theme_font_override("font", font_disp)
	b.pressed.connect(cb)
	parent.add_child(b)

func toggle_pause() -> void:
	paused = not paused
	pause_root.visible = paused
	get_tree().paused = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused or GameState.wants_touch() else Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		if death_root.visible or win_root.visible:
			return
		toggle_pause()

func _process(delta: float) -> void:
	if player == null:
		return
	health_lbl.text = "ARMOR %d" % int(player.health)
	health_bar.size.x = 220.0 * (player.health / player.max_health)
	weapon_lbl.text = ProxpPlayer.WEAPONS[player.weapon]
	match player.weapon:
		0:
			ammo_lbl.text = "CAPACITOR  ∞"
		1:
			ammo_lbl.text = "ROCKETS  %d" % player.rockets
		2:
			ammo_lbl.text = "EMP CELLS  %d" % player.emp_cells
		3:
			ammo_lbl.text = "HEAT  %d%%" % int(player.heat * 100.0)
	heat_bar.size.x = 180.0 * player.heat if player.weapon == 3 else 0.0
	hit_t = maxf(0.0, hit_t - delta)
	hitmarker.visible = hit_t > 0.0
	var bosses := get_tree().get_nodes_in_group("boss")
	if bosses.size() > 0 and bosses[0] is ProxpBoss:
		var b: ProxpBoss = bosses[0]
		boss_wrap.visible = true
		boss_bar.size.x = 360.0 * maxf(0.0, b.health / b.max_health)
	else:
		boss_wrap.visible = false

func _on_hit(_killed: bool) -> void:
	hit_t = 0.12

func _on_dead() -> void:
	death_root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func show_win(text: String) -> void:
	win_root.visible = true
	var labels := win_root.get_children()
	for c in labels:
		if c is Label:
			c.text = text
			break
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func set_objective(t: String) -> void:
	obj_lbl.text = t
