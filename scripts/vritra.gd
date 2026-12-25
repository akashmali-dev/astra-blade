extends "res://scripts/enemy.gd"
var phase := 1
var poise := 0.0
var summon_due := false
var turn := 0
var guard_cd := 0.0
var enraged := false
var intro_said := false
var ring: MeshInstance3D

const PHASE_LINES = {
	1: "VRITRA: Foolish mortal! The Astra belongs to the Asura throne!",
	2: "VRITRA: Rise, my legion! Drown him in Astra lightning!",
	3: "VRITRA: Enough! Witness the wrath of the Shattered Sky!",
}

func setup() -> void:
	title = "ASURA KING VRITRA"
	aggro = 18.0
	reach = 3.2
	chase_speed = 3.4
	cd = 2.05
	lunge = 0.0
	radius = 1.15
	xp = 500
	coins = 300
	bar_y = 4.2
	max_hp = T.VRITRA_HP
	build(Color(0.11, 0.06, 0.18), Color(0.05, 0.04, 0.08), Color(0.75, 0.22, 1.0), false)
	# Royal Asura horns, crown, and mantle accents
	part(body, box(0.88, 0.2, 0.28), cached_mat(Color(0.95, 0.72, 0.18), 0.7), Vector3(0, 1.08, 0))
	part(body, box(0.12, 0.52, 0.12), cached_mat(Color(0.12, 0.92, 0.84), 1.8), Vector3(-0.32, 1.24, -0.05), Vector3(0, 0, 0.35))
	part(body, box(0.12, 0.52, 0.12), cached_mat(Color(0.12, 0.92, 0.84), 1.8), Vector3(0.32, 1.24, -0.05), Vector3(0, 0, -0.35))
	part(body, box(0.78, 0.85, 0.12), cached_mat(Color(0.38, 0.1, 0.58), 0.25), Vector3(0, 0.15, 0.36))
	var rig := Node3D.new()
	rig.scale = Vector3.ONE * 1.55
	add_child(rig)
	remove_child(body)
	rig.add_child(body)
	# Ground slam telegraph ring (Phase 3)
	var disc := CylinderMesh.new()
	disc.top_radius = T.VRITRA_SLAM_RADIUS
	disc.bottom_radius = T.VRITRA_SLAM_RADIUS
	disc.height = 0.05
	var rm := mat(Color(0.88, 0.12, 0.95, 0.42), 1.2)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring = MeshInstance3D.new()
	ring.mesh = disc
	ring.material_override = rm
	ring.position.y = 0.06
	ring.visible = false
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

func threaten() -> void:
	if phase >= 3 and state == "idle" and guard_cd <= 0.0 and flat(world.hero.position - position).length() < 4.0:
		guard_cd = T.GUARD_CD * 0.85
		face(world.hero.position)
		go("block")

func think(dt: float) -> void:
	guard_cd -= dt
	if state == "idle" and not intro_said and world.hero.state != "dead" and flat(world.hero.position - position).length() <= aggro:
		intro_said = true
		if world.has_method("show_boss_line"):
			world.show_boss_line(PHASE_LINES[1], 4.0)
	super.think(dt)

func engage(h, d: float, dt: float) -> void:
	if phase == 1:
		cd = 2.05
		chase_speed = 3.4
	elif phase == 2:
		cd = 1.60
		chase_speed = 3.9
	else:
		cd = 1.15
		chase_speed = 4.8
	if summon_due:
		summon_due = false
		lunge = 0.0
		begin(T.VRITRA_SUMMON)
		return
	if cooldown <= 0.0:
		var slot := turn % 3
		if phase == 1:
			if d > 3.5 and d < 10.5 and slot == 1:
				ai = "attack"
				face(h.position)
				lunge = T.DASH_SPEED
				begin(T.VRITRA_DASH)
				turn += 1
				return
			elif d <= reach:
				ai = "attack"
				face(h.position)
				lunge = 3.2
				begin(T.VRITRA_COMBO1)
				turn += 1
				return
		elif phase == 2:
			if slot == 0 and d > 2.5 and d < 14.0:
				ai = "attack"
				face(h.position)
				lunge = 0.0
				begin(T.VRITRA_WAVE)
				turn += 1
				return
			elif slot == 1 and d > 3.5 and d < 10.5:
				ai = "attack"
				face(h.position)
				lunge = T.DASH_SPEED
				begin(T.VRITRA_DASH)
				turn += 1
				return
			elif d <= reach:
				ai = "attack"
				face(h.position)
				lunge = 3.4
				begin(T.VRITRA_COMBO1)
				turn += 1
				return
		else:
			# Phase 3 enraged: faster slams, Astra waves, combos, dash
			if slot == 0 and d <= T.VRITRA_SLAM_RADIUS + 1.0:
				ai = "attack"
				face(h.position)
				lunge = 0.0
				begin(T.VRITRA_SLAM)
				turn += 1
				return
			elif slot == 1 and d > 2.5:
				ai = "attack"
				face(h.position)
				lunge = 0.0
				begin(T.VRITRA_WAVE)
				turn += 1
				return
			elif d > 3.8 and d < 11.5:
				ai = "attack"
				face(h.position)
				lunge = T.DASH_SPEED * 1.15
				begin(T.VRITRA_DASH)
				turn += 1
				return
			elif d <= reach:
				ai = "attack"
				face(h.position)
				lunge = 4.0
				begin(T.VRITRA_COMBO1)
				turn += 1
				return
	if d > reach:
		ai = "chase"
		walk(h.position, chase_speed, dt)
	else:
		ai = "attack"
		face(h.position)

func attack_end() -> void:
	if atk.get("kind", "") == "combo1" and state != "dead":
		lunge = 3.5 if phase < 3 else 4.2
		face(world.hero.position)
		begin(T.VRITRA_COMBO2)
		return
	lunge = 0.0
	go("idle")

func strike() -> void:
	var k: String = atk.get("kind", "")
	if k == "summon":
		hit_done = true
		if world.has_method("summon_palace"):
			world.summon_palace(self)
		else:
			world.summon(self)
		return
	if k == "wave":
		hit_done = true
		if world.has_method("spawn_boss_wave"):
			world.spawn_boss_wave(self, atk)
		return
	var h = world.hero
	var d := flat(h.position - position)
	if k == "slam":
		if d.length() <= atk.rng and (h.position.y - world.ground(h.position)) < 0.7:
			hit_done = true
			world.resolve(self, h, atk)
		return
	if d.length() <= atk.rng and forward().dot(d.normalized()) > 0.15 and absf(h.position.y - position.y) < 1.8:
		hit_done = true
		world.resolve(self, h, atk)

func _check_phase() -> void:
	if hp <= 0.0:
		return
	if phase == 1 and hp <= max_hp * 0.66:
		phase = 2
		summon_due = true
		poise = 0.0
		stun = 1.6
		go("stagger")
		if world.has_method("show_boss_line"):
			world.show_boss_line(PHASE_LINES[2], 4.5)
	elif phase < 3 and hp <= max_hp * 0.33:
		phase = 3
		enraged = true
		poise = 0.0
		stun = 1.8
		go("stagger")
		if world.has_method("show_boss_line"):
			world.show_boss_line(PHASE_LINES[3], 4.5)

func receive(src: Vector3, dmg: float, kb: float) -> String:
	if state == "dead":
		return "none"
	var away := flat(position - src).normalized()
	if state == "block" and forward().dot(-away) > 0.15:
		if kb >= 8.0:
			go("stagger")
			stun = 2.2
			poise = 0.0
			world.number(position + Vector3(0, 2.8, 0), "GUARD BREAK!", Color.CYAN)
			flash = 0.16
			hurt(dmg)
			_check_phase()
			return "hit"
		lunge = 3.0
		hurt(dmg * T.CHIP)
		begin(T.VRITRA_COUNTER)
		return "block"
	flash = 0.12
	poise += dmg
	hurt(dmg)
	if state == "dead":
		return "hit"
	var prev_phase := phase
	_check_phase()
	if phase == prev_phase and poise >= T.VRITRA_POISE:
		poise = 0.0
		stun = 1.8
		go("stagger")
	return "hit"

func pose() -> void:
	super.pose()
	if ring:
		ring.visible = state == "attack" and atk.get("kind", "") == "slam" and t < atk.w
	if state == "block":
		blade_mat.emission = Color(0.15, 0.92, 1.0)
		blade_mat.emission_energy_multiplier = 6.0
	elif state == "attack" and t < atk.w:
		var k: String = atk.get("kind", "")
		blade_mat.emission = Color(0.1, 0.95, 0.85) if k == "wave" else (Color(1.0, 0.15, 0.75) if k == "slam" else Color(1.0, 0.35, 0.0))
		blade_mat.emission_energy_multiplier = 6.0
	elif enraged:
		blade_mat.emission = Color(0.95, 0.15, 0.55)
		blade_mat.emission_energy_multiplier = 3.5
	else:
		blade_mat.emission = Color(0.68, 0.22, 1.0)
		blade_mat.emission_energy_multiplier = 1.8

func revive() -> void:
	super.revive()
	phase = 1
	poise = 0.0
	summon_due = false
	turn = 0
	guard_cd = 0.0
	enraged = false
	intro_said = false
	if ring:
		ring.visible = false
