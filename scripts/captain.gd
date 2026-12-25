extends "res://scripts/enemy.gd"
var guard_cd := 0.0

func setup() -> void:
	title = "CAPTAIN KAAL"
	aggro = 13.0
	reach = 2.0
	chase_speed = 3.6
	cd = 1.92
	xp = 150
	coins = 90
	radius = 0.8
	max_hp = T.CAPTAIN_HP
	build(Color(0.18, 0.06, 0.28), Color(0.08, 0.07, 0.1), Color(0.6, 0.6, 0.65), false)
	part(body, box(0.6, 0.14, 0.2), mat(Color(1.0, 0.75, 0.2)), Vector3(0, 1.12, 0))

func threaten() -> void:
	if state == "idle" and guard_cd <= 0.0 and flat(world.hero.position - position).length() < 3.0:
		guard_cd = T.GUARD_CD
		face(world.hero.position)
		go("block")

func think(dt: float) -> void:
	guard_cd -= dt
	super.think(dt)

func engage(h, d: float, dt: float) -> void:
	if d > 3.0 and d < 9.0 and cooldown <= 0.0:
		ai = "attack"
		face(h.position)
		lunge = T.DASH_SPEED
		begin(T.DASH)
	else:
		lunge = 3.0
		super.engage(h, d, dt)

func receive(src: Vector3, dmg: float, kb: float) -> String:
	var away := flat(position - src).normalized()
	if state == "block" and forward().dot(-away) > 0.2:
		if kb >= 8.0:
			go("idle")
			return super.receive(src, dmg, kb)
		lunge = 3.0
		begin(T.COUNTER)
		return "block"
	return super.receive(src, dmg, kb)

func pose() -> void:
	super.pose()
	if state == "block":
		blade_mat.emission = Color(0.2, 0.4, 1.0)
		blade_mat.emission_energy_multiplier = 5.0
