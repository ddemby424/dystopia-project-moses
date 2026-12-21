extends RefCounted
class_name ProxpGeom

static func box(parent: Node, pos: Vector3, size: Vector3, mat: Material, collide: bool = true, rot: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rot
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
	parent.add_child(body)
	return body

static func cyl(parent: Node, pos: Vector3, radius: float, height: float, mat: Material, collide: bool = true, rot: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rot
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = radius
		sh.height = height
		cs.shape = sh
		body.add_child(cs)
	parent.add_child(body)
	return body

static func ramp(parent: Node, pos: Vector3, size: Vector3, pitch_deg: float, mat: Material, yaw_deg: float = 0.0) -> StaticBody3D:
	return box(parent, pos, size, mat, true, Vector3(pitch_deg, yaw_deg, 0.0))

static func stairs(parent: Node, origin: Vector3, steps: int, step_size: Vector3, dir: Vector3, mat: Material) -> void:
	for i in steps:
		var p := origin + dir * float(i) + Vector3(0, step_size.y * (float(i) + 0.5), 0)
		box(parent, p, step_size, mat)

static func railing(parent: Node, from: Vector3, to: Vector3, height: float, mat: Material) -> void:
	var delta := to - from
	var length := delta.length()
	if length < 0.05:
		return
	var mid := (from + to) * 0.5 + Vector3(0, height * 0.5, 0)
	var body := box(parent, mid, Vector3(0.06, height, length), mat)
	body.look_at(body.global_position + delta.normalized(), Vector3.UP)
	# posts
	var posts := maxi(2, int(length / 1.6))
	for i in posts + 1:
		var t := float(i) / float(posts)
		var p := from.lerp(to, t) + Vector3(0, height * 0.5, 0)
		box(parent, p, Vector3(0.08, height, 0.08), mat)

static func catwalk(parent: Node, pos: Vector3, size: Vector3, mat: Material, rail_mat: Material) -> void:
	box(parent, pos, size, mat)
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var y := pos.y + size.y * 0.5
	railing(parent, Vector3(pos.x - hx, y, pos.z - hz), Vector3(pos.x + hx, y, pos.z - hz), 0.95, rail_mat)
	railing(parent, Vector3(pos.x - hx, y, pos.z + hz), Vector3(pos.x + hx, y, pos.z + hz), 0.95, rail_mat)

static func cover_marker(parent: Node, pos: Vector3) -> Marker3D:
	var m := Marker3D.new()
	m.position = pos
	m.add_to_group("cover")
	parent.add_child(m)
	return m

static func spawn_prop(parent: Node, path: String, pos: Vector3, height: float, yaw: float = 0.0, mode: String = "prop") -> Node3D:
	var node := ProxpUtil.load_model(path)
	if node == null:
		box(parent, pos + Vector3(0, height * 0.5, 0), Vector3(height, height, height), ProxpMats.industrial_metal())
		return null
	parent.add_child(node)
	node.position = pos
	node.rotation_degrees.y = yaw
	ProxpUtil.fit_height(node, height)
	ProxpUtil.sit_on_ground(node)
	node.position.x = pos.x
	node.position.z = pos.z
	ProxpMats.dress_tree(node, mode)
	# simple collider
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(height * 0.7, height, height * 0.7)
	cs.shape = sh
	cs.position = Vector3(0, height * 0.5, 0)
	body.add_child(cs)
	node.add_child(body)
	return node

static func omni(parent: Node, pos: Vector3, color: Color, energy: float, range_m: float, shadows: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.shadow_enabled = shadows
	parent.add_child(l)
	return l

static func spot(parent: Node, pos: Vector3, color: Color, energy: float, range_m: float, angle: float = 35.0) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.spot_range = range_m
	l.spot_angle = angle
	l.shadow_enabled = true
	parent.add_child(l)
	return l
