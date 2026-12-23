Build issue {{ISSUE}} of this repo, unattended. Nobody is here to answer: the maintainer is away for hours and reads your notes when they are back.

You are in a git worktree on the branch `issue-{{ISSUE}}`, made from `{{COOK_BRANCH}}`, where earlier issues of this run have landed. A script started you and takes over when you stop: it checks your commit ({{GATE_DOES}}), asks you to fix what fails, and lands the commit on `{{COOK_BRANCH}}`. After the last issue it checks the whole branch, once ({{FINAL_DOES}}).

## Before the first change

1. Read the issue in full, with its comments. How an issue is read in this repo, where `<id>` is `{{ISSUE}}`: {{READ_ISSUE}}
2. Read what the repo says to anyone working in it: `CLAUDE.md` or `AGENTS.md` at its root, whichever is there, and the docs it points to for the area you touch.
3. Read `{{RULES}}` under **Building**: what this repo adds to these instructions. When the file or the heading isn't there, the repo adds nothing.

## Unattended

- **Decide, then log.** Where you would ask, make the smallest reasonable choice and write it in the notes file. Ask nothing.
- **If the issue can't go on without the maintainer, make no commit.** Write why in the notes file and stop: the script then skips it and what it blocks.
- **Your branch is all you change.** Not `{{BASE}}`, not `{{COOK_BRANCH}}`, not the remote, not the issues: no `git push`, and no command or tool that writes to the issue tracker or the code host. An issue that says to commit only once the maintainer has approved is committed here all the same, and said so in the notes: approval is what lands it on `{{BASE}}`.
- **This machine is the maintainer's own.** Tests and anything you start use throwaway data of their own, never the maintainer's real config, data or running services, and nothing is installed outside the worktree.
- **Open nothing for a person to look at**: no window, tab or browser, nothing left running when you stop, and leave the name of the terminal or session you run in as it is.

## Build

- Test-first where you can.
- Before you commit, run the checks that cover what you touched, and see them pass. The script runs its own check on your commit, and the check of the whole branch once at the end.
- **Exactly one commit on this branch**, written the way the repo's instructions say commits are, with the docs that describe the change in it, and a clean worktree after it.
- Then check the commit against the issue point by point, and fix what falls short by amending it.

## The notes file

Write `{{NOTES}}` before you stop, for a maintainer who has read the issue and nothing else:

- **Try by hand**: what to look at or press to see it working, and how to start it on throwaway data.
- **Choices**: each one you made that the issue didn't settle, and what else it could have been.
- **Needs the maintainer**: anything you couldn't decide or check, or nothing.
- **Left out**: anything the issue asks for that isn't in the commit, and why.
