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
	m.difficulty = 1  # balance patch: old checks run on Normal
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
	sim(0.2)  # balance: +0.1s enemy wind-up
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
	phase3()
	balance()
	phase4()
	print("%d tests, %d failed" % [count, fails])
	quit(1 if fails > 0 else 0)

func solo(kind: String, gap: float):
	m.respawn()
	m.clear_enemies()
	h.position = Vector3.ZERO
	var f = m.spawn(kind, Vector3(0, 0, -gap))
	f.face(h.position)
	f.cooldown = 99.0
	f.block_chance = 0.0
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
	m.talk_done("elder")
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

func phase3() -> void:
	m.zones_on = false
	m.killed = {}
	m.boss_dead = false
	m.stage = 0
	solo("bandit", 1.6)
	m.coins = 0
	check("shop: no coins, no upgrade", not m.buy_upgrade() and m.tier == 1)
	m.coins = 100
	check("shop: upgrade tier 2", m.buy_upgrade() and m.tier == 2 and m.coins == 58)  # balance: cost 60->42
	check("shop: blade recolored", h.blade_mat.emission == T.TIER_COLORS[1])
	h.potions = 0
	check("shop: buy potion", m.buy_potion() and h.potions == 1 and m.coins == 33)
	h.press("heavy")
	sim(0.5)
	h.release("heavy")
	sim(1.2)
	check("tier raises damage", is_equal_approx(e.hp, e.max_hp) and is_equal_approx(m.enemy.hp, m.enemy.max_hp - T.HEAVY.dmg * (1.0 + T.TIER_BONUS)))
	m.coins = 9999
	for i in 6:
		m.buy_upgrade()
	check("shop: tier caps at 5", m.tier == 5)

	m.respawn()
	h.position = m.ELDER
	check("dialogue: elder in range", m.npc_near() == "elder")
	m.ui.open_talk("elder")
	check("dialogue: 3-4 lines", m.ui.lines.size() >= 3 and m.ui.lines.size() <= 4)
	for i in 4:
		if m.ui.npc != "":
			m.ui.advance()
	check("dialogue gives quest", m.stage == 1 and not m.ui.modal())
	h.position = m.SMITH
	m.ui.open_talk("smith")
	for i in 3:
		m.ui.advance()
	check("smith opens shop", m.ui.shop)
	m.ui.tap(m.ui.row(2).get_center())
	check("shop closes by touch", not m.ui.shop)

	m.respawn()
	h.press("aim")
	check("no bow, no aim", h.state == "idle")
	h.position = m.CHEST
	sim(0.1)
	check("chest unlocks bow", m.bow and m.ammo == 10)
	var f = solo("bandit", 7)
	m.bow = true
	m.ammo = 1
	h.press("aim")
	sim(0.4)
	h.release("aim")
	check("arrow uses ammo", m.ammo == 0 and m.shots.size() == 1)
	sim(0.8)
	check("arrow damages", f.hp == f.max_hp - T.HERO_ARROW.dmg)
	h.press("aim")
	check("empty quiver cannot aim", h.state == "idle")
	m.pickup("arrow", 99)
	check("arrow refill capped", m.ammo == T.MAX_ARROWS)

	var c = solo("captain", 6)
	c.cooldown = 0.0
	sim(0.1)
	check("captain dash telegraph", c.state == "attack" and c.atk == T.DASH)
	sim(1.2)
	check("captain dash hits", h.hp == h.max_hp - T.DASH.dmg)
	c = solo("captain", 1.8)
	c.go("block")
	check("captain counters light hit", c.receive(h.position, 10, 3) == "block" and c.atk == T.COUNTER)
	c.go("block")
	check("heavy breaks guard", c.receive(h.position, 30, 8) == "hit")
	m.boss_dead = true
	c.spawn_id = "3:0"
	c.receive(h.position, 9999, 0)
	sim(0.3)
	check("captain death clears rocks", m.killed.has("3:0") and not m.rocks.visible)
	check("fort path open", m.clamp_area(Vector3(0, 0, -30)).z == -30.0)
	h.position = Vector3(0, 0, -68)
	sim(0.1)
	check("slope raises hero", is_equal_approx(h.position.y, 1.5) and h.grounded())

	m.zones_on = true
	m.killed = {}
	m.respawn()
	h.position = Vector3(0, 0, -45)
	sim(0.1)
	var kinds: Array = m.live().map(func(x): return x.kind)
	check("fort spawns guards and captain", kinds.has("shield") and kinds.has("fortcaptain") and kinds.size() <= T.MAX_ACTIVE)

	m.boss_dead = false
	m.stage = 0
	m.tier = 1
	m.talk_done("elder")
	for i in m.ZONES[0].spawns.size():
		m.killed["0:%d" % i] = true
	m.progress(0.0)
	check("chain: forest", m.stage == 2)
	m.boss_dead = true
	m.progress(0.0)
	check("chain: guardian", m.stage == 3)
	m.killed["2:0"] = true
	m.progress(0.0)
	check("chain: fort captain", m.stage == 4 and m.objective() == m.SMITH)
	m.coins = 100
	m.buy_upgrade()
	m.progress(0.0)
	check("chain: upgrade", m.stage == 5)
	m.killed["3:0"] = true
	m.progress(0.0)
	check("chain: mountain captain", m.stage == 6)

	var old := ConfigFile.new()
	old.set_value("save", "data", {pos = Vector3(0, 0, 30), hp = 50.0, coins = 9, potions = 2, xp = 5, level = 2, stage = 3, boss = true, checkpoint = Vector3(0, 0, 14), killed = {}})
	old.save(m.save_path)
	check("old save loads", m.load_game() and m.stage == 3 and m.coins == 9 and m.tier == 1 and not m.bow and m.ammo == 0)
	m.tier = 3
	m.bow = true
	m.ammo = 7
	m.save_game()
	m.tier = 1
	m.ammo = 0
	check("new fields round-trip", m.load_game() and m.tier == 3 and m.bow and m.ammo == 7)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.save_path))

func balance() -> void:
	# Difficulty: Easy default values, live rescale, damage multiplier
	m.zones_on = false
	m.difficulty = 0
	var f = solo("bandit", 1.6)
	check("easy: enemy hp x0.6", is_equal_approx(f.max_hp, T.ENEMY_HP * 0.6))
	check("easy: hero hp +50%", is_equal_approx(h.max_hp, T.HERO_HP * 1.5))
	m.resolve(f, h, T.ENEMY_ATK)
	check("easy: enemy dmg x0.35 of normal", is_equal_approx(h.hp, h.max_hp - T.ENEMY_ATK.dmg * 0.35))
	check("easy: auto-face attacker", h.forward().dot(Vector3.FORWARD) > 0.99)
	# Easy speed/cooldown/telegraph and hero assists
	f.cooldown = 0.0
	f.begin(T.ENEMY_ATK)
	check("easy: cooldown +40%", is_equal_approx(f.cooldown, f.cd * 1.4))
	check("easy: telegraph +0.15s, attack motion -20%", is_equal_approx(f.atk.w, T.ENEMY_ATK.w + 0.15) and is_equal_approx(f.atk.a, T.ENEMY_ATK.a / 0.8) and is_equal_approx(f.atk.r, T.ENEMY_ATK.r / 0.8))
	var walk_from: Vector3 = f.position
	f.walk(f.position + Vector3(10, 0, 0), 5.0, 1.0)
	check("easy: enemy move speed -20%", is_equal_approx(f.position.x - walk_from.x, 4.0))
	h.hp = 10.0
	h.potions = 8
	h.state = "idle"
	h.press("potion")
	check("easy: potion cap 8, heal 80", m.potion_cap() == 8 and h.potions == 7 and h.hp == 90.0)
	h.energy = 0.0
	h.hurt_invuln = 0.0
	var foe_hp: float = f.hp
	m.resolve(h, f, T.COMBO[0])
	check("easy: sword dmg +25%, energy +50%", is_equal_approx(f.hp, foe_hp - T.COMBO[0].dmg * 1.25) and is_equal_approx(h.energy, T.ENERGY_PER_HIT * 1.5))
	h.hurt_invuln = 0.0
	h.receive(f.position, 1.0, 0)
	check("easy: hurt invuln 0.9s", is_equal_approx(h.hurt_invuln, 0.9))
	setup(13.0)
	m.difficulty = 0
	m.apply_hero_difficulty(true)
	h.lock_on()
	check("easy: lock-on range 14m", h.forward().dot(Vector3.FORWARD) > 0.99)
	# Boss specials: extra damage cut + punish recovery
	var kaal = solo("captain", 5.0)
	check("easy: Kaal hp 192", is_equal_approx(kaal.max_hp, 192.0))
	kaal.begin(T.DASH)
	check("easy: Kaal dash recovery +0.5s punish", is_equal_approx(kaal.atk.r, T.DASH.r / 0.8 + 0.5))
	h.hp = h.max_hp
	h.hurt_invuln = 0.0
	m.resolve(kaal, h, T.DASH)
	check("easy: Kaal dash dmg 4.312", is_equal_approx(h.hp, h.max_hp - T.DASH.dmg * 0.35 * 0.7))
	var guardian = solo("guardian", 3.0)
	guardian.begin(T.SLAM)
	check("easy: Guardian slam recovery +0.5s punish", is_equal_approx(guardian.atk.r, T.SLAM.r / 0.8 + 0.5))
	h.hp = h.max_hp
	h.hurt_invuln = 0.0
	m.resolve(guardian, h, T.SLAM)
	check("easy: Guardian slam extra -30% dmg", is_equal_approx(h.hp, h.max_hp - T.SLAM.dmg * 0.35 * 0.7))
	f = solo("bandit", 1.6)
	m.cycle_difficulty()
	check("cycle to normal rescales hp", m.difficulty == 1 and is_equal_approx(f.max_hp, T.ENEMY_HP))
	m.cycle_difficulty()
	check("cycle to hard rescales hp", m.difficulty == 2 and is_equal_approx(f.max_hp, T.ENEMY_HP * 1.15))
	check("normal/hard hero values unchanged", is_equal_approx(h.max_hp, T.HERO_HP) and m.potion_cap() == 5 and is_equal_approx(m.potion_heal(), 60.0))
	m.difficulty = 1
	m.apply_hero_difficulty(true)
	# Hurt invulnerability grace
	setup()
	check("hurt: first hit lands", h.receive(e.position, 10, 0) == "hit")
	check("hurt: grace blocks follow-up", h.receive(e.position, 10, 0) == "dodged" and h.hp == h.max_hp - 10)
	sim(0.6)
	check("hurt: vulnerable after grace", h.receive(e.position, 10, 0) == "hit")
	# Level-up full heal
	m.level = 1
	m.xp = 0
	h.max_hp = T.HERO_HP
	h.hp = 10.0
	m.gain_xp(T.XP_PER_LEVEL)
	check("level up full heal", h.hp == h.max_hp)
	# Shrine re-heals on revisit + respawn keeps progress, spawn protection
	m.zones_on = true
	m.killed = {}
	m.respawn()
	h.position = m.SHRINES[1]
	sim(0.1)
	h.hp = 5.0
	h.potions = 0
	sim(0.1)
	check("shrine re-heals same shrine", h.hp == h.max_hp and h.potions == T.POTIONS)
	m.coins = 123
	m.stage = 5
	h.hurt_invuln = 0.0
	h.receive(Vector3.ZERO, 999, 0)
	m.respawn()
	check("respawn keeps coins/quest, potions refilled", m.coins == 123 and m.stage == 5 and h.potions == 5)
	check("spawn protection after respawn", h.hurt_invuln > 0.0 and h.receive(Vector3.ZERO, 10, 0) == "dodged")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.save_path))

func phase4() -> void:
	m.difficulty = 1
	m.ng_plus = 0
	m.zones_on = true
	m.killed = {"3:0": true}
	m.boss_dead = true
	m.boss_door_open = false
	m.cave_chest = false
	m.vritra_dead = false
	m.relic_recovered = false
	m.stage = 6
	m.respawn()

	# Draw-call batching sanity checks (merged world geometry + merged fighter parts)
	check("batch: merged world nodes exist", m.has_node("WorldExteriorMatte") and m.has_node("CavePalaceMatte") and m.has_node("WorldEmissive"))
	check("batch: hero parts merged (<=4)", h.parts.size() <= 4)

	# Cave interior, zone names, cave shrine, treasure chest, lava bridge
	check("cave open after Kaal", is_equal_approx(m.clamp_area(Vector3(0, 3, -105)).z, -105.0))
	check("lava ground drops off bridge", is_equal_approx(m.ground(Vector3(4.0, 3.0, -121.0)), 1.6) and is_equal_approx(m.ground(Vector3(0.0, 3.0, -121.0)), 3.0))
	h.position = Vector3(0, 3, -105)
	check("zone name: mountain cave", m.zone_name() == "MOUNTAIN CAVE")
	h.position = m.SHRINES[3]
	h.hp = 20.0
	sim(0.1)
	check("cave shrine heals & checkpoints", h.hp == h.max_hp and m.checkpoint == m.SHRINES[3])
	m.coins = 0
	h.position = m.CAVE_CHEST
	sim(0.1)
	check("cave treasure chest rewards", m.cave_chest and m.coins == T.CAVE_CHEST_COINS and not m.cave_lid.visible)
	# Fall off lava bridge -> respawn at cave shrine with small HP loss
	h.hp = h.max_hp
	h.hurt_invuln = 0.0
	h.position = Vector3(3.5, 2.0, -121.0)
	sim(0.1)
	check("lava fall respawns at cave shrine", h.position.distance_to(m.SHRINES[3]) < 3.0 and is_equal_approx(h.hp, h.max_hp - T.LAVA_DMG))
	# Low HP lava fall does not kill hero
	h.hp = 5.0
	h.position = Vector3(-3.5, 2.0, -121.0)
	sim(0.1)
	check("lava fall keeps >= 1 HP", h.hp == 1.0 and h.state != "dead")

	# Dark Palace entry advances Quest 7 -> Quest 8, guards gate Boss Door
	h.position = Vector3(0, 3, -150)
	sim(0.1)
	check("zone name: dark palace", m.zone_name() == "DARK PALACE")
	check("quest chain: cave -> palace/Vritra (stage 7)", m.stage == 7)
	var p_kinds: Array = m.live().map(func(x): return x.kind)
	check("palace spawns elite shield & archer mix", p_kinds.has("palace_shield") and p_kinds.has("palace_archer"))
	check("boss door blocks before guards cleared", m.clamp_area(Vector3(0, 3, -190)).z > -172.0)
	for i in m.ZONES[5].spawns.size():
		m.killed["5:%d" % i] = true
	m.progress(0.0)
	check("boss door opens after palace guards", m.boss_door_open and m.boss_door.position.y < 0.0)
	check("throne arena accessible", is_equal_approx(m.clamp_area(Vector3(0, 3, -190)).z, -190.0))
	h.position = Vector3(0, 3, -190)
	check("zone name: Vritra throne", m.zone_name() == "VRITRA'S THRONE")

	# Vritra 3-phase boss tests
	m.zones_on = false
	m.vritra_dead = false
	m.relic_recovered = false
	var v = solo("vritra", 6.0)
	check("vritra P1 stats", v.phase == 1 and is_equal_approx(v.max_hp, T.VRITRA_HP))
	v.cooldown = 0.0
	v.turn = 1
	sim(0.1)
	check("vritra P1 intro dialogue & dash", m.boss_line.contains("VRITRA") and v.atk.get("kind", "") == "dash")
	# P1 combo1 -> combo2 chain
	v = solo("vritra", 2.0)
	v.atk = T.VRITRA_COMBO1
	v.attack_end()
	check("vritra P1 combo chains to combo2", v.atk.get("kind", "") == "combo2")
	# Transition to P2 at 66% HP -> summons palace guards + Astra wave
	v.receive(h.position, v.max_hp * 0.36, 0)
	check("vritra P2 at 66%", v.phase == 2 and v.summon_due and m.boss_line.contains("legion"))
	v.cooldown = 0.0
	sim(2.8)
	check("vritra P2 summons palace guards", m.enemies.size() >= 2)
	# Test Astra wave sidestep in clean solo arena
	v = solo("vritra", 4.0)
	v.phase = 2
	v.atk = T.VRITRA_WAVE
	v.strike()
	check("vritra P2 spawns Astra wave", m.boss_waves.size() == 1)
	h.hp = h.max_hp
	h.hurt_invuln = 0.0
	h.position = Vector3(5.0, 0.0, 0.0)
	sim(1.2)
	check("vritra Astra wave can be sidestepped", h.hp == h.max_hp)
	# Transition to P3 at 33% HP -> enrage, slam ring, heavy guard break
	h.position = Vector3.ZERO
	v.position = Vector3(0, 0, -2.2)
	v.receive(h.position, v.hp - v.max_hp * 0.30, 0)
	check("vritra P3 enrage at 33%", v.phase == 3 and v.enraged and m.boss_line.contains("Shattered Sky"))
	v.go("block")
	v.face(h.position)
	check("vritra P3 blocks light hit", v.receive(h.position, 10, 3) == "block")
	v.go("block")
	v.face(h.position)
	check("vritra P3 guard break by heavy", v.receive(h.position, 30, 8) == "hit" and v.state == "stagger")
	v.go("idle")
	v.turn = 0
	v.cooldown = 0.0
	sim(0.1)
	check("vritra P3 slam ring shows", v.atk.get("kind", "") == "slam" and v.ring.visible)
	# Death cinematic + Astra Relic recovery + Quest 9 -> Ending
	m.stage = 7
	m.boss_dead = true
	m.killed["3:0"] = true
	m.boss_door_open = true
	v.receive(h.position, 99999, 0)
	sim(0.2)
	check("vritra death cinematic & relic spawn", m.vritra_dead and m.cinematic_t > 0.0 and m.cinematic_flash > 0.0 and m.light_burst.visible and m.relic.visible)
	h.position = m.relic_pos
	sim(0.1)
	check("astra relic recovered -> Quest 9", m.relic_recovered and m.stage == 8 and m.objective() == m.ELDER)
	# Return relic to Elder Rishi Dev -> Ending screen
	h.position = m.ELDER
	m.ui.open_talk("elder")
	check("elder ending dialogue has 4 lines", m.ui.lines.size() == 4)
	for i in 4:
		m.ui.advance()
	check("ending screen opens after return relic", m.stage == 9 and m.ui.ending)
	check("time formatter works", m.ui.format_time(125.0) == "02:05")

	# Deaths & play_time stats tracking
	m.ui.ending = false
	m.play_time = 0.0
	m.deaths = 0
	m.respawn()
	sim(0.5)
	check("play_time advances", m.play_time > 0.4)
	h.hurt_invuln = 0.0
	h.receive(Vector3.ZERO, 9999, 0)
	sim(0.2)
	check("deaths counter increments once", m.deaths == 1)

	# New Game+ keeps sword tier/level, resets quests, enemies +30% HP/dmg
	m.zones_on = true
	m.tier = 4
	m.level = 5
	m.coins = 320
	m.bow = true
	m.ammo = 12
	m.stage = 9
	m.ui.ending = true
	m.ui.tap(m.ui.ng_rect().get_center())
	check("NG+ resets quests & closes ending", m.ng_plus == 1 and m.stage == 0 and m.killed.is_empty() and not m.boss_dead and not m.vritra_dead and not m.relic_recovered and not m.boss_door_open and not m.cave_chest and not m.ui.ending)
	check("NG+ keeps sword tier, level, bow", m.tier == 4 and m.level == 5 and m.bow and m.ammo == 12 and m.coins == 320)
	var ng_bandit = m.spawn("bandit", Vector3(0, 0, -1.6))
	check("NG+ enemies +30% HP", is_equal_approx(ng_bandit.max_hp, T.ENEMY_HP * 1.3))
	h.hp = h.max_hp
	h.hurt_invuln = 0.0
	m.resolve(ng_bandit, h, T.ENEMY_ATK)
	check("NG+ enemies +30% dmg", is_equal_approx(h.hp, h.max_hp - T.ENEMY_ATK.dmg * 1.3))

	# Save compatibility: legacy Phase 2/3 save & Phase 4 round-trip
	var legacy := ConfigFile.new()
	legacy.set_value("save", "data", {pos = Vector3(0, 0, 30), hp = 50.0, coins = 12, potions = 2, xp = 5, level = 2, stage = 4, boss = true, checkpoint = Vector3(0, 0, 14), killed = {"2:0": true}})
	legacy.save(m.save_path)
	check("legacy save loads with phase4 defaults", m.load_game() and m.stage == 4 and m.ng_plus == 0 and m.deaths == 0 and not m.vritra_dead and not m.cave_chest)
	m.play_time = 245.5
	m.deaths = 3
	m.ng_plus = 2
	m.cave_chest = true
	m.boss_door_open = true
	m.vritra_dead = true
	m.relic_recovered = true
	m.save_game()
	m.play_time = 0.0
	m.deaths = 0
	m.ng_plus = 0
	m.cave_chest = false
	m.boss_door_open = false
	m.vritra_dead = false
	m.relic_recovered = false
	check("phase4 save fields round-trip", m.load_game() and is_equal_approx(m.play_time, 245.5) and m.deaths == 3 and m.ng_plus == 2 and m.cave_chest and m.boss_door_open and m.vritra_dead and m.relic_recovered)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(m.save_path))

