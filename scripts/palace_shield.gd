extends "res://scripts/shield.gd"

func setup() -> void:
	title = "PALACE GUARD"
	attack = T.PALACE_SHIELD_ATK
	aggro = 12.0
	chase_speed = 2.6
	cd = 2.6
	xp = 65
	coins = 32
	radius = 0.8
	bar_y = 2.8
	max_hp = T.PALACE_SHIELD_HP
	build(Color(0.12, 0.08, 0.18), Color(0.06, 0.05, 0.10), Color(0.08, 0.9, 0.82), false)
	part(body, box(0.86, 1.08, 0.12), cached_mat(Color(0.32, 0.14, 0.48), 0.3), Vector3(-0.1, 0.1, -0.45))
	shield = parts.back()
	part(body, box(0.54, 0.14, 0.2), cached_mat(Color(0.08, 0.88, 0.82), 1.6), Vector3(0, 1.12, 0))
