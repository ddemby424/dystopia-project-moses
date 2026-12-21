extends CharacterBody3D
class_name ProxpPlayer

signal died
signal fired
signal hit_enemy(killed: bool)

const WEAPONS := ["PULSE", "ROCKETS", "EMP", ".50 CAL"]

var health: float = 100.0
var max_health: float = 100.0
var weapon: int = 0
var rockets: int = 6
var emp_cells: int = 24
var heat: float = 0.0
var overheated: bool = false
var score_kills: int = 0

var camera: Camera3D
var viewmodel: Node3D
var muzzle: Marker3D
var flash: OmniLight3D
var ray: RayCast3D

var yaw: float = 0.0
var pitch: float = 0.0
var coyote: float = 0.0
var dash_cd: float = 0.0
var dash_t: float = 0.0
var fire_cd: float = 0.0
var shake: float = 0.0
var bob: float = 0.0
var look_touch: Vector2 = Vector2.ZERO
var move_touch: Vector2 = Vector2.ZERO
var fire_held: bool = false
var jump_queued: bool = false
var dash_queued: bool = false
var audio: ProxpAudio
var gravity: float = 22.0
var walk_speed: float = 6.4
var sprint_speed: float = 9.2
var locked: bool = false

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.35
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.7
	shape.shape = cap
	shape.position = Vector3(0, 0.85, 0)
	add_child(shape)

	camera = Camera3D.new()
	camera.position = Vector3(0, 1.62, 0)
	camera.fov = 78.0
	camera.current = true
	add_child(camera)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.85, 0.82, 0.75)
	fill.light_energy = 2.1
	fill.omni_range = 12.0
	fill.position = Vector3(0.1, 0.2, 0.2)
	camera.add_child(fill)

	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -80)
	ray.collide_with_areas = true
	ray.collide_with_bodies = true
	ray.collision_mask = 1 | 4 | 8
	ray.add_exception(self)
	camera.add_child(ray)

	_build_viewmodel()
	flash = OmniLight3D.new()
	flash.light_color = Color(1.0, 0.78, 0.35)
	flash.light_energy = 0.0
	flash.omni_range = 6.0
	flash.position = Vector3(0.28, -0.18, -0.7)
	camera.add_child(flash)

	if not GameState.wants_touch():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_viewmodel() -> void:
	viewmodel = Node3D.new()
	viewmodel.position = Vector3(0.28, -0.28, -0.48)
	camera.add_child(viewmodel)

	# Metallic right forearm plates
	var forearm := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.13, 0.11, 0.38)
	forearm.mesh = fm
	forearm.material_override = ProxpMats.gunmetal()
	forearm.position = Vector3(0.02, -0.04, 0.08)
	viewmodel.add_child(forearm)

	var plate := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.15, 0.04, 0.22)
	plate.mesh = pm
	plate.material_override = ProxpMats.chrome()
	plate.position = Vector3(0.02, 0.03, 0.02)
	viewmodel.add_child(plate)

	var knuckle := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(0.12, 0.08, 0.1)
	knuckle.mesh = km
	knuckle.material_override = ProxpMats.dark_steel()
	knuckle.position = Vector3(0.02, -0.02, -0.14)
	viewmodel.add_child(knuckle)

	var cannon := ProxpUtil.load_model("res://assets/models/pro_cannon.glb")
	if cannon:
		viewmodel.add_child(cannon)
		ProxpUtil.fit_height(cannon, 0.22)
		cannon.rotation_degrees = Vector3(0, 90, 8)
		cannon.position = Vector3(0.03, -0.02, -0.28)
		ProxpMats.dress_tree(cannon, "cannon")
	else:
		var barrel := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.035
		bm.bottom_radius = 0.045
		bm.height = 0.42
		barrel.mesh = bm
		barrel.rotation_degrees.x = 90
		barrel.position = Vector3(0.02, -0.01, -0.32)
		barrel.material_override = ProxpMats.chrome()
		viewmodel.add_child(barrel)

	muzzle = Marker3D.new()
	muzzle.position = Vector3(0.03, -0.01, -0.55)
	viewmodel.add_child(muzzle)

func add_look(delta: Vector2) -> void:
	var sens := GameState.touch_sens if GameState.wants_touch() else GameState.mouse_sens
	yaw -= delta.x * sens
	var iy := -1.0 if GameState.invert_y else 1.0
	pitch = clampf(pitch - delta.y * sens * iy, deg_to_rad(-85.0), deg_to_rad(85.0))

func _unhandled_input(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		add_look(event.relative)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			fire_held = true
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not GameState.wants_touch():
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle_weapon(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle_weapon(1)
	if event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		fire_held = false
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1:
				set_weapon(0)
			KEY_2:
				set_weapon(1)
			KEY_3:
				set_weapon(2)
			KEY_4:
				set_weapon(3)
			KEY_Q:
				cycle_weapon(1)
			KEY_SPACE:
				jump_queued = true
			KEY_SHIFT:
				dash_queued = true

func _physics_process(delta: float) -> void:
	if locked:
		velocity = Vector3.ZERO
		return
	rotation.y = yaw
	camera.rotation.x = pitch

	if is_on_floor():
		coyote = 0.12
	else:
		coyote = maxf(0.0, coyote - delta)
		velocity.y -= gravity * delta

	dash_cd = maxf(0.0, dash_cd - delta)
	dash_t = maxf(0.0, dash_t - delta)
	fire_cd = maxf(0.0, fire_cd - delta)
	shake = maxf(0.0, shake - delta * 4.0)
	if overheated:
		heat = maxf(0.0, heat - delta * 0.55)
		if heat <= 0.05:
			overheated = false
	else:
		heat = maxf(0.0, heat - delta * 0.22)

	var input_dir := Vector2.ZERO
	input_dir.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	input_dir.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	if move_touch.length() > 0.08:
		input_dir = move_touch
	input_dir = input_dir.limit_length(1.0)

	var wish := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var sprinting := Input.is_action_pressed("sprint") or dash_t > 0.0
	var spd := sprint_speed if sprinting else walk_speed
	if dash_t > 0.0:
		spd = 16.0
	if input_dir.length() > 0.05:
		velocity.x = wish.x * spd
		velocity.z = wish.z * spd
		bob += delta * (12.0 if sprinting else 8.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta)

	if (Input.is_action_just_pressed("jump") or jump_queued) and coyote > 0.0:
		velocity.y = 8.2
		coyote = 0.0
		jump_queued = false
		if audio:
			audio.play("jump")
	jump_queued = false

	if (Input.is_action_just_pressed("dash") or dash_queued) and dash_cd <= 0.0:
		dash_t = 0.16
		dash_cd = 0.85
		dash_queued = false
		shake = 0.18
		if audio:
			audio.play("dash")
	dash_queued = false

	move_and_slide()

	# viewmodel bob / recoil recover
	var bob_off := Vector3(sin(bob) * 0.012, absf(cos(bob)) * 0.01, 0)
	viewmodel.position = viewmodel.position.lerp(Vector3(0.28, -0.28, -0.48) + bob_off, 1.0 - exp(-12.0 * delta))
	camera.position = Vector3(randf_range(-shake, shake) * 0.08, 1.62 + randf_range(-shake, shake) * 0.06, 0)

	flash.light_energy = maxf(0.0, flash.light_energy - delta * 40.0)

	var want_fire := fire_held or Input.is_action_pressed("fire")
	if want_fire:
		try_fire()

func set_weapon(i: int) -> void:
	weapon = clampi(i, 0, 3)
	if audio:
		audio.play("ui", 1.1)

func cycle_weapon(dir: int) -> void:
	weapon = (weapon + dir + 4) % 4
	if audio:
		audio.play("ui", 1.1)

func try_fire() -> void:
	if fire_cd > 0.0 or locked:
		return
	match weapon:
		0:
			_fire_pulse()
		1:
			_fire_rocket()
		2:
			_fire_emp()
		3:
			_fire_cal()

func _muzzle_pos() -> Vector3:
	return muzzle.global_position

func _aim_dir() -> Vector3:
	return -camera.global_transform.basis.z

func _fire_pulse() -> void:
	fire_cd = 0.13
	flash.light_energy = 5.0
	_kick(0.018)
	if audio:
		audio.play("pulse", randf_range(0.95, 1.08))
	_hitscan(18.0, 1.0, Color(0.85, 0.9, 1.0), false)
	fired.emit()

func _fire_cal() -> void:
	if overheated:
		if audio:
			audio.play("overheat")
		fire_cd = 0.2
		return
	fire_cd = 0.09
	heat = minf(1.0, heat + 0.085)
	if heat >= 1.0:
		overheated = true
		if audio:
			audio.play("overheat")
	flash.light_energy = 7.0
	flash.light_color = Color(1.0, 0.7, 0.25)
	_kick(0.03)
	shake = maxf(shake, 0.12)
	if audio:
		audio.play("cal50", randf_range(0.92, 1.05))
	_hitscan(34.0, 1.9, Color(1.0, 0.75, 0.3), true)
	fired.emit()

func _hitscan(dmg: float, armor_mul: float, color: Color, shred: bool) -> void:
	ray.force_raycast_update()
	var from := _muzzle_pos()
	var to := camera.global_position + _aim_dir() * 80.0
	var hit_enemy_flag := false
	var killed := false
	if ray.is_colliding():
		to = ray.get_collision_point()
		var col := ray.get_collider()
		var target := _find_damageable(col)
		if target:
			var dealt := dmg
			if shred and target.has_method("is_armored") and target.is_armored():
				dealt *= armor_mul
			if target.has_method("is_weakspot") and target.is_weakspot(col):
				dealt *= 1.6
			killed = target.apply_damage(dealt, shred)
			hit_enemy_flag = true
			ProxpFx.hit_spark(get_parent(), to)
			if audio:
				audio.play("hit")
	ProxpFx.tracer(get_parent(), from, to, color)
	if hit_enemy_flag:
		hit_enemy.emit(killed)

func _fire_rocket() -> void:
	if rockets <= 0:
		fire_cd = 0.2
		return
	rockets -= 1
	fire_cd = 0.7
	flash.light_energy = 8.0
	_kick(0.05)
	shake = 0.22
	if audio:
		audio.play("rocket")
	var r := ProxpRocket.new()
	r.owner_player = self
	get_parent().add_child(r)
	r.global_position = _muzzle_pos()
	r.direction = _aim_dir()
	fired.emit()

func _fire_emp() -> void:
	if emp_cells < 8:
		fire_cd = 0.25
		return
	emp_cells -= 8
	fire_cd = 0.85
	flash.light_color = Color(0.45, 0.7, 1.0)
	flash.light_energy = 10.0
	_kick(0.04)
	if audio:
		audio.play("emp")
	var origin := global_position + Vector3(0, 1.2, 0)
	for n in get_tree().get_nodes_in_group("enemy"):
		if n is Node3D and origin.distance_to(n.global_position) < 14.0:
			if n.has_method("apply_emp"):
				n.apply_emp(3.6)
				hit_enemy.emit(false)
	# visual ring
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.4
	tm.outer_radius = 0.55
	ring.mesh = tm
	ring.rotation_degrees.x = 90
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.7, 1.0, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.65, 1.0)
	mat.emission_energy_multiplier = 2.5
	ring.material_override = mat
	get_parent().add_child(ring)
	ring.global_position = origin
	var tw := get_tree().create_tween()
	tw.tween_property(ring, "scale", Vector3.ONE * 18.0, 0.4)
	tw.tween_callback(ring.queue_free)
	fired.emit()

func _kick(amount: float) -> void:
	viewmodel.position.z += amount * 2.0
	viewmodel.rotation_degrees.x -= amount * 40.0
	pitch = clampf(pitch + amount * 0.35, deg_to_rad(-85.0), deg_to_rad(85.0))

func _find_damageable(col: Object) -> Object:
	var n := col as Node
	while n:
		if n.has_method("apply_damage"):
			return n
		n = n.get_parent()
	return null

func apply_damage(amount: float) -> void:
	if locked:
		return
	health = maxf(0.0, health - amount)
	shake = 0.35
	if audio:
		audio.play("hurt")
	if health <= 0.0:
		locked = true
		died.emit()

func heal(v: float) -> void:
	health = minf(max_health, health + v)

func give_rockets(n: int) -> void:
	rockets += n
	if audio:
		audio.play("pickup")

func give_cells(n: int) -> void:
	emp_cells += n
	if audio:
		audio.play("pickup")


class ProxpRocket extends Node3D:
	var direction: Vector3 = Vector3.FORWARD
	var speed: float = 28.0
	var life: float = 3.0
	var owner_player: ProxpPlayer

	func _ready() -> void:
		var mi := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.07
		cm.height = 0.38
		mi.mesh = cm
		mi.rotation_degrees.x = 90
		mi.material_override = ProxpMats.gunmetal()
		add_child(mi)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.5, 0.15)
		light.light_energy = 3.0
		light.omni_range = 4.0
		add_child(light)

	func _physics_process(delta: float) -> void:
		life -= delta
		var step := direction.normalized() * speed * delta
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step + direction.normalized() * 0.2)
		q.collision_mask = 1 | 4 | 8
		if owner_player:
			q.exclude = [owner_player.get_rid()]
		var hit := space.intersect_ray(q)
		if hit or life <= 0.0:
			_boom(hit.position if hit else global_position)
			return
		global_position += step
		look_at(global_position + direction, Vector3.UP)

	func _boom(pos: Vector3) -> void:
		ProxpFx.explosion(get_parent(), pos, 4.2)
		if owner_player and owner_player.audio:
			owner_player.audio.play("explode")
		for n in get_tree().get_nodes_in_group("enemy"):
			if n is Node3D:
				var d := pos.distance_to(n.global_position)
				if d < 5.0 and n.has_method("apply_damage"):
					n.apply_damage(78.0 * (1.0 - d / 5.0), true)
		if owner_player and pos.distance_to(owner_player.global_position) < 3.2:
			owner_player.apply_damage(12.0)
		queue_free()
