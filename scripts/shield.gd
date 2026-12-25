extends "res://scripts/enemy.gd"
var blocked := 0
var broken := false
var shield: MeshInstance3D

func setup() -> void:
	title = "SHIELD SOLDIER"
	attack = T.SHIELD_ATK
	chase_speed = 2.2
	cd = 3.12
	xp = 35
	coins = 15
	max_hp = T.SHIELD_HP
	build(Color(0.25, 0.3, 0.45), Color(0.12, 0.12, 0.18), Color(0.6, 0.6, 0.65), false)
	part(body, box(0.8, 1.0, 0.1), mat(Color(0.55, 0.5, 0.35)), Vector3(-0.1, 0.1, -0.45))
	shield = parts.back()

func threaten() -> void:
	pass

func receive(src: Vector3, dmg: float, kb: float) -> String:
	var away := flat(position - src).normalized()
	if broken or not state in ["idle", "block"] or forward().dot(-away) <= 0.2:
		return super.receive(src, dmg, kb)
	blocked += 1
	push = away * kb * 0.3
	hurt(dmg * T.CHIP)
	if blocked >= T.SHIELD_HITS and state != "dead":
		broken = true
		shield.visible = false
		stun = T.PARRY_STUN
		go("stagger")
		world.number(position + Vector3(0, 1.6, 0), "BREAK", Color.ORANGE)
	return "block"

func revive() -> void:
	super.revive()
	blocked = 0
	broken = false
	shield.visible = true
