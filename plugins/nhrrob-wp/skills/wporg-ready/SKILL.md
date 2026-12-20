---
name: wporg-ready
description: Check, and with --fix prepare, a WordPress plugin repo for WordPress.org submission - public/private split, identity and prefixes, code rules (no tables or one at most), Plugin Check, readme.txt, listing assets, deploy workflows, release and submission. Use when the user asks whether a plugin is ready for WordPress.org, wants to submit one, prepare one for .org, or types /wporg-ready.
argument-hint: "[plugin path] [--fix]"
---

# WordPress.org-ready check

Target: `$ARGUMENTS` (a plugin folder; default the current directory).

Without `--fix` this is a report: go through every section, mark each item **done**, **missing** or **n/a** with the evidence (file and line, command output), and end with the list of what's missing, in this order. With `--fix`, do the report first, then fix the missing items on a branch (`wporg-prep`), one commit per section, and open a pull request following the repo's template. Never submit to WordPress.org, make a repo public or set secrets yourself: those are the user's.

Reference plugins, copy from them rather than writing from scratch: [nhrrob-post-insights](https://github.com/nhrrob/nhrrob-post-insights) and [nhrrob-issue-reporter](https://github.com/nhrrob/nhrrob-issue-reporter) (both went through this on 2026-11-23), and [nhrrob-secure](https://github.com/nhrrob/nhrrob-secure) (the release workflows came from it). On a machine with the dev site they are cloned in `~/Sites/nhrrob-dev/wp-content/plugins/`.

Work from the plugin's own folder. Read its `CLAUDE.md`, `readme.txt`, main file, `.distignore`, `composer.json`, `package.json` and `docs/DECISIONS.md` first.

## 1. Repo: public and private

- [ ] The free repo is (or will be) public. Pricing, competitor research, positioning and Pro plans are only in the private Pro repo's `docs/`. Search the free repo: `git grep -n -i -E "pro\b|premium|price|\\$[0-9]|competitor|market|positioning|claude\.ai" -- . ':!vendor' ':!node_modules'`, plus `.ai/` and `docs/`. Move what you find to the Pro repo (it must already be there before it's removed), then delete it from the free repo, `.ai/PRD-PRO.md` included. The free repo never mentions Pro at all: no PRD, no line about a paid add-on.
- [ ] No links to private things: the design canvas (`claude.ai/artifact/...`), private repos' files or PRs.
- [ ] Open issues: anything holding prices or Pro plans is transferred to the Pro repo while both are private (`gh issue transfer`). Issue and PR bodies keep a public edit history, so editing them hides nothing; say what stays.
- [ ] No secrets in history: `git log -p --all | grep -n -E "ghp_|github_pat_|gho_|sk-[A-Za-z0-9]{20}|BEGIN (RSA|OPENSSH)|SVN_PASSWORD="`. If one is found, stop and tell the user: it needs revoking, and history rewriting is their call.
- [ ] `CLAUDE.md` and `README.md` don't say "Private repository"; `CLAUDE.md` has the rule that business docs stay in the Pro repo. A decision row records the split.

## 2. Identity

- [ ] Slug chosen and final (permanent once approved), prefixed `nhrrob-`. Text domain = slug.
- [ ] One prefix everywhere: namespace, functions, constants, options, meta keys, hooks, REST namespace, CSS and HTML ids, JS globals. `git grep` for unprefixed `add_option(`, `update_option(`, `register_rest_route(`, `wp_localize_script(` names.
- [ ] **No exceptions to the prefix, not even shared ones.** A hook, global or option shared across the NHR plugins still needs a prefix of at least 4 distinct characters: `nhrrob_`, never `nhr_` (Issue Reporter 0.6.2 was pended for `nhr_admin_parent_menu`). A `phpcs:ignore ... PrefixAllGlobals` comment is a finding, not an answer: it points the reviewer straight at the name. `git grep -n -E "PrefixAllGlobals|'nhr_|\"nhr_|window\.nhr[A-Z]"`.
- [ ] Main file header: `Plugin Name`, `Description`, `Version`, `Requires at least`, `Requires PHP: 7.4`, `Author`, `License: GPL-2.0-or-later`, `License URI`, `Text Domain`. `Plugin URI` only if it opens publicly (a public GitHub repo counts).
- [ ] The version is the same in the header, the version constant, `readme.txt` `Stable tag` and `package.json`.

## 3. Code rules

- [ ] **Database tables: none, or one at most** for the free plugin and its Pro together. `git grep -n -E "CREATE TABLE|dbDelta"`. More than one is a finding; open an issue rather than rewriting storage inside this check.
- [ ] Every output escaped, every input sanitized, nonce and capability on every form, AJAX and REST write (`permission_callback` never `__return_true` on a write), SQL through `$wpdb->prepare()`.
- [ ] A custom table: `varchar` index columns at most 191 characters, and its version option saved only after `SHOW TABLES` finds it, so a failed create is tried again (Post Insights `Installer`). No fixed piece of SQL passed in a variable and joined into a query: each such query written out whole. A prepared dynamic `WHERE` joined in with `UnescapedDBParameter` suppressed goes in the reviewer note.
- [ ] Admin script and style enqueued only on the plugin's own screens (hook suffix check, Post Insights `Admin::enqueue()`). Every CSS selector starts with the plugin's prefixed class; nothing styles `html`, `body`, `#wpcontent`, `#wpbody`, `#wpfooter`, `#adminmenu` or `#wpadminbar`, not even under `:has()`.
- [ ] Options autoloaded only if read on every request (`update_option( ..., false )` otherwise).
- [ ] `uninstall.php` removes every option, meta key, transient, cron event and table, on every site of a multisite network.
- [ ] No remote fonts or CDNs (no Google Fonts), no tracking or phoning home without opt-in, no obfuscated or minified-only code, no `eval`.
- [ ] **No outside request before the owner opts in.** For each request found below, trace what triggers it on a fresh install with no saved options. A request that is on by default, or sends anything about a user (an email hash to Gravatar counts), fails, even when the readme lists it: listing a request doesn't count as opt-in. The setting behind it defaults to off. Requests that are the service itself and run only after the owner sets it up (a sign-in provider after its credentials are entered) are fine. Images or scripts that visitors' browsers load from a third party count too, so they need the same opt-in. (NHR Social Login 0.3.2 was pended for a Gravatar check that was on by default.)
- [ ] **Creating or logging in users.** `git grep -n -E "wp_insert_user|wp_create_user|wp_set_auth_cookie|wp_set_current_user"`. Any hit gets this review's closest look, and each point below either holds or is answered in the reviewer note:
  - Two-factor: a login the plugin makes never reaches the two-factor step, so users with two-factor on (NHR Secure `TwoFactor::is_on()`, the Two Factor plugin `Two_Factor_Core::is_user_using_two_factor()`, plus a filter for others) are refused on **every** path that logs in. Check every caller of the login function, not only the one already fixed.
  - No takeover by email: an outside identity (OAuth, SSO, a token) never logs in as an existing user because the email address matches. Linking happens while that user is logged in.
  - Roles: a role given to accounts that anyone can sign up for does no more than `read`. A blocklist of capabilities misses custom roles that have, say, `install_plugins`.
  - The login goes through `wp_signon()` (a filter early on `authenticate` hands it the verified user), never `wp_set_auth_cookie()` plus a hand-fired `wp_login`. That way security plugins' checks on `authenticate` (lockouts, expired accounts) apply, and `wp_login` fires. A login the plugin makes by hand skips them, and the review says so.
- [ ] **Nonce-less entry points are answered in advance.** List every handler that reads `$_GET`/`$_POST`/`$_REQUEST` without a WordPress nonce (often a `phpcs:ignore NonceVerification`). Each one changes nothing, or is protected by something stronger (an OAuth `state` or one-time token tied to an HttpOnly cookie), or gets a nonce. For a button that logged-out visitors see on cached pages, a nonce would go stale, so put a one-line explanation in the reviewer note before the reviewer asks. (The review raises nonces on every plugin that has such handlers.)
- [ ] Every outside request is listed under `== External services ==` in `readme.txt`: host, what is sent, when, and the service's terms and privacy links. `git grep -n -E "wp_remote_|wp_safe_remote_|fetch\(|https://"` to find them.
- [ ] **The readme's claims match what the code does.** Read the short description, the Description and the FAQ against the list of outside requests: a line like "nothing goes to a third party until you send it to GitHub" is wrong if anything else is sent anywhere, even when External services lists it (Issue Reporter 0.6.2 was pended for this, over its agency hub). Each destination is either named in the Description or removed.
- [ ] **Abilities and REST annotations tell the truth.** For each `wp_register_ability()` (and any route described as read-only), follow its `execute_callback` to the end: `readonly: true` means it saves nothing (no `update_option`, `update_post_meta`, `wp_insert_post`, including inside helpers it calls); `destructive` and `idempotent` match too (Issue Reporter 0.6.2 was pended because `find-similar-issues` saved a repository it was given).
- [ ] Built JS ships with its source: `admin/src/` and `package.json` are in the zip (not in `.distignore`), and the readme says how to build it.
- [ ] Every user-facing string is translatable with the text domain; JS strings through `@wordpress/i18n` and `wp_set_script_translations`.
- [ ] No upsell nags and no mention of Pro anywhere in the free plugin, its readme or its repo (Robin, repeated many times; overrides the older "once, when on sale" rule).

## 4. Checks

- [ ] Plugin Check clean on the files the zip holds: no errors **and no warnings** (the CI job passes with warnings; reviewers still ask about them). Locally: `wp plugin check <slug> --format=json` from the WordPress root; in CI: `.github/workflows/plugin-check.yml` (copy from Post Insights; it builds with `--no-dev` and copies with `.distignore`).
- [ ] `phpcs` (WordPress standard), unit tests, `npm run lint:js`, `npm run build` with the build committed. `php.yml` runs them on pull requests, and installs WP-CLI in its own step, not through setup-php's `tools` (copy from Post Insights).
- [ ] `.distignore` and `.gitattributes` (`export-ignore`) leave out dotfiles (`.eslintrc.js` and the like, which Plugin Check flags), `.ai/`, `docs/`, `tests/`, `CLAUDE.md`, lock files, `node_modules` and dev-only `vendor/` packages.
- [ ] A full review with `/wp-review full`, its findings fixed or answered.

## 5. readme.txt

- [ ] Header: `Contributors: nhrrob`, at most 5 `Tags`, `Requires at least`, `Tested up to` = the current WordPress major, `Requires PHP`, `Stable tag` = Version, `License`.
- [ ] Short description of 150 characters or less.
- [ ] Description says only what's built today: no Pro features, no promises.
- [ ] Installation, FAQ (including where the source is), Screenshots (one caption per `.wordpress-org/screenshot-N.png`, in order), External services, Changelog with the current version in the format of the `changelog` skill.
- [ ] A blank line after every `== Section ==` heading (the WordPress.org review asked for it). This prints nothing when all have one: `awk '/^== /{h=NR; getline; sub(/\r/, ""); if (NF) print "no blank line after line " h}' readme.txt`
- [ ] Passes https://wordpress.org/plugins/developers/readme-validator/ (paste it in, or ask the user to).

## 6. Listing assets

- [ ] `.wordpress-org/`: `icon-128x128.png`, `icon-256x256.png`, `banner-772x250.png`, `banner-1544x500.png`, and screenshots of the real screens, one in dark mode.
- [ ] Their sources are in `docs/wporg/` (`icon.html`, `banner.html`, `render.mjs` with Playwright) so they can be made again after a design change. Copy the setup from Post Insights.
- [ ] `.wordpress-org/blueprints/blueprint.json` for the Playground preview: log in, install the plugin by its slug, land on its screen (copy from Post Insights). It works only once the plugin is listed.
- [ ] Screenshots taken from a clean local site with sample data, never from production with real data, and **with no Pro add-on active**: a free plugin's listing shows only what the free plugin has. The capture script checks the active plugins first and stops when it finds a Pro one (Issue Reporter's `docs/wporg/capture.mjs` is the example).
- [ ] Every screenshot is the same size, 2560×1440: the real screen in a browser frame on the banner's background, with a short headline and one line under it saying what the owner can do there. Taken at 2x so the text stays sharp, and framed by a script in `docs/wporg/`, so they can be made again.

## 7. Release and deploy

- [ ] **Release on tag push, never on a version bump.** Pushing a `v<version>` tag runs `deploy-on-pushing-a-new-tag.yml`: the 10up WordPress.org deploy, and the GitHub release for that tag (notes from the readme's changelog) if there isn't one. `deploy-readme-asset-on-pushing-on-trunk.yml`: a push to `trunk` updates the readme and assets only. No workflow that tags because `Version` changed (an old `release.yml` that does is replaced). A Pro add-on works the same way: its tag push builds the zip, makes the GitHub release with the zip, and puts the zip in the store.
- [ ] `CLAUDE.md` has the release steps: bump the version (header, constant, `Stable tag`, `package.json`), add the changelog, merge to `main`, push the tag `v<version>` (the workflow makes the release), bring `trunk` up to `main`.
- [ ] After approval (the user's step): the repo secrets `SVN_USERNAME` and `SVN_PASSWORD`.

## 8. Submit

- [ ] **Build the zip with `wp dist-archive`, nothing else:** from the plugin folder on an up-to-date `main`, `composer install --no-dev`, then `wp dist-archive . "<submissions folder>" --force`, into the folder the user uploads from (`~/Work Zone/WordPress.org submissions` on Robin's machines); never leave the zip only in a scratch folder or the plugins folder. Rebuild it whenever `main` changes. Install that zip on a clean local site, activate, use each screen, deactivate, uninstall; check nothing is left in `wp_options` or the database.
- [ ] Hand the zip path in that folder to the user to upload at https://wordpress.org/plugins/developers/add/. Don't upload it yourself. WordPress.org takes one plugin awaiting review per account: check that page first and say if another plugin is still waiting.
- [ ] A note for the reviewer, drafted for the user to send: each thing that looks like a finding but is on purpose (an open REST route, a front-end script, a rule that reaches outside the plugin's screen), what it does and why. It, the email reply and the upload's additional-info text each end by asking the team to reply to the address the user names for review mail, when it differs from the account's email (the account email stays as it is).
- [ ] Record the submission in `CLAUDE.md` (status line), a decision row and the session note.

## Report

One line per section with its done/missing count, then the missing items in order, each with what to do and the file. Say which items are the user's (making a repo public, submitting, secrets, approvals).
