extends Node3D
const T = preload("res://scripts/tuning.gd")
const Hero = preload("res://scripts/hero.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Hud = preload("res://scripts/hud.gd")
const KEYS = {KEY_J: "attack", KEY_K: "heavy", KEY_L: "block", KEY_C: "dodge", KEY_SPACE: "jump", KEY_Q: "skill"}
var hero
var enemy
var hud
var cam: Camera3D
var bar: MeshInstance3D
var yaw := 0.0
var pitch := -0.35
var pivot := Vector3(0, 1.4, 6)
var freeze := 0.0
var auto := true
var fx: Array = []
var waves: Array = []
var pillars: Array = []
var sun: DirectionalLight3D
var world_env: Environment
var arena_node
# Adaptive quality: tiers of 3D render scale; start 0.8
const Q_SCALES := [0.55, 0.65, 0.8, 0.9, 1.0]
var q_tier := 2
var q_low_t := 0.0
var q_high_t := 0.0
var q_cooldown := 0.0

func _ready() -> void:
	build_arena()
	hero = Hero.new()
	enemy = Enemy.new()
	for f in [hero, enemy]:
		f.world = self
		add_child(f)
	hero.can_parry = true
	hero.max_hp = T.HERO_HP
	enemy.max_hp = T.ENEMY_HP
	hero.build(Color(1.0, 0.55, 0.05), Color(0.0, 0.5, 0.5), Color(0.1, 0.95, 1.0), true)
	enemy.build(Color(0.4, 0.08, 0.08), Color(0.15, 0.12, 0.1), Color(0.6, 0.6, 0.65), false)
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 0.12)
	var m: StandardMaterial3D = hero.mat(Color(0.9, 0.1, 0.1))
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	bar = MeshInstance3D.new()
	bar.mesh = q
	bar.material_override = m
	bar.position.y = 2.4
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	enemy.add_child(bar)
	cam = Camera3D.new()
	add_child(cam)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.world = self
	layer.add_child(hud)
	respawn()
	_apply_quality()

func build_arena() -> void:
	# MERGED: Antigravity temple courtyard replaces Sonnet procedural arena.
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sunset_sky.gdshader")
	sky_mat.set_shader_parameter("zenith_color", Color(0.08, 0.07, 0.24))
	sky_mat.set_shader_parameter("mid_sky_color", Color(0.46, 0.18, 0.34))
	sky_mat.set_shader_parameter("horizon_color", Color(0.95, 0.46, 0.20))
	sky_mat.set_shader_parameter("ground_color", Color(0.14, 0.09, 0.16))
	sky_mat.set_shader_parameter("sun_color", Color(1, 0.84, 0.48))
	sky_mat.set_shader_parameter("sun_glow_color", Color(1, 0.42, 0.16))
	sky_mat.set_shader_parameter("sun_direction", Vector3(-0.34, 0.19, -0.92))
	sky_mat.set_shader_parameter("sun_size", 0.048)
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.38, 0.27, 0.44)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.fog_enabled = true
	env.fog_light_color = Color(0.70, 0.34, 0.28)
	env.fog_density = 0.010
	var we := WorldEnvironment.new()
	we.environment = env
	world_env = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -32, 0)
	sun.light_color = Color(1, 0.66, 0.34)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 38.0
	sun.shadow_blur = 1.0
	add_child(sun)
	arena_node = load("res://scripts/arena_controller.gd").new()
	arena_node.name = "ArenaRoot"
	add_child(arena_node)
	# Collision (analytic, Sonnet collide()): pillar ring r=12.2 + torch ring r=10.6
	for i in 8:
		var a := (float(i) + 0.5) * TAU / 8.0
		pillars.append(Vector3(cos(a), 0, sin(a)) * 12.2)
	for i in 6:
		var a := TAU * i / 6.0
		pillars.append(Vector3(cos(a), 0, sin(a)) * 10.6)

func respawn() -> void:
	for f in fx:
		f[0].queue_free()
	for w in waves:
		w[0].queue_free()
	fx.clear()
	waves.clear()
	freeze = 0.0
	yaw = 0.0
	hero.revive()
	enemy.revive()
	hero.position = Vector3(0, 0, 6)
	enemy.position = Vector3(0, 0, -7)
	bar.scale.x = 1.0

func foe_of(f):
	return enemy if f == hero else hero

func energy_gain() -> float:
	return T.ENERGY_PER_HIT

func hurt_invuln_time() -> float:
	return T.HURT_INVULN

func lock_range() -> float:
	return T.LOCK_RANGE

func potion_cap() -> int:
	return T.POTIONS

func potion_heal() -> float:
	return T.POTION_HEAL

func easy_assist() -> bool:
	return false

func enemy_speed_mult() -> float:
	return 1.0

func collide(f) -> void:
	var p: Vector3 = f.flat(f.position)
	p = p.limit_length(T.ARENA_RADIUS - 0.5)
	for c in pillars:
		if p.distance_to(c) < 0.9:
			p = c + (p - c).normalized() * 0.9
	if f == hero and enemy.state != "dead" and f.position.y < 1.0:
		var d: Vector3 = p - f.flat(enemy.position)
		if d.length() < 0.7:
			p = enemy.flat(enemy.position) + d.normalized() * 0.7
	f.position = Vector3(p.x, f.position.y, p.z)

func resolve(a, foe, atk: Dictionary, src = null) -> String:
	var r: String = foe.receive(a.position if src == null else src, atk.dmg, atk.kb)
	var at: Vector3 = foe.position + Vector3(0, 1.4, 0)
	if r == "hit":
		freeze = atk.stop
		number(at, str(int(atk.dmg)), Color.YELLOW)
		if a == hero:
			hero.hits += 1
			hero.hits_t = T.COMBO_WINDOW
			if not atk.has("wave"):
				hero.energy = minf(T.ENERGY_MAX, hero.energy + energy_gain())
	elif r == "block":
		spark(at, Color.ORANGE)
	elif r == "parry":
		spark(at, Color.WHITE)
		number(at, "PARRY", Color.CYAN)
		freeze = 0.12
		a.stun = T.PARRY_STUN
		a.go("stagger")
	return r

func number(at: Vector3, text: String, c: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.modulate = c
	l.font_size = 72
	l.outline_size = 12
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = at + Vector3(0, 0.4, 0)
	add_child(l)
	fx.append([l, 0.7, 1.4])

func spark(at: Vector3, c: Color) -> void:
	var s := SphereMesh.new()
	s.radius = 0.28
	s.height = 0.56
	s.radial_segments = 6
	s.rings = 3
	var i := MeshInstance3D.new()
	i.mesh = s
	i.material_override = hero.cached_mat(c, 6.0)
	i.position = at
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	fx.append([i, 0.12, 0.0])

func spawn_wave(a) -> void:
	var w := MeshInstance3D.new()
	w.mesh = a.box(2.0, 0.25, 0.3)
	w.material_override = a.cached_mat(Color(0.2, 0.95, 1.0), 4.0)
	w.position = a.position + Vector3(0, 1.0, 0)
	w.rotation.y = a.rotation.y
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)
	waves.append([w, 1.2])

func tick(dt: float) -> void:
	for f in fx.duplicate():
		f[1] -= dt
		f[0].position.y += f[2] * dt
		if f[1] <= 0.0:
			f[0].queue_free()
			fx.erase(f)
	if freeze > 0.0:
		freeze -= dt
		return
	hero.sim(dt)
	enemy.sim(dt)
	for w in waves.duplicate():
		var n: MeshInstance3D = w[0]
		n.position -= n.transform.basis.z * T.WAVE_SPEED * dt
		w[1] -= dt
		var near: bool = enemy.flat(enemy.position - n.position).length() < 1.2 and enemy.state != "dead"
		if near:
			resolve(hero, enemy, T.SKILL, n.position + n.transform.basis.z)
		if near or w[1] <= 0.0:
			n.queue_free()
			waves.erase(w)
	bar.scale.x = maxf(0.001, enemy.hp / enemy.max_hp)
	bar.visible = enemy.state != "dead"

func _physics_process(dt: float) -> void:
	if not auto:
		return
	var k := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	hero.move = k.normalized() * 0.9 if k != Vector2.ZERO else hud.stick
	hero.sprint = Input.is_physical_key_pressed(KEY_SHIFT)
	tick(dt)
	pivot = pivot.lerp(hero.position + Vector3(0, 1.4, 0), 1.0 - exp(-8.0 * dt))
	cam.position = pivot + Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(0, 0, T.CAM_DIST)
	var cf := Vector2(cam.position.x, cam.position.z)
	if cf.length() > 13.5:
		cf = cf.normalized() * 13.5
		cam.position.x = cf.x
		cam.position.z = cf.y
	cam.position.y = maxf(cam.position.y, 0.6)
	cam.look_at(pivot)

func _unhandled_key_input(e: InputEvent) -> void:
	if e.echo:
		return
	if e.pressed and e.physical_keycode == KEY_R and (hero.state == "dead" or enemy.state == "dead"):
		respawn()
	elif KEYS.has(e.physical_keycode):
		if e.pressed:
			hero.press(KEYS[e.physical_keycode])
		else:
			hero.release(KEYS[e.physical_keycode])

func _apply_quality() -> void:
	get_viewport().scaling_3d_scale = Q_SCALES[q_tier]
	if sun:
		sun.shadow_enabled = q_tier >= 1
	if arena_node and arena_node.has_method("set_torch_lights"):
		arena_node.set_torch_lights(0 if q_tier == 0 else (1 if q_tier <= 2 else 3))

func _process(dt: float) -> void:
	if q_cooldown > 0.0:
		q_cooldown -= dt
		return
	var fps := float(Engine.get_frames_per_second())
	if fps < 45.0:
		q_low_t += dt
		q_high_t = 0.0
		if q_low_t >= 3.0 and q_tier > 0:
			q_tier -= 1
			q_low_t = 0.0
			q_cooldown = 2.0
			_apply_quality()
	elif fps > 58.0:
		q_high_t += dt
		q_low_t = 0.0
		if q_high_t >= 5.0 and q_tier < Q_SCALES.size() - 1:
			q_tier += 1
			q_high_t = 0.0
			q_cooldown = 2.0
			_apply_quality()
	else:
		q_low_t = 0.0
		q_high_t = 0.0
