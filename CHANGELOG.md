# Changelog

## Unreleased

[Alpha testing](https://github.com/xKingPanda/simple-xp-tracker/pull/1) is in progress. No stable builds have shipped.

### 0.1.0-alpha.7

- Renamed XP Insight to Simple XP Tracker. The command is now `/sxp`.
- Renamed the runtime folder and saved variable. See the installation section for migration.
- Added tested release archives and automatic CurseForge submission for configured releases.

### 0.1.0-alpha.6

- Retain time to level across idle periods, combat, zoning and UI reloads.
- Refresh the estimate on qualifying XP gains and clear it on level-up.
- Remove the sample expiration timer and validate saved preferences on load.

### 0.1.0-alpha.5

- Keep the last confirmed food and sleeping bag bonuses during combat. Refresh them after combat ends.
- Retain the rested estimate when the client temporarily withholds the pool.

### 0.1.0-alpha.4

- Keep the last valid kill estimate through quests, zoning, reloads and changes in group composition.
- Show a blue estimate for active food, sleeping bag and rested bonuses.
- Add per-character display controls under Options > AddOns > Simple XP Tracker.

### 0.1.0-alpha.3

- Added per-character time formats and a hidden time option.
- Clear the previous kill sample when Well Fed or Well-Rested stacks change on English clients.

### 0.1.0-alpha.2

- Shortened the time estimate and tightened the spacing between values.
- Replaced once-per-second polling with game events and sample expiration.

### 0.1.0-alpha.1

- Added remaining XP, English kill estimates and a five-minute leveling pace.
- Added Shift-drag placement per character and `/sxp reset`.
