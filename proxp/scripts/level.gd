extends Node3D

var level_id: int = 1
var nav: NavigationRegion3D
var world: Node3D
var player: ProxpPlayer
var hud: ProxpHud
var audio: ProxpAudio
var strobes: Array = []
var searchlights: Array = []
var t: float = 0.0
var cleared: bool = false
var spawn: Vector3 = Vector3(0, 1.1, 8)
var look_yaw: float = 180.0
var objective: String = ""
var qa_cam: Camera3D

func _ready() -> void:
	audio = ProxpAudio.new()
	add_child(audio)
	nav = NavigationRegion3D.new()
	add_child(nav)
	world = Node3D.new()
	nav.add_child(world)
	match level_id:
		2:
			_build_level2()
			audio.play_music("res://assets/audio/combat_killers.mp3")
		3:
			_build_level3()
			audio.play_music("res://assets/audio/boss_aggressor.mp3")
		_:
			_build_level1()
			audio.play_music("res://assets/audio/pyro.mp3")
	await get_tree().physics_frame
	_bake_nav()
	_spawn_player()
	_spawn_pickups()
	match level_id:
		2:
			_spawn_l2_enemies()
		3:
			_spawn_l3_enemies()
		_:
			_spawn_l1_enemies()
	hud = ProxpHud.new()
	add_child(hud)
	hud.setup(player, objective)
	hud.on_retry = func(): GameState.start_level(level_id, GameState.campaign)
	hud.on_title = func(): GameState.go_title()
	hud.on_next = _advance
	if OS.has_feature("web"):
		var search := str(JavaScriptBridge.eval("window.location.search || ''", true))
		if "qa=level" in search:
			_qa_overview()
	GameState.mark_web("level%d" % level_id)

func _bake_nav() -> void:
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 50.0
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav.navigation_mesh = nm
	nav.bake_navigation_mesh(false)

func _spawn_player() -> void:
	player = ProxpPlayer.new()
	player.audio = audio
	world.add_child(player)
	player.global_position = spawn
	player.yaw = deg_to_rad(look_yaw)
	player.died.connect(func(): audio.play("hurt"))

func _spawn_enemy(kind: String, pos: Vector3) -> void:
	var e := ProxpEnemy.new()
	world.add_child(e)
	e.global_position = pos
	e.audio = audio
	e.setup(kind, player)

func _spawn_boss(pos: Vector3) -> void:
	var b := ProxpBoss.new()
	world.add_child(b)
	b.global_position = pos
	b.audio = audio
	b.setup(player)
	b.defeated.connect(_on_boss_down)

func _pickup(pos: Vector3, kind: String) -> void:
	var a := Area3D.new()
	a.position = pos
	a.collision_layer = 0
	a.collision_mask = 2
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.55
	cs.shape = sh
	a.add_child(cs)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.18
	sm.height = 0.36
	mi.mesh = sm
	var col := Color(0.8, 0.15, 0.12) if kind == "health" else (Color(0.85, 0.55, 0.12) if kind == "rocket" else Color(0.35, 0.6, 0.9))
	mi.material_override = ProxpMats.pbr(col, 0.4, 0.3)
	a.add_child(mi)
	a.body_entered.connect(func(body):
		if body is ProxpPlayer:
			if kind == "health":
				body.heal(35)
			elif kind == "rocket":
				body.give_rockets(3)
			else:
				body.give_cells(10)
			a.queue_free()
	)
	world.add_child(a)

func _spawn_pickups() -> void:
	match level_id:
		2:
			_pickup(spawn + Vector3(3, 0.5, -2), "health")
			_pickup(Vector3(8, 5.4, -6), "rocket")
			_pickup(Vector3(-6, 9.4, -14), "emp")
		3:
			_pickup(Vector3(6, 0.5, 8), "health")
			_pickup(Vector3(-10, 6.4, 0), "rocket")
			_pickup(Vector3(10, 6.4, 0), "emp")
		_:
			_pickup(spawn + Vector3(2, 0.5, -3), "health")
			_pickup(Vector3(10, 4.4, -4), "rocket")
			_pickup(Vector3(-8, 8.4, -10), "emp")

func _env(bg: Color, fog: Color, fog_d: float, ambient: Color, sun_rot: Vector3, sun_col: Color, sun_e: float) -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = bg
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambient
	e.ambient_light_energy = 1.15
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = fog
	e.fog_density = fog_d
	e.glow_enabled = true
	e.glow_intensity = 0.28
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = sun_rot
	sun.light_color = sun_col
	sun.light_energy = sun_e
	sun.shadow_enabled = true
	add_child(sun)

func _strobe(pos: Vector3) -> void:
	var s := ProxpGeom.spot(world, pos, Color(0.95, 0.12, 0.08), 5.0, 16.0, 26.0)
	s.look_at(pos + Vector3(0, -4, 2), Vector3.UP)
	strobes.append(s)
	ProxpGeom.cyl(world, pos + Vector3(0, 0.15, 0), 0.12, 0.2, ProxpMats.emissive_lamp(Color(0.8, 0.1, 0.08), 1.5), false)

func _search(pos: Vector3) -> void:
	var s := ProxpGeom.spot(world, pos, Color(0.85, 0.9, 1.0), 8.0, 40.0, 18.0)
	searchlights.append(s)

# ---------------- LEVEL 1: BREACH / INDUSTRIAL ----------------
func _build_level1() -> void:
	objective = "LEVEL 1  ·  BREACH  —  clear the industrial sector"
	spawn = Vector3(0, 1.1, 16)
	look_yaw = 180
	_env(Color(0.1, 0.09, 0.08), Color(0.18, 0.12, 0.08), 0.008, Color(0.42, 0.34, 0.26), Vector3(-50, 30, 0), Color(1.0, 0.82, 0.62), 1.7)

	# ground loading bay
	ProxpGeom.box(world, Vector3(0, -0.15, 0), Vector3(48, 0.3, 44), ProxpMats.concrete())
	ProxpGeom.box(world, Vector3(0, 0.02, 0), Vector3(10, 0.04, 44), ProxpMats.hazard())
	# perimeter walls with varied height
	ProxpGeom.box(world, Vector3(0, 5, -22), Vector3(48, 10, 0.5), ProxpMats.industrial_metal())
	ProxpGeom.box(world, Vector3(0, 4, 22), Vector3(48, 8, 0.5), ProxpMats.concrete())
	ProxpGeom.box(world, Vector3(-24, 6, 0), Vector3(0.5, 12, 44), ProxpMats.industrial_metal())
	ProxpGeom.box(world, Vector3(24, 5.5, 0), Vector3(0.5, 11, 44), ProxpMats.concrete())
	# loading dock pit edge
	ProxpGeom.box(world, Vector3(-16, 0.6, 12), Vector3(10, 1.2, 8), ProxpMats.dark_steel())
	ProxpGeom.ramp(world, Vector3(-16, 0.7, 6.2), Vector3(6, 0.25, 5.5), -18, ProxpMats.industrial_metal())

	# mid catwalk ring around open shaft
	ProxpGeom.box(world, Vector3(0, -1.4, -2), Vector3(10, 2.4, 10), ProxpMats.dark_steel()) # shaft pit
	ProxpGeom.catwalk(world, Vector3(0, 4.0, -8.2), Vector3(18, 0.18, 1.6), ProxpMats.dark_steel(), ProxpMats.gunmetal())
	ProxpGeom.catwalk(world, Vector3(0, 4.0, 4.2), Vector3(18, 0.18, 1.6), ProxpMats.dark_steel(), ProxpMats.gunmetal())
	ProxpGeom.catwalk(world, Vector3(-8.2, 4.0, -2), Vector3(1.6, 0.18, 12), ProxpMats.dark_steel(), ProxpMats.gunmetal())
	ProxpGeom.catwalk(world, Vector3(8.2, 4.0, -2), Vector3(1.6, 0.18, 12), ProxpMats.dark_steel(), ProxpMats.gunmetal())
	# ramp to mid
	ProxpGeom.ramp(world, Vector3(12.5, 2.0, 8), Vector3(3.2, 0.22, 10), -22, ProxpMats.industrial_metal(), 0)
	ProxpGeom.stairs(world, Vector3(-13.5, 0, 6), 14, Vector3(2.4, 0.28, 0.42), Vector3(0, 0, -0.42), ProxpMats.industrial_metal())

	# upper gantry
	ProxpGeom.catwalk(world, Vector3(0, 8.0, -14), Vector3(22, 0.18, 2.0), ProxpMats.dark_steel(), ProxpMats.gunmetal())
	ProxpGeom.catwalk(world, Vector3(-12, 8.0, -6), Vector3(2.0, 0.18, 16), ProxpMats.dark_steel(), ProxpMats.gunmetal())
	ProxpGeom.stairs(world, Vector3(10.5, 4.1, -8), 14, Vector3(2.2, 0.28, 0.4), Vector3(0, 0, -0.4), ProxpMats.dark_steel())
	ProxpGeom.ramp(world, Vector3(-12, 6.1, 4), Vector3(2.4, 0.2, 8), -28, ProxpMats.industrial_metal())

	# overhang / crane rail
	ProxpGeom.box(world, Vector3(0, 11.2, -2), Vector3(20, 0.35, 0.5), ProxpMats.rust())
	ProxpGeom.box(world, Vector3(0, 10.4, -2), Vector3(0.4, 1.4, 0.4), ProxpMats.dark_steel())

	# pipes, pillars, cover
	for x in [-18, -6, 6, 18]:
		ProxpGeom.cyl(world, Vector3(x, 5.0, -20.5), 0.28, 10.0, ProxpMats.rust())
	ProxpGeom.cyl(world, Vector3(-4, 9.6, 0), 0.16, 28.0, ProxpMats.industrial_metal(), true, Vector3(0, 0, 90))
	ProxpGeom.cyl(world, Vector3(5, 9.2, -6), 0.14, 26.0, ProxpMats.rust(), true, Vector3(0, 0, 90))
	ProxpGeom.spawn_prop(world, "res://assets/props/crate.glb", Vector3(4, 0, 10), 1.15, 15)
	ProxpGeom.spawn_prop(world, "res://assets/props/crate.glb", Vector3(5.3, 0, 10.4), 1.15, -8)
	ProxpGeom.spawn_prop(world, "res://assets/props/barrel.glb", Vector3(-6, 0, 11), 1.05, 0)
	ProxpGeom.spawn_prop(world, "res://assets/props/prop_crate_tarp.glb", Vector3(14, 0, 2), 1.2, 40)
	ProxpGeom.spawn_prop(world, "res://assets/props/server_rack.glb", Vector3(-20, 0, -8), 2.2, 90)
	ProxpGeom.spawn_prop(world, "res://assets/props/cooling_unit.glb", Vector3(19, 0, -10), 1.8, -90)
	ProxpGeom.spawn_prop(world, "res://assets/props/pipe_vent.glb", Vector3(-19, 0, 4), 1.6, 0)
	ProxpGeom.box(world, Vector3(3, 0.7, 4), Vector3(2.4, 1.4, 0.4), ProxpMats.dark_steel())
	ProxpGeom.box(world, Vector3(-5, 0.7, -12), Vector3(0.4, 1.4, 2.6), ProxpMats.industrial_metal())

	ProxpGeom.cover_marker(world, Vector3(4, 0.1, 9))
	ProxpGeom.cover_marker(world, Vector3(-5, 0.1, -11))
	ProxpGeom.cover_marker(world, Vector3(3, 4.2, -8))
	ProxpGeom.cover_marker(world, Vector3(-8, 4.2, 0))
	ProxpGeom.cover_marker(world, Vector3(0, 8.2, -14))

	ProxpGeom.omni(world, Vector3(0, 3.2, 10), Color(1.0, 0.8, 0.55), 3.6, 16)
	ProxpGeom.omni(world, Vector3(0, 6.5, -2), Color(1.0, 0.75, 0.5), 3.2, 16)
	ProxpGeom.omni(world, Vector3(-10, 9.5, -12), Color(0.95, 0.9, 0.8), 2.8, 14)
	ProxpGeom.omni(world, Vector3(10, 5.5, 6), Color(1.0, 0.85, 0.65), 2.4, 12)
	_strobe(Vector3(-8, 10.5, 6))
	_strobe(Vector3(8, 10.5, -10))
	audio.play("alarm")

func _spawn_l1_enemies() -> void:
	_spawn_enemy("soldier", Vector3(6, 0.1, 4))
	_spawn_enemy("soldier", Vector3(-7, 0.1, -6))
	_spawn_enemy("soldier", Vector3(2, 4.2, -8))
	_spawn_enemy("sentinel", Vector3(-10, 4.2, 2))
	_spawn_enemy("drone", Vector3(4, 6.5, 0))
	_spawn_enemy("drone", Vector3(-3, 9.0, -10))
	_spawn_enemy("turret", Vector3(0, 8.2, -14))
	_spawn_enemy("heavy", Vector3(12, 0.1, -12))

# ---------------- LEVEL 2: THE ROOF ----------------
func _build_level2() -> void:
	objective = "LEVEL 2  ·  THE ROOF  —  climb to the helipad"
	spawn = Vector3(0, 1.1, 18)
	look_yaw = 180
	_env(Color(0.05, 0.07, 0.12), Color(0.1, 0.13, 0.2), 0.006, Color(0.28, 0.32, 0.42), Vector3(-25, -40, 0), Color(0.7, 0.78, 0.98), 1.25)

	# stacked terraces
	ProxpGeom.box(world, Vector3(0, -0.15, 10), Vector3(36, 0.3, 20), ProxpMats.roof_tar())
	ProxpGeom.box(world, Vector3(0, 4.85, -2), Vector3(30, 0.3, 16), ProxpMats.roof_tar())
	ProxpGeom.box(world, Vector3(0, 9.85, -14), Vector3(26, 0.3, 14), ProxpMats.concrete())
	# terrace risers
	ProxpGeom.box(world, Vector3(0, 2.4, 0.2), Vector3(30, 4.8, 0.4), ProxpMats.concrete())
	ProxpGeom.box(world, Vector3(0, 7.4, -6.2), Vector3(26, 4.8, 0.4), ProxpMats.industrial_metal())
	# side parapets
	ProxpGeom.box(world, Vector3(-18, 1.0, 10), Vector3(0.3, 2.2, 20), ProxpMats.concrete())
	ProxpGeom.box(world, Vector3(18, 1.0, 10), Vector3(0.3, 2.2, 20), ProxpMats.concrete())
	ProxpGeom.box(world, Vector3(-15, 6.0, -2), Vector3(0.3, 2.0, 16), ProxpMats.dark_steel())
	ProxpGeom.box(world, Vector3(15, 6.0, -2), Vector3(0.3, 2.0, 16), ProxpMats.dark_steel())

	# stairs + ramp climb
	ProxpGeom.stairs(world, Vector3(-8, 0, 2.4), 16, Vector3(2.6, 0.3, 0.4), Vector3(0, 0, -0.4), ProxpMats.industrial_metal())
	ProxpGeom.ramp(world, Vector3(9, 2.5, 1.2), Vector3(3.0, 0.22, 9.5), -28, ProxpMats.dark_steel())
	ProxpGeom.stairs(world, Vector3(7, 5.0, -5.0), 16, Vector3(2.4, 0.3, 0.4), Vector3(0, 0, -0.4), ProxpMats.industrial_metal())
	ProxpGeom.ramp(world, Vector3(-8, 7.5, -5.2), Vector3(2.8, 0.22, 9.0), -28, ProxpMats.dark_steel())

	# skybridge between towers
	ProxpGeom.catwalk(world, Vector3(0, 10.0, -8.5), Vector3(3.0, 0.16, 8.0), ProxpMats.dark_steel(), ProxpMats.gunmetal())
	ProxpGeom.box(world, Vector3(-11, 12.5, -14), Vector3(4, 5, 4), ProxpMats.industrial_metal()) # stair head house
	ProxpGeom.box(world, Vector3(11, 13.2, -16), Vector3(3.2, 6.4, 3.2), ProxpMats.dark_steel())

	# HVAC / comms
	ProxpGeom.spawn_prop(world, "res://assets/props/cooling_unit.glb", Vector3(-10, 5.0, -1), 1.6, 20)
	ProxpGeom.spawn_prop(world, "res://assets/props/cooling_unit.glb", Vector3(10, 5.0, -3), 1.6, -15)
	ProxpGeom.box(world, Vector3(-4, 5.7, -4), Vector3(3.2, 1.4, 2.2), ProxpMats.industrial_metal())
	ProxpGeom.box(world, Vector3(4, 10.7, -16), Vector3(2.8, 1.4, 2.0), ProxpMats.dark_steel())
	ProxpGeom.cyl(world, Vector3(-12, 12.5, -18), 0.12, 5.0, ProxpMats.chrome())
	ProxpGeom.cyl(world, Vector3(-12, 15.1, -18), 1.1, 0.08, ProxpMats.gunmetal()) # dish
	ProxpGeom.cyl(world, Vector3(12, 13.0, -12), 0.1, 6.0, ProxpMats.chrome())
	ProxpGeom.spawn_prop(world, "res://assets/props/barrel.glb", Vector3(6, 0, 14), 1.0, 0)
	ProxpGeom.spawn_prop(world, "res://assets/props/crate.glb", Vector3(-5, 0, 13), 1.1, 12)
	ProxpGeom.spawn_prop(world, "res://assets/props/prop_vending.glb", Vector3(14, 5.0, 2), 1.8, -90)

	# helipad
	ProxpGeom.cyl(world, Vector3(0, 10.05, -16), 5.2, 0.08, ProxpMats.hazard(), false)
	ProxpGeom.box(world, Vector3(0, 10.08, -16), Vector3(1.2, 0.04, 4.5), ProxpMats.dark_steel())
	ProxpGeom.box(world, Vector3(0, 10.08, -16), Vector3(4.5, 0.04, 1.2), ProxpMats.dark_steel())

	ProxpGeom.cover_marker(world, Vector3(-5, 0.1, 12))
	ProxpGeom.cover_marker(world, Vector3(6, 5.1, -2))
	ProxpGeom.cover_marker(world, Vector3(-4, 10.1, -14))
	ProxpGeom.cover_marker(world, Vector3(4, 10.1, -18))

	ProxpGeom.omni(world, Vector3(0, 3, 12), Color(0.75, 0.8, 0.98), 2.8, 16)
	ProxpGeom.omni(world, Vector3(0, 8, -2), Color(0.9, 0.85, 0.7), 3.0, 16)
	ProxpGeom.omni(world, Vector3(0, 13, -16), Color(1.0, 0.88, 0.7), 3.4, 16)
	_search(Vector3(-14, 16, -4))
	_search(Vector3(14, 17, -10))
	_strobe(Vector3(0, 14.5, -16))

func _spawn_l2_enemies() -> void:
	_spawn_enemy("soldier", Vector3(5, 0.1, 10))
	_spawn_enemy("soldier", Vector3(-6, 5.1, -1))
	_spawn_enemy("drone", Vector3(0, 8.0, 4))
	_spawn_enemy("drone", Vector3(8, 12.0, -10))
	_spawn_enemy("drone", Vector3(-7, 13.0, -16))
	_spawn_enemy("sentinel", Vector3(3, 10.1, -14))
	_spawn_enemy("turret", Vector3(-4, 10.1, -18))
	_spawn_enemy("heavy", Vector3(0, 10.1, -12))

# ---------------- LEVEL 3: SANCTUM ----------------
func _build_level3() -> void:
	objective = "LEVEL 3  ·  THE SANCTUM  —  kill the Minotaur"
	spawn = Vector3(0, 1.1, 18)
	look_yaw = 180
	_env(Color(0.08, 0.05, 0.05), Color(0.14, 0.08, 0.07), 0.008, Color(0.36, 0.28, 0.24), Vector3(-55, 20, 0), Color(0.95, 0.8, 0.65), 1.2)

	# marble floor + arena
	ProxpGeom.box(world, Vector3(0, -0.15, 0), Vector3(44, 0.3, 44), ProxpMats.marble())
	ProxpGeom.cyl(world, Vector3(0, 0.04, -2), 9.0, 0.08, ProxpMats.marble_light(), false)
	# outer walls
	ProxpGeom.box(world, Vector3(0, 7, -22), Vector3(44, 14, 0.6), ProxpMats.marble())
	ProxpGeom.box(world, Vector3(0, 7, 22), Vector3(44, 14, 0.6), ProxpMats.dark_steel())
	ProxpGeom.box(world, Vector3(-22, 7, 0), Vector3(0.6, 14, 44), ProxpMats.marble())
	ProxpGeom.box(world, Vector3(22, 7, 0), Vector3(0.6, 14, 44), ProxpMats.marble())
	# columns
	for x in [-12, -6, 6, 12]:
		ProxpGeom.cyl(world, Vector3(x, 4.5, -16), 0.55, 9.0, ProxpMats.marble_light())
		ProxpGeom.cyl(world, Vector3(x, 4.5, 12), 0.5, 9.0, ProxpMats.dark_steel())
	# upper galleries
	ProxpGeom.catwalk(world, Vector3(-14, 6.0, -2), Vector3(4.0, 0.2, 22), ProxpMats.dark_steel(), ProxpMats.gunmetal())
	ProxpGeom.catwalk(world, Vector3(14, 6.0, -2), Vector3(4.0, 0.2, 22), ProxpMats.dark_steel(), ProxpMats.gunmetal())
	ProxpGeom.catwalk(world, Vector3(0, 6.0, -16), Vector3(24, 0.2, 3.2), ProxpMats.dark_steel(), ProxpMats.gunmetal())
	ProxpGeom.stairs(world, Vector3(-16, 0, 10), 20, Vector3(2.6, 0.3, 0.4), Vector3(0, 0, -0.4), ProxpMats.marble_light())
	ProxpGeom.stairs(world, Vector3(16, 0, 10), 20, Vector3(2.6, 0.3, 0.4), Vector3(0, 0, -0.4), ProxpMats.marble_light())
	ProxpGeom.ramp(world, Vector3(0, 3.1, 14), Vector3(4.0, 0.22, 8.5), -22, ProxpMats.dark_steel())
	# balcony over arena
	ProxpGeom.catwalk(world, Vector3(0, 9.2, -8), Vector3(10, 0.18, 2.2), ProxpMats.dark_steel(), ProxpMats.chrome())
	ProxpGeom.stairs(world, Vector3(8, 6.1, -12), 11, Vector3(2.0, 0.28, 0.38), Vector3(0, 0, 0.38), ProxpMats.dark_steel())

	# altar / throne
	ProxpGeom.box(world, Vector3(0, 0.6, -18), Vector3(6, 1.2, 3), ProxpMats.marble_light())
	ProxpGeom.box(world, Vector3(0, 2.0, -19.2), Vector3(3.2, 2.8, 0.6), ProxpMats.dark_steel())
	ProxpGeom.spawn_prop(world, "res://assets/props/prop_cabinet.glb", Vector3(-18, 0, 6), 1.6, 90)
	ProxpGeom.spawn_prop(world, "res://assets/props/prop_bench.glb", Vector3(18, 0, 4), 0.7, -90)
	ProxpGeom.box(world, Vector3(-4, 0.7, 4), Vector3(2.2, 1.4, 0.45), ProxpMats.dark_steel())
	ProxpGeom.box(world, Vector3(4, 0.7, 4), Vector3(2.2, 1.4, 0.45), ProxpMats.dark_steel())

	ProxpGeom.cover_marker(world, Vector3(-4, 0.1, 4))
	ProxpGeom.cover_marker(world, Vector3(4, 0.1, 4))
	ProxpGeom.cover_marker(world, Vector3(-14, 6.2, 0))
	ProxpGeom.cover_marker(world, Vector3(14, 6.2, 0))

	ProxpGeom.omni(world, Vector3(0, 4, -2), Color(1.0, 0.78, 0.55), 4.0, 18, true)
	ProxpGeom.omni(world, Vector3(-12, 8, -2), Color(0.9, 0.85, 0.78), 2.6, 14)
	ProxpGeom.omni(world, Vector3(12, 8, -2), Color(0.9, 0.85, 0.78), 2.6, 14)
	ProxpGeom.omni(world, Vector3(0, 3.5, 10), Color(1.0, 0.85, 0.7), 2.8, 14)
	var arena_spot := ProxpGeom.spot(world, Vector3(0.2, 12, -2), Color(1.0, 0.85, 0.65), 6.0, 18.0, 40.0)
	arena_spot.look_at(Vector3(0, 0.2, -2), Vector3.UP)
	_strobe(Vector3(-10, 11, -16))
	_strobe(Vector3(10, 11, -16))

func _spawn_l3_enemies() -> void:
	_spawn_enemy("soldier", Vector3(-8, 0.1, 2))
	_spawn_enemy("soldier", Vector3(8, 0.1, 0))
	_spawn_enemy("sentinel", Vector3(-14, 6.2, -4))
	_spawn_enemy("turret", Vector3(14, 6.2, -8))
	_spawn_enemy("drone", Vector3(0, 8.0, 2))
	_spawn_boss(Vector3(0, 0.1, -10))

func _qa_overview() -> void:
	qa_cam = Camera3D.new()
	qa_cam.current = true
	add_child(qa_cam)
	match level_id:
		2:
			qa_cam.position = Vector3(14, 11, 20)
			qa_cam.look_at(Vector3(0, 8, -10), Vector3.UP)
		3:
			qa_cam.position = Vector3(8, 5.5, 12)
			qa_cam.look_at(Vector3(0, 2.2, -8), Vector3.UP)
		_:
			qa_cam.position = Vector3(16, 9, 16)
			qa_cam.look_at(Vector3(-2, 4.5, -4), Vector3.UP)
	if player:
		player.camera.current = false

func _process(delta: float) -> void:
	t += delta
	for i in strobes.size():
		var s: SpotLight3D = strobes[i]
		s.rotation_degrees.y += delta * (80.0 + i * 25.0)
		s.light_energy = 1.5 + absf(sin(t * 7.0 + i)) * 6.0
	for i in searchlights.size():
		var s: SpotLight3D = searchlights[i]
		s.rotation_degrees.y = sin(t * 0.35 + i) * 50.0
		s.rotation_degrees.x = -55.0 + sin(t * 0.5 + i * 1.7) * 12.0
	if player and player.global_position.y < -8.0:
		player.global_position = spawn
		player.velocity = Vector3.ZERO
	if not cleared and player and hud:
		_check_clear()

func _check_clear() -> void:
	if level_id == 3:
		if get_tree().get_nodes_in_group("boss").is_empty() and get_tree().get_nodes_in_group("enemy").is_empty():
			# boss queue_free is delayed; wait until no boss
			pass
		var bosses := get_tree().get_nodes_in_group("boss")
		if bosses.is_empty() and t > 2.0:
			# only win after boss spawned and died
			if _boss_was:
				_win()
		return
	var enemies := get_tree().get_nodes_in_group("enemy")
	if enemies.is_empty() and t > 2.0:
		_win()

var _boss_was: bool = false

func _on_boss_down() -> void:
	_boss_was = true
	_win()

func _win() -> void:
	if cleared:
		return
	cleared = true
	if player:
		player.locked = true
	var msg := "SECTOR CLEAR"
	if level_id == 3:
		msg = "SANCTUM BROKEN"
	elif level_id == 2:
		msg = "HELIPAD TAKEN"
	hud.show_win(msg)
	audio.play("pickup")

func _advance() -> void:
	if GameState.campaign and level_id < 3:
		GameState.start_level(level_id + 1, true)
	elif GameState.campaign and level_id >= 3:
		GameState.go_title()
		GameState.mark_web("victory")
	else:
		GameState.go_title()
