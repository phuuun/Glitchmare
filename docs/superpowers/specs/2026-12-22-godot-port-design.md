# Glitchmare: Unity to Godot 4.7 port

**Intent:** get the shipped Unity game (git `d82571d`) running in Godot at feature parity, as a solid base for later improvements.

**Goals:** main menu, Level 1, Level 2, bontet, moving platforms, puzzle pieces, boss casting scenes, hearts and damage, death and win screens, music and SFX. Both levels finishable from menu to final win screen.

**Non-goals (after the port):** boss attacks, new enemies or levels, visual polish.

**Constraints:** 1 Unity unit = 100 px, y axis flipped, 1280x720 view (orthographic size 3.6). Player: walk 500, run 900, jump 1500, gravity 3924 px/s. Keep the original behavior except obvious bugs (such as the win screen's reversed left/right keys).

**Approaches**
- *One-time converter script (chosen):* reads the Unity scenes and writes normal, editable Godot scenes. Accurate and repeatable.
- *Rebuild by hand:* about 775 tiles plus objects; slow and error-prone.
- *Another engine:* discards the assets already imported and gains nothing for a small 2D platformer.

**Builder's calls:** scene structure, collision layers, autoloads, test approach.

**Check:** headless test of the game rules, plus rendered screenshots compared with the July gameplay recordings.
