extends CharacterBody3D
class_name ProxpEnemy

var kind: String = "soldier"
var health: float = 60.0
var max_health: float = 60.0
var armor: bool = false
var speed: float = 3.6
var damage: float = 8.0
var fire_cd: float = 0.0
var stun: float = 0.0
var state: String = "idle"
var peek_t: float = 0.0
var think_t: float = 0.0
var cover_pos: Vector3 = Vector3.ZERO
var has_cover: bool = false
var player: ProxpPlayer
var agent: NavigationAgent3D
var model: Node3D
var muzzle: Marker3D
var flying: bool = false
var hover_y: float = 1.6
var audio: ProxpAudio
var dead: bool = false
var turret: bool = false

func setup(p_kind: String, p_player: ProxpPlayer) -> void:
	kind = p_kind
	player = p_player
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1 | 2
	match kind:
		"drone":
			health = 28.0
			speed = 5.2
			damage = 6.0
			flying = true
			armor = false
		"soldier":
			health = 55.0
			speed = 3.8
			damage = 8.0
		"sentinel":
			health = 90.0
			speed = 3.2
			damage = 11.0
			armor = true
		"heavy":
			health = 140.0
			speed = 2.4
			damage = 14.0
			armor = true
		"turret":
			health = 110.0
			speed = 0.0
			damage = 10.0
			armor = true
			turret = true
	max_health = health
	_build()

func _build() -> void:
	var shape := CollisionShape3D.new()
	if flying:
		var sph := SphereShape3D.new()
		sph.radius = 0.45
		shape.shape = sph
		shape.position = Vector3(0, 0.2, 0)
	elif turret:
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.55
		cyl.height = 1.3
		shape.shape = cyl
		shape.position = Vector3(0, 0.65, 0)
	else:
		var cap := CapsuleShape3D.new()
		cap.radius = 0.38
		cap.height = 1.7
		shape.shape = cap
		shape.position = Vector3(0, 0.85, 0)
	add_child(shape)

	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 0.6
	agent.target_desired_distance = 1.2
	agent.radius = 0.4
	agent.height = 1.7
	agent.avoidance_enabled = false
	add_child(agent)

	var path := "res://assets/models/pro_guard.glb"
	var h := 1.8
	match kind:
		"drone":
			path = "res://assets/models/bot_drone.glb"
			h = 0.7
		"soldier":
			path = "res://assets/models/pro_enemy.glb"
			h = 1.82
		"sentinel":
			path = "res://assets/models/pro_sentinel.glb"
			h = 1.9
		"heavy":
			path = "res://assets/models/pro_sentinel.glb"
			h = 2.15
		"turret":
			path = "res://assets/models/pro_cannon.glb"
			h = 1.1
	model = null
	if kind != "drone":
		model = ProxpUtil.load_model(path)
	if model:
		add_child(model)
		ProxpUtil.fit_height(model, h)
		ProxpUtil.sit_on_ground(model)
		ProxpMats.dress_tree(model, "enemy")
		ProxpUtil.play_anim(model, ["idle"])
	elif kind == "drone":
		model = _make_drone()
		add_child(model)
	else:
		var mi := MeshInstance3D.new()
		var bm := CapsuleMesh.new()
		mi.mesh = bm
		mi.material_override = ProxpMats.dark_steel()
		mi.position.y = 0.9
		add_child(mi)
		model = mi

	if turret:
		var base := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.5
		cm.bottom_radius = 0.62
		cm.height = 0.45
		base.mesh = cm
		base.position.y = 0.22
		base.material_override = ProxpMats.dark_steel()
		add_child(base)

	muzzle = Marker3D.new()
	muzzle.position = Vector3(0.2, 1.3 if not flying else 0.1, -0.4)
	add_child(muzzle)

	var tag := Label3D.new()
	tag.text = kind.to_upper()
	tag.font_size = 28
	tag.modulate = Color(0.9, 0.75, 0.35)
	tag.position = Vector3(0, h + 0.25, 0)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = false
	add_child(tag)

func _make_drone() -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.42
	body.mesh = sm
	body.material_override = ProxpMats.gunmetal()
	root.add_child(body)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.32
	tm.outer_radius = 0.42
	ring.mesh = tm
	ring.rotation_degrees.x = 90
	ring.material_override = ProxpMats.chrome()
	root.add_child(ring)
	var eye := MeshInstance3D.new()
	var em := SphereMesh.new()
	em.radius = 0.07
	em.height = 0.14
	eye.mesh = em
	eye.position = Vector3(0, 0.02, -0.26)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.55, 0.08, 0.06)
	eye_mat.metallic = 0.4
	eye_mat.roughness = 0.25
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.7, 0.1, 0.06)
	eye_mat.emission_energy_multiplier = 0.7
	eye.material_override = eye_mat
	root.add_child(eye)
	return root

func is_armored() -> bool:
	return armor

func is_weakspot(_col: Object) -> bool:
	return false

func apply_emp(seconds: float) -> void:
	stun = maxf(stun, seconds)
	if kind == "drone":
		apply_damage(18.0, false)
	elif turret:
		stun = maxf(stun, seconds + 1.5)

func apply_damage(amount: float, _shred: bool = false) -> bool:
	if dead:
		return false
	health -= amount
	if model:
		ProxpUtil.play_anim(model, ["HitRecieve", "idle"], false)
	if health <= 0.0:
		_die()
		return true
	return false

func _die() -> void:
	dead = true
	collision_layer = 0
	ProxpUtil.play_anim(model, ["die"], false)
	ProxpFx.explosion(get_parent(), global_position + Vector3(0, 0.8, 0), 2.2)
	if player:
		player.score_kills += 1
		GameState.score += 100
	await get_tree().create_timer(0.7).timeout
	queue_free()

func _physics_process(delta: float) -> void:
	if dead or player == null:
		return
	fire_cd = maxf(0.0, fire_cd - delta)
	stun = maxf(0.0, stun - delta)
	think_t -= delta
	if stun > 0.0:
		if not flying and not turret:
			velocity.y -= 18.0 * delta
			velocity.x = 0
			velocity.z = 0
			move_and_slide()
		return

	var to_player := player.global_position - global_position
	var dist := to_player.length()
	var can_see := _los()

	if think_t <= 0.0:
		think_t = randf_range(0.35, 0.7)
		_think(dist, can_see)

	if flying:
		_fly(delta, to_player, dist, can_see)
		return
	if turret:
		_turret(delta, to_player, can_see)
		return

	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0

	var dest := global_position
	match state:
		"cover":
			dest = cover_pos
		"peek":
			dest = cover_pos + (player.global_position - cover_pos).normalized() * 1.1
			peek_t -= delta
			if peek_t <= 0.0:
				state = "cover"
		"flank":
			var side := Vector3(-to_player.z, 0, to_player.x).normalized()
			if randf() < 0.5:
				side = -side
			dest = player.global_position + side * 6.0
		"chase":
			dest = player.global_position
		_:
			dest = global_position

	agent.target_position = dest
	var next := agent.get_next_path_position()
	var dir := next - global_position
	dir.y = 0
	if dir.length() > 0.15 and state != "idle":
		dir = dir.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		look_at(global_position + dir, Vector3.UP)
		ProxpUtil.play_anim(model, ["run", "idle"])
	else:
		velocity.x = 0
		velocity.z = 0
		if can_see:
			var flat := Vector3(to_player.x, 0, to_player.z)
			if flat.length() > 0.1:
				look_at(global_position + flat.normalized(), Vector3.UP)
		ProxpUtil.play_anim(model, ["idle"])
	move_and_slide()

	if can_see and dist < 28.0 and fire_cd <= 0.0 and state != "cover":
		_shoot()

func _think(dist: float, can_see: bool) -> void:
	if not can_see:
		state = "chase"
		return
	if dist > 18.0:
		state = "chase"
		return
	# take cover sometimes
	if randf() < 0.45:
		var c := _best_cover()
		if c != Vector3.INF:
			cover_pos = c
			has_cover = true
			state = "cover" if randf() < 0.55 else "peek"
			peek_t = randf_range(0.6, 1.2)
			return
	if randf() < 0.35:
		state = "flank"
	else:
		state = "chase"

func _best_cover() -> Vector3:
	var best := Vector3.INF
	var best_score := -999.0
	for n in get_tree().get_nodes_in_group("cover"):
		if n is Node3D:
			var p: Vector3 = n.global_position
			var d_self := global_position.distance_to(p)
			var d_player := player.global_position.distance_to(p)
			if d_self < 14.0 and d_player > 4.0:
				var score := d_player - d_self * 0.4
				if score > best_score:
					best_score = score
					best = p
	return best

func _los() -> bool:
	if player == null:
		return false
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, 1.4 if not flying else 0.2, 0)
	var to := player.global_position + Vector3(0, 1.4, 0)
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	return hit.is_empty()

func _shoot() -> void:
	fire_cd = randf_range(0.7, 1.25) if kind != "heavy" else randf_range(1.1, 1.6)
	ProxpUtil.play_anim(model, ["attack", "idle"], false)
	var from := muzzle.global_position
	var to := player.global_position + Vector3(0, 1.4, 0)
	# slight miss
	to += Vector3(randf_range(-0.35, 0.35), randf_range(-0.2, 0.25), randf_range(-0.35, 0.35))
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1 | 2
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	var end := to
	if hit:
		end = hit.position
		var col = hit.collider
		if col is ProxpPlayer:
			col.apply_damage(damage)
		elif col and col.get_parent() is ProxpPlayer:
			(col.get_parent() as ProxpPlayer).apply_damage(damage)
	ProxpFx.tracer(get_parent(), from, end, Color(1.0, 0.35, 0.2))

func _fly(delta: float, to_player: Vector3, dist: float, can_see: bool) -> void:
	var target := player.global_position + Vector3(sin(Time.get_ticks_msec() * 0.001 + global_position.x) * 3.0, hover_y, cos(Time.get_ticks_msec() * 0.0012) * 3.0)
	if state == "flank":
		target += Vector3(-to_player.z, 0, to_player.x).normalized() * 4.0
	var dir := (target - global_position)
	velocity = dir.normalized() * speed
	global_position.y = lerpf(global_position.y, player.global_position.y + hover_y, 1.0 - exp(-2.0 * delta))
	move_and_slide()
	if dir.length() > 0.1:
		look_at(global_position + Vector3(dir.x, 0, dir.z), Vector3.UP)
	if can_see and dist < 22.0 and fire_cd <= 0.0:
		_shoot()

func _turret(delta: float, to_player: Vector3, can_see: bool) -> void:
	var flat := Vector3(to_player.x, 0, to_player.z)
	if flat.length() > 0.1:
		var target_yaw := atan2(flat.x, flat.z)
		rotation.y = lerp_angle(rotation.y, target_yaw + PI, 1.0 - exp(-4.0 * delta))
	if can_see and fire_cd <= 0.0:
		_shoot()
