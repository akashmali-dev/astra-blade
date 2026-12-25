extends Node3D
const T = preload("res://scripts/tuning.gd")
const REST = Vector3(-0.3, 0, 0)
var world
var max_hp := 100.0
var hp := 100.0
var state := "idle"
var t := 0.0
var atk := {}
var hit_done := false
var push := Vector3.ZERO
var vy := 0.0
var flash := 0.0
var hurt_invuln := 0.0
var stun := 0.35
var can_parry := false
var lunge := 3.0
var body: Node3D
var arm: Node3D
var blade_mat: StandardMaterial3D
var flash_mat: StandardMaterial3D
var parts: Array = []

static var _mat_cache := {}
static var _vcol_mat: StandardMaterial3D

func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

func cached_mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var key := Vector4(c.r, c.g, c.b, glow)
	if not _mat_cache.has(key):
		_mat_cache[key] = mat(c, glow)
	return _mat_cache[key]

func _vcol_material() -> StandardMaterial3D:
	if _vcol_mat == null:
		_vcol_mat = StandardMaterial3D.new()
		_vcol_mat.vertex_color_use_as_albedo = true
		_vcol_mat.roughness = 0.78
	return _vcol_mat

func _append_mesh(st: SurfaceTool, mesh: Mesh, c: Color, pos: Vector3, rot := Vector3.ZERO) -> void:
	var arrays: Array = mesh.surface_get_arrays(0) if mesh is ArrayMesh else mesh.get_mesh_arrays()
	if arrays.is_empty():
		return
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var basis := Basis.from_euler(rot)
	var has_norms := norms.size() == verts.size()
	if idx.size() > 0:
		for i in idx:
			st.set_color(c)
			if has_norms:
				st.set_normal((basis * norms[i]).normalized())
			st.add_vertex(basis * verts[i] + pos)
	else:
		for i in verts.size():
			st.set_color(c)
			if has_norms:
				st.set_normal((basis * norms[i]).normalized())
			st.add_vertex(basis * verts[i] + pos)

func part(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO, cast_shadow := false) -> void:
	var p := MeshInstance3D.new()
	p.mesh = mesh
	p.material_override = m
	p.position = pos
	p.rotation = rot
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	parts.append(p)

func box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func build(torso: Color, legs: Color, blade: Color, bow: bool) -> void:
	flash_mat = cached_mat(Color.WHITE, 2.0)
	body = Node3D.new()
	body.position.y = 0.9
	add_child(body)
	var body_st := SurfaceTool.new()
	body_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap := CapsuleMesh.new()
	cap.radius = 0.32
	cap.height = 0.9
	cap.radial_segments = 10
	cap.rings = 4
	_append_mesh(body_st, cap, torso, Vector3(0, 0.25, 0))
	var head := SphereMesh.new()
	head.radius = 0.22
	head.height = 0.44
	head.radial_segments = 10
	head.rings = 5
	_append_mesh(body_st, head, Color(0.8, 0.55, 0.4), Vector3(0, 0.88, 0))
	var leg_box := box(0.22, 0.75, 0.24)
	for x in [-0.17, 0.17]:
		_append_mesh(body_st, leg_box, legs, Vector3(x, -0.52, 0))
	if bow:
		var wood := Color(0.35, 0.2, 0.08)
		_append_mesh(body_st, box(0.07, 0.6, 0.07), wood, Vector3(0, 0.3, 0.38), Vector3(0, 0, 0.6))
		for s in [-1.0, 1.0]:
			_append_mesh(body_st, box(0.06, 0.34, 0.06), wood, Vector3(-s * 0.25, 0.3 + s * 0.36, 0.38), Vector3(0, 0, 0.6 + s * 0.5))
	part(body, body_st.commit(), _vcol_material(), Vector3.ZERO, Vector3.ZERO, true)
	arm = Node3D.new()
	arm.position = Vector3(0.42, 0.35, 0)
	body.add_child(arm)
	blade_mat = mat(blade, 1.5)
	part(arm, box(0.07, 0.07, 0.25), cached_mat(Color.BLACK), Vector3(0, 0, -0.1))
	var blade_st := SurfaceTool.new()
	blade_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg_box := box(0.04, 0.1, 0.36)
	for i in 3:
		_append_mesh(blade_st, seg_box, Color.WHITE, Vector3(0, i * i * 0.04, -0.4 - i * 0.33), Vector3(i * 0.13, 0, 0))
	var tip := PrismMesh.new()
	tip.size = Vector3(0.1, 0.28, 0.04)
	_append_mesh(blade_st, tip, Color.WHITE, Vector3(0, 0.26, -1.34), Vector3(-PI / 2 + 0.38, 0, 0))
	part(arm, blade_st.commit(), blade_mat, Vector3.ZERO)

func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)

func forward() -> Vector3:
	return -transform.basis.z

func face(p: Vector3) -> void:
	var d := flat(p - position)
	if d.length() > 0.01:
		rotation.y = atan2(-d.x, -d.z)

func go(s: String) -> void:
	state = s
	t = 0.0

func revive() -> void:
	hp = max_hp
	go("idle")
	push = Vector3.ZERO
	vy = 0.0
	flash = 0.0
	hurt_invuln = 0.0
	hit_done = false
	rotation = Vector3.ZERO
	body.position.y = 0.9
	body.rotation = Vector3.ZERO
	pose()
	for p in parts:
		p.material_overlay = null

func grounded() -> bool:
	return position.y - world.ground(position) < 0.01

func invulnerable() -> bool:
	return state == "dodge" and t >= T.IFRAME_START and t <= T.IFRAME_END

func hurt(dmg: float) -> void:
	hp = maxf(0.0, hp - dmg)
	if hp <= 0.0:
		go("dead")

func receive(src: Vector3, dmg: float, kb: float) -> String:
	if state == "dead":
		return "none"
	if invulnerable() or (world and self == world.hero and hurt_invuln > 0.0):
		return "dodged"
	var away := flat(position - src).normalized()
	if state == "block" and forward().dot(-away) > 0.2:
		if can_parry and t <= T.PARRY:
			return "parry"
		push = away * kb * 0.4
		hurt(dmg * T.CHIP)
		return "block"
	push = away * kb
	flash = 0.12
	if world and self == world.hero:
		hurt_invuln = world.hurt_invuln_time()
		if world.easy_assist():
			face(src)  # Easy assist: turn toward attacker
	stun = T.STAGGER
	go("stagger")
	hurt(dmg)
	return "hit"

func think(_dt: float) -> void:
	pass

func attack_end() -> void:
	go("idle")

func strike() -> void:
	var foe = world.foe_of(self)
	var d := flat(foe.position - position)
	if d.length() <= atk.rng and forward().dot(d.normalized()) > 0.3 and absf(foe.position.y - position.y) < 1.6:
		hit_done = true
		world.resolve(self, foe, atk)

func sim(dt: float) -> void:
	t += dt
	flash = maxf(0.0, flash - dt)
	hurt_invuln = maxf(0.0, hurt_invuln - dt)
	for p in parts:
		p.material_overlay = flash_mat if flash > 0.0 else null
	if state == "dead":
		body.rotation.x = minf(t * 4.0, PI / 2)
		body.position.y = maxf(0.35, 0.9 - t * 2.0)
		return
	think(dt)
	if state == "attack":
		if t >= atk.w and t < atk.w + atk.a:
			if flat(world.foe_of(self).position - position).length() > 1.2:
				position += forward() * lunge * (1.0 if self == world.hero else world.enemy_speed_mult()) * dt
			if not hit_done:
				strike()
		if state == "attack" and t >= atk.w + atk.a + atk.r:
			attack_end()
	elif state == "stagger" and t >= stun:
		go("idle")
	position += push * dt
	push = push.move_toward(Vector3.ZERO, T.FRICTION * dt)
	vy -= T.GRAVITY * dt
	var gy: float = world.ground(position)
	position.y = maxf(gy, position.y + vy * dt)
	if vy <= 0.0 and position.y - gy < 0.15:
		position.y = gy
	if position.y == gy:
		vy = 0.0
	world.collide(self)
	pose()

func pose() -> void:
	var r := REST
	if state == "attack":
		var from: Vector3 = atk.from
		var to: Vector3 = atk.to
		if t < atk.w:
			var k: float = t / atk.w
			r = REST.lerp(from, k * k)
		elif t < atk.w + atk.a:
			r = from.lerp(to, (t - atk.w) / atk.a)
		else:
			r = to.lerp(REST, smoothstep(0.0, 1.0, (t - atk.w - atk.a) / atk.r))
	elif state == "charge":
		r = Vector3(2.4, -0.4, 0)
	elif state == "block":
		r = Vector3(0.2, 1.2, 1.4)
	arm.rotation = r
	body.rotation.x = -TAU * t / T.DODGE_TIME if state == "dodge" else (0.25 if state == "stagger" else 0.0)
