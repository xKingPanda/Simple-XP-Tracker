# Publishing Simple XP Tracker

## One-time setup

1. Create the [CurseForge project](https://authors.curseforge.com/#/projects/create/choose-game) for World of Warcraft and complete its listing. Record the numeric project ID.
2. Under GitHub Settings > Secrets and variables > Actions, create repository variable `CF_PROJECT_ID`. Store a [CurseForge upload token](https://authors.curseforge.com/#/settings/api-tokens) as repository secret `CF_API_TOKEN`. Never commit the token.
3. Confirm that the supported Forever version in the workflow matches the tested client. The workflow queries the [Upload API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api) for its numeric ID and stops on missing or ambiguous matches.

## Practice without publishing

Select Actions > Test and package > Run workflow. On main, the CurseForge job verifies that the configured token can request the game version list and resolve the Forever version. This does not test project upload permission. Inspect the checks, then download the artifact and extract the outer wrapper. The inner ZIP should contain one SimpleXPTracker folder. Pull requests, main pushes and manual runs never submit files.

## Publish a tested build

Update the TOC version and changelog in a pull request. Test a clean installation and an upgrade on Forever. Confirm solo kills, quest rewards, bonus changes and placement after reload. Merge after checks pass.

Publish a GitHub release from that commit. Use a tag matching the TOC with a v prefix and include player-facing release notes. Mark alpha and beta builds as prereleases. For example, v0.1.0-alpha.7 publishes to Alpha, v0.1.0-beta.1 to Beta and v0.1.0 to Release. A tag alone does nothing.

The workflow attaches the tested ZIP to the release and submits it to CurseForge when configured. Missing credentials stop the upload. Check the author dashboard for moderation status before retrying any interrupted submission. Retry only the failed job to avoid duplicating an upload.

## Check the CurseForge project logo

The [project logo](https://support.curseforge.com/support/solutions/articles/9000197241) is part of the listing metadata. A logo change does not require a new addon ZIP or version tag.

1. Keep the original artwork. Use a square PNG at least 400 × 400 pixels. [CurseForge downsizes larger images](https://support.curseforge.com/support/solutions/articles/9000199552). If the upload preview clips the artwork, try a 400 × 400 copy scaled to fit the entire square.
2. In the author dashboard, select Simple XP Tracker (project 1891163). Check the logo preview before saving. Both letters and the whole blue bar should be visible.
3. Open the [public listing](https://www.curseforge.com/wow/addons/simple-xp-tracker) and enlarge the logo. Check the desktop app separately. Record the results and image links in the tracking issue.
4. If the logo is clipped, open the thumbnail itself in a new tab. A cropped file points to the saved image or image processing. If the file is complete, compare the affected client with the website before changing the artwork.
