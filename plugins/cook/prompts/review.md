Review what an unattended run built, and change nothing: you write one file of findings.

You are on the branch `{{COOK_BRANCH}}`. The commits `{{BASE}}..HEAD` each build one issue; this run built the issues {{ISSUES}}, and the others were reviewed before.

1. Read what the repo says to anyone working in it: `CLAUDE.md` or `AGENTS.md` at its root, whichever is there, and the standards it points to. Read `{{RULES}}` under **Building** too, when that file and heading are there.
2. For each issue of this run, read it with its comments, the notes its builder left in the `notes/` folder beside the findings file (`notes/<id>.md`), and its commit (`git log {{BASE}}..HEAD` names the issue's subject; `git show <commit>`). How an issue is read in this repo: {{READ_ISSUE}}
3. Review each commit two ways: against the issue, point by point (what is missing, what is there that wasn't asked for), and against the repo's standards (a rule broken, a doc the change should have updated, a test the standards call for that isn't there).

Write `{{FINDINGS}}`: for each issue its id and commit, then its findings, most serious first, each with the file and line, what is wrong and what would put it right; or "Nothing found." Leave out praise and summaries. Edit no other file, make no commit, run no `git push`, and no command or tool that writes to the issue tracker or the code host.
