extends RefCounted
class_name ProxpUtil

static func find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var found := find_anim(c)
		if found:
			return found
	return null

static func mesh_aabb(n: Node, acc: AABB = AABB(), has: bool = false) -> Array:
	if n is MeshInstance3D and n.mesh:
		var local: AABB = n.mesh.get_aabb()
		var xf: Transform3D = n.global_transform if n.is_inside_tree() else n.transform
		var world := xf * local
		if not has:
			acc = world
			has = true
		else:
			acc = acc.merge(world)
	for c in n.get_children():
		var r: Array = mesh_aabb(c, acc, has)
		acc = r[0]
		has = r[1]
	return [acc, has]

static func fit_height(node: Node3D, target_h: float) -> void:
	var r: Array = mesh_aabb(node)
	if not r[1]:
		return
	var aabb: AABB = r[0]
	if aabb.size.y < 0.001:
		return
	var s := target_h / aabb.size.y
	node.scale *= s

static func sit_on_ground(node: Node3D) -> void:
	var r: Array = mesh_aabb(node)
	if not r[1]:
		return
	var aabb: AABB = r[0]
	node.position.y -= aabb.position.y

static func play_anim(root: Node, names: Array, loop: bool = true) -> void:
	var ap := find_anim(root)
	if ap == null:
		return
	for n in names:
		if ap.has_animation(n):
			var anim := ap.get_animation(n)
			if anim:
				anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
			ap.play(n)
			return
	if ap.get_animation_list().size() > 0:
		ap.play(ap.get_animation_list()[0])

static func load_model(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var packed = load(path)
	if packed is PackedScene:
		return packed.instantiate()
	return null
