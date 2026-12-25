extends "res://scripts/enemy.gd"
var phase := 1
var poise := 0.0
var summon_due := false
var turn := 0
var ring: MeshInstance3D

func setup() -> void:
	title = "STONE GUARDIAN"
	aggro = 13.0
	reach = 3.0
	chase_speed = 2.0
	lunge = 0.0
	radius = 1.3
	xp = 200
	coins = 100
	bar_y = 4.0
	max_hp = T.BOSS_HP
	build(Color(0.4, 0.4, 0.38), Color(0.25, 0.25, 0.24), Color(0.6, 0.6, 0.65), false)
	var rig := Node3D.new()
	rig.scale = Vector3.ONE * 1.8
	add_child(rig)
	remove_child(body)
	rig.add_child(body)
	var disc := CylinderMesh.new()
	disc.top_radius = T.SLAM_RADIUS
	disc.bottom_radius = T.SLAM_RADIUS
	disc.height = 0.04
	var red := mat(Color(1, 0.1, 0.05, 0.4))
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring = MeshInstance3D.new()
	ring.mesh = disc
	ring.material_override = red
	ring.position.y = 0.06
	ring.visible = false
	add_child(ring)

func engage(h, d: float, dt: float) -> void:
	cd = 2.64 if phase == 1 else 1.68
	if summon_due:
		summon_due = false
		begin(T.SUMMON)
	elif d > reach:
		ai = "chase"
		walk(h.position, chase_speed, dt)
	else:
		ai = "attack"
		face(h.position)
		if cooldown <= 0.0:
			begin(T.SLAM if turn % 2 == 0 else T.SWEEP)
			turn += 1

func strike() -> void:
	if atk.kind == "summon":
		hit_done = true
		world.summon(self)
		return
	var h = world.hero
	var d := flat(h.position - position)
	var slam: bool = atk.kind == "slam"
	if d.length() <= atk.rng and h.position.y < (0.6 if slam else 1.6) and (slam or forward().dot(d.normalized()) > -0.25):
		hit_done = true
		world.resolve(self, h, atk)

func receive(_src: Vector3, dmg: float, _kb: float) -> String:
	if state == "dead":
		return "none"
	flash = 0.12
	poise += dmg
	hurt(dmg)
	if state == "dead":
		return "hit"
	var enrage := phase == 1 and hp <= max_hp * 0.5
	if enrage:
		phase = 2
		summon_due = true
	if enrage or poise >= T.BOSS_POISE:
		poise = 0.0
		stun = 2.0
		go("stagger")
	return "hit"

func pose() -> void:
	super.pose()
	if ring:
		ring.visible = state == "attack" and atk.kind == "slam" and t < atk.w

func revive() -> void:
	super.revive()
	phase = 1
	poise = 0.0
	summon_due = false
	turn = 0
