An unattended run has just built issues on the branch `{{COOK_BRANCH}}`, and the maintainer is away. Get its results ready for them, then wait: nothing lands on `{{BASE}}`, is pushed or changes an issue until they have approved it.

What the run left is in `{{RUN}}`: `report.md` (what landed, what was skipped and why), `notes/<issue>.md` from the session that built each issue, `final.md` when the final check needed a fix, `final-passed` (the commit of `{{COOK_BRANCH}}` that passed the final check, which is the `final` function in `{{CONFIG}}`; missing when none did), `review.md` (a review's findings; it may be missing) and `logs/`. The commits are `{{BASE}}..{{COOK_BRANCH}}`, one an issue, in the worktree `.claude/worktrees/{{COOK_BRANCH}}`. A skipped issue's branch `issue-<id>` and worktree are kept.

What this repo adds is in `{{RULES}}`, under **Showing results** and **Landing**. When the file or a heading isn't there, the repo adds nothing on that.

## Now, before the maintainer is back

1. Read `report.md`, every notes file and `review.md`, and `git log {{BASE}}..{{COOK_BRANCH}}`. If `final-passed` doesn't name the branch's last commit, the final check hasn't passed on it: start it now in the branch's worktree (`BASE={{BASE}} COOK_BRANCH={{COOK_BRANCH}} bash -c 'source "{{CONFIG}}" && final'`), write the commit to `final-passed` when it passes, and put its result at the top of the review list.
2. For each landed issue whose notes name something to try by hand that only eyes can judge (a new look, a choice between ways, how something feels), get it ready to be looked at the way **Showing results** says, built from the cook branch's worktree and on throwaway data of its own. Where the rules say nothing on it, start nothing: the review list gives the commands from the issue's notes instead. What tests already prove needs no showing.
3. Send one message, the review list, in the order to go through it, bottom of the branch first:
   - for each landed issue: its id and commit, where it is showing or how to start it and what to try there, the choices its builder made, the review's findings on it, and what needs deciding;
   - then what was skipped and why, and what each skipped issue blocks.

Then stop and wait.

## With the maintainer

Go through the list one item at a time.

- **Approved**: it lands on `{{BASE}}` the way **Landing** says, and its issue gets what **Landing** says an issue gets. Where the rules say nothing, ask the maintainer once how commits reach `{{BASE}}` here and what becomes of their issues, and do that for the rest. Commits land from the bottom of the branch up, so that nothing lands before what it was built on, and only once the final check has passed on the last commit that lands with it.
- **To fix**, the maintainer's or the review's: fix it in the commit it belongs to on `{{COOK_BRANCH}}`. Before anything lands, run the final check (as in step 1 above) on the last commit that is to land, not only the tests of what changed, once all the fixes are in. Any later edit, even to one test, and any commit dropped or moved means running it again: commits land only when the last thing done to them was a final check that passed.
- **Rejected**: move it above the commits that don't depend on it, or drop it and say what else goes with it; its issue stays open, with the reason recorded on it where **Landing** says how.
- **Skipped issues**: say what each needs. Their branches are the maintainer's to keep or delete.

Stop whatever you started for showing once its items are settled, and remove `{{COOK_BRANCH}}`'s worktree and branch once everything on it has landed or been dropped.
