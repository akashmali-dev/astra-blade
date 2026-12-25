extends RefCounted
const HERO_HP = 100.0
const ENEMY_HP = 120.0
const RUN = 4.5
const SPRINT = 7.0
const JUMP = 6.0
const GRAVITY = 18.0
const FRICTION = 12.0
const ARENA_RADIUS = 11.0  # merged: Antigravity courtyard floor r=11.5, pillars r=12.2
const DODGE_TIME = 0.5
const DODGE_SPEED = 8.0
const IFRAME_START = 0.05
const IFRAME_END = 0.35
const PARRY = 0.18
const CHIP = 0.15
const STAGGER = 0.35
const PARRY_STUN = 1.1
const HEAVY_HOLD = 0.35
const LOCK_RANGE = 10.0
const ENERGY_MAX = 100.0
const ENERGY_PER_HIT = 20.0
const COMBO_WINDOW = 2.0
const WAVE_SPEED = 14.0
const AGGRO = 9.0
const ENEMY_REACH = 1.8
const PATROL = 1.5
const CHASE = 3.2
const ENEMY_COOLDOWN = 2.16  # balance: +20%
const ENEMY_BLOCK = 0.6
const BLOCK_CHANCE = 0.3
const CAM_DIST = 6.0
const ORBIT_SENS = 0.006
# w/a/r = windup, active, recovery (s); stop = hit-stop (s); from/to = sword arc
const COMBO = [
	{w = 0.16, a = 0.10, r = 0.22, dmg = 10.0, rng = 2.2, kb = 3.0, stop = 0.05, from = Vector3(0.3, -1.6, 0), to = Vector3(0, 1.3, 0)},
	{w = 0.18, a = 0.10, r = 0.24, dmg = 12.0, rng = 2.2, kb = 3.0, stop = 0.06, from = Vector3(0.3, 1.5, 0), to = Vector3(0, -1.3, 0)},
	{w = 0.26, a = 0.12, r = 0.38, dmg = 18.0, rng = 2.4, kb = 6.0, stop = 0.10, from = Vector3(2.4, 0, 0), to = Vector3(-1.0, 0, 0)},
]
const HEAVY = {w = 0.28, a = 0.12, r = 0.50, dmg = 30.0, rng = 2.6, kb = 8.0, stop = 0.14, from = Vector3(2.6, -0.6, 0), to = Vector3(-1.1, 0.4, 0)}
const SKILL = {w = 0.30, a = 0.10, r = 0.40, dmg = 35.0, rng = 2.0, kb = 8.0, stop = 0.12, wave = true, from = Vector3(2.4, 0, 0), to = Vector3(-0.6, 0, 0)}
const ENEMY_ATK = {w = 0.70, a = 0.12, r = 0.55, dmg = 9.8, rng = 2.2, kb = 4.0, stop = 0.08, from = Vector3(2.4, -0.5, 0), to = Vector3(-0.9, 0.3, 0)}

# --- Phase 2 ---
const SHIELD_HP = 140.0
const SHIELD_HITS = 3
const BOSS_HP = 500.0
const BOSS_POISE = 100.0
const SLAM_RADIUS = 4.0
const ARROW_SPEED = 11.0
const ARCHER_MIN = 4.0
const ARCHER_MAX = 9.0
const WOLF_LUNGE = 12.0
const MAX_ACTIVE = 6
const SPAWN_DIST = 20.0
const DESPAWN_DIST = 26.0
const POTIONS = 5  # balance: start/carry 5
const POTION_HEAL = 60.0  # balance: stronger heal
const XP_PER_LEVEL = 100
const SHIELD_ATK = {w = 1.00, a = 0.14, r = 0.80, dmg = 16.8, rng = 2.3, kb = 7.0, stop = 0.12, from = Vector3(2.6, 0, 0), to = Vector3(-1.0, 0, 0)}
const BOW_ATK = {w = 0.90, a = 0.10, r = 0.50, dmg = 8.4, rng = 9.0, kb = 2.0, stop = 0.05, from = Vector3(0.6, 0.8, 0), to = Vector3(0, 0, 0)}
const BITE_ATK = {w = 0.55, a = 0.30, r = 0.50, dmg = 6.3, rng = 1.5, kb = 3.0, stop = 0.05, from = Vector3.ZERO, to = Vector3.ZERO}
const SLAM = {kind = "slam", w = 1.20, a = 0.15, r = 0.90, dmg = 24.0, rng = 4.0, kb = 8.0, stop = 0.14, from = Vector3(2.8, 0, 0), to = Vector3(-1.2, 0, 0)}
const SWEEP = {kind = "sweep", w = 0.85, a = 0.20, r = 0.80, dmg = 16.0, rng = 3.6, kb = 7.0, stop = 0.10, from = Vector3(0.3, -2.0, 0), to = Vector3(0, 2.0, 0)}
const SUMMON = {kind = "summon", w = 0.90, a = 0.10, r = 0.60, dmg = 0.0, rng = 0.0, kb = 0.0, stop = 0.0, from = Vector3(2.8, 0, 0), to = Vector3(2.8, 0, 0)}

# --- Phase 3 ---
const UPGRADE_COST = [42, 84, 140, 210]  # balance: -30%
const TIER_BONUS = 0.15
const TIER_COLORS = [Color(0.1, 0.95, 1.0), Color(0.3, 1.0, 0.35), Color(0.6, 0.4, 1.0), Color(1.0, 0.8, 0.15), Color(1.0, 0.2, 0.25)]
const POTION_COST = 25
const DRAW_TIME = 0.3
const MAX_ARROWS = 20
const AIM_RANGE = 16.0
const HERO_ARROW = {dmg = 14.0, kb = 2.0, stop = 0.04, arrow = true}
const CAPTAIN_HP = 320.0
const FORT_HP = 260.0
const GUARD_CD = 4.0
const DASH_SPEED = 16.0
const DASH = {kind = "dash", w = 0.80, a = 0.35, r = 0.70, dmg = 17.6, rng = 1.8, kb = 7.0, stop = 0.10, from = Vector3(0.4, -2.0, 0), to = Vector3(0, 1.4, 0)}
const COUNTER = {w = 0.45, a = 0.12, r = 0.50, dmg = 14.4, rng = 2.4, kb = 6.0, stop = 0.10, from = Vector3(2.4, 0, 0), to = Vector3(-1.0, 0, 0)}

# --- Balance patch (values above are Normal; Easy default) ---
const HURT_INVULN = 0.55  # stagger 0.35 + 0.2 grace after a hit lands on hero
const SPAWN_PROTECT = 1.5
const POTION_CHANCE = 0.45
const DIFF_NAMES = ["EASY", "NORMAL", "HARD"]
const DIFF_DMG = [0.35, 1.0, 1.43]  # balance2 Easy; Hard ~= pre-patch enemy damage
const DIFF_HP = [0.6, 1.0, 1.15]
const DIFF_SPEED = [0.8, 1.0, 1.0]  # Easy enemy move/attack speed -20%
const DIFF_COOLDOWN = [1.4, 1.0, 1.0]  # Easy +40% extra attack cooldown
const DIFF_WINDUP = [0.15, 0.0, 0.0]  # Easy +0.15s telegraph
const DIFF_HERO_HP = [1.5, 1.0, 1.0]
const DIFF_POTION_CAP = [8, POTIONS, POTIONS]
const DIFF_POTION_HEAL = [80.0, POTION_HEAL, POTION_HEAL]
const DIFF_HURT_INVULN = [0.9, HURT_INVULN, HURT_INVULN]
const DIFF_ENERGY = [1.5, 1.0, 1.0]
const DIFF_SWORD_DMG = [1.25, 1.0, 1.0]
const DIFF_LOCK_RANGE = [14.0, LOCK_RANGE, LOCK_RANGE]
const EASY_BOSS_SPECIAL_DMG = 0.7  # extra -30% on Guardian slam / Captain Kaal dash
const EASY_BOSS_RECOVERY = 0.5  # extra punish window after slam/dash

# --- Phase 4: Cave, Dark Palace, Asura King Vritra, Ending & NG+ ---
const LAVA_DMG = 15.0
const CAVE_CHEST_COINS = 120
const CAVE_CHEST_ARROWS = 10
const CAVE_BRUTE_HP = 185.0
const PALACE_SHIELD_HP = 210.0
const PALACE_ARCHER_HP = 95.0
const VRITRA_HP = 750.0
const VRITRA_POISE = 120.0
const VRITRA_SLAM_RADIUS = 5.0
const BOSS_WAVE_SPEED = 12.0
const NG_PLUS_SCALE = 0.30  # +30% enemy HP and damage per NG+ cycle
const CAVE_BRUTE_ATK = {w = 0.85, a = 0.14, r = 0.65, dmg = 18.0, rng = 2.5, kb = 7.0, stop = 0.10, from = Vector3(2.5, -0.5, 0), to = Vector3(-1.0, 0.3, 0)}
const PALACE_SHIELD_ATK = {w = 0.90, a = 0.14, r = 0.72, dmg = 20.0, rng = 2.4, kb = 7.5, stop = 0.12, from = Vector3(2.6, 0, 0), to = Vector3(-1.0, 0, 0)}
const PALACE_BOW_ATK = {w = 0.82, a = 0.10, r = 0.45, dmg = 11.5, rng = 11.0, kb = 2.5, stop = 0.05, from = Vector3(0.6, 0.8, 0), to = Vector3(0, 0, 0)}
const VRITRA_COMBO1 = {kind = "combo1", w = 0.62, a = 0.12, r = 0.42, dmg = 18.0, rng = 3.2, kb = 5.0, stop = 0.09, from = Vector3(0.3, -1.8, 0), to = Vector3(0, 1.5, 0)}
const VRITRA_COMBO2 = {kind = "combo2", w = 0.48, a = 0.14, r = 0.62, dmg = 22.0, rng = 3.5, kb = 7.0, stop = 0.12, from = Vector3(2.5, 0.4, 0), to = Vector3(-1.1, -0.3, 0)}
const VRITRA_DASH = {kind = "dash", w = 0.78, a = 0.34, r = 0.68, dmg = 22.0, rng = 2.6, kb = 8.0, stop = 0.12, from = Vector3(0.4, -2.0, 0), to = Vector3(0, 1.5, 0)}
const VRITRA_WAVE = {kind = "wave", w = 0.88, a = 0.14, r = 0.72, dmg = 20.0, rng = 0.0, kb = 6.0, stop = 0.10, wave = true, from = Vector3(2.6, 0, 0), to = Vector3(-0.8, 0, 0)}
const VRITRA_SLAM = {kind = "slam", w = 1.05, a = 0.18, r = 0.82, dmg = 28.0, rng = 5.0, kb = 9.0, stop = 0.16, from = Vector3(2.8, 0, 0), to = Vector3(-1.2, 0, 0)}
const VRITRA_SUMMON = {kind = "summon", w = 0.90, a = 0.12, r = 0.55, dmg = 0.0, rng = 0.0, kb = 0.0, stop = 0.0, from = Vector3(2.8, 0, 0), to = Vector3(2.8, 0, 0)}
const VRITRA_COUNTER = {kind = "counter", w = 0.42, a = 0.12, r = 0.48, dmg = 18.0, rng = 3.0, kb = 6.5, stop = 0.10, from = Vector3(2.4, 0, 0), to = Vector3(-1.0, 0, 0)}

