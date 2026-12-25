class_name ArenaController
extends Node3D

## Builds the temple courtyard arena meshes, configures lightweight materials,
## spawns at most 3 flickering OmniLight3D torch lights (max 4 lights total
## including the DirectionalLight3D), and creates floating golden dust particles.

const MAX_TORCH_LIGHTS := 3
var torch_light_limit := 1  # perf: 1 real omni, rest faked by emissive flames

var _torch_lights: Array[OmniLight3D] = []
var _torch_base_energies: Array[float] = []
var _time: float = 0.0

var pillar_positions: Array[Vector3] = []
var gopuram_position: Vector3 = Vector3(0.0, -0.35, -30.5)
var torch_positions: Array[Vector3] = []


func _ready() -> void:
	_build_arena()


func _process(delta: float) -> void:
	_time += delta
	for i in range(_torch_lights.size()):
		var light := _torch_lights[i]
		var base := _torch_base_energies[i]
		var phase := float(i) * 2.13
		var flicker := (
			sin(_time * 8.4 + phase) * 0.16
			+ sin(_time * 14.7 + phase * 1.9) * 0.09
			+ cos(_time * 5.2 + phase * 0.7) * 0.07
		)
		light.light_energy = maxf(0.8, base + flicker)
		light.omni_range = 10.5 + flicker * 1.1


func _build_arena() -> void:
	var built := ArenaGeometryBuilder.build_all()
	pillar_positions = built.pillar_positions
	gopuram_position = built.gopuram_position
	torch_positions = built.torch_flame_positions

	# 1. Circular rangoli arena floor (1 draw call, custom procedural shader)
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = "RangoliFloor"
	floor_mi.mesh = built.floor_mesh
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = load("res://shaders/rangoli_floor.gdshader")
	floor_mi.material_override = floor_mat
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mi)

	# 2. Merged static matte geometry (pillars, gopuram, walls, trees, mountains)
	var matte_mi := MeshInstance3D.new()
	matte_mi.name = "CourtyardStaticMatte"
	matte_mi.mesh = built.matte_mesh
	var matte_mat := StandardMaterial3D.new()
	matte_mat.vertex_color_use_as_albedo = true
	matte_mat.roughness = 0.88
	matte_mat.metallic = 0.0
	matte_mi.material_override = matte_mat
	matte_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(matte_mi)

	# 3. Merged static metallic gold/brass trim (kalasas, bowls, collars, bell)
	var metal_mi := MeshInstance3D.new()
	metal_mi.name = "CourtyardStaticMetal"
	metal_mi.mesh = built.metal_mesh
	var metal_mat := StandardMaterial3D.new()
	metal_mat.vertex_color_use_as_albedo = true
	metal_mat.roughness = 0.28
	metal_mat.metallic = 0.86
	metal_mi.material_override = metal_mat
	metal_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(metal_mi)

	# 4. Batched flickering torch/diya flame cones (1 draw call)
	var flames_mi := MeshInstance3D.new()
	flames_mi.name = "TorchFlames"
	flames_mi.mesh = built.flames_mesh
	var flame_mat := ShaderMaterial.new()
	flame_mat.shader = load("res://shaders/torch_flame.gdshader")
	flames_mi.material_override = flame_mat
	flames_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flames_mi)

	# 5. Batched wind-swaying temple pennant banners (1 draw call)
	var banners_mi := MeshInstance3D.new()
	banners_mi.name = "TempleBanners"
	banners_mi.mesh = built.banners_mesh
	var banner_mat := ShaderMaterial.new()
	banner_mat.shader = load("res://shaders/temple_banner.gdshader")
	banners_mi.material_override = banner_mat
	banners_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(banners_mi)

	# 6. Flickering OmniLight3D torch lights (strictly capped at 3 -> max 4 lights total!)
	var torch_container := Node3D.new()
	torch_container.name = "TorchLights"
	add_child(torch_container)
	var light_count := mini(MAX_TORCH_LIGHTS, built.lit_torch_positions.size())
	for i in range(light_count):
		var light := OmniLight3D.new()
		light.name = "TorchLight_%d" % i
		light.position = built.lit_torch_positions[i]
		light.light_color = Color(1.0, 0.52, 0.16)
		light.light_energy = 3.8
		light.omni_range = 12.5
		light.omni_attenuation = 1.35
		light.shadow_enabled = false
		torch_container.add_child(light)
		_torch_lights.append(light)
		_torch_base_energies.append(light.light_energy)

	set_torch_lights(torch_light_limit)
	# 7. Lightweight floating golden dust motes (CPUParticles3D works identically on Android + GL)
	var dust := _create_dust_particles()
	add_child(dust)


func _create_dust_particles() -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.name = "FloatingDust"
	particles.amount = 24
	particles.lifetime = 8.5
	particles.preprocess = 4.0
	particles.explosiveness = 0.0
	particles.randomness = 0.72
	particles.position = Vector3(0.0, 2.8, -1.0)
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(11.5, 2.8, 11.5)
	particles.direction = Vector3(0.22, 0.75, -0.15)
	particles.spread = 60.0
	particles.gravity = Vector3(0.015, 0.012, 0.0)
	particles.initial_velocity_min = 0.08
	particles.initial_velocity_max = 0.28
	particles.scale_amount_min = 0.55
	particles.scale_amount_max = 1.15
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	particles.mesh = quad

	var dust_shader := Shader.new()
	dust_shader.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
void vertex() {
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float sz = length(MODEL_MATRIX[2].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * sx, 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * sy, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * sz, 0.0),
		MODEL_MATRIX[3]
	);
}
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float glow = smoothstep(1.0, 0.15, d);
	glow *= glow;
	ALBEDO = COLOR.rgb * vec3(1.0, 0.85, 0.50);
	ALPHA = glow * COLOR.a * 0.85;
}
"""
	var dust_mat := ShaderMaterial.new()
	dust_mat.shader = dust_shader
	particles.material_override = dust_mat

	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.86, 0.50, 0.0))
	grad.add_point(0.25, Color(1.0, 0.86, 0.50, 0.85))
	grad.add_point(0.75, Color(1.0, 0.72, 0.38, 0.75))
	grad.set_color(1, Color(1.0, 0.66, 0.30, 0.0))
	particles.color_ramp = grad

	particles.emitting = true
	return particles


func get_total_lights_in_tree() -> int:
	return _count_lights(get_tree().root)


func _count_lights(node: Node) -> int:
	var c := 1 if node is Light3D else 0
	for child in node.get_children():
		c += _count_lights(child)
	return c

func set_torch_lights(n: int) -> void:
	torch_light_limit = clampi(n, 0, MAX_TORCH_LIGHTS)
	for i in range(_torch_lights.size()):
		_torch_lights[i].visible = i < torch_light_limit
