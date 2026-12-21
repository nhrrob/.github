# nhrrob/.github

Default files for every repository under `nhrrob` that has none of its own.
GitHub reads them from this repository, which has to stay public.

- `.github/pull_request_template.md`: the pull request template, with an
  "AI assistance" section so each pull request says whether AI helped and
  which tool and model. A repository with its own template uses that one
  instead, so a change here does not reach it.

## Claude Code skills

This repository is also a Claude Code plugin marketplace, `nhrrob`, so the
skills shared by every `nhrrob-*` plugin live in one place and reach every
device. Its one plugin, `nhrrob-wp`, holds:

- `plugin-release`: the release flow, from the release gate (with the
  prerelease check on the staging site) through the `dev` to `main` pull
  request, the tag that deploys to WordPress.org, the branch sync and closing
  the `merged-to-dev` issues. A plugin adds its own checks in a "Release gate"
  section of its `CLAUDE.md`. Its `release-shots.sh` attaches the release's
  screenshots to the GitHub release, folded under the changelog.
- `changelog`: the one changelog format for every plugin: a dated heading, one
  labelled line per change (Added, Improved, Changed, Fixed, Removed,
  Security), in a site owner's words.
- `review-pr`: how an outside pull request is reviewed: is it wanted, an own
  minimal version for a large change, tests on the dev site, a thank-you, then
  approve or request changes (Robin merges). A plugin names its branch,
  blockers and commands in a "Reviews" section of its `CLAUDE.md`.
- `wp-review`: a code review of any WordPress plugin: Plugin Check, PHPCS and
  tests, then security, performance, correctness and WordPress.org readiness.
- `wporg-ready`: whether a plugin is ready for WordPress.org, and with
  `--fix` the work to get it there: the public and private split, prefixes,
  code rules, Plugin Check, the readme, listing assets, the deploy workflows
  and the submission.

`wp-review` and `wporg-ready` work on any WordPress plugin, not only these.

A plugin repository turns it on in its `.claude/settings.json`:

```json
{
  "extraKnownMarketplaces": {
    "nhrrob": { "source": { "source": "github", "repo": "nhrrob/.github" } }
  },
  "enabledPlugins": { "nhrrob-wp@nhrrob": true }
}
```

Claude Code then offers to install it when the repository is opened, once per
device. By hand: `/plugin marketplace add nhrrob/.github`, then
`/plugin install nhrrob-wp@nhrrob`. Raise `version` in
`plugins/nhrrob-wp/.claude-plugin/plugin.json` with each change, so installed
copies update.
