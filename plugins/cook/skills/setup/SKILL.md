---
name: setup
description: Get a repo ready for a cook, by writing its .claude/cook/config.sh and rules.md from what the repo says about itself.
disable-model-invocation: true
argument-hint: "[anything to settle up front: the base branch, the ready label, the checks]"
---

Get this repo ready for a **cook**: an unattended build of its ready issues by the runner `${CLAUDE_PLUGIN_ROOT}/bin/cook`, whose header comment says what a cook does and never does. The runner and its prompts are shared by every repo. What this repo adds goes into two files in its main checkout (the first path `git worktree list` prints), and writing them is this job:

- `.claude/cook/config.sh`, which the runner sources: start from `${CLAUDE_PLUGIN_ROOT}/templates/config.sh`.
- `.claude/cook/rules.md`, which the sessions read: start from `${CLAUDE_PLUGIN_ROOT}/templates/rules.md`.

What the maintainer has settled already, if anything: $ARGUMENTS

Read `${CLAUDE_PLUGIN_ROOT}/prompts/prompt.md` and `back.md` beside it once, to see what the sessions are already told in every repo: neither file of this repo repeats that.

## Steps

1. **Check the machine.** The runner needs Linux or macOS with bash 4.4 or later, `git`, `jq`, `flock`, GNU `timeout` and `claude`, and `gh` signed in when the issues are on GitHub. A Mac gets the missing ones from Homebrew (`brew install bash coreutils flock jq`, with that `bash` first on `PATH`). Say what is missing and go on: the files can be written without them.

2. **Read what the repo says about itself**: `CLAUDE.md` or `AGENTS.md` and the docs it points to; `docs/agents/issue-tracker.md` and `docs/agents/triage-labels.md` where they exist; the Makefile or task file, the CI workflows, and the package files (`package.json`, `go.mod`, `Cargo.toml`, `pyproject.toml` and the like). If `.claude/cook/config.sh` or `rules.md` is there already, read it: this is then an update, and what it says stands unless the repo now says otherwise.

3. **Work out**, from what you read:
   - **The base branch** (`git symbolic-ref --short refs/remotes/origin/HEAD`, or what the docs name) and a prefix for cook branches.
   - **The tracker and the ready label.** On GitHub the template's `gh` wording stands; put the repo's real label into `READY_LABEL` and `LIST_READY`. For any other tracker, the plugin's README (`${CLAUDE_PLUGIN_ROOT}/README.md`, "Another issue tracker") says what the config must supply.
   - **`gate`, the fast check** each commit must pass: what CI or the docs run on every change, without its slowest part. A few minutes at most, since every issue pays for it. `GATE_DOES` says it in a few words ("the linter and the unit tests").
   - **`final`, the slow check** of the whole branch: the full run that the fast one leaves out (every test, the race or sanitizer run, the end-to-end tests, the build). `FINAL_DOES` says it likewise. Where the repo has only one check, both functions run it. Both functions run in a shell of their own, so each must stand alone: neither may call another function of the file.
   - **`GUARD`**: what a session must never run on this machine, beyond `git push` and `gh` writes, which every cook refuses already. Look for commands that install over a copy the maintainer uses, restart or change a service, deploy, publish or release, or touch real data, in the Makefile, the scripts and the docs. Empty is a fair answer.
   - **The four parts of `rules.md`**, each in prose for the session the template names, and only what the repo's own docs don't already tell a session that reads them: say where to read, don't copy. A part with nothing to add loses its heading.

4. **Ask what you couldn't find**, once, in one message: each open point with your best guess, so the maintainer can answer "yes" to most. How approved commits land and what happens to their issues (**Landing**) and how the app is started for a trial (**Showing results**) are the usual ones. With nothing open, don't ask.

5. **Write the two files**, and add `.claude/cook/runs/` and `.claude/worktrees/` to the main checkout's `.gitignore` where they aren't in it. Keep the template's comments in `config.sh` that still describe what is under them, and take out the guidance comments of `rules.md`. Then `bash -n .claude/cook/config.sh`.

6. **Dry run.** Pick one ready issue, as `LIST_READY` says, and run `"${CLAUDE_PLUGIN_ROOT}/bin/cook" --dry-run <id>` in the repo. It should say the issue would build, and name the checks and the guard as you wrote them. With no ready issue, run it on any open one and expect it skipped for its label. Put right what it complains of.

7. **Show the maintainer** both files in full and the dry run's output, and say that nothing is committed: the two files and the `.gitignore` lines are theirs to read, change and commit. The runner reads the main checkout's copies whether they are committed or not. `/cook:let-him-cook` then plans and starts a cook.

Commit nothing, and run no cook: a dry run is the only thing this skill starts.

## A repo with a runner of its own

A repo may hold an older, private copy of this tool: a `cook` script with `guard`, a `config.sh` and prompt files in `.claude/cook/`, and a `let-him-cook` skill in `.claude/skills/`. Then:

- Take the new `config.sh`'s values from the old one, and rename what was renamed: its second check becomes `final`.
- Whatever its prompts and skill say that is this repo's alone, and not in the shared prompts, goes into `rules.md` under the heading of the session it was for.
- List for the maintainer the files the plugin replaces (the script, the guard, the prompts, the skill). Delete none of them: a cook branch that hasn't landed yet still depends on them and on its run folder, and they go once it has.
