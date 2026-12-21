# Publishing XP Insight

## Prepare a build

1. Merge the reviewed change on GitHub. Match the addon's TOC version to the planned release, for example `0.1.0-beta.1`.
2. Zip the runtime folder. Opening the ZIP should show one folder, `XPInsight/`, containing `XPInsight.toc` and its Lua files. GitHub's automatic source archive includes the repository wrapper and is unsuitable for installation.
3. Extract the ZIP into the Forever client's `Interface/AddOns` directory. Test a fresh install, a solo kill, a quest reward, a level change and widget placement after `/reload`. Record the game version and any limitations.
4. Tag the tested commit, for example `v0.1.0-beta.1`. Attach the tested ZIP to the matching GitHub release. Mark testing builds as prereleases.

## Create the CurseForge listing once

Open [Create a project](https://authors.curseforge.com/#/projects/create/choose-game) and select **World of Warcraft** and **Addons**. Check name availability, choose a relevant category and select the project's license. Provide an original square PNG logo at least 400 pixels wide, an English summary and a description covering controls, supported clients and estimate limitations. Include a gameplay screenshot and links to the GitHub repository and issue tracker.

The first file submission starts moderation. For public testing, choose **Beta**. Share the approved beta file page directly with testers. The project guide says a Beta can enable app sync, while the file guide requires a Release. Plan on an approved **Release** for default app distribution.

## Upload each version

1. In the [author dashboard](https://authors.curseforge.com/), open **Projects > XP Insight > Edit > Files > Upload file**.
2. Upload the same ZIP attached to the GitHub release. Choose the release channel and **WoW Forever** with the tested game version. List only clients that passed testing.
3. Add a short changelog describing player-visible changes and known issues. Submit the file and check its moderation status.
4. After approval, verify that the CurseForge app offers the build for the appropriate channel and client. For updates, install over the previous version and confirm that saved widget placement survives.

Keep the same CurseForge project and addon folder for updates. A GitHub tag alone does not upload a file to CurseForge.

## CurseForge references

- [Project setup and submission](https://support.curseforge.com/support/solutions/articles/9000197241-creating-and-submitting-a-project)
- [Logo and listing guidelines](https://support.curseforge.com/support/solutions/articles/9000199552-overview-of-the-project-submission-page)
- [File uploads, release channels and app visibility](https://support.curseforge.com/support/solutions/articles/9000197242)
