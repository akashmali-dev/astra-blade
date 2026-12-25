extends "res://scripts/fighter.gd"
var move := Vector2.ZERO
var sprint := false
var energy := 0.0
var combo_i := 0
var queued := false
var hits := 0
var hits_t := 0.0
var roll := Vector3.ZERO
var potions := T.POTIONS

func wish() -> Vector3:
	return Basis(Vector3.UP, world.yaw) * Vector3(move.x, 0, move.y)

func lock_on() -> void:
	var foe = world.enemy
	if foe.state != "dead" and position.distance_to(foe.position) <= world.lock_range():
		face(foe.position)

func swing(a: Dictionary) -> void:
	lock_on()
	queued = false
	hit_done = false
	atk = a
	go("attack")
	world.enemy.threaten()

func press(a: String) -> void:
	if state == "dead":
		return
	match a:
		"aim":
			if state == "idle" and world.bow and world.ammo > 0:
				go("aim")
		"potion":
			if state == "idle" and potions > 0 and hp < max_hp:
				potions -= 1
				hp = minf(max_hp, hp + world.potion_heal())
		"attack":
			if state == "attack":
				queued = true
			elif state == "idle":
				combo_i = 0
				swing(T.COMBO[0])
		"heavy":
			if state == "idle":
				go("charge")
		"block":
			if state == "idle":
				go("block")
		"dodge":
			if state in ["idle", "block", "charge", "aim"] and grounded():
				var w := wish()
				roll = w.normalized() if w.length() > 0.1 else forward()
				face(position + roll)
				go("dodge")
		"jump":
			if state == "idle" and grounded():
				vy = T.JUMP
		"skill":
			if state == "idle" and energy >= T.ENERGY_MAX:
				energy = 0.0
				swing(T.SKILL)

func release(a: String) -> void:
	if a == "aim" and state == "aim":
		if t >= T.DRAW_TIME:
			world.shoot()
		go("idle")
	elif a == "block" and state == "block":
		go("idle")
	elif a == "heavy" and state == "charge":
		if t >= T.HEAVY_HOLD:
			swing(T.HEAVY)
		else:
			go("idle")

func attack_end() -> void:
	if queued and combo_i < 2 and atk == T.COMBO[combo_i]:
		combo_i += 1
		swing(T.COMBO[combo_i])
	else:
		go("idle")

func strike() -> void:
	if atk.has("wave"):
		hit_done = true
		world.spawn_wave(self)
	else:
		for foe in world.by_distance():
			var d := flat(foe.position - position)
			if foe.state != "dead" and d.length() <= atk.rng and forward().dot(d.normalized()) > 0.3 and absf(foe.position.y - position.y) < 1.6:
				hit_done = true
				world.enemy = foe
				world.resolve(self, foe, atk)
				return

func think(dt: float) -> void:
	hits_t -= dt
	if hits_t <= 0.0:
		hits = 0
	if state == "idle":
		var w := wish().limit_length()
		if w.length() > 0.1:
			var speed: float = T.SPRINT if sprint or move.length() > 0.97 else T.RUN
			position += w * speed * dt
			face(position + w)
	elif state == "aim":
		world.aim_face()
	elif state == "dodge":
		position += roll * T.DODGE_SPEED * dt
		if t >= T.DODGE_TIME:
			go("idle")

func revive() -> void:
	super.revive()
	energy = 0.0
	hits = 0
	queued = false
	combo_i = 0
	move = Vector2.ZERO
