extends "res://scripts/archer.gd"

func setup() -> void:
	title = "PALACE ARCHER"
	attack = T.PALACE_BOW_ATK
	aggro = 16.0
	chase_speed = 3.5
	cd = 2.35
	lunge = 0.0
	xp = 55
	coins = 26
	max_hp = T.PALACE_ARCHER_HP
	build(Color(0.16, 0.07, 0.24), Color(0.06, 0.05, 0.10), Color(0.65, 0.25, 0.95), true)
	part(body, box(0.46, 0.12, 0.22), cached_mat(Color(0.08, 0.85, 0.80), 1.3), Vector3(0, 1.08, 0))
