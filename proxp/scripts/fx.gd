extends RefCounted
class_name ProxpFx

static func explosion(parent: Node, pos: Vector3, radius: float = 4.0) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.62, 0.22)
	flash.light_energy = 16.0
	flash.omni_range = radius * 3.0
	root.add_child(flash)

	var fire := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.4
	sm.height = 0.8
	fire.mesh = sm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.45, 0.08)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.4, 0.05)
	fm.emission_energy_multiplier = 6.0
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fire.material_override = fm
	root.add_child(fire)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.35
	tm.outer_radius = 0.5
	ring.mesh = tm
	ring.rotation_degrees.x = 90
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.7, 0.3, 0.7)
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.55, 0.15)
	rm.emission_energy_multiplier = 3.0
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rm
	root.add_child(ring)

	var smoke := CPUParticles3D.new()
	smoke.emitting = true
	smoke.one_shot = true
	smoke.amount = 28
	smoke.lifetime = 1.1
	smoke.explosiveness = 0.9
	smoke.direction = Vector3(0, 1, 0)
	smoke.spread = 70
	smoke.initial_velocity_min = 1.5
	smoke.initial_velocity_max = 4.5
	smoke.gravity = Vector3(0, 0.6, 0)
	smoke.scale_amount_min = 0.4
	smoke.scale_amount_max = 1.2
	var smesh := SphereMesh.new()
	smesh.radius = 0.18
	smesh.height = 0.36
	smoke.mesh = smesh
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.albedo_color = Color(0.18, 0.16, 0.14, 0.55)
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.material_override = smoke_mat
	root.add_child(smoke)

	for i in 10:
		var d := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.08, 0.18)
		d.mesh = bm
		d.material_override = ProxpMats.dark_steel()
		d.position = Vector3(randf_range(-0.2, 0.2), 0.2, randf_range(-0.2, 0.2))
		root.add_child(d)
		var dest := d.position + Vector3(randf_range(-2.5, 2.5), randf_range(1.0, 3.2), randf_range(-2.5, 2.5))
		var tw := parent.get_tree().create_tween()
		tw.tween_property(d, "position", dest, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(d, "rotation", Vector3(randf() * 6.0, randf() * 6.0, randf() * 6.0), 0.55)

	var tween := parent.get_tree().create_tween()
	tween.tween_property(fire, "scale", Vector3.ONE * (radius * 0.85), 0.18)
	tween.parallel().tween_property(ring, "scale", Vector3.ONE * (radius * 1.6), 0.35)
	tween.parallel().tween_property(flash, "light_energy", 0.0, 0.35)
	tween.tween_property(fire, "scale", Vector3.ONE * 0.05, 0.25)
	tween.tween_callback(root.queue_free)

static func tracer(parent: Node, from: Vector3, to: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	mi.mesh = im
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	mi.material_override = mat
	parent.add_child(mi)
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	im.surface_add_vertex(from)
	im.surface_add_vertex(to)
	im.surface_end()
	parent.get_tree().create_timer(0.05).timeout.connect(mi.queue_free)

static func hit_spark(parent: Node, pos: Vector3) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(1.0, 0.85, 0.4)
	l.light_energy = 4.0
	l.omni_range = 2.5
	parent.add_child(l)
	var tw := parent.get_tree().create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.12)
	tw.tween_callback(l.queue_free)
