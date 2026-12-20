# Corn Production Lab — developer entry point

Run from the repository root with Godot 4.4:

```sh
godot --path godot res://production/corn_lab/launcher.tscn
```

Or open `launcher.tscn` in the Godot editor and run the current scene (F6).
Choose one of five creature tabs and a card slot. The lower buttons open the
lineup/animation test, Archer card sandbox, or quadruped gait test. Press F10
in those scenes to return to the catalog. These scenes are isolated from game
saves and do not modify game content or balance. The launcher is a catalog and
selector; it is **not** a finished creature inspector or a full card battle.

Headless catalog check:

```sh
godot --headless --path godot --script res://production/corn_lab/check.gd
```

See `docs/progress/CORN_PRODUCTION_LAB_REPORT.md` for card-by-card status,
visual scope, animation gaps, test limitations, and integration readiness.
