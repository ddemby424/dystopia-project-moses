extends Node

signal settings_changed

var mouse_sens: float = 0.0024
var touch_sens: float = 0.0042
var touch_mode: String = "auto" # auto | on | off
var invert_y: bool = false
var campaign: bool = true
var current_level: int = 1
var score: int = 0
var qa: String = ""

func _ready() -> void:
	_read_web_query()
	_read_cmdline()

func _apply_qa(token: String) -> void:
	if token == "qa=title" or token == "title":
		qa = "title"
	elif token == "qa=suit" or token == "suit":
		qa = "suit"
	elif token == "qa=level1" or token == "level1":
		qa = "level1"
		current_level = 1
	elif token == "qa=level2" or token == "level2":
		qa = "level2"
		current_level = 2
	elif token == "qa=level3" or token == "level3":
		qa = "level3"
		current_level = 3
	elif token == "qa=game" or token == "game":
		qa = "game"
		current_level = 1

func _read_cmdline() -> void:
	for a in OS.get_cmdline_user_args():
		_apply_qa(str(a).trim_prefix("--"))
	for a in OS.get_cmdline_args():
		if str(a).begins_with("--qa=") or str(a) in ["--level1", "--level2", "--level3", "--suit"]:
			_apply_qa(str(a).trim_prefix("--"))

func _read_web_query() -> void:
	if not OS.has_feature("web"):
		return
	var search := str(JavaScriptBridge.eval("window.location.search || ''", true))
	if "qa=title" in search:
		_apply_qa("title")
	elif "qa=suit" in search:
		_apply_qa("suit")
	elif "qa=level1" in search:
		_apply_qa("level1")
	elif "qa=level2" in search:
		_apply_qa("level2")
	elif "qa=level3" in search:
		_apply_qa("level3")
	elif "qa=game" in search:
		_apply_qa("game")

func wants_touch() -> bool:
	if touch_mode == "on":
		return true
	if touch_mode == "off":
		return false
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("web"):
		var coarse: Variant = JavaScriptBridge.eval("window.matchMedia && window.matchMedia('(pointer: coarse)').matches", true)
		if coarse:
			return true
		var mobile: Variant = JavaScriptBridge.eval("/Android|iPhone|iPad|Mobile|Fold/i.test(navigator.userAgent)", true)
		if mobile:
			return true
	return false

func mark_web(scene: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.PROXP_SCENE = %s; window.PROXP_READY = true;" % JSON.stringify(scene), true)

func go_title() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/boot.tscn")

func start_level(level: int, from_campaign: bool = true) -> void:
	campaign = from_campaign
	current_level = clampi(level, 1, 3)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/boot.tscn")
	# boot reads current_level; set a flag so it skips title
	qa = "play"
