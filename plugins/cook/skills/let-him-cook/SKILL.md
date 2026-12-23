---
name: let-him-cook
description: Plan an unattended build of ready issues and start the runner that builds them, one fresh session an issue.
disable-model-invocation: true
argument-hint: "[issue ids, and a model; default: every ready issue]"
---

The maintainer is about to leave for hours. Plan a **cook** of the issues below and start it. This session only plans: the runner, `${CLAUDE_PLUGIN_ROOT}/bin/cook`, does the building, each issue in a fresh `claude -p` session, and ends in a session of its own that waits with the results. Its header comment says what it does and never does.

Issues: $ARGUMENTS (when empty, every issue that is ready).

What this repo says about cooking is in two files in its main checkout (the first path `git worktree list` prints):

- `.claude/cook/config.sh`. Read it. If it isn't there, tell the maintainer to run `/cook:setup` first, and stop. `READ_ISSUE` says how an issue is read here and `LIST_READY` how the ready ones are listed; `GATE_DOES` and `FINAL_DOES` say what the two checks run. An issue is named by its id in this repo's tracker, written as the tracker writes it.
- `.claude/cook/rules.md`, under **Planning**. When the file or the heading isn't there, the repo adds nothing to the steps below.

## Steps

1. **Read.** Read each issue in full, with its comments and any order its body gives.

2. **Order.** The runner builds in the order it is given and skips an issue whose blocker is open and not earlier in the list, so the order is yours to get right. The dry run of step 4 names each issue's open blockers; run it early if the issues don't.
   - A blocker goes before what it blocks. An open blocker that is itself ready joins the list, and you say that you added it.
   - Among issues free to go, those that need nothing from the maintainer go first, so a rejected one has less built on it.
   - Then whatever order **Planning** asks for.

3. **Leave out** what an unattended session would build badly, and say why for each:
   - an issue that isn't ready, or has an open question in its body or comments;
   - an issue that turns on a new look or a feel, which is better built with the maintainer there, and whatever else **Planning** says not to cook unattended;
   - what doesn't fit: each issue costs a build and a run of the first check, the second check runs once after the last, and the maintainer's usage limit ends the cook early. **Planning** may say what these cost here. When the list is long, say where you would cut it.

4. **Dry run.** Run `"${CLAUDE_PLUGIN_ROOT}/bin/cook" --dry-run <ids in order>` in the repo and fix the order until it would build every issue you mean it to.

5. **Show the plan** in one message: the order with a line an issue, what you left out and why, and the command. Add `--model <name>` when the maintainer named a model. Ask for the go-ahead once.

6. **Start it.** The runner must not run inside this session: it outlives it, and its last step takes its terminal over for the session that waits with the results. On the go-ahead, start `"${CLAUDE_PLUGIN_ROOT}/bin/cook" <ids in order>` in the main checkout, in the first of these that this machine has:
   - **Rex** (`REX_BLOCK` is set and `rex` is installed): a new tab labelled `cook` in the main checkout, running an interactive shell, with the command sent to it. `rex skill show` has the commands.
   - **tmux** (`TMUX` is set): `tmux new-window -d -n cook -c <main checkout>`, then `tmux send-keys -t cook '<the command>' Enter`, so the shell stays under it.
   - **Neither**: give the maintainer the command, with `cd <main checkout> &&` before it, to run in a terminal of their own, and stop there.

   Where you started it, read the tab or window once to see the first issue is building, tell the maintainer where the results will be waiting, and stop. Don't watch the cook.
