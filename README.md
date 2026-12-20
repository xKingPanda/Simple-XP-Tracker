# XP Insight

**How many more of this enemy do I need to defeat to level up?**

XP Insight is a planned Lua addon for World of Warcraft: Forever. The design puts the answer, remaining XP and estimated time to level in one movable line.

> **37 kills** | 4,255 XP | 20m 30s

This is a design example. There is no installable build yet.

## How the estimate should work

With 4,255 XP left and 115 XP per kill, it takes 37 kills to level. Even one more point of required XP raises that to 38. The estimate assumes the same enemy level and XP bonuses.

A quest reward should reduce the XP remaining without changing the estimated value of a kill. If several enemies die together and the game reports a single XP gain, the tracker should skip that sample. Time to level uses recent XP earned per minute and stays hidden until enough data is available.

## Roadmap

- [ ] Verify which game events reliably connect an XP gain to a single enemy.
- [ ] Test the estimate in isolation with rounding boundaries, rested XP expiration, group changes and level transitions.
- [ ] Build a text-only widget that remembers its position after a UI reload.
- [ ] Compare predictions with actual solo kills in game before packaging a CurseForge release.
