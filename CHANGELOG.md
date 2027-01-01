# Changelog

## 0.6.0-beta.1

- Count delayed dungeon completion rewards once, including rewards that arrive during a level-up or just before zoning out. Skip partial starts after logging in, reloading or enabling tracking inside a dungeon.
- Keep the last reliable kill estimate when combat hides rested XP. Account for rested changes that arrive before the kill message.
- Keep watched reputation and run estimates working at maximum level when the XP limit is unavailable.
- Refresh open settings after slash commands and widget clicks. Ignore damaged dungeon entries while keeping valid clears and character settings.

- Recognize more dungeon clears by encounter ID and English kill XP messages, separate supported wings and keep estimates when rested XP runs out. Retry an early `/sxp finish` after rewards arrive.
- Use fixed settings tabs, checkboxes and dropdown menus. Check dungeon status and save missed clears from Dungeons.
- Remove position lock status and last pace from the tooltip.

## 0.5.0-beta.1

- Estimate dungeon runs to level or next watched standing. Configure the centered line under Dungeons. Use `/sxp finish` inside a dungeon after an unrecognized clear.

## 0.4.0-beta.1

- Follow Blizzard’s watched faction on hover, by left-click or automatically at maximum level.
- Show remaining reputation, next standing and estimated kills after a matched gain. Customize fields under Reputation.

## 0.3.0-beta.2

- Show completed quest XP in yellow and replace the timer with Ready to Level when turn-ins cover the gap.
- Optionally account for turn-ins in kill and time estimates independently.
- Enable a yellow preview on Blizzard’s XP bar under Quest settings. It starts off.

## 0.3.0-beta.1

- Choose the last kill or a rolling average of 5, 10 or 25 verified kills. View sample counts in Detailed hover.

## 0.2.0-beta.1

- Preview display presets, choose fields, scale text and shorten large XP values.
- Lock placement and inspect recent XP per hour on hover.

- `/sxp reset` and `/sxp time` now accept mixed case and extra spaces.

## 0.1.0-beta.1

First public beta for WoW Forever 1.60.1. The runtime is unchanged from alpha.7.

- Track estimated kills, XP remaining and time to level in one movable line.
- Compare normal kills with estimates for food, sleeping bag stacks and rested XP.
- Adjust time format and bonus visibility per character under Options > AddOns > Simple XP Tracker.

Kill detection currently requires English XP messages.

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
