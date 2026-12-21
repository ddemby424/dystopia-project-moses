extends Node

func _ready() -> void:
	# Defer so autoload query parsing is done and the tree is live.
	call_deferred("_boot")

func _boot() -> void:
	var qa := GameState.qa
	if qa == "play" or qa.begins_with("level") or qa == "game":
		var lvl := GameState.current_level
		if qa == "level1":
			lvl = 1
		elif qa == "level2":
			lvl = 2
		elif qa == "level3":
			lvl = 3
		var level := preload("res://scripts/level.gd").new()
		level.level_id = lvl
		add_child(level)
		GameState.qa = ""
		return
	var title := preload("res://scripts/title.gd").new()
	title.suit_closeup = qa == "suit"
	add_child(title)
	GameState.qa = ""
