extends "res://scripts/fighter.gd"
const PATH = [Vector3(4, 0, 0), Vector3(-4, 0, 0)]
var ai := "patrol"
var cooldown := 1.0
var block_chance := T.BLOCK_CHANCE
var point := 0
var home := Vector3(0, 0, -7)
var kind := "bandit"
var title := "BANDIT"
var spawn_id := ""
var looted := false
var attack: Dictionary = T.ENEMY_ATK
var reach := T.ENEMY_REACH
var chase_speed := T.CHASE
var aggro := T.AGGRO
var cd := T.ENEMY_COOLDOWN
var radius := 0.7
var xp := 20
var coins := 8
var bar: MeshInstance3D
var bar_y := 2.4
var base_max_hp := 0.0

func setup() -> void:
	max_hp = T.ENEMY_HP
	build(Color(0.4, 0.08, 0.08), Color(0.15, 0.12, 0.1), Color(0.6, 0.6, 0.65), false)

func threaten() -> void:
	if state == "idle" and position.distance_to(world.hero.position) < 3.0 and randf() < block_chance:
		face(world.hero.position)
		go("block")

func walk(goal: Vector3, speed: float, dt: float) -> void:
	face(goal)
	position += flat(goal - position).normalized() * speed * world.enemy_speed_mult() * dt

func begin(a: Dictionary) -> void:
	cooldown = cd * world.enemy_cooldown_mult()
	atk = a.duplicate()
	atk.w += world.enemy_windup_bonus()
	var speed_mult: float = world.enemy_speed_mult()
	if speed_mult != 1.0:
		atk.a /= speed_mult  # slower attack motion on Easy
		atk.r /= speed_mult
	if world.easy_assist() and kind in ["guardian", "captain", "vritra"] and atk.get("kind", "") in ["slam", "dash"]:
		atk.r += T.EASY_BOSS_RECOVERY
	hit_done = false
	go("attack")

func think(dt: float) -> void:
	cooldown -= dt
	if state == "block" and t >= T.ENEMY_BLOCK:
		go("idle")
	if state != "idle":
		return
	var h = world.hero
	var d := flat(h.position - position).length()
	if h.state == "dead" or d > aggro:
		ai = "patrol"
		if flat(home + PATH[point] - position).length() < 0.3:
			point = 1 - point
		walk(home + PATH[point], T.PATROL, dt)
	else:
		engage(h, d, dt)

func engage(h, d: float, dt: float) -> void:
	if d > reach:
		ai = "chase"
		walk(h.position, chase_speed, dt)
	else:
		ai = "attack"
		face(h.position)
		if cooldown <= 0.0:
			begin(attack)

func pose() -> void:
	super.pose()
	var glow: bool = state == "attack" and t < atk.w
	blade_mat.emission = Color(1, 0.35, 0) if glow else Color(0.6, 0.6, 0.65)
	blade_mat.emission_energy_multiplier = 5.0 if glow else 0.2

func revive() -> void:
	super.revive()
	ai = "patrol"
	cooldown = 1.0
	point = 0
	looted = false
