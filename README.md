# Astra Blade ⚔️

An original Indian myth-inspired **3D Android action game** built with **Godot 4.8** — a complete playable game (Phase 4), developed and phone-tested on a Moto G35 5G.

> Hero **Veer** travels village → forest → temple → Fort Town → Mountain → Cave → Dark Palace, to face **Asura King Vritra** and recover the stolen sacred Astra relic.

## 📱 Download & Play

**[⬇️ Download Astra Blade v2.0 APK](https://github.com/akashmali-dev/astra-blade/releases/tag/v2.0)** — playable Android build (26.5 MB), village to final boss, Easy/Normal/Hard.

## 📸 Screenshots

| Village | Fort Town | Final Boss — Vritra |
|---|---|---|
| ![Village](Village.png) | ![Fort Town](Fort.png) | ![Vritra final boss](Vritra.png) |

## 🎮 Current Build (Phase 4 — complete game)

- **Continuous world:** village → forest → temple → Fort Town → Mountain Path → Mountain Cave (lava bridge) → Dark Palace → Vritra's throne
- **Combat:** 3-hit combo, heavy, parry, hit-stop, dodge i-frames, Astra skill, bow, lock-on
- **Enemies & bosses:** bandit, shield soldier, archer, wolf, cave brute, palace guards — Stone Guardian, Fort Captain, Captain Kaal, 3-phase final boss **Asura King Vritra**
- **Systems:** 9-quest story, dialogue, blacksmith shop + 5 sword tiers, coins/potions/XP, save, shrine respawn, boss bars, minimap, touch HUD
- **Ending + New Game+**, difficulty Easy (default) / Normal / Hard
- **Quality gates:** **177/177 automated tests passing** in Godot 4.8
- **Performance:** 45–60 FPS on Moto G35 5G; batching cut Fort draw calls **211 → 71**, all zones <130

## 🧭 The Journey

| Phase | What happened | Result |
|---|---|---|
| **Plan** | Full game plan + exact budget: 12 levels, 3 worlds, 3 bosses, Hindi + English, offline, ₹0 development cost | Design locked |
| **Tool test** | Same small game task given to multiple AI coding tools, scored on a /100 rubric with automated tests | Best tool chosen per job: combat systems, levels/HUD, integration/QC/APK |
| **Phase 1** | Combat prototype (hero vs bandit) merged with a temple-courtyard arena, HUD, boss bar and minimap | 33/33 + 57/57 tests, first Android APK |
| **Phase 1 phone test** | APK tested on Moto G35: buttons felt good, but 29 FPS | Optimized build: up to 52 FPS |
| **Phase 2** | Continuous village → forest → temple world, 4 enemy types, Stone Guardian boss, quests/coins/potions/save | **79/79 tests, 45–60 FPS on phone** ✅ |
| **Phase 3** | Fort Town + Mountain Path, two captains, blacksmith shop, dialogue/story, bow, 6 quests | 111/111 tests |
| **Balance** | Too hard on phone → two tuning passes, Easy/Normal/Hard, Easy default | 137/137 tests, fun confirmed |
| **Phase 4** | Cave + lava bridge, Dark Palace, Vritra final boss, ending, NG+, batching | **177/177 tests, complete game** ✅ |
| **Next** | Art pass: real character models, animation, audio | Planned |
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

Complete game loop, but **placeholder shapes/animation and no audio yet** — art pass is next. Screenshots/APK binaries are not in this repo (source only). Every phase ends with an APK phone-test gate before moving on.

## 👤 Author

**Akash Mali** — B.Tech in Artificial Intelligence & Data Science, GSMCOE Pune (Class of 2028)
[GitHub](https://github.com/akashmali-dev) · [LinkedIn](https://www.linkedin.com/in/akash-mali-574164428) · [Scene Recorder app](https://github.com/akashmali-dev/scene-recorder)
