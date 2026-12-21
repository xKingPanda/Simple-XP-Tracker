# Working on Simple XP Tracker

Start with an issue describing a player-visible problem, an example and a way to verify the fix. Link the pull request to that issue. Branch from the latest `main`. Keep each pull request focused on one independently testable change. Include a regression test for changed behavior.

## Review and merge

- Report automated results separately from in-game observations. Link unresolved checks to an open issue.
- Use `Closes #123` when merging completes the issue. Use `Refs #123` for partial progress.
- Review the diff and wait for the test and packaging workflow to pass on the latest commit. Squash intermediate edits into one descriptive commit when they form a single change.
- Close a milestone when its acceptance criteria are verified. Publish versioned builds from tested commits.

## Release targets

| Target | Acceptance criteria |
| --- | --- |
| 0.1.0 | [Validate estimates and saved placement](https://github.com/xKingPanda/simple-xp-tracker/issues/2) |
| 0.2.0 | [Measure accuracy and idle cost](https://github.com/xKingPanda/simple-xp-tracker/issues/3) |
| 0.3.0 | [Check readability across UI scales](https://github.com/xKingPanda/simple-xp-tracker/issues/4) |
| 1.0.0 | [Verify distribution and upgrades](https://github.com/xKingPanda/simple-xp-tracker/issues/5) |

## Adding a feature

Keep the default display to one line. Prefer game events to recurring timers. Isolate new calculations from frame drawing and pass private state through the addon namespace. List new Lua files in load order in SimpleXPTracker.toc and exercise that order in tests. Preserve existing character settings when adding fields.

Run `lua5.1 tests/widget.lua` from the repository root. Test gameplay changes on Forever and record the build and locale. Update CHANGELOG.md for player-facing changes. Package only the SimpleXPTracker folder and verify upgrades before tagging a release.
