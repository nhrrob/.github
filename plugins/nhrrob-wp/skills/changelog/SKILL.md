---
name: changelog
description: Write or rewrite the changelog of an nhrrob-* WordPress plugin in readme.txt - one labelled line per change (Added, Improved, Changed, Fixed, Removed, Security), in words a site owner understands. Use when adding a version to a changelog, writing release notes, cleaning up an old changelog, or when asked why a changelog is too technical.
---

# Write a changelog

The reader owns a website and is deciding whether to press Update. They don't read code. The same format goes in every plugin, free or Pro.

## Format

```
= 1.4.0 - 20/12/2026 =
* Added: Blur tool, to hide private details on a screenshot before sending it
* Improved: The Inbox opens faster on sites with many reports
* Fixed: The Feedback button was hidden behind some themes' chat icons
* Props [Name](https://github.com/<login>) for the blur tool
```

- **Heading:** version, then the release date as DD/MM/YYYY. The date is the day the tag is pushed.
- **One line per change**, starting with one label and a colon. Order: Security, Added, Improved, Changed, Fixed, Removed.
- Newest version first. A blank line between versions. No paragraphs, sub-headings or nested lists.
- Start the text with a capital letter, no full stop at the end.

| Label | For |
| --- | --- |
| `Security` | A vulnerability closed. Say who should update, not how to exploit it |
| `Added` | Something the owner could not do before |
| `Improved` | Something that works better, looks better or is faster |
| `Changed` | Something that now behaves differently, where the owner may have to act |
| `Fixed` | Something that was broken. Say what the owner saw go wrong |
| `Removed` | Something that is gone, and what to use instead |

## Words

- Say what the owner sees or can do, not what the code does. Name the screen or button as it appears on the page.
- About 20 words a line. Two changes are two lines.
- No hook, filter, function, class, option or file names, and no "refactored", "REST", "endpoint", "callback" or "autoload".
- Leave out what no site notices: tests, CI, docs, build tools, renamed CSS classes. If a whole release is like that, write `* Improved: Small fixes behind the scenes`.
- Only what shipped. No promises, and nothing about a paid version in a free plugin.
- **Changes for developers:** when code outside the plugin can break or gains a new hook, add one last line, `* Developers: …`, and only there may a hook be named. The details go in the readme's developer section, the GitHub release or the pull request.

| Too technical | For the owner |
| --- | --- |
| `find-similar-issues` no longer saves the `repo` passed to it | Fixed: Searching for similar issues could change your saved repository |
| The settings option is no longer autoloaded | Improved: Your site loads a little less on every page |
| Prefix the widget's classes | (leave it out) |

## Steps

1. List what changed: the merged pull requests since the last tag, or `git log --oneline v<last>..HEAD`.
2. Drop what no site notices. Write one line for each of the rest, from what the owner sees.
3. Check each line against the code or the screen. A changelog that claims something untrue is worse than a technical one.
4. Read it as someone who has never seen the code. Rewrite any word they would have to look up.
5. Keep the version in the heading right after `= `: the release workflow finds the section by it and uses it as the GitHub release notes.

Rewriting an old changelog changes words and format, never the facts. Take missing dates from the tags (`git log -1 --format=%ad --date=format:%d/%m/%Y v<version>`), and leave a date out when there is no record of it.
