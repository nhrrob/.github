---
name: plugin-release
description: Release a new version of an nhrrob-* WordPress plugin, from the release gate through the dev-to-main pull request, the tag that deploys to WordPress.org, the branch sync and closing the released issues. Use when asked to release, ship, tag or cut a version of a plugin, or to say what must be checked before a release.
---

# Release a plugin

The release flow shared by every `nhrrob-*` plugin. The repo's own `CLAUDE.md` can add to it under **Release gate**, with checks only that plugin needs (Secure's endpoint probe, for example). Read that section first and run it as part of Step 1. When the repo's `CLAUDE.md` and this skill disagree, the repo wins for that repo.

Versions: a feature release raises the second number (`1.0.0` to `1.1.0`), a fix release the third (`1.0.0` to `1.0.1`).

## Step 0: What is in this release

```bash
git checkout main && git pull
git checkout dev && git pull
git merge staging   # only when the repo has a staging branch
gh issue list --label merged-to-dev --state open
```

The `merged-to-dev` issues and their pull requests are the release: its changelog and its Props. When `dev` has nothing that ships (only docs, CI or tests), there is nothing to release.

## Step 1: Release gate

Run every item on the code you are about to tag, and fix what fails before going on:

1. `npm run lint` (or `lint:js`) and `npm run build`. When no file under the app's source changed since the last tag, the committed build stays: a rebuild with other `node_modules` gives other bytes.
2. `composer run phpcs` and the unit tests. Afterwards, the committed `vendor/` must be the production autoloader again (`git checkout -- vendor && git clean -fd vendor`). Never commit a `vendor/composer` that lists development packages.
3. **The prerelease check on the staging site**, when the machine has it: `~/Sites/nhrrob-staging/bin/prerelease-check <slug>`. It builds the zip from the plugin's clone in `~/Sites/nhrrob-dev/wp-content/plugins/<slug>` the way the deploy does, installs it on https://nhrrob-staging.test and smoke-tests the front end, REST, wp-admin, the plugin's screens, reactivation and `debug.log`. Check out the commit you will tag in that clone first, and switch it back afterwards. If every page answers 503, the install left a `.maintenance` file in the staging site: remove it if your run made it, and run the check again. On a machine without the staging site, say in the release pull request that it was not run.
4. An upgrade from the released version, on a site that has data, when the release changes stored data or `DB_VERSION`.
5. The repo's own **Release gate** from its `CLAUDE.md`.
6. Docs: the readme's description and FAQ, `CLAUDE.md`, the PRD and the screenshots still match what the plugin does.
7. **Release screenshots.** While checking the release, save one image for each changelog line a site owner can see (a GIF or short video when it moves) in `~/Work Zone/release-shots/<slug>/<version>/`. The file name is the caption, in the changelog's words; a leading `1-`, `2-` sets the order. A release with nothing visible has none.

## Step 2: Version and changelog, on `dev`

1. Raise `Version:` in the plugin header, the version constant, and `version` in `package.json` (and in every `block.json` when the plugin has blocks). Raise `DB_VERSION` only when a stored shape changed, with its migration.
2. In `readme.txt`: `Stable tag:`, `Tested up to:` (the newest WordPress), and a section under `== Changelog ==`, written with the `changelog` skill: one labelled line per change, in a site owner's words.
3. Props, one line per outside contributor, taken from the merged pull requests' **Props** sections: `* Props [Name](https://github.com/<login>) for …`. They gave their GitHub username there, so the link goes to GitHub.
4. Commit (`Release X.Y.Z`), push `dev`.

## Step 3: The release pull request

```bash
gh pr create --base main --head dev --title "Release X.Y.Z" --body-file notes.md
```

The description lists what ships for sites, what changed only in the repo, and what the release gate checked (or did not, and why). Wait until CI is green, including Plugin Check and the PHP versions.

**Merge only after Robin has said to release.** "Do it", "release it" or "do all yourself" counts. A merged pull request into `dev` does not.

## Step 4: Merge, tag

```bash
gh pr merge <number> --merge
git checkout main && git pull
git tag -a vX.Y.Z -m "Release version X.Y.Z"
git push origin vX.Y.Z
```

The tag push runs `deploy-on-pushing-a-new-tag.yml`: it sends the version to WordPress.org and makes the GitHub release with that version's changelog. Don't make the release by hand, and never tag because a version number changed. Watch the run to the end (`gh run watch`).

Then edit the GitHub release (`gh release edit vX.Y.Z --notes-file notes.md`) to add, when outside contributors helped:

- **Thank you:** two lines per contributor. What they did in this release, and one true, specific thing about their wider work, from `gh api users/<login>` and `gh search prs --author <login> --merged`. Warm and plain, no flattery. Use their name, never a guessed pronoun.
- **A haiku** (5, 7 and 5 syllables) about what the release changed, as WordPress ends its release posts.

These go in the GitHub release only. The readme keeps the one-line Props, since every site downloads it.

Last, attach the release screenshots (Step 1, item 7), after any edit above, since `--notes-file` replaces the notes:

```bash
bash "<this skill's base directory>/release-shots.sh" nhrrob/<slug> X.Y.Z
```

The script sits next to this file; the skill's base directory is given when it loads.

It shrinks each image to at most 1600px, attaches it to the release as an asset (outside git, so no repository grows) with its caption, and adds one closed "Screenshots (N)" block of 400px previews under the changelog. The products site copies the images from there to the product's changelog page. Running it again replaces them.

## Step 5: Bring the branches up to `main`

`trunk`, `dev` and `staging` (when it exists) get `main`: a fast-forward when they have nothing of their own, otherwise a merge.

```bash
git push origin main:trunk main:dev
```

The push to `trunk` runs the readme and asset workflow. Check that it passed.

## Step 6: Close the released issues

For each open `merged-to-dev` issue: run its **After release** checklist, if it has one, on a live site with the new version. Then close it with `Released in X.Y.Z.` and remove the label. An issue whose check fails stays open, with a comment saying what failed.

## Step 7: Report

Say what shipped, what the gate checked and what it did not, the WordPress.org deploy result, and any site that gets the release through Composer (Dependabot opens that pull request; deploying it is a separate decision).
