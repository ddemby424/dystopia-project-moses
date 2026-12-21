extends RefCounted
class_name ProxpMats

static var _cache: Dictionary = {}

static func pbr(albedo: Color, metallic: float, roughness: float, tex: Texture2D = null, uv_scale: float = 1.0) -> StandardMaterial3D:
	var key := "%s_%.2f_%.2f_%s_%.2f" % [albedo.to_html(), metallic, roughness, str(tex), uv_scale]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.metallic = metallic
	m.roughness = roughness
	m.metallic_specular = 0.7
	if tex:
		m.albedo_texture = tex
		m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.emission_enabled = false
	_cache[key] = m
	return m

static func tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	return null

static func concrete() -> StandardMaterial3D:
	return pbr(Color(0.42, 0.4, 0.37), 0.08, 0.82, tex("res://assets/tex/metal_wall_1k.jpg"), 2.4)

static func industrial_metal() -> StandardMaterial3D:
	var m := pbr(Color(0.42, 0.44, 0.46), 0.82, 0.32, tex("res://assets/tex/metal032_color.jpg"), 1.8)
	var rough := tex("res://assets/tex/metal032_rough.jpg")
	if rough:
		m.roughness_texture = rough
	var metal := tex("res://assets/tex/metal032_metal.jpg")
	if metal:
		m.metallic_texture = metal
	return m

static func dark_steel() -> StandardMaterial3D:
	return pbr(Color(0.16, 0.17, 0.19), 0.9, 0.24, tex("res://assets/tex/metal_floor_1k.jpg"), 2.0)

static func gunmetal() -> StandardMaterial3D:
	return pbr(Color(0.22, 0.23, 0.25), 0.92, 0.18)

static func chrome() -> StandardMaterial3D:
	return pbr(Color(0.72, 0.74, 0.76), 0.95, 0.12)

static func hazard() -> StandardMaterial3D:
	return pbr(Color(0.72, 0.52, 0.08), 0.35, 0.45)

static func rust() -> StandardMaterial3D:
	return pbr(Color(0.38, 0.2, 0.12), 0.55, 0.58)

static func marble() -> StandardMaterial3D:
	return pbr(Color(0.32, 0.28, 0.26), 0.12, 0.28, tex("res://assets/tex/metal_floor_1k.jpg"), 1.2)

static func marble_light() -> StandardMaterial3D:
	return pbr(Color(0.55, 0.5, 0.46), 0.08, 0.34)

static func roof_tar() -> StandardMaterial3D:
	return pbr(Color(0.22, 0.22, 0.24), 0.18, 0.72)

static func glass_dark() -> StandardMaterial3D:
	var m := pbr(Color(0.08, 0.1, 0.12, 0.55), 0.2, 0.08)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

static func emissive_lamp(color: Color, energy: float = 2.2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	return m

static func dress_tree(root: Node, mode: String) -> void:
	_dress(root, mode)

static func _dress(n: Node, mode: String) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh:
			for i in mi.mesh.get_surface_count():
				var src: Material = mi.get_active_material(i)
				mi.set_surface_override_material(i, _upgrade(src, mode))
		elif mi.get_surface_override_material_count() > 0:
			for i in mi.get_surface_override_material_count():
				mi.set_surface_override_material(i, _upgrade(mi.get_surface_override_material(i), mode))
	for c in n.get_children():
		_dress(c, mode)

static func _metal_shader(src: Material, metallic: float, roughness: float) -> ShaderMaterial:
	var sh := ShaderMaterial.new()
	sh.shader = load("res://shaders/metal_suit.gdshader")
	var tex: Texture2D = null
	var tint := Color(0.55, 0.57, 0.6)
	if src is BaseMaterial3D:
		tex = (src as BaseMaterial3D).albedo_texture
		tint = (src as BaseMaterial3D).albedo_color
	sh.set_shader_parameter("use_tex", tex != null)
	if tex:
		sh.set_shader_parameter("albedo_tex", tex)
	sh.set_shader_parameter("tint", tint)
	sh.set_shader_parameter("metallic_v", metallic)
	sh.set_shader_parameter("roughness_v", roughness)
	return sh

static func _upgrade(src: Material, mode: String) -> Material:
	var m: StandardMaterial3D
	if src is StandardMaterial3D:
		m = (src as StandardMaterial3D).duplicate()
	else:
		m = StandardMaterial3D.new()
		if src is BaseMaterial3D:
			m.albedo_color = (src as BaseMaterial3D).albedo_color
			m.albedo_texture = (src as BaseMaterial3D).albedo_texture
	var n := ""
	if src:
		n = src.resource_name.to_lower()
	var glowish := ("chevron" in n) or ("glow" in n) or ("halo" in n) or ("emiss" in n) or ("visor" in n)
	match mode:
		"suit":
			return _metal_shader(src, 0.92, 0.18)
		"cannon":
			return _metal_shader(src, 0.94, 0.16)
		"enemy":
			m.emission_enabled = glowish
			if glowish:
				m.emission = Color(0.7, 0.12, 0.08)
				m.emission_energy_multiplier = 0.6
			else:
				m.emission_enabled = false
				m.emission_energy_multiplier = 0.0
			m.metallic = clampf(maxf(m.metallic, 0.78), 0.7, 0.92)
			m.roughness = clampf(m.roughness if m.roughness > 0.01 else 0.3, 0.18, 0.42)
		"prop":
			m.metallic = maxf(m.metallic, 0.45)
			m.roughness = minf(m.roughness if m.roughness > 0.01 else 0.5, 0.7)
			m.emission_enabled = false
		_:
			pass
	return m
