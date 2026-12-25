# Astra Blade — Development Journey

How a powerful 3D Android game is being built from scratch with free tools, phase by phase, with a real phone test at every gate.

## 1. The idea and the budget
Goal: a Swordigo-inspired but much more powerful 3D Android action game, original Indian myth-inspired world, made only with free AI tools. A full plan was written first: 12 levels, 3 worlds, 9 enemy types, 3 bosses, Hindi + English, offline, no ads/IAP in v1, under 600 MB, 60 FPS target on a Moto G35. Budget: **₹0 development**, maximum ₹2,500 reserve only for a Google Play developer account. Every asset must be licence-safe.

## 2. Testing the tools before trusting them
Instead of guessing, the same small game task (hero movement, double jump, dodge, 3-hit combo, one enemy, checkpoint, goal) was given to multiple AI coding tools and scored on a /100 rubric with automated tests. Scores were close (93–96 for code), and each tool had a different strength. Decision: use each tool for what it is best at — combat systems, levels/HUD, and integration/QC/APK pipeline — with the human directing and testing everything.

## 3. Phase 1 — combat prototype
Hero vs bandit: combo, parry, hit-stop, dodge i-frames, Astra skill. Merged with a temple-courtyard arena, HUD, boss bar and live minimap. **33/33 combat tests + 57/57 arena tests passing.** First real Android APK built.

**Phone test:** ran OK, buttons felt good — but only **29 FPS**. Optimization pass (adaptive render scale, fewer torch lights, reduced shadow/dust/HUD redraw, combat unchanged) reached **up to 52 FPS**.

## 4. Phase 2 — a connected world
Village → forest → temple in one continuous map. New enemies: shield soldier, archer, wolf. **Stone Guardian mini-boss** guards the north gate. Coins, potions, XP, quests, save system, shrine respawn.

**Result: 79/79 automated tests passing, 45–60 FPS on the Moto G35 — performance gate passed.** ✅

A second, visually richer continuous-world build was also tested (33/33 + 46/46 tests) and deliberately kept aside as the Phase 4 art-pass reference, because merging its larger layout now would mean remapping spawns, quests and saves and retesting FPS. Discipline over decoration.

## 5. What is next
- **Phase 3:** Fort Town + Mountain Path, elite captain, blacksmith shop + sword upgrades, elder/blacksmith dialogue and story (hero Veer vs Asura King Vritra), bow unlock, quest chain
- **Phase 4:** Art pass — real models, animation, environment
- **Phase 5:** Polish, stable 60 FPS
- **Phase 6:** Google Play release

## Lessons so far
- Test the tools on one small task before building the real thing.
- Every phase ends with an APK on a real phone — FPS numbers, not opinions.
- Automated tests catch what eyes miss; 79 tests guard every new build.
- Placeholder art is fine early; performance and game feel are not negotiable.

## 6. Phase 3 — fort, mountain, story
Fort Town + Mountain Path north of the temple, two captains (Fort Captain, Captain Kaal with dash/counter), blacksmith shop with 5 sword tiers, elder/blacksmith dialogue, bow unlock, 6-quest chain. **111/111 tests first try.**

## 7. Balance — listening to the phone test
The game was too hard: repeated losses before Captain Kaal, even after a first tuning pass. Second pass made Easy genuinely casual (enemy damage/HP/speed down, hero HP/potions up, stronger lock-on), with Easy/Normal/Hard toggle and Easy as default. **137/137 tests.** Phone verdict: "It's good ok now."

## 8. Phase 4 — cave, palace, final boss
Mountain Cave with lava bridge, Dark Palace with elite guards and boss door, **Asura King Vritra** 3-phase final boss (combo/dash, summons + Astra waves, enrage slam + guard break), death cinematic, Astra relic recovery, ending screen, New Game+ (+30% scaling). Geometry batching cut Fort draw calls **211 → 71**; all zones under 130. Two parse fixes during QC, then **177/177 tests passing.** Phone verdict: OK.

## 9. What is next
- Art pass: real character models, animation, environment dressing, audio
- Polish: stable 60 FPS, menu/tutorial
- Google Play release (closed test, then public)
