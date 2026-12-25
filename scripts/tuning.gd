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
const ENEMY_COOLDOWN = 1.8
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
const ENEMY_ATK = {w = 0.60, a = 0.12, r = 0.55, dmg = 14.0, rng = 2.2, kb = 4.0, stop = 0.08, from = Vector3(2.4, -0.5, 0), to = Vector3(-0.9, 0.3, 0)}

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
const POTIONS = 3
const POTION_HEAL = 40.0
const XP_PER_LEVEL = 100
const SHIELD_ATK = {w = 0.90, a = 0.14, r = 0.80, dmg = 24.0, rng = 2.3, kb = 7.0, stop = 0.12, from = Vector3(2.6, 0, 0), to = Vector3(-1.0, 0, 0)}
const BOW_ATK = {w = 0.80, a = 0.10, r = 0.50, dmg = 12.0, rng = 9.0, kb = 2.0, stop = 0.05, from = Vector3(0.6, 0.8, 0), to = Vector3(0, 0, 0)}
const BITE_ATK = {w = 0.45, a = 0.30, r = 0.50, dmg = 9.0, rng = 1.5, kb = 3.0, stop = 0.05, from = Vector3.ZERO, to = Vector3.ZERO}
const SLAM = {kind = "slam", w = 1.10, a = 0.15, r = 0.90, dmg = 30.0, rng = 4.0, kb = 8.0, stop = 0.14, from = Vector3(2.8, 0, 0), to = Vector3(-1.2, 0, 0)}
const SWEEP = {kind = "sweep", w = 0.75, a = 0.20, r = 0.80, dmg = 20.0, rng = 3.6, kb = 7.0, stop = 0.10, from = Vector3(0.3, -2.0, 0), to = Vector3(0, 2.0, 0)}
const SUMMON = {kind = "summon", w = 0.80, a = 0.10, r = 0.60, dmg = 0.0, rng = 0.0, kb = 0.0, stop = 0.0, from = Vector3(2.8, 0, 0), to = Vector3(2.8, 0, 0)}
