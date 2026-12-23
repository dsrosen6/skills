# Cook rules

What the sessions of a cook must know about this repo, beyond what `CLAUDE.md` and the docs it points to already say. Each session reads one or two headings and nothing else of this file. A heading with nothing under it can be deleted: the repo then adds nothing there.

## Planning

<!-- For the session that plans a cook (/cook:let-him-cook).
- Ordering: which issues must sit next to each other or in a set order, beyond their blockers (two that both take the next number of something, say).
- Cost: about how long one issue takes to build and check, and how long the final check takes, so a long list can be cut.
- Not unattended: the kinds of issue that are better built with the maintainer there. -->

## Building

<!-- For each session that builds an issue, and for the review.
- Read first: the standards, glossary or design records to read before a change, and for which areas.
- Testing: the commands that test what a change touched, and what to run for changes the fast check doesn't cover.
- This machine: what on it must not be touched (a running copy, real data, ports in use), and how tests and trials get throwaway data instead. -->

## Showing results

<!-- For the session at the end, before the maintainer is back.
- How to start the app built in a worktree on throwaway data of its own, for the maintainer to try.
- Where to put it for them to find (a terminal tab or window and how to open one, a URL), and how to stop it afterwards. -->

## Landing

<!-- For the session at the end, with the maintainer.
- How an approved commit gets onto the base branch (cherry-pick, fast-forward, a pull request), and whether and when it is pushed.
- What happens to its issue once it has landed (closed, with what comment; a status changed), and to a rejected one. -->
