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
  section of its `CLAUDE.md`.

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
