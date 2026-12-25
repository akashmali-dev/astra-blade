extends SceneTree
const T = preload("res://scripts/tuning.gd")
var m
var h
var e
var count := 0
var fails := 0

func _initialize() -> void:
	run.call_deferred()

func check(title: String, ok: bool) -> void:
	count += 1
	if not ok:
		fails += 1
	print(("PASS " if ok else "FAIL ") + title)

func sim(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		m.tick(1.0 / 60.0)

func setup(gap := 1.6) -> void:
	m.respawn()
	e.block_chance = 0.0
	e.cooldown = 99.0
	h.position = Vector3.ZERO
	e.position = Vector3(0, 0, -gap)
	e.face(h.position)

func run() -> void:
	m = load("res://main.tscn").instantiate()
	m.auto = false
	m.zones_on = false
	m.save_path = "user://test_save.cfg"
	root.add_child(m)
	await process_frame
	h = m.hero
	e = m.enemy

	setup(12)
	h.move = Vector2(0, -0.9)
	sim(1.0)
	var run_dist: float = -h.position.z
	check("run moves forward", run_dist > 4.0)
	setup(12)
	h.move = Vector2(0, -0.9)
	h.sprint = true
	sim(1.0)
	h.sprint = false
	check("sprint is faster", -h.position.z > run_dist + 1.0)
	setup(12)
	m.yaw = PI / 2
	h.move = Vector2(0, -0.9)
	sim(0.5)
	check("movement is camera relative", h.position.x < -1.5 and absf(h.position.z) < 0.1)
	setup(12)
	h.press("jump")
	sim(0.2)
	check("jump leaves ground", h.position.y > 0.5)
	sim(1.0)
	check("jump lands", h.position.y == 0.0)

	setup()
	e.position = Vector3(1.6, 0, 0)
	h.press("attack")
	check("attack locks on", h.forward().dot(Vector3.RIGHT) > 0.99)

	setup()
	h.press("attack")
	sim(0.1)
	check("no damage during anticipation", e.hp == e.max_hp)
	for i in 30:
		if e.hp < e.max_hp:
			break
		sim(1.0 / 60.0)
	check("light hit damage", e.hp == e.max_hp - 10.0)
	check("hit-stop, flash, stagger", m.freeze > 0.0 and e.flash > 0.0 and e.state == "stagger")
	var z: float = e.position.z
	sim(0.3)
	check("knockback", e.position.z < z)

	setup()
	h.press("attack")
	h.press("attack")
	sim(0.6)
	h.press("attack")
	sim(1.4)
	check("3-hit combo damage", e.hp == e.max_hp - 40.0)
	check("combo counter", h.hits == 3)
	check("energy fills on hits", h.energy == 3 * T.ENERGY_PER_HIT)

	setup()
	h.press("heavy")
	sim(0.1)
	h.release("heavy")
	sim(1.0)
	check("short heavy tap cancels", e.hp == e.max_hp)
	setup()
	h.press("heavy")
	sim(0.5)
	h.release("heavy")
	sim(1.2)
	check("held heavy damage", e.hp == e.max_hp - T.HEAVY.dmg)

	setup(5)
	h.press("dodge")
	sim(0.1)
	check("dodge i-frames", h.receive(e.position, 20, 0) == "dodged" and h.hp == h.max_hp)
	sim(0.3)
	check("vulnerable after i-frames", h.receive(e.position, 20, 0) == "hit" and h.hp == h.max_hp - 20)

	setup()
	h.press("block")
	check("parry inside window", h.receive(e.position, 10, 0) == "parry" and h.hp == h.max_hp)
	sim(0.4)
	check("late block chips", h.receive(e.position, 10, 0) == "block" and is_equal_approx(h.hp, h.max_hp - 10 * T.CHIP))

	setup()
	e.atk = T.ENEMY_ATK
	e.hit_done = false
	e.go("attack")
	sim(0.2)
	check("wind-up glows", e.blade_mat.emission_energy_multiplier > 3.0)
	sim(0.35)
	h.press("block")
	sim(0.12)
	check("parry staggers attacker", e.state == "stagger" and h.hp == h.max_hp)

	setup(12)
	sim(0.1)
	check("AI patrols", e.ai == "patrol")
	setup(5)
	sim(0.1)
	check("AI chases", e.ai == "chase")
	setup(1.5)
	e.cooldown = 0.0
	sim(0.1)
	check("AI attacks", e.ai == "attack" and e.state == "attack")
	sim(0.8)
	check("enemy attack damages hero", h.hp == h.max_hp - T.ENEMY_ATK.dmg)
	setup()
	e.block_chance = 1.0
	h.press("attack")
	check("AI blocks", e.state == "block")
	sim(0.4)
	check("block reduces damage", is_equal_approx(e.hp, e.max_hp - 10 * T.CHIP))

	setup(6)
	h.press("skill")
	check("skill needs full energy", h.state == "idle")
	h.energy = T.ENERGY_MAX
	h.press("skill")
	check("skill spends energy", h.energy == 0.0)
	sim(1.5)
	check("sword wave damages at range", e.hp == e.max_hp - T.SKILL.dmg)

	setup()
	e.receive(h.position, 999, 0)
	check("enemy death", e.state == "dead" and e.hp == 0)
	setup()
	h.receive(e.position, 999, 0)
	h.press("attack")
	check("hero death ignores input", h.state == "dead")
	m.respawn()
	check("respawn restores both", h.state == "idle" and h.hp == h.max_hp and e.hp == e.max_hp)

	phase2()
	print("%d tests, %d failed" % [count, fails])
	quit(1 if fails > 0 else 0)

func solo(kind: String, gap: float):
	m.respawn()
	m.clear_enemies()
	h.position = Vector3.ZERO
	var f = m.spawn(kind, Vector3(0, 0, -gap))
	f.face(h.position)
	f.cooldown = 99.0
	m.enemy = f
	return f

func phase2() -> void:
	m.potion_chance = 0.0
	for kind in ["bandit", "shield", "archer", "wolf", "guardian"]:
		var f = solo(kind, 10)
		h.position = Vector3(0, 0, 10)
		sim(0.1)
		check(kind + " patrols", f.ai == "patrol")
		f = solo(kind, 1.6 if kind != "archer" else 7.0)
		f.cooldown = 0.0
		sim(0.1)
		check(kind + " telegraphs attack", f.state == "attack" and f.blade_mat.emission_energy_multiplier > 3.0 and h.hp == h.max_hp)
		check(kind + " has HP bar", f.bar.get_parent() == f)
	var s = solo("shield", 1.6)
	check("shield blocks front", s.receive(h.position, 10, 0) == "block" and is_equal_approx(s.hp, s.max_hp - 10 * T.CHIP))
	s.receive(h.position, 10, 0)
	s.receive(h.position, 10, 0)
	check("shield breaks on 3rd block", s.broken and s.state == "stagger")
	check("broken shield takes hits", s.receive(h.position, 10, 0) == "hit")
	s = solo("shield", 1.6)
	check("shield open from behind", s.receive(Vector3(0, 0, -5), 10, 0) == "hit")
	var a = solo("archer", 2)
	sim(0.5)
	check("archer keeps distance", h.position.distance_to(a.position) > 2.5)
	a = solo("archer", 7)
	a.cooldown = 0.0
	sim(2.0)
	check("arrow hits", h.hp == h.max_hp - T.BOW_ATK.dmg)
	a = solo("archer", 7)
	a.cooldown = 0.0
	sim(1.0)
	check("arrow in flight", m.arrows.size() == 1)
	h.position.x = 3.0
	sim(1.0)
	check("arrow can be sidestepped", h.hp == h.max_hp)
	var w = solo("wolf", 3)
	w.cooldown = 0.0
	sim(1.0)
	check("wolf lunge bites", h.hp == h.max_hp - T.BITE_ATK.dmg)

	w = solo("wolf", 5)
	m.potion_chance = 1.0
	w.receive(h.position, 999, 0)
	sim(0.1)
	check("loot drops, xp gained", m.drops.size() == 2 and m.xp == 15)
	h.potions = 0
	h.position = w.position
	sim(0.1)
	check("loot pickup", m.coins == 4 and h.potions == 1)
	h.hp = 10.0
	h.press("potion")
	h.press("potion")
	check("potion heals and is limited", h.hp == 10.0 + T.POTION_HEAL and h.potions == 0)
	m.gain_xp(T.XP_PER_LEVEL)
	check("level up", m.level == 2 and h.max_hp == T.HERO_HP + 10)
	m.potion_chance = 0.0

	var b = solo("guardian", 3)
	b.cooldown = 0.0
	sim(0.1)
	check("slam ring shows", b.ring.visible)
	sim(1.2)
	check("slam damages", h.hp == h.max_hp - T.SLAM.dmg)
	b = solo("guardian", 3)
	b.turn = 1
	b.cooldown = 0.0
	sim(1.1)
	check("sweep damages", h.hp == h.max_hp - T.SWEEP.dmg)
	b = solo("guardian", 3)
	b.receive(h.position, 10, 0)
	check("boss resists small hits", b.state == "idle")
	b.receive(h.position, T.BOSS_POISE, 0)
	check("boss poise stagger", b.state == "stagger")
	b.receive(h.position, b.hp - b.max_hp * 0.5, 0)
	check("boss phase 2", b.phase == 2)
	sim(3.2)
	check("boss summons 2 bandits", m.enemies.size() == 3)
	check("gate closed", m.clamp_area(Vector3(0, 0, -16)).z > -11.0)
	b.receive(h.position, 9999, 0)
	sim(0.3)
	check("boss reward and gate opens", m.boss_dead and m.gate.position.y < 0 and m.drops.size() >= 2 and m.clamp_area(Vector3(0, 0, -16)).z == -16.0)

	m.zones_on = true
	m.boss_dead = false
	m.killed = {}
	m.stage = 0
	m.respawn()
	h.position = Vector3(0, 0, 30)
	sim(0.1)
	check("zone spawns, max 6", m.live().size() == T.MAX_ACTIVE)
	h.position = Vector3(0, 0, 58)
	sim(0.1)
	check("far zone despawns", m.live().size() == 0)
	h.position = m.ELDER
	sim(0.1)
	check("quest: elder", m.stage == 1)
	for i in m.ZONES[0].spawns.size():
		m.killed["0:%d" % i] = true
	sim(0.1)
	check("quest: forest cleared", m.stage == 2)
	m.boss_dead = true
	sim(0.1)
	check("quest: guardian", m.stage == 3)
	m.boss_dead = false
	h.position = m.SHRINES[1]
	h.hp = 5.0
	sim(0.1)
	check("shrine heals", h.hp == h.max_hp and m.checkpoint == m.SHRINES[1])
	h.receive(Vector3.ZERO, 999, 0)
	m.respawn()
	check("respawn at shrine", h.position == m.SHRINES[1] and h.state == "idle")
	h.position = Vector3(1, 0, 30)
	h.hp = 42.0
	m.coins = 77
	m.boss_dead = true
	m.save_game()
	h.position = Vector3.ZERO
	h.hp = 1.0
	m.coins = 0
	m.boss_dead = false
	check("load succeeds", m.load_game())
	check("save restores state", h.position == Vector3(1, 0, 30) and h.hp == 42.0 and m.coins == 77 and m.stage == 3 and m.boss_dead)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.save_path))
