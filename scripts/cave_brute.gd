extends "res://scripts/enemy.gd"

func setup() -> void:
	title = "CAVE BRUTE"
	attack = T.CAVE_BRUTE_ATK
	aggro = 11.0
	reach = 2.2
	chase_speed = 3.0
	cd = 2.4
	xp = 55
	coins = 28
	radius = 0.85
	bar_y = 2.9
	max_hp = T.CAVE_BRUTE_HP
	build(Color(0.24, 0.14, 0.12), Color(0.10, 0.08, 0.08), Color(1.0, 0.45, 0.1), false)
	var rig := Node3D.new()
	rig.scale = Vector3.ONE * 1.18
	add_child(rig)
	remove_child(body)
	rig.add_child(body)
	part(body, box(0.76, 0.18, 0.28), cached_mat(Color(0.95, 0.38, 0.1), 1.4), Vector3(0, 0.62, 0))
