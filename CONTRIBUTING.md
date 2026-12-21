# Working on XP Insight

Start with an issue describing a player-visible problem, an example and a way to verify the fix. Link the pull request to that issue. Use a feature branch and include a regression test for changed behavior.

## Release targets

| Target | Acceptance criteria |
| --- | --- |
| 0.1.0 | [Validate estimates and saved placement](https://github.com/xKingPanda/xp-insight/issues/2) |
| 0.2.0 | [Measure accuracy and idle cost](https://github.com/xKingPanda/xp-insight/issues/3) |
| 0.3.0 | [Check readability across UI scales](https://github.com/xKingPanda/xp-insight/issues/4) |
| 1.0.0 | [Verify distribution and upgrades](https://github.com/xKingPanda/xp-insight/issues/5) |

## Adding a feature

Keep the default display to one line. Prefer game events to recurring timers. Isolate new calculations from frame drawing and pass private state through the addon namespace. List new Lua files in load order in XPInsight.toc and exercise that order in tests. Preserve existing character settings when adding fields.

Run `lua5.1 tests/widget.lua` on the addon branch. Test gameplay changes on Forever and record the build and locale. Update CHANGELOG.md for player-facing changes. Package only the XPInsight folder and verify upgrades before tagging a release.
