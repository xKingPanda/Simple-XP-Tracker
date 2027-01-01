# Simple XP Tracker

**How many more kills until the next level?** Simple XP Tracker is a movable text widget for World of Warcraft: Forever. It shows remaining XP, an estimate based on verified kills and a recent leveling pace.

![Simple XP Tracker in WoW Forever showing 461 kills, 427 with bonuses, 110,522 XP remaining and 12h 45m to level](docs/widget.png)

## Installation

[Download the beta](https://github.com/xKingPanda/simple-xp-tracker/releases) and extract the attached SimpleXPTracker ZIP. Remove the previous `XPInsight` folder before enabling Simple XP Tracker. To keep settings with WoW closed, copy each character’s `SavedVariables/XPInsight.lua` to `SimpleXPTracker.lua` in the same directory and rename `XPInsightDB` to `SimpleXPTrackerDB` in the copy.

1. Copy the `SimpleXPTracker` folder into `_forever_/Interface/AddOns/`. Check that `SimpleXPTracker/SimpleXPTracker.toc` sits directly inside it.
2. Enable Simple XP Tracker and log in on a leveling character. Look below the center of the screen.
3. Hold Shift and drag the text to move it. Use `/sxp reset` to restore the default position. Placement is saved per character.

## Display settings

**Options > AddOns > Simple XP Tracker** opens on **Display** with a sample that updates as you make changes. Use checkboxes to show or hide fields and menus to select values directly. Minimal turns off the tooltip. Standard shows available quest, faction and dungeon details. Detailed adds base kill XP and the rested pool. Changing individual fields selects Custom.

Adjust text size from 80% to 150%, shorten large XP amounts, or lock Shift-drag. Confirm **Restore defaults** to reset all four tabs while keeping placement, recorded XP and dungeon history. Reset position moves only the widget. The blue number in parentheses estimates kills with active bonuses. The gold number excludes those bonuses.

## Dungeon runs

Enter a five-player instance with tracking enabled. The tracker recognizes supported final bosses by encounter ID or English name, including English kill XP messages. A dungeon completion reward also confirms a clear. For other routes, use `/sxp finish` **inside the dungeon after the final rewards arrive**. If there are no measurable rewards yet, you can retry. Leaving alone discards the attempt. Logging in, reloading or enabling tracking inside a dungeon skips that attempt. If Dungeons says **Waiting for next dungeon**, tracking resumes on a fresh entry. Joining a group already partway through a run can still produce a partial sample.

When a boss signal arrives first, a dungeon finder reward within 10 seconds of the saved clear can update that same entry. A quick exit uses the latest available XP. Rewards received after leaving may be missed.

The centered line estimates runs to the next level or watched standing. Hover for the last reward and duration. **Dungeons** shows the current run or last clear. Use **Save clear** for a missed completion before leaving. This tab controls line size, visibility and optional quest subtraction. By default five outdoor kills hide the line. Timed options begin on the first outdoor kill.

The tracker stores 12 clears per character and takes the median of up to three matching dungeon and difficulty samples. Recognized wings on shared maps such as Scarlet Monastery are kept separate once the final boss identifies the wing. XP excludes reported quest rewards. If rested XP runs out during a clear, the tracker removes the estimated bonus and uses the result for unrested runs. A change of watched faction or a quest turn-in discards that run’s reputation sample. Different routes and rested pool sizes can still affect results.

## Watched reputation

Select a faction for tracking in Blizzard's Reputation panel. Hover over the widget to check progress or left-click to switch between XP and reputation. Shift-drag still moves it. At maximum level the widget automatically follows the watched faction and hides when none is selected. The add-on never changes your selection.

Open **Options > AddOns > Simple XP Tracker > Reputation** to change automatic switching, click behavior, preferred mode and visible fields. The estimate uses the same last-kill or rolling window as XP. Changing factions, standings or zones with a loading screen clears the sample.

A kill estimate appears after a positive standing change matches a verified XP kill or, at maximum level, an observed enemy target death. Keep the enemy targeted through death. Group kills, rapid pulls, delayed gains and restricted combat data can leave the estimate unavailable or inaccurate. The count assumes the same reputation per kill continues to the next standing. Exalted ends the estimate.

## Completed quests

Open **Options > AddOns > Simple XP Tracker > Quests**. The yellow `(+XP)` is the sum of known XP rewards for completed quests still in your log. Hover for the count. Missing rewards are skipped. The actual XP gap stays white.

- **Ready to Level** replaces the visible timer in green when turn-ins cover the gap. Your kill count stays unchanged by default.
- **Kill count** and **Time to level** independently subtract those rewards from estimates. They assume you turn everything in. Travel time is excluded.
- **Blizzard XP bar** is off by default. Enable it for a yellow strip from current XP to projected XP, capped at the end of the bar. It leaves the bottom visible for rested XP. Replacement bars and unsupported layouts may show only the widget.
- Turn off **Track quest XP** to stop scanning and hide both previews. All choices are per character.

## Kill estimates

On **Display**, use **Estimate** to choose between the last verified kill (default) and the last 5, 10 or 25 kills. A tilde marks a rolling estimate. It uses the available samples immediately. Detailed hover shows the sample count. Quest rewards reduce remaining XP without entering the average.

The selected window survives reloads. Its samples start fresh on reload, level-up, instance changes or window changes. Switching back to Last kill restores the saved single-kill baseline.

## Time format

| Command | Display |
| --- | --- |
| `/sxp time hm` (default) | 1h 15m |
| `/sxp time clock` | 1:15 |
| `/sxp time minutes` | 75m |
| `/sxp time off` | Hidden |

The format is saved per character. Hours are omitted below one hour in the default format.

## Read the estimate

- **Kills** assumes the same XP per enemy. With 115 XP per kill, 4,255 XP takes 37 kills and 4,256 takes 38. The tracker matches English kill messages to a player XP change within half a second. Unmatched messages and kills with an unreadable active rested pool leave the last valid sample intact.
- **XP** is the amount left in the current level. A quest reduces this value without supplying a new kill sample.
- **Time** uses XP gains from the last five minutes, including quests. Three gains spanning at least 30 seconds establish a pace. During downtime, the last estimate stays visible through combat, zoning and reloads. It refreshes when enough new data is available and resets on level-up.

In Last kill mode, the last matched kill supplies a per-character baseline that survives reloads. Quest rewards reduce remaining XP without replacing that baseline. The estimate models Well Fed (+5%), Well-Rested (+1% per stack up to three) and the remaining rested pool. Food and sleeping bag bonuses are assumed to continue. Server rounding, other modifiers and changes in enemy level or group size can affect accuracy. Time uses recent gains across bonus changes.

## Development

Run `lua5.1 tests/widget.lua` from the repository root. The tests simulate WoW events. Before release, compare the count against consecutive solo kills on the Forever client, turn in a quest, move the widget and verify its position after `/reload`.

See the [publishing guide](docs/Publishing.md) for packaging and updates.

[Roadmap](ROADMAP.md) · [Milestones](https://github.com/xKingPanda/simple-xp-tracker/milestones) · [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)
