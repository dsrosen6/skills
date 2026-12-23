# cook

Build a repo's ready issues while the maintainer is away, and have the results waiting for review when they are back.

A **cook** is one unattended run. A planning session orders the issues; a bash runner then builds them one at a time, each in a fresh `claude -p` session in its own git worktree, checks each commit, and lands what passes on a **cook branch**. Nothing reaches the base branch, the remote or the issues until the maintainer has gone through it.

## Using it

Install it from its marketplace, in Claude Code:

```
/plugin marketplace add dsrosen6/skills
/plugin install cook@dsrosen6
```

or in one step on Claude Code 2.1.275 or later: `/plugin install cook --marketplace dsrosen6/skills`. Then:

1. `/cook:setup`, once in each repo. It reads what the repo says about itself, asks what it can't find, and writes the repo's two files (below). It commits nothing.
2. `/cook:let-him-cook [issue ids] [a model]`, before leaving. It reads the issues, orders them, leaves out what shouldn't be built unattended, shows the plan, and on the go-ahead starts the runner in a terminal of its own: a new Rex tab or tmux window where there is one, else it hands over the command to run.
3. Come back to a session waiting in that terminal with a review list: for each issue its commit, what to try, the choices its builder made and a review's findings. Approve, fix or reject one at a time.

Both skills start only when the maintainer types them.

## What the runner does

`bin/cook [--dry-run] [--model <name>] <issue>...`, started inside the repo:

- builds the issues **in the order given**, each on a branch `issue-<id>` in a worktree of its own, made from the cook branch (`<prefix><date>`, or an earlier one that hasn't landed yet);
- requires **exactly one commit** an issue and a clean worktree, and runs the repo's fast check on it (`gate`);
- on a failure asks the session that built the issue to fix it, a set number of times, then skips the issue and keeps its branch;
- skips an issue that is closed, not labelled ready, or blocked by an open issue that isn't earlier in the run;
- lands each passing commit on the cook branch by fast-forward;
- after the last issue runs the repo's slow check on the whole branch, once (`final`), asks a session to fix what fails, and records the commit that passed;
- has a session review what landed, and ends by starting an ordinary `claude` that gets the results ready and waits.

Everything it did is in `.claude/cook/runs/<cook branch>/` of the main checkout: `report.md`, `notes/<issue>.md` from each builder, `review.md`, `final-passed`, and `logs/`. Worktrees are in `.claude/worktrees/`. One cook runs at a time in a repo (a lock).

`--dry-run` says what would be built and why not, and starts nothing.

## What it never does

- It never changes the base branch, pushes, or writes to the issues. Landing on the base, pushing and closing issues happen afterwards, with the maintainer, one approved commit at a time.
- Its sessions run behind a **guard**, a hook that refuses any shell command matching a pattern: always `git push` and every `gh` command that writes, plus what the repo's config adds for the machine (an install over a copy in use, a service, a deploy). The guard matches the text of commands. It stops a session from doing these things by habit or by mistake; it is not a sandbox.
- Each session has a limit of cost and of time, from the config.

## What it needs

- **Linux or macOS.** The runner is a bash script that uses `flock` and GNU `timeout`.
  - Linux has both. It is the system the runner was written and tested on.
  - macOS has neither, and ships a bash too old for it: `brew install bash coreutils flock jq`, with Homebrew's `bash` first on `PATH`. The runner checks for each and says what is missing. It has not yet been run on a Mac.
  - Windows: inside WSL2, which is Linux, with the repo in the WSL filesystem. Not natively.
- `bash` 4.4 or later, `git`, `jq` and `claude` (Claude Code, signed in, with a version that has auto permission mode).
- `gh`, signed in, when the issues are on GitHub.
- A repo with a check worth trusting: an unattended build is only as good as the tests that gate it.

## What is shared and what is the repo's

The runner, the guard, the prompts and the two skills are in this plugin, one copy for every repo. A repo adds two files in its main checkout, which `/cook:setup` writes from `templates/`:

**`.claude/cook/config.sh`**, sourced by the runner:

| | |
| --- | --- |
| `BASE`, `COOK_PREFIX` | the base branch, and the prefix of cook branches |
| `READY_LABEL` | only issues with this label are built |
| `BUDGET_USD`, `TIMEOUT`, `GATE_TIMEOUT`, `RETRIES`, `MODEL` | the limits of a session and of a check, the number of fixes, the model |
| `REVIEW`, `BACK` | whether to end with a review, and with the waiting session |
| `GUARD` | what else the guard refuses, as an extended regular expression |
| `gate()`, `GATE_DOES` | the fast check of one commit, and what it runs in a few words |
| `final()`, `FINAL_DOES` | the slow check of the whole branch, and what it runs |
| `READ_ISSUE`, `LIST_READY` | how a session reads an issue and lists the ready ones, in words |
| `NEEDS`, `issue_info()`, `issue_blockers()` | the tracker lookups, when it isn't GitHub |

**`.claude/cook/rules.md`**, read by the sessions, in prose under four headings: **Planning** (ordering rules, what an issue costs, what not to cook unattended), **Building** (what to read first, how to test, what on the machine must not be touched), **Showing results** (how to start the app on throwaway data for the maintainer to try), **Landing** (how an approved commit reaches the base branch and what happens to its issue). A missing file or heading means the repo has nothing to add there.

Commit both, and add `.claude/cook/runs/` and `.claude/worktrees/` to `.gitignore`. The runner always reads the main checkout's copies.

## Another issue tracker

GitHub through `gh` is what the defaults speak, and the only tracker the plugin ships. Nothing else in the runner, the prompts or the skills knows about GitHub: every place the tracker is touched goes through the config, so a repo with another tracker needs a config and no change here. An issue id is any string that is safe in a branch name (`42`, `ABC-123`, `add-export`). The config supplies:

| | |
| --- | --- |
| `NEEDS` | the commands the two functions use, checked before a cook starts (empty for none) |
| `issue_info <id>` | prints `open` or `closed` on the first line, then the issue's labels, one a line; fails when the issue can't be read |
| `issue_blockers <id>` | prints the ids of the open issues that block it, one a line |
| `READY_LABEL` | the label, among those `issue_info` prints, that marks an issue ready |
| `READ_ISSUE` | how a session reads issue `<id>` with its comments: a command, a file or a tool, in words |
| `LIST_READY` | how the planning session lists the ready issues, in words |
| `rules.md`, **Landing** | what happens to an issue once its commit has landed |

Both functions run in the main checkout. The built-in guard knows only `gh`: for a tracker with a command of its own, put that command's writing forms into `GUARD`.

### Worked example: issues as Markdown files

A repo keeps each issue as `issues/<id>.md`, starting with `status: open`, `ready` or `done` and, when it has blockers, `blocked-by: other-id, another-id`. Its `config.sh` has, beside the usual values:

```bash
READY_LABEL=ready
NEEDS=

issue_status() { sed -n '/^status:/{s/^status:[[:space:]]*//p;q}' "issues/$1.md"; }

issue_info() {
	local status
	status=$(issue_status "$1") || return 1
	if [[ $status == done ]]; then echo closed; else echo open; fi
	echo "$status"
}

issue_blockers() {
	local b
	for b in $(sed -n '/^blocked-by:/{s/^blocked-by://;s/,/ /g;p;q}' "issues/$1.md"); do
		[[ $(issue_status "$b") == done ]] || echo "$b"
	done
}

READ_ISSUE='read the file `issues/<id>.md`, where comments follow the body under "## Comments"'
LIST_READY='run `grep -l "^status: ready" issues/*.md`: an issue'"'"'s id is its file name without `.md`'
```

and its `rules.md` says, under **Building**, that a builder leaves `issues/` alone, and under **Landing**, that an approved commit is followed by one that sets the issue's `status: done`, and that a rejected issue gets a line under `## Comments`.

`cook add-export fix-tabs` then builds those two issues on `issue-add-export` and `issue-fix-tabs`.
