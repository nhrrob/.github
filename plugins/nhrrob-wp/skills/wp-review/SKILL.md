---
name: wp-review
description: Code review for WordPress plugins (nhrrob-* and others) - Plugin Check (PCP), security, performance, WP.org readiness, tests, and repo conventions. Use when the user asks to review WordPress plugin code, a diff, a branch, a PR, or a whole plugin, or types /wp-review.
argument-hint: "[PR number | branch | path | 'full'] [--fix]"
---

# WordPress plugin code review

Review target: `$ARGUMENTS`

This is a review. Do not edit files unless `--fix` was passed. With `--fix`, finish the review first, then apply only the reported findings, re-run the tools from step 2, and say which findings were fixed and which were left.

## 1. Establish scope

- Work from inside the plugin's own directory (the folder holding the main plugin file with the `Plugin Name:` header). Each plugin is usually its own git repo, so run `git`, `composer`, and `npm` there, not from the WordPress root.
- Resolve the target:
  - nothing given: uncommitted changes plus commits on the current branch that are not on the default branch (`git diff`, `git diff <default>...HEAD`). If both are empty, ask what to review.
  - PR number: `gh pr diff <n>` and `gh pr view <n>`.
  - branch: `git diff <default>...<branch>`.
  - path: those files only.
  - `full`: the whole plugin, excluding `vendor/`, `node_modules/`, and build output.
- Read the repo's `CLAUDE.md`, `phpcs.xml*`, `composer.json`, `package.json`, and `.distignore` before judging anything, so findings are measured against this plugin's rules and not generic ones.
- Read each changed file in full, plus the callers and hooks around the change. A diff hunk alone hides missing nonce checks, capability checks, and escaping done elsewhere.
- Never print the contents of `.git/config`; some remotes embed access tokens.

## 2. Run the tooling the repo actually has

Run whatever exists. For anything missing, record "not configured" in the report and move on; do not install tools.

- **Plugin Check (PCP)**: `wp plugin check <plugin-slug> --format=json` from the WordPress root (requires the `plugin-check` plugin to be active; check with `wp plugin is-active plugin-check`). Add `--exclude-directories=vendor,node_modules` if noise from dependencies drowns the results. On a diff review, report only PCP results in changed files and give a one-line count of the rest. PCP checks the working directory, not the release build, so drop results for files that `.distignore` keeps out of the release (for example `hidden_files` on `.gitignore`). Ignore PHP deprecation notices that come from WP-CLI packages rather than the plugin.
- **PHPCS**: `composer run lint` if defined, else `vendor/bin/phpcs` if present with a ruleset.
- **PHP syntax**: `php -l` on each changed PHP file.
- **PHP tests**: `composer run test`, or the repo's documented PHPUnit command. Skip suites that need an environment that is not running (for example `wp-env`) and say so.
- **JS**: `npm run lint:js` and the JS test script if defined. If built assets are committed and source changed, check that the build output was regenerated.

Treat tool output as leads: confirm each one against the code before reporting it.

## 3. Manual review

Trace every entry point touched by the change: AJAX actions (`wp_ajax_*`, `wp_ajax_nopriv_*`), REST routes, `admin_post_*`, form handlers, shortcodes, block render callbacks, WP-CLI commands, cron callbacks, and any hook that reads `$_GET`/`$_POST`/`$_REQUEST`/`$_SERVER`/`$_COOKIE`/`$_FILES`.

### Security
- **Authorization**: every state-changing or data-exposing handler has a `current_user_can()` check with a capability that fits the action. REST routes have a real `permission_callback` (not `__return_true` unless the data is public). `nopriv` handlers are intentional.
- **CSRF**: nonce verified (`check_ajax_referer`, `check_admin_referer`, `wp_verify_nonce`) before any side effect. A nonce is not a capability check; both are required.
- **Input**: superglobals are `wp_unslash()`ed and sanitized with the function that fits the data type (`sanitize_text_field`, `sanitize_key`, `absint`, `sanitize_email`, `esc_url_raw`, `wp_kses_post`, `sanitize_file_name`). Arrays are sanitized per element. Values that must come from a fixed set are checked against an allowlist.
- **Output**: escaped at the point of output with the context-correct function (`esc_html`, `esc_attr`, `esc_url`, `esc_textarea`, `wp_kses_post`, `wp_json_encode` for inline JS). Translated strings are escaped too (`esc_html__`, `esc_html_e`). In JS, no unsanitized data into `innerHTML`, `dangerouslySetInnerHTML`, or jQuery `.html()`.
- **SQL**: every query with variable parts goes through `$wpdb->prepare()`, including `LIKE` (with `$wpdb->esc_like()`) and `IN (...)` lists. Table and column names are never user-controlled, or are allowlisted. `ORDER BY`/`LIMIT` values are allowlisted or cast. A fixed piece of SQL is never passed in a variable and joined into a query: write the query out whole (Plugin Check flags it as `UnescapedDBParameter`, and the WordPress.org review asked for it). A dynamic `WHERE` built with `prepare()` in a helper and joined in is safe but still flagged; if its `UnescapedDBParameter` is suppressed, list it for the reviewer note rather than hiding it.
- **Files and paths**: no user-controlled path in `include`/`require`/`file_get_contents`/`unlink`/`fopen` without `realpath` containment checks. Uploads go through `wp_handle_upload` with type checks. Filesystem writes use `WP_Filesystem` where WP.org requires it.
- **Redirects and requests**: `wp_safe_redirect()` followed by `exit` for user-influenced destinations. Outbound requests with user-influenced URLs use `wp_safe_remote_*` (SSRF).
- **Deserialization and execution**: no `unserialize()`/`maybe_unserialize()` on user-controlled data, no `eval`, `extract` on request data, `call_user_func` with user-controlled callables, or shell execution.
- **Options and meta**: user input cannot choose arbitrary option names, meta keys, or user IDs to read, write, or delete (privilege escalation through `update_option`/`update_user_meta`).
- **Creating or logging in users** (`wp_insert_user`, `wp_create_user`, `wp_set_auth_cookie`, `wp_set_current_user`): the WordPress.org review treats any of them as a serious risk. Check every path that reaches the login, not only the changed one:
  - Users with two-factor on (NHR Secure `TwoFactor::is_on()`, the Two Factor plugin `Two_Factor_Core::is_user_using_two_factor()`, a filter for others) are refused, since a login made here skips the code. A comment like "the provider already checked it" is a finding, not an answer.
  - An outside identity never logs in as an existing user because the email address matches (addresses get reassigned); linking happens while that user is logged in.
  - Roles open to self sign-up do no more than `read`; a blocklist of capabilities is a finding.
  - The login goes through `wp_signon()` (a filter early on `authenticate` hands it the verified user). A direct `wp_set_auth_cookie()` with a hand-fired `wp_login` is a finding, since it skips security plugins' checks on `authenticate` (lockouts, expired accounts).
  Report these even when a decision log records them as intended: a decision doesn't make a guideline risk go away.
- **CSRF without a nonce**: for each handler with `NonceVerification` suppressed, name what does the nonce's job (an OAuth `state` or a one-time token tied to an HttpOnly cookie), or report it. Where a nonce can't work (logged-out buttons on cached pages), list it for the reviewer note.
- **Secrets and disclosure**: no hardcoded keys or tokens; no secrets, full paths, or raw DB errors in responses or logs; every PHP file is guarded against direct access (`defined( 'ABSPATH' ) || exit;`).

### Performance
- Queries, `get_option`, `get_post_meta`, or remote calls inside loops; N+1 patterns where one query or a primed cache would do.
- Unbounded queries: `posts_per_page => -1`, missing `LIMIT`, `SELECT *` on large tables, missing `no_found_rows`/`fields => 'ids'` where only IDs or a small list are needed.
- Options: large or rarely used values saved with autoload on; `update_option` called on every request.
- Remote requests without a timeout, without caching (transient/object cache), or on the front-end request path.
- Expensive work on `init`/`plugins_loaded`/`admin_init` that runs on every request instead of only where it is needed; `flush_rewrite_rules()` outside activation.
- Assets enqueued on every admin or front-end page instead of only on the screens that use them (compare the hook suffix that `add_*_page()` returned); missing version or dependency arrays; large bundles loaded where a small one would do.
- Admin CSS reaching WordPress' own interface: every selector starts with the plugin's prefixed class, and no rule targets `html`, `body`, `#wpcontent`, `#wpbody`, `#wpfooter`, `#adminmenu` or `#wpadminbar`, not even under `:has()` (the WordPress.org review asks for scoped selectors).
- Cron: events scheduled without a `wp_next_scheduled()` guard, not cleared on deactivation, or doing unbounded work in one run.
- Custom tables: missing indexes for the `WHERE`/`ORDER BY` columns the code uses. A `varchar` in an index is at most 191 characters (utf8mb4, 767 bytes per column on old MySQL). The table's version option is saved only after a check that the table exists, so a failed create is tried again.

### Correctness
- Logic errors, wrong hook or priority, wrong argument count in `add_action`/`add_filter`, filters that do not return a value.
- Unhandled `WP_Error`, `false`, or `null` returns; type juggling with loose comparisons where strict is needed.
- Behaviour on multisite, on a fresh install with no saved options, and on upgrade from the previous version (missing migration or default).
- PHP and WordPress APIs used that are newer than the `Requires PHP` / `Requires at least` headers allow.
- AJAX/REST responses: consistent `wp_send_json_success`/`wp_send_json_error` shape, correct status codes, execution stops after the response.

### WP.org readiness
- Text domain matches the plugin slug on every i18n call; no variables as the text domain or the string; placeholders with `translators:` comments; no concatenated translatable sentences.
- Global functions, classes, constants, options, hooks, handles, and AJAX actions carry the plugin's prefix or namespace.
- Version is the same in the main file header, any version constant, `readme.txt` `Stable tag`, and `package.json`/`composer.json` where tracked; changelog updated; `Tested up to` current.
- `.distignore` keeps dev files (tests, source maps, `node_modules`, configs) out of the release and does not exclude anything the plugin needs at runtime.
- Uninstall or deactivation cleans up what the plugin created (options, tables, cron events, transients) where that is the plugin's stated behaviour.
- No bundled libraries that WordPress already ships, no remote loading of assets that should be local, no unprompted tracking, license compatible with GPL.
- No outside request before the owner opts in: for every `wp_remote_*`, `wp_safe_remote_*`, `fetch(` and third-party image or script URL, trace what triggers it on a fresh install with no saved options. A request that is on by default, or sends anything about a user (an email hash to Gravatar counts), is a finding even when `== External services ==` lists it: listing it doesn't count as opt-in. Requests to the service the owner set up (a provider after its credentials) are fine.

### Tests
- Changed logic has tests where the repo has a suite; note the specific untested branches that matter (auth failures, invalid input, empty state).
- Existing tests were updated for behaviour changes and still pass.
- Where the repo has no suite, say so once and list what should be checked manually on a running site.

### Conventions
- Match the plugin's own architecture and style. Do not report differences from another plugin's patterns as defects.
- Flag over-engineering in the change: speculative abstractions, unused options or parameters, dead code, duplicated helpers that already exist in the plugin or in WordPress core.

## 4. Verify before reporting

For each candidate finding, confirm it by reading the code path end to end: where the data comes from, what checks run before it, where it ends up. Drop anything that an earlier check, a wrapper, or WordPress core already handles. If something could not be confirmed either way, report it as "needs checking" and say what would settle it.

## 5. Report

Lead with a one-paragraph verdict: is this safe to merge or release, and what must change first.

Then the findings, most severe first, grouped as **Blocker** (security hole, data loss, fatal error, WP.org rejection), **Should fix** (real bug or measurable performance cost), and **Minor** (cleanup, convention). For each:

- `path/to/file.php:123` and a one-sentence statement of the defect
- the concrete scenario: who sends what, and what goes wrong
- the fix, as a short code suggestion when it is not obvious

End with a short tooling summary: each tool from step 2 with its result (pass, N issues, not configured, or could not run and why), and anything in scope that was not reviewed.

Report only real findings. If a category is clean, do not pad it; one line saying which categories were checked and found clean is enough. Do not list praise or restate what the code does.
