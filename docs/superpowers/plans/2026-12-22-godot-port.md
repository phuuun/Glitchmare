# Godot port: plan

Spec: `docs/superpowers/specs/2026-12-22-godot-port-design.md`. Reference: the 2026-07-04 00-42-46 recording.

1. **Game scripts** (`scripts/`): player, bontet, moving platform, puzzle piece, boss area, level, HUD, choice screens (menu, death, win).
2. **Converter** (throwaway, not kept in the repo): Unity scenes to `scenes/*.tscn` and `scenes/tiles.tres`. Counts must match Unity: tiles 326+46 and 449+308, bontet 5 and 12, platforms 3 and 5, pieces 9 and 9.
3. **Rules test** (`tests/rules_test.gd`): speeds, jump height, stomp, damage, death, pieces, spell, barrier, portal, next level, final win.
4. **Visual check** against the recording, then an independent review.

Units: 1 Unity unit = 100 px. View 1920x1080 at camera zoom 2 (what the recordings show; the spec's 1280x720 figure ignored the pixel-perfect camera).
