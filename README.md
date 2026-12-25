# Astra Blade ⚔️

An original Indian myth-inspired **3D Android action game** built with **Godot 4.8** — currently a playable Phase 2 prototype, developed and phone-tested on a Moto G35 5G.

> Hero **Veer** travels from his village, through the forest, to the temple — fighting bandits, shield soldiers, archers and wolves, and facing the **Stone Guardian** who guards the north gate.

## 🎮 Current Build (Phase 2)

- **Connected world:** village → forest → temple route in one continuous map
- **Combat:** 3-hit sword combo, parry, hit-stop, dodge with i-frames, Astra skill, lock-on
- **Enemies:** bandit, shield soldier, archer, wolf — plus the **Stone Guardian mini-boss** whose defeat opens the north gate
- **Systems:** coins, potions, XP, quests, save system, shrine respawn, boss health bar, live minimap, touch controls + HUD
- **Quality gates:** **79/79 automated gameplay tests passing** in Godot 4.8
- **Performance:** optimized from **29 FPS → 45–60 FPS** on a Moto G35 5G (adaptive render scaling, light/shadow/dust/HUD optimizations)

## 🧭 The Journey

| Phase | What happened | Result |
|---|---|---|
| **Plan** | Full game plan + exact budget: 12 levels, 3 worlds, 3 bosses, Hindi + English, offline, ₹0 development cost | Design locked |
| **Tool test** | Same small game task given to multiple AI coding tools, scored on a /100 rubric with automated tests | Best tool chosen per job: combat systems, levels/HUD, integration/QC/APK |
| **Phase 1** | Combat prototype (hero vs bandit) merged with a temple-courtyard arena, HUD, boss bar and minimap | 33/33 + 57/57 tests, first Android APK |
| **Phase 1 phone test** | APK tested on Moto G35: buttons felt good, but 29 FPS | Optimized build: up to 52 FPS |
| **Phase 2** | Continuous village → forest → temple world, 4 enemy types, Stone Guardian boss, quests/coins/potions/save | **79/79 tests, 45–60 FPS on phone** ✅ |
| **Phase 3 (next)** | Fort Town + Mountain Path, elite captain, blacksmith shop + sword upgrades, elder/blacksmith dialogue, bow unlock, quest chain | In progress |
| **Phase 4** | Art pass: real character models, animation, environment dressing | Planned |
| **Phase 5** | Polish + stable 60 FPS on Moto G35 | Planned |
| **Phase 6** | Google Play release | Planned |

Full story: [docs/JOURNEY.md](docs/JOURNEY.md)

## 🛠️ Tech

- **Engine:** Godot 4.8 (GDScript, custom shaders)
- **Platform:** Android (arm64 APK), touch controls
- **Testing:** automated gameplay test suite (`tests/run_tests.gd`)
- **Workflow:** AI-assisted development with human direction, QC, automated tests and real-device performance gates at every phase

## ▶️ Run It

1. Open this folder in **Godot 4.8**
2. Press **Play** (main scene: `main.tscn`)
3. Run tests: `godot --headless --script tests/run_tests.gd`

Android export preset is included (`export_presets.cfg`); you need your own Android SDK + debug keystore to build the APK.

## ⚠️ Honest Status

This is a **prototype**: placeholder shapes/animation, no audio yet, coins not yet spendable (shop comes in Phase 3), no elder dialogue yet. Every phase ends with an APK phone-test gate before moving on.

## 👤 Author

**Akash Mali** — B.Tech in Artificial Intelligence & Data Science, GSMCOE Pune (Class of 2028)
[GitHub](https://github.com/akashmali-dev) · [LinkedIn](https://www.linkedin.com/in/akash-mali-574164428) · [Scene Recorder app](https://github.com/akashmali-dev/scene-recorder)
