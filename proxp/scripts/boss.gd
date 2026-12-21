extends CharacterBody3D
class_name ProxpBoss

signal defeated

var health: float = 900.0
var max_health: float = 900.0
var phase: int = 1
var player: ProxpPlayer
var model: Node3D
var agent: NavigationAgent3D
var state: String = "idle"
var windup: float = 0.0
var attack_kind: String = ""
var cd: float = 1.5
var stagger: float = 0.0
var dead: bool = false
var tell: MeshInstance3D
var core: Area3D
var audio: ProxpAudio

func setup(p: ProxpPlayer) -> void:
	player = p
	add_to_group("enemy")
	add_to_group("boss")
	collision_layer = 8
	collision_mask = 1 | 2
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.85
	cap.height = 3.4
	shape.shape = cap
	shape.position = Vector3(0, 1.7, 0)
	add_child(shape)

	agent = NavigationAgent3D.new()
	agent.radius = 0.9
	agent.height = 3.2
	add_child(agent)

	model = ProxpUtil.load_model("res://assets/models/pro_minotaur.glb")
	if model:
		add_child(model)
		ProxpUtil.fit_height(model, 4.6)
		ProxpUtil.sit_on_ground(model)
		ProxpMats.dress_tree(model, "enemy")
		ProxpUtil.play_anim(model, ["idle"])
	else:
		var mi := MeshInstance3D.new()
		var bm := CapsuleMesh.new()
		bm.radius = 0.8
		bm.height = 4.2
		mi.mesh = bm
		mi.position.y = 2.1
		mi.material_override = ProxpMats.dark_steel()
		add_child(mi)
		model = mi

	core = Area3D.new()
	core.collision_layer = 8
	core.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.38
	cs.shape = sph
	core.add_child(cs)
	core.position = Vector3(0, 2.3, -0.55)
	add_child(core)
	var core_mesh := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	core_mesh.mesh = sm
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.55, 0.12, 0.08)
	cm.metallic = 0.7
	cm.roughness = 0.25
	cm.emission_enabled = true
	cm.emission = Color(0.7, 0.15, 0.08)
	cm.emission_energy_multiplier = 0.8
	core_mesh.material_override = cm
	core.add_child(core_mesh)

	tell = MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 1.0
	tm.bottom_radius = 1.0
	tm.height = 0.05
	tell.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.85, 0.15, 0.08, 0.45)
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.emission_enabled = true
	tmat.emission = Color(0.8, 0.1, 0.05)
	tmat.emission_energy_multiplier = 1.4
	tell.material_override = tmat
	tell.visible = false
	add_child(tell)

	var tag := Label3D.new()
	tag.text = "MINOTAUR"
	tag.font_size = 42
	tag.modulate = Color(0.95, 0.3, 0.2)
	tag.position = Vector3(0, 5.0, 0)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)

func is_armored() -> bool:
	return true

func is_weakspot(col: Object) -> bool:
	if stagger <= 0.0:
		return false
	var n := col as Node
	while n:
		if n == core:
			return true
		n = n.get_parent()
	return false

func apply_emp(_s: float) -> void:
	stagger = maxf(stagger, 0.6)

func apply_damage(amount: float, shred: bool = false) -> bool:
	if dead:
		return false
	var dealt := amount
	if shred:
		dealt *= 1.25
	if stagger > 0.0:
		dealt *= 1.5
	health -= dealt
	_update_phase()
	if health <= 0.0:
		_die()
		return true
	return false

func _update_phase() -> void:
	var r := health / max_health
	if r < 0.33:
		phase = 3
	elif r < 0.66:
		phase = 2
	else:
		phase = 1

func _die() -> void:
	dead = true
	ProxpUtil.play_anim(model, ["die"], false)
	ProxpFx.explosion(get_parent(), global_position + Vector3(0, 1.5, 0), 6.0)
	if audio:
		audio.play("explode")
	defeated.emit()
	await get_tree().create_timer(1.2).timeout
	queue_free()

func _physics_process(delta: float) -> void:
	if dead or player == null:
		return
	cd = maxf(0.0, cd - delta)
	stagger = maxf(0.0, stagger - delta)
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0

	if windup > 0.0:
		windup -= delta
		velocity.x = 0
		velocity.z = 0
		tell.visible = true
		_place_tell()
		if windup <= 0.0:
			_release_attack()
		move_and_slide()
		return

	tell.visible = false
	var to_p := player.global_position - global_position
	var dist := to_p.length()
	var spd := 2.6 + float(phase) * 0.35
	agent.target_position = player.global_position
	var next := agent.get_next_path_position()
	var dir := next - global_position
	dir.y = 0
	if dir.length() > 0.2:
		dir = dir.normalized()
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
		look_at(global_position + dir, Vector3.UP)
		ProxpUtil.play_anim(model, ["run", "idle"])
	else:
		velocity.x = 0
		velocity.z = 0
	move_and_slide()

	if cd <= 0.0 and dist < 16.0:
		_begin_attack(dist)

func _begin_attack(dist: float) -> void:
	if phase >= 3 and dist < 7.0:
		attack_kind = "slam"
		windup = 1.35
	elif phase >= 2 and dist > 5.0:
		attack_kind = "charge"
		windup = 1.15
	else:
		attack_kind = "swipe"
		windup = 1.05
	ProxpUtil.play_anim(model, ["roar", "attack", "idle"], false)
	if audio:
		audio.play("roar")
	cd = 2.4 - float(phase) * 0.25

func _place_tell() -> void:
	match attack_kind:
		"slam":
			tell.scale = Vector3(4.5, 1, 4.5)
			tell.global_position = global_position + Vector3(0, 0.06, 0)
		"charge":
			tell.scale = Vector3(1.2, 1, 8.0)
			var fwd := -global_transform.basis.z
			tell.global_position = global_position + fwd * 4.0 + Vector3(0, 0.06, 0)
			tell.rotation.y = rotation.y
		_:
			tell.scale = Vector3(2.4, 1, 2.4)
			tell.global_position = global_position + (-global_transform.basis.z) * 1.8 + Vector3(0, 0.06, 0)

func _release_attack() -> void:
	tell.visible = false
	ProxpUtil.play_anim(model, ["attack", "idle"], false)
	var d := global_position.distance_to(player.global_position)
	match attack_kind:
		"slam":
			ProxpFx.explosion(get_parent(), global_position, 4.5)
			if d < 4.6:
				player.apply_damage(22.0)
			stagger = 1.4
		"charge":
			var fwd := -global_transform.basis.z
			velocity = fwd * 18.0
			move_and_slide()
			if d < 3.2:
				player.apply_damage(20.0)
			stagger = 1.1
		_:
			if d < 3.6:
				player.apply_damage(16.0)
			stagger = 0.7
	if audio:
		audio.play("explode", 0.8)
