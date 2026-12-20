# DRAGONFALL — Echoes of Eternity

**Rilis uji terbaru: [0.2.1 — Uji Kontrol](README-0.2.1.md)**

## 0.2.0 — Rise of the Dragons (Android test)

Original offline isometric 3D action RPG, developed separately from Glowstead for Hedi.
Godot 4.8 stable • Android ARM64 • application ID `id.hedi.dragonfall`.

## Getting started
- Clone this repository. Its reusable game assets are stored in compressed, checksum-verified parts under `asset-bundles/` to avoid per-file upload limits.
- Run `python scripts/unpack_assets.py` once in the root to restore all model, texture, audio and license files to `assets/`. A downloaded full project ZIP already includes the assets.
- Open `project.godot` with Godot 4.8, wait for import, press F5.
- Choose a hero, then World → Whispering Wilds to begin the campaign.

## Controls
WASD/arrows to move; Space hold to attack; 1–4 skills; Q potion; R return scroll;
E interact; Shift dodge; Tab equipment; F weapon swap; M atlas; Escape menu.
Touch joystick and action buttons built in; menu panels pause combat.

## Added in 0.2.0
- Adapted architectural ideas from Hedi's Realms of Ash: connected procedural 3×3 dungeon chambers, AStarGrid2D enemy routing, merged stone walls, emissive props, traps and loot chests.
- Descend after the guardian and six regular enemies are defeated; dragon bosses every four floors, Drakath from floor 12, increasingly strong enemies.
- Relic currency for Fire / Ice / Storm / Venom enchantment, four distinct upgradeable passive talents (Vampiric, Fortune, Iron Skin, Focus).
- Added Android export preset, distinct app icon and a separate test package.
- Existing features: six hero classes, seven realms, weapon/attribute/skill upgrades, gold and item vault, merchant, arena/AI duel, summon, daily rewards, elemental effects, minimap, offline local progression.

## Android test build
A signed 0.2.0 experimental APK was packaged from the project's export payload and a clean runtime extracted from Hedi's own Glowstead 1.10.2 APK. Runtime native library has the exact Godot 4.8 build ID. The application identifier, provider authorities, title, icon, renderer and version are separate. APK V2 signature and sparse payload index integrity were verified; the exact exported payload passed smoke tests on desktop Godot. Installation and performance on a physical Android device have not been tested.

The included `apk_runtime_build.py` is an experimental reproducibility helper, not the normal Android publishing workflow. It needs the matching prior user-owned APK, Godot-exported ZIP payload, original SVG and a separate test signing key. The APK signing key is private and is not committed. For production, install official Godot Android export templates, JDK, Android SDK and use the Android export preset with a proper persistent release keystore. Do not use a test build for Play Store distribution.

## Verification
`godot --headless --path . --editor --import --quit`
`godot --headless --path . -- --smoke-test`
The smoke test covers hero selection, shops, gear, stash, skill views, weapon upgrade, damage, summon, area unlock, teleport/return, connected dungeon and floor descent, and training AI.
`TEST-RESULT.txt` records the results.

## Limitations
Prototype; visual polish, boss and combat balancing, real-device profiling, multiple save slots, more distinct dragon rigs, quest storyline, full campaign endgame, detailed elemental VFX, and comprehensive navigation are future work. A dungeon return recreates the expedition with the same layout, but combat and chest state reset. Runtime-derived test APK is not a standard SDK build; no device/emulator validation performed. There is no internet requirement or online database.

## Source and asset provenance
- Realms of Ash: Rise of the Dragon King, supplied by Hedi on 20 December 2026. Concepts reimplemented for Dragonfall rather than importing its farm game or replacing Dragonfall identities.
- Glowstead 1.10.2 and prior licensed assets, plus 56 CC0 static monster models by isaiah658.
- KayKit, Quaternius, crossover Fire Dragon and others: attribution files inside `assets/` are retained.
- Unknown raw binary assets and Realms of Ash-specific key art are not reused.
- Dragonfall source and project-specific artwork are not licensed for redistribution by this README. Review original third-party terms before distribution.
