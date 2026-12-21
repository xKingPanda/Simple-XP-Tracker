# XP Insight

**How many more kills until the next level?** XP Insight is a movable text widget for World of Warcraft: Forever. It shows remaining XP, an estimate based on the last verified kill and a recent leveling pace.

> **37 kills** | 4,255 XP | 21m

One line of small text, with no panel or background. In-game validation is pending.

## Try the alpha

[Download the alpha source ZIP](https://github.com/xKingPanda/xp-insight/archive/refs/heads/feature/compact-widget.zip) and extract it. The [draft implementation](https://github.com/xKingPanda/xp-insight/pull/1) is awaiting [in-game verification](https://github.com/xKingPanda/xp-insight/issues/2).

1. Copy the inner `XPInsight` folder into `_forever_/Interface/AddOns/`. Check that `XPInsight/XPInsight.toc` sits directly inside it.
2. Enable XP Insight and log in on a leveling character. Look below the center of the screen.
3. Hold Shift and drag the text to move it. Use `/xpi reset` to restore the default position. Placement is saved per character.

## Time format

| Command | Display |
| --- | --- |
| `/xpi time hm` (default) | 1h 15m |
| `/xpi time clock` | 1:15 |
| `/xpi time minutes` | 75m |
| `/xpi time off` | Hidden |

The format is saved per character. Hours are omitted below one hour in the default format.

## Read the estimate

- **Kills** assumes the same XP per enemy. With 115 XP per kill, 4,255 XP takes 37 kills and 4,256 takes 38. The alpha matches English kill messages to a player XP change within half a second. Restricted messages, overlapping kills and changes in rested status can leave the count blank.
- **XP** is the amount left in the current level. A quest reduces this value without supplying a new kill sample.
- **Time** uses all XP gains in the last five minutes, including quests. It appears after three gains spanning at least 30 seconds. The estimate updates on gains and sample expiry, rounded up to whole minutes.

Kill estimates use awarded XP, including applicable bonuses. Changes to rested status or detected Well Fed and Well-Rested stacks clear the previous kill sample. Estimates assume current conditions continue. Time reflects recent gains, including those before a buff change.

## Development

On the addon branch, run `lua tests/widget.lua` from the repository root. The tests simulate WoW events. Before release, compare the count against consecutive solo kills on the Forever client, turn in a quest, move the widget and verify its position after `/reload`.

See the [publishing guide](https://github.com/xKingPanda/xp-insight/blob/feature/compact-widget/docs/Publishing.md) for packaging and updates.

[Milestones](https://github.com/xKingPanda/xp-insight/milestones) · [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)
