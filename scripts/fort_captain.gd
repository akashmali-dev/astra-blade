extends "res://scripts/shield.gd"

func setup() -> void:
	super.setup()
	title = "FORT CAPTAIN"
	max_hp = T.FORT_HP
	xp = 100
	coins = 80
	part(body, box(0.6, 0.14, 0.2), mat(Color(1.0, 0.75, 0.2)), Vector3(0, 1.12, 0))
