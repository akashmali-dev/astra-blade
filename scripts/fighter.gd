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
var stun := 0.35
var can_parry := false
var lunge := 3.0
var body: Node3D
var arm: Node3D
var blade_mat: StandardMaterial3D
var flash_mat: StandardMaterial3D
var parts: Array = []

func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

func part(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO) -> void:
	var p := MeshInstance3D.new()
	p.mesh = mesh
	p.material_override = m
	p.position = pos
	p.rotation = rot
	parent.add_child(p)
	parts.append(p)

func box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func build(torso: Color, legs: Color, blade: Color, bow: bool) -> void:
	flash_mat = mat(Color.WHITE, 2.0)
	body = Node3D.new()
	body.position.y = 0.9
	add_child(body)
	var cap := CapsuleMesh.new()
	cap.radius = 0.32
	cap.height = 0.9
	part(body, cap, mat(torso), Vector3(0, 0.25, 0))
	var head := SphereMesh.new()
	head.radius = 0.22
	head.height = 0.44
	part(body, head, mat(Color(0.8, 0.55, 0.4)), Vector3(0, 0.88, 0))
	var leg_mat := mat(legs)
	for x in [-0.17, 0.17]:
		part(body, box(0.22, 0.75, 0.24), leg_mat, Vector3(x, -0.52, 0))
	arm = Node3D.new()
	arm.position = Vector3(0.42, 0.35, 0)
	body.add_child(arm)
	blade_mat = mat(blade, 1.5)
	part(arm, box(0.07, 0.07, 0.25), mat(Color.BLACK), Vector3(0, 0, -0.1))
	for i in 3:
		part(arm, box(0.04, 0.1, 0.36), blade_mat, Vector3(0, i * i * 0.04, -0.4 - i * 0.33), Vector3(i * 0.13, 0, 0))
	var tip := PrismMesh.new()
	tip.size = Vector3(0.1, 0.28, 0.04)
	part(arm, tip, blade_mat, Vector3(0, 0.26, -1.34), Vector3(-PI / 2 + 0.38, 0, 0))
	if bow:
		var wood := mat(Color(0.35, 0.2, 0.08))
		part(body, box(0.07, 0.6, 0.07), wood, Vector3(0, 0.3, 0.38), Vector3(0, 0, 0.6))
		for s in [-1.0, 1.0]:
			part(body, box(0.06, 0.34, 0.06), wood, Vector3(-s * 0.25, 0.3 + s * 0.36, 0.38), Vector3(0, 0, 0.6 + s * 0.5))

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
	hit_done = false
	rotation = Vector3.ZERO
	body.position.y = 0.9
	body.rotation = Vector3.ZERO
	pose()
	for p in parts:
		p.material_overlay = null

func invulnerable() -> bool:
	return state == "dodge" and t >= T.IFRAME_START and t <= T.IFRAME_END

func hurt(dmg: float) -> void:
	hp = maxf(0.0, hp - dmg)
	if hp <= 0.0:
		go("dead")

func receive(src: Vector3, dmg: float, kb: float) -> String:
	if state == "dead":
		return "none"
	if invulnerable():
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
				position += forward() * lunge * dt
			if not hit_done:
				strike()
		if state == "attack" and t >= atk.w + atk.a + atk.r:
			attack_end()
	elif state == "stagger" and t >= stun:
		go("idle")
	position += push * dt
	push = push.move_toward(Vector3.ZERO, T.FRICTION * dt)
	vy -= T.GRAVITY * dt
	position.y = maxf(0.0, position.y + vy * dt)
	if position.y == 0.0:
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
