extends "res://scripts/enemy.gd"

func setup() -> void:
	title = "WOLF"
	attack = T.BITE_ATK
	reach = 3.5
	chase_speed = 5.0
	cd = 1.8
	lunge = T.WOLF_LUNGE
	xp = 15
	coins = 4
	bar_y = 1.4
	max_hp = 40.0
	flash_mat = mat(Color.WHITE, 2.0)
	body = Node3D.new()
	body.position.y = 0.9
	add_child(body)
	arm = Node3D.new()
	body.add_child(arm)
	var fur := cached_mat(Color(0.3, 0.3, 0.33))
	part(body, box(0.45, 0.45, 1.1), fur, Vector3(0, -0.3, 0), Vector3.ZERO, true)
	part(body, box(0.35, 0.35, 0.45), fur, Vector3(0, -0.1, -0.72))
	for x in [-0.16, 0.16]:
		for z in [-0.4, 0.4]:
			part(body, box(0.12, 0.45, 0.12), fur, Vector3(x, -0.67, z))
	blade_mat = mat(Color.RED, 0.5)
	part(body, box(0.26, 0.06, 0.05), blade_mat, Vector3(0, -0.05, -0.96))
