---
name: review-pr
description: Review an outside contribution to an nhrrob-* WordPress plugin end to end - is the issue wanted, small or large, an own minimal version to compare with, tests on the dev site, a thank-you and inline comments, then approve or request changes. Use when asked to review a pull request (review #N, "review it") on an nhrrob plugin.
argument-hint: "[PR number]"
---

# Review a pull request

How a pull request to an `nhrrob-*` plugin is reviewed, whoever or whatever wrote it. The goal is secure first, then minimal: the smallest change that fully does the job. **Robin merges; the review ends at an approval or a change request.**

First read the repo's `CLAUDE.md`, its **Reviews** section above all. It names:

- the branch pull requests go into (`dev` in most repos, `main` in a few);
- the repo's **blockers**: the areas where a bug locks someone out, loses data or leaks it;
- the commands to run;
- where a "no" is recorded.

When it has no such section, the branch is the one the pull request targets, the blockers are the general list in Step 2, and the commands are the ones the repo's `CLAUDE.md` or `README.md` gives.

## Step 1: Is it wanted?

Open the issue the pull request names.

- **Labelled `help wanted`:** go on.
- **No issue, or `needs-triage`:** thank the contributor, say the issue hasn't been checked yet, and leave the pull request for Robin to decide. If he says no, close it kindly and record the decision where the repo's Reviews section says (`.ai/PRD.md`, `docs/DECISIONS.md`, or the issue).
- **Wider than the issue:** only the issue's scope is reviewed. The rest goes into a request to trim.

## Step 2: Small or large?

- **Small:** docs, CI, wording, or under about 100 changed lines, touching none of the repo's blockers. Review the diff directly.
- **Blockers:** the repo's list. Without one: sign-in, permissions and capability checks, nonces, REST routes, file actions, deleting data, secrets, and anything that runs on every request.
- **Large or a blocker:** before reading the diff, write the smallest version you would merge, from the issue alone, on a branch of your own. Then compare. Reading a large diff first pulls the review towards its size and design. Your own version answers "is all of this needed?"

## Step 3: Check it

- Run the repo's lint, coding-standards and test commands on the branch, and confirm CI is green. A first-time contributor's workflows wait for Robin's approval on the pull request's Checks tab. If CI fails for a reason outside the pull request, fix that on the target branch, then rerun it.
- Read every changed line for escaping, sanitizing, nonces and capability checks, and look for anything that could lock the owner out, lose or leak data, or slow every request. The `wp-review` skill has the full list.
- Test it on the dev site, https://nhrrob-dev.test (each plugin is a git clone in `~/Sites/nhrrob-dev/wp-content/plugins/`): check out the pull request on a review branch, test the path the change could break in a real browser, then switch the clone back. Take screenshots of any UI change, in light and dark. On a machine without the dev site, say what was not tested.
- Check that the pull request follows the repo's template, says what it changes and why, how it was tested, and what it left out and why, and carries Props. When the repo keeps `docs/DECISIONS.md`, a pull request that adds a tool, check, dependency or rule adds a row.

## Step 4: Answer

Open with a real thank-you that names something the contributor did well. Where it fits, add one true line about their wider public work, from `gh api users/<login>` and `gh search prs --author <login> --merged`. Use their name, never a guessed pronoun.

- **Good to go:** approve, saying what was tested. When something can only be checked on a live site, add an "After release" checklist to the issue. Tell Robin it is ready to merge. Never merge it yourself.
- **Needs changes:** request changes, with inline comments on the lines concerned. Ask for less code rather than more, and say gently that small pull requests are the quickest to review and merge.
- **Needs a different shape:** when the changes are large, also open a draft pull request with your version, marked "reference, not for merging", and close it once the contributor's pull request lands. Their pull request is the one merged, with their Props.

## Step 5: After the merge

- **Into `dev`:** the issue stays open until the release (the `plugin-release` skill closes it). It should show `merged-to-dev` and no longer `help wanted` or `needs-triage`. `merged-to-dev.yml` does that when the repo has it; otherwise change the labels by hand.
- **Into `main`:** the issue the description names after "Closes" or "Fixes" closes. Check that it closed.
