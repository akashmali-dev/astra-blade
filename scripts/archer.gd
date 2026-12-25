extends "res://scripts/enemy.gd"

func setup() -> void:
	title = "ARCHER"
	attack = T.BOW_ATK
	aggro = 14.0
	cd = 2.88
	lunge = 0.0
	xp = 30
	coins = 12
	max_hp = 60.0
	build(Color(0.15, 0.35, 0.12), Color(0.2, 0.15, 0.08), Color(0.5, 0.3, 0.1), true)

func think(dt: float) -> void:
	if state == "attack" and t < atk.w:
		face(world.hero.position)
	super.think(dt)

func engage(h, d: float, dt: float) -> void:
	if d > T.ARCHER_MAX:
		ai = "chase"
		walk(h.position, chase_speed, dt)
		return
	ai = "attack"
	face(h.position)
	if cooldown <= 0.0:
		begin(attack)
	elif d < T.ARCHER_MIN:
		position -= flat(h.position - position).normalized() * chase_speed * world.enemy_speed_mult() * dt

func strike() -> void:
	hit_done = true
	world.spawn_arrow(self)
