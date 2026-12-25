# How existing loops build, review and stop

Research for [issue #5](https://github.com/dsrosen6/skills/issues/5), read on 2026-12-25.

The question: how do projects that already run a "ready issue, build, review, pull request" loop pick work, review it, stop, and tell the person, and what went wrong for them?

How to read the claims:

- A link into a repo is pinned to the commit that was read. **Code** means the script or program does it. **Prompt** means a model is told to do it. **Claim** means only a README or an article says so.
- No fetched code was run. Behaviour is read from the source, not observed.

## What this means for the design

Facts and patterns only. The decisions belong to other tickets.

1. **The long-run evidence is thin.** The three projects the ticket names first have no stars and one author each. The best records of real unattended runs under systemd are monova (about ten days, public PRs and a lessons file) and one article about a private script (13 days, 82 PRs).
2. **Fresh reviewers are common; blind ones are not.** Most reviewers start a new session. Most still see text the builder wrote (PR body, plan, notes) and are told not to trust it. claude-auto's reviewer gets the plan but not the issue, so a plan that misreads the issue can pass.
3. **A verdict only counts if a script acts on it.** claude-auto opens the PR and reports success after a failed review. The strictest form found is a fixed first line with the full head sha, where any FAIL on that sha blocks and a missing verdict is never a pass.
4. **Round caps are small, and "no progress" is a separate stop.** Caps run from 1 to 5 rounds, with one of 10. The no-progress signals in use: nothing was pushed, the same finding is still open in a third round, the finding count is not falling, the repo state hash is unchanged.
5. **A usage limit is a pause, not a failure.** Four of the loops check their usage window before starting work, and stop somewhere between 70% and 95% of it. A review cut off by a limit leaves nothing behind unless it writes findings as it goes; monova lost two audits that way.
6. **The worst failures were silent.** A PASS unmerged for 13 days after one missed notice, a fix run that said "fixed" and pushed nothing, a required check that never started, a session that ended while its build ran in the background. Each looked like an idle loop.
7. **Under systemd, a `oneshot` unit kills what the run left behind, and has no time limit by default.** monova met the first; its driver now also stops a hung builder, and checks that a saved process id still belongs to it.
8. **Collisions are mostly avoided, not resolved.** claude-auto, monova, the nightly Ralph loop and `cook` run one builder at a time. agent-loop holds back an issue that names the same files. For the conflicts that remain, most merge the base branch in rather than rebase.
9. **Where merging is allowed, the safest versions give it to a script, pinned to the reviewed sha.** Whether "no checks" means "never merge" (agent-loop) or "go ahead" (continuous-claude) is a choice each project made, and it matters for a repo without CI.
10. **Text from outside is an attack path.** agent-loop first let any commenter steer a run, and treated fork PRs as its own. The nightly Ralph loop took its own comments for feedback; agent-loop marks its comments and skips them.

## The projects, and how far to trust them

| Project | What it is | Maturity on 2026-12-25 |
|---|---|---|
| [agent-loop](https://github.com/mrjwei/agent-loop) | Bash polling loop, Claude, GitHub issues | 0 stars, one author, 36 commits in ten days of November 2026, version 0.1.0, no licence file found. No published record of a long run on another project. The most complete design of the three |
| [claude-auto](https://github.com/cj-vana/claude-auto) | TypeScript runner started by cron, launchd or schtasks | 0 stars, one author, all commits from 22 to 31 March 2026, none since. Its [own PR list](https://github.com/cj-vana/claude-auto/pulls?q=is%3Apr) shows about a week of runs on itself |
| [autonomous-delivery](https://github.com/Mgabr90/autonomous-delivery) | Mostly prompts, for cloud routines or one local session | 0 stars, one author, 102 commits from October to December 2026. Its long table of failures is self-reported and was not checked against any public project |
| [monova](https://github.com/yutna/monova) | An API template whose repo contains its own loop: bash driver, **systemd timer** | 0 stars, one human author. The loop ran from 2026-11-26 and the repo has 174 merged PRs. The strongest public evidence of real runs under systemd |
| [continuous-claude](https://github.com/AnandChowdhary/continuous-claude) | One bash script that repeats one prompt | 1,384 stars, 89 forks, 4 contributors, last push October 2026. The most used Claude loop here, but driven by a prompt, not by issues |
| [Symphony](https://github.com/openai/symphony) | A spec and an Elixir daemon, Codex, Linear by default | 28,662 stars, 2,942 forks, 9 contributors, last push September 2026. Calls itself [a low-key engineering preview](https://github.com/openai/symphony/blob/be10a1b79df723d6d7612b5651c8522704dafb2e/README.md?plain=1#L10-L11) |
| [Fagan](https://github.com/motock/fagan) | Python daemon with **systemd units**; plans, builds with cheap models, reviews with a stronger one | 4 stars, one main author (about 2,400 commits), 2,288 merged PRs in its own repo, pushed the same day it was read. Calls itself [a single-maintainer research project](https://github.com/motock/fagan/blob/289c03e932a46290fc7a8f54b4474c124b0e3c15/README.md?plain=1#L701-L703). Read in part: caps, usage gate, review prompt and limits, not the whole pipeline |
| [The nightly Ralph loop](https://cloudwired.dev/notes/the-nightly-ralph-loop/) | An article about a bash script under **systemd timers** | The script is not public, so its workings are claims. Partly confirmed: the public [quizmill repo](https://github.com/quizmill/quizmill/pulls?q=is%3Apr+head%3Aralph) has 93 PRs from `ralph/` branches between 9 October and 15 December 2026, 88 of them merged. All were merged from the maintainer's account, which the loop also posts from, so this can't show who pressed merge |
| [url-explainer note](https://github.com/slangben/url-explainer/blob/f5c42d5bde953fb6f44fddbc4c6795c6c0f2bcb8/docs/research/headless-claude-runner.md) | A research note on a headless runner | A plan, not a running loop. Used here only for systemd facts |
| [`cook`](https://github.com/dsrosen6/skills/tree/00c7c3a05a883d9b880fb7bf97d5791102a0d9cd/plugins/cook) | This repo's own plugin | The local point of comparison: started by a person, never pushes |

## Comparison

Details and sources are in the sections below.

| | Picks work by | Claims it by | Reviewer sees | Verdict | Caps |
|---|---|---|---|---|---|
| **agent-loop** | `agent-ok` label, blockers closed, lowest number | Local pid file, `agent-wip` label | Issue, diff, PR body, `CLAUDE.md` | Comment starting `No issues found.` or `## Blocking findings` | 2 builds, 3 fix rounds |
| **claude-auto** | Score over open issues, then the model chooses | Local locks only | Plan and diff; not the issue | `VERDICT: PASS` or `FAIL`; missing is a fail | 1 review round |
| **autonomous-delivery** | Next phase in a roadmap file | Recent commit on a work branch; a claim comment per sha for reviews | Diff, plan, earlier findings; in cloud mode also the PR text and ledger | First line with full sha and PASS or FAIL | 5 local, 10 cloud |
| **monova** | `owner: implementer` label, lowest milestone, then lowest number | One builder at a time, pid file | Issue criteria, diff, evidence | `REVIEW: APPROVED` or `CHANGES REQUESTED (round N of 2)` | 2 change rounds |
| **continuous-claude** | One prompt, repeated | None | The working tree and the person's review prompt | None: the exit status | 1 CI fix, 1 comment fix |
| **Symphony** | Tracker state, priority, oldest | In-memory set | No separate reviewer | None: the person moves the ticket | 20 turns a session; no retry cap found |
| **Fagan** | Stories in a plan | Not examined | Diff, story context, earlier findings | `VERDICT:` line; missing is "inconclusive" | 3 reworks, fewer in some cases |
| **Nightly Ralph** (claim) | `ready` label, oldest first | Not described | Copilot reads the PR | Copilot's comments | 2 review rounds |
| **`cook`** | The person lists the issues | One lock per repo | Issue, commit, builder's notes | None: a findings file | 2 fixes of the check |

| | Work that never passes | Review and the PR | Parallel builders, conflicts | Usage and cost | The person finds out by |
|---|---|---|---|---|---|
| **agent-loop** | `agent-blocked` label and a comment; an answer resumes it | After it opens | 2 by default; `Touches:` holds overlaps; merges base in | Pauses at 80% of a window; optional daily and per-run caps | Mention, notify command, optional digest |
| **claude-auto** | The PR opens anyway | Before | None; rebases, gives up on conflict | $5 and 50 turns a run; day, week and month caps | Chat webhooks, issue comment |
| **autonomous-delivery** | Cloud: the worker takes the PR over. Local: stop and report | Cloud: after. Local: before | Local only, worktrees and one heavy-work lock | Optional token budget | Push notice, ledger |
| **monova** | The issue is rewritten or split; `owner-decision` issue if a person is needed | After | One builder | Skips at 95% of the week or when the 5-hour window is refused | `owner-decision` issue, log |
| **continuous-claude** | The PR is closed and its branch deleted | Before; then waits for checks | One worktree per instance the person starts | Must set a run, cost or time limit | Terminal, notes file |
| **Symphony** | `Rework`: PR closed, start again | The person reviews after | 10 agents; merges base in | Recorded, not acted on | Tracker state, dashboard |
| **Fagan** | Parked for a person | Before | Not examined | Pauses at 90%, resumes under 70% | Notifications, dashboard |
| **Nightly Ralph** (claim) | `needs-attention` or `needs-decision` | After | One at a time; `After #N`; merges base in | 10 points of the week a night, week 70%, 5-hour 80%, $25 an issue | Digest on a pinned issue |
| **`cook`** | Branch, worktree and reason are kept | No PR | One at a time, fast-forward only | $40 and 4 h a session | Report, then a session with the person |

## What each project does

### agent-loop

Pinned to `8d28425`.

- **Picking (code).** An issue qualifies with `agent-ok`, without the human or blocked label, with no sub-issues and with every dependency closed. [Lowest number first](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/lib/common.sh#L285-L294). Dependencies are GitHub's own, plus [a `Depends on:` line](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/lib/common.sh#L276-L278).
- **Claiming (code).** One loop per host through [a lock directory with a pid](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/loop.sh#L557-L564), one run per issue through [a pid file](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/work.sh#L15-L18), and [a label](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/work.sh#L55) for people to see.
- **Building.** The agent returns [a structured result](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/lib/common.sh#L158-L162), but the script [judges by GitHub's real state](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/work.sh#L164-L165), not by what the agent says.
- **Reviewing (prompt, in GitHub Actions).** It runs [when the PR opens and on every push](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/templates/claude-code-review.yml#L12-L14). The reviewer [starts from nothing](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/templates/claude-code-review.yml#L41-L51), reads the issue, diff and `CLAUDE.md`, and is told not to take the PR description's word. It does see the builder's evidence, and must [open and check each item](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/templates/claude-code-review.yml#L62-L71). Only bugs, security problems, broken `CLAUDE.md` rules and unmet criteria [block](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/templates/claude-code-review.yml#L53-L60).
- **Verdict.** [Free text with a fixed opening](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/templates/claude-code-review.yml#L73-L85); the loop [searches for "No issues found"](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/lib/common.sh#L455-L461) from one login. The README says to [ignore the job's own status](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/README.md?plain=1#L197).
- **Caps (code).** [Two build attempts, three fix rounds, 150 turns, one hour a run](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/lib/common.sh#L45-L54). The last try [may use a stronger model](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/work.sh#L102-L110).
- **No progress (code).** A PR gets a new fix run only when [its head, conflict, failing checks or latest feedback](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/lib/common.sh#L513-L527) changed. A fix that pushes nothing while a problem remains [goes to a person](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/work.sh#L264-L272).
- **Never passes (code).** The issue is labelled blocked with the reason and the session to reopen. [A trusted answer on the issue resumes it](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/loop.sh#L184-L195). A PR closed or merged with its issue still open [loses `agent-ok`](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/loop.sh#L153-L172), so the work isn't repeated.
- **Conflicts.** An issue is [held back while its `Touches:` files overlap](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/loop.sh#L414-L425) a running issue or an open agent PR. The fixer [merges base in and never rebases](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/prompts/fix.md?plain=1#L15). No new agent starts [while checks fail on the base branch](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/loop.sh#L209-L251).
- **Limits (code).** A run stopped by a usage limit [is not counted as an attempt](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/work.sh#L215-L221). The loop pauses [when the last run's usage event shows 80% of any window](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/lib/common.sh#L743-L754), until that window resets.
- **Merging (code).** Only the loop script can merge, for issues a person labelled. It needs [every check finished and passed](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/loop.sh#L257-L280) and never merges a PR without checks. The merge is [pinned to the head commit](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/libexec/loop.sh#L350). The README suggests [two weeks of a `shadow` mode](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/README.md?plain=1#L181) that only comments what it would have done.
- **Blocked commands.** [A deny list](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/lib/common.sh#L128-L150) covers merging, closing, labels, `gh api` and pushes to base. Its own comments call branch protection the real guard, and the removal of credentials ["best effort, not a sandbox"](https://github.com/mrjwei/agent-loop/blob/8d28425c053028a2111fb1eb9cf485d4de17b1ec/lib/common.sh#L764-L765).

**What went wrong** (its closed issues):

- [Any commenter could start and steer a run](https://github.com/mrjwei/agent-loop/issues/2), and [fork PRs were treated as the loop's own](https://github.com/mrjwei/agent-loop/issues/3).
- [The setup command ran with credentials](https://github.com/mrjwei/agent-loop/issues/4).
- [A merged PR whose issue stayed open was built again](https://github.com/mrjwei/agent-loop/issues/5), linked to [`Closes #N` written for partial work](https://github.com/mrjwei/agent-loop/issues/7).
- [A fix run said "fixed", pushed nothing, and the PR sat unnoticed](https://github.com/mrjwei/agent-loop/issues/9).
- [A rule meant to block label changes also blocked reading](https://github.com/mrjwei/agent-loop/issues/10).

### claude-auto

Pinned to `4b54628`.

- **Picking (code, then model).** No ready label. It [scores open issues by label](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/issue-triage.ts#L29-L45) and skips `wontfix`, `duplicate`, `question` and `discussion`; the model chooses from the top of the list. Nothing is marked on GitHub.
- **Claiming (code).** [A lock per job and per repo, stale after 45 minutes](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/lock.ts#L5-L51). It works in the main checkout, without a worktree.
- **Reviewing.** Plan, build, review and fix run as separate sessions [before the PR opens](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/pipeline.ts#L94-L141). The review prompt holds [the plan and the diff](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/pipeline-prompts.ts#L219-L260). The issue is not included.
- **Verdict (code).** [FAIL wins over PASS, and a missing verdict is a fail](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/pipeline-prompts.ts#L336-L349).
- **What a FAIL does (code).** It starts one fix, and after the last round [nothing reviews the fix](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/pipeline.ts#L36-L38). The orchestrator then [pushes, opens the PR and returns `success`](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/orchestrator.ts#L410-L425). The verdict appears as [one line in the PR body](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/orchestrator.ts#L76-L79).
- **An empty diff can be reviewed (code).** The diff helper [returns an empty string on any error](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/git-ops.ts#L280-L291).
- **The read-only reviewer is probably not read-only (inferred).** Its tool list goes in as [`--allowedTools` beside `--dangerously-skip-permissions`](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/spawner.ts#L103-L129). The [Claude Code CLI reference](https://code.claude.com/docs/en/cli-reference) says `--allowedTools` lists what runs without a prompt, and points to `--tools` for restricting.
- **Conflicts (code).** It rebases before pushing and [gives up with a notification](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/orchestrator.ts#L384-L408) on conflict.
- **Limits (code).** [$5 and 50 turns a run](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/core/types.ts#L34-L46) by default, plus day, week and month caps in dollars. No check of subscription windows and no wall-clock limit were found.

README against code:

- The README says [the pipeline is off by default](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/README.md?plain=1#L120); the code [turns it on](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/orchestrator.ts#L357-L360).
- The README says [a failed review rejects the PR](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/README.md?plain=1#L118); it does not.
- The README shows [a configurable budget split](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/README.md?plain=1#L105-L109); the split is [fixed in the code](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/pipeline.ts#L20-L27), and the setting's name appears nowhere in `src/`.
- The README says [a "needs human review" comment is posted](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/README.md?plain=1#L129) at the feedback cap. The function that finds PRs [skips those at the cap](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/src/runner/pr-feedback.ts#L236-L240), so the comment looks unreachable and such a PR goes quiet.

**What went wrong:** it keeps no public list. Its planning notes name [prompt injection through review comments](https://github.com/cj-vana/claude-auto/blob/4b54628a630f7899a5a306b0ac35cbec16f5f10c/.planning/STATE.md?plain=1#L114) as an open concern.

### autonomous-delivery

Pinned to `5e3d87a`. Almost everything here is a prompt. The exception is the optional merge gate, a Python script.

- **Picking and claiming (prompt).** Work comes from a roadmap, not issues. [A work branch under 90 minutes old, or an open PR, means stop](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/templates/routines/1-worker.prompt.md?plain=1#L28-L31). A reviewer posts [a claim comment for the sha](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/templates/routines/2-reviewer.prompt.md?plain=1#L13) that expires after 30 minutes, and [checks again before posting](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/templates/routines/2-reviewer.prompt.md?plain=1#L78).
- **The design is reviewed first (prompt).** [Four fresh reviewers](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/references/playbook.md?plain=1#L138-L150) read the plan before anything is built. They get the paths to read, not the author's reasoning.
- **Reviewing (prompt).** [Only reading tools and Bash](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/agents/delivery-reviewer.md?plain=1#L4-L15); given the scope, plan, round and earlier findings. Later rounds look at the delta, but [the full proof always runs](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/agents/delivery-reviewer.md?plain=1#L25-L30), and the builder's claim that something passed never counts. In cloud mode it also reads [the PR description, handoff and ledger](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/templates/routines/2-reviewer.prompt.md?plain=1#L23).
- **Verdict.** [A first line with the full 40-character sha](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/templates/routines/2-reviewer.prompt.md?plain=1#L77-L81). The merge gate accepts [only that exact line, from trusted authors, for the current head](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/templates/merge-gate/merge_gate.py#L57-L106), and any FAIL on that head blocks. It ships [a systemd timer](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/templates/merge-gate/server/merge-gate.timer).
- **Caps (prompt).** [5 local rounds, 10 failed cloud reviews](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/references/config.md?plain=1#L80-L86). It also stops when [the same finding is open for a third round, or the count hasn't fallen across two](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/commands/loop.md?plain=1#L110-L112).
- **Never passes (prompt).** Cloud: [the worker takes the PR over, "never the user"](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/templates/routines/1-worker.prompt.md?plain=1#L15-L19). Local: it reports each finding as [a defect or a gap in the proof](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/commands/loop.md?plain=1#L114-L122), and "a stop is never a PASS".
- **Who merges is unclear.** The README says [a one-click merge by the person is the default](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/README.md?plain=1#L123); the reviewer's prompt says [the reviewer merges by default](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/templates/routines/2-reviewer.prompt.md?plain=1#L86).

**What went wrong** (its playbook, self-reported):

- Reviewers that [checked only the delta passed broken heads](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/references/playbook.md?plain=1#L355), and one [passed a phase with 15 of 21 items done](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/references/playbook.md?plain=1#L356).
- [Two events started two reviewers on one sha](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/references/playbook.md?plain=1#L360-L361), and the fixer answered only one of them.
- [A PASS sat unmerged for 13 days](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/references/playbook.md?plain=1#L367): the merge was refused and the owner missed the only notice. Meanwhile [the hourly worker ran about 24 times a day](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/references/playbook.md?plain=1#L369) with nothing it could do.
- [Runs hung for good on a permission prompt](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/references/playbook.md?plain=1#L366); the lock went stale and later runs redid the work.
- [Seven parallel reviewers used up the weekly budget](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/references/playbook.md?plain=1#L428), and the loop ended without a verdict.
- [A pipe into `tail` hid a failing test run](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/references/playbook.md?plain=1#L524), and a red commit went in.
- [Free GitHub plans have no branch protection on private repos](https://github.com/Mgabr90/autonomous-delivery/blob/5e3d87a095b351cc921af4cfc24cd1b1b8e39619/plugins/autodeliver/skills/autonomous-delivery/references/playbook.md?plain=1#L396), so only the prompts and the gate hold the line there.

### monova

Pinned to `a2c7cae`. The ticket's [issue 17](https://github.com/yutna/monova/issues/17) is the driver's spec; the code has since moved on.

- **Schedule (code).** [A timer every ten minutes](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/script/loop/systemd/monova-loop.timer) starts [a oneshot service with a four-hour limit](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/script/loop/systemd/monova-loop.service). Each run takes one action and ends.
- **Driver (code).** [A stop file, a lock and a paused file](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/script/loop/driver#L59-L74) are checked first. The lock's descriptor is closed for child processes, so a leftover child can't hold it. It then [skips on a spent usage window, a wrong branch, a dirty tree or a failed pull](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/script/loop/driver#L103-L142), with one log line giving the reason.
- **Roles.** Claude leads: it plans, reviews and merges. Another vendor's model builds, in [its own transient systemd unit and worktree](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/docs/development/loop_prompt.md?plain=1#L70-L88).
- **Picking (prompt).** [The lowest implementer issue in the lowest milestone](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/docs/development/loop_prompt.md?plain=1#L48-L50), not blocked, dependencies closed. One builder at a time.
- **Reviewing (prompt).** On a later run, after the PR is ready, [against the issue's criteria and the rules it cites](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/docs/development/protocol.md?plain=1#L89-L95), with CI rerun. The same lead wrote the plan, so this review is not independent. A separate [fresh run audits each milestone](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/docs/development/protocol.md?plain=1#L112-L123).
- **Verdict (prompt).** [A comment with a fixed opening](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/docs/development/protocol.md?plain=1#L96-L99) that never contains code to paste.
- **Caps (prompt).** [Two change rounds, then a diagnosis](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/docs/development/protocol.md?plain=1#L101-L105): rewrite or split the issue, or change the way of working.
- **No progress (code).** [A hash of the main branch, open issues and open PRs](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/script/loop/driver#L201-L238). Three unchanged runs pause the loop until a person removes a file. Runs while a builder works are not counted.
- **Needs a person (prompt).** [An `owner-decision` issue](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/docs/development/protocol.md?plain=1#L186-L201) with options and a recommendation; the loop carries on with the rest.

**What went wrong** (its lessons file):

- [The builder died when the oneshot unit ended](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/docs/architecture/lessons-learned.md?plain=1#L57-L77), hence the transient unit. The same entry notes that the owner's global `CLAUDE.md`, written for chat, was loaded into unattended runs.
- [Audits stopped converging](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/docs/architecture/lessons-learned.md?plain=1#L107-L127): a sister project closed 13 of 124 issues while audits filed 26 more. Findings now need a concrete failure scenario.
- [A required check never started](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/docs/architecture/lessons-learned.md?plain=1#L206-L230) after GitHub changed a default. The loop saw no change, not a red check, and paused.
- [An audit used up the five-hour window and left no report](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/docs/architecture/lessons-learned.md?plain=1#L269-L284). It [happened again a version later](https://github.com/yutna/monova/blob/a2c7caefcd004edec537cbd21819217aa22d89ec/docs/architecture/lessons-learned.md?plain=1#L335-L348), because the lesson was never filed as an issue.
- [A builder could hang with nothing to stop it](https://github.com/yutna/monova/issues/238), and [a stale pid could have pointed at an unrelated process](https://github.com/yutna/monova/issues/277).

### continuous-claude

Pinned to `898e6d9`.

- **Shape (code).** One prompt, repeated. A person must set [a run, cost or time limit](https://github.com/AnandChowdhary/continuous-claude/blob/898e6d956f3193cdda5f3923d7b3d6eda4960749/continuous_claude.sh#L1097-L1101). It stops when the agent [signals completion](https://github.com/AnandChowdhary/continuous-claude/blob/898e6d956f3193cdda5f3923d7b3d6eda4960749/continuous_claude.sh#L3270-L3284) in [three runs in a row](https://github.com/AnandChowdhary/continuous-claude/blob/898e6d956f3193cdda5f3923d7b3d6eda4960749/continuous_claude.sh#L127-L131), or after three errors in a row.
- **Reviewing (prompt).** Optional, before the commit. The reviewer [validates and fixes in one pass](https://github.com/AnandChowdhary/continuous-claude/blob/898e6d956f3193cdda5f3923d7b3d6eda4960749/continuous_claude.sh#L70-L74), and the script [reads only whether the session worked](https://github.com/AnandChowdhary/continuous-claude/blob/898e6d956f3193cdda5f3923d7b3d6eda4960749/continuous_claude.sh#L2438-L2474). There is no verdict.
- **After the PR opens (code).** It waits up to [30 minutes](https://github.com/AnandChowdhary/continuous-claude/blob/898e6d956f3193cdda5f3923d7b3d6eda4960749/continuous_claude.sh#L1297-L1303) for checks. [One CI fix and one comment fix](https://github.com/AnandChowdhary/continuous-claude/blob/898e6d956f3193cdda5f3923d7b3d6eda4960749/continuous_claude.sh#L148-L151) by default. If a fix fails, it [closes the PR and deletes the branch](https://github.com/AnandChowdhary/continuous-claude/blob/898e6d956f3193cdda5f3923d7b3d6eda4960749/continuous_claude.sh#L1776-L1794), so the work is gone from GitHub.
- **Merging (code).** It merges by itself. A PR on which [no checks appear within three minutes](https://github.com/AnandChowdhary/continuous-claude/blob/898e6d956f3193cdda5f3923d7b3d6eda4960749/continuous_claude.sh#L1417-L1432) counts as passed. The merge is [not pinned to a sha](https://github.com/AnandChowdhary/continuous-claude/blob/898e6d956f3193cdda5f3923d7b3d6eda4960749/continuous_claude.sh#L1593-L1601). A failed comment lookup [is never read as approval](https://github.com/AnandChowdhary/continuous-claude/blob/898e6d956f3193cdda5f3923d7b3d6eda4960749/continuous_claude.sh#L1808-L1812).
- **Limits (code).** It recognises a rate limit [from the error text, waits, and clears the error count](https://github.com/AnandChowdhary/continuous-claude/blob/898e6d956f3193cdda5f3923d7b3d6eda4960749/continuous_claude.sh#L2977-L3039).

**What went wrong:** [a PR was not created when the agent committed by itself](https://github.com/AnandChowdhary/continuous-claude/issues/27), and [merge failures caused by GitHub plan limits on private repos were reported misleadingly](https://github.com/AnandChowdhary/continuous-claude/issues/48).

### Symphony

Pinned to `be10a1b`.

- **Picking and claiming (spec and code).** [Active state, required labels, a free slot, not already claimed](https://github.com/openai/symphony/blob/be10a1b79df723d6d7612b5651c8522704dafb2e/SPEC.md?plain=1#L754-L777); then priority, then oldest. Claims [live in memory](https://github.com/openai/symphony/blob/be10a1b79df723d6d7612b5651c8522704dafb2e/SPEC.md?plain=1#L1690-L1704), and a restart rebuilds them from the tracker.
- **Reviewing (prompt).** No separate reviewer. The builder treats [every review comment, human or bot, as blocking](https://github.com/openai/symphony/blob/be10a1b79df723d6d7612b5651c8522704dafb2e/elixir/WORKFLOW.md?plain=1#L171-L185) until fixed or answered with a reason. A person [moves the ticket to `Merging`](https://github.com/openai/symphony/blob/be10a1b79df723d6d7612b5651c8522704dafb2e/elixir/WORKFLOW.md?plain=1#L244-L251) to approve.
- **Never passes.** [`Rework` closes the PR and starts again](https://github.com/openai/symphony/blob/be10a1b79df723d6d7612b5651c8522704dafb2e/elixir/WORKFLOW.md?plain=1#L253-L263) on a fresh branch. The scheduler restarts [stalled sessions](https://github.com/openai/symphony/blob/be10a1b79df723d6d7612b5651c8522704dafb2e/elixir/lib/symphony_elixir/orchestrator.ex#L608-L635) with [a growing delay](https://github.com/openai/symphony/blob/be10a1b79df723d6d7612b5651c8522704dafb2e/elixir/lib/symphony_elixir/orchestrator.ex#L1240-L1243). No limit on the number of retries was found.
- **Limits.** [10 agents and 20 turns](https://github.com/openai/symphony/blob/be10a1b79df723d6d7612b5651c8522704dafb2e/elixir/WORKFLOW.md?plain=1#L30-L32) in its own workflow. Rate limits are [recorded](https://github.com/openai/symphony/blob/be10a1b79df723d6d7612b5651c8522704dafb2e/elixir/lib/symphony_elixir/orchestrator.ex#L1660-L1668) and shown, and nothing was found that acts on them.

**What went wrong:** no list found in the files read.

### Fagan

Pinned to `289c03e`. Read in part.

- **Reviewing (prompt).** The reviewer runs before the PR exists; [approval opens it](https://github.com/motock/fagan/blob/289c03e932a46290fc7a8f54b4474c124b0e3c15/pipeline/review_approve_path.py#L114-L121). It gets the diff, story context and earlier findings, and must [settle each earlier finding on its own](https://github.com/motock/fagan/blob/289c03e932a46290fc7a8f54b4474c124b0e3c15/pipeline/review_run.py#L215-L226). Unlike autonomous-delivery, it is told [not to run the tests](https://github.com/motock/fagan/blob/289c03e932a46290fc7a8f54b4474c124b0e3c15/pipeline/review_run.py#L259-L265), because CI already has.
- **Verdict (code).** A missing verdict is [inconclusive: retried twice, then parked](https://github.com/motock/fagan/blob/289c03e932a46290fc7a8f54b4474c124b0e3c15/pipeline/config.py#L305-L317), and not charged to the builder. A rejected commit [is not reviewed again unchanged](https://github.com/motock/fagan/blob/289c03e932a46290fc7a8f54b4474c124b0e3c15/REFERENCE.md?plain=1#L123-L137), because a second opinion on the same diff could flip the result.
- **Caps (code).** [Three reworks, then parked for a person](https://github.com/motock/fagan/blob/289c03e932a46290fc7a8f54b4474c124b0e3c15/pipeline/config.py#L253-L258). [Two when the builder makes no commit](https://github.com/motock/fagan/blob/289c03e932a46290fc7a8f54b4474c124b0e3c15/pipeline/config.py#L287-L303): two stories had spent three rounds, about 40 minutes each, on nothing.
- **Limits (code).** It pauses [at 90% of either window and resumes below 70%](https://github.com/motock/fagan/blob/289c03e932a46290fc7a8f54b4474c124b0e3c15/pipeline/config.py#L55-L58). If the reading goes stale it [carries on](https://github.com/motock/fagan/blob/289c03e932a46290fc7a8f54b4474c124b0e3c15/pipeline/usage.py#L207-L213), the opposite of the nightly Ralph loop.

**What went wrong** (its README and review rules):

- [Green tests didn't prove a correct or complete change](https://github.com/motock/fagan/blob/289c03e932a46290fc7a8f54b4474c124b0e3c15/README.md?plain=1#L681-L687): the builder's tests can hold the same mistake as its code.
- [A stuck session's own history can be the obstacle](https://github.com/motock/fagan/blob/289c03e932a46290fc7a8f54b4474c124b0e3c15/.claude/rules/code-review.md?plain=1#L88-L94); a fresh start is worth one try.

### The nightly Ralph loop

Everything here is a claim from [the article](https://cloudwired.dev/notes/the-nightly-ralph-loop/), except the PR counts above.

- One systemd timer starts the night and a second polls every 30 minutes. Issues are labelled `ready`, oldest first, one worktree, session and PR each.
- The person merges; merging is on the deny list. Copilot reviews the open PR, capped at two rounds.
- Usage it can't read counts as 100%, so it stops rather than runs blind.
- After 13 days: 82 PRs, 74 merged, 7 open, 4 stopped to ask for a decision.

**What went wrong:**

- An agent put a build in the background, and the session ended with nothing pushed, twice in a row.
- Its own PRs collided on shared files.
- A repo without one of the labels crashed the run.
- The loop's own replies counted as feedback: 12 of 17 revision passes pushed nothing.

### `cook`, for comparison

Pinned to `00c7c3a`.

- The person names the issues; the script checks [that each is open, labelled and unblocked](https://github.com/dsrosen6/skills/blob/00c7c3a05a883d9b880fb7bf97d5791102a0d9cd/plugins/cook/bin/cook#L205-L228).
- It builds [one issue at a time in a worktree](https://github.com/dsrosen6/skills/blob/00c7c3a05a883d9b880fb7bf97d5791102a0d9cd/plugins/cook/bin/cook#L246-L283), runs the repo's own check, and asks the same session for up to two fixes.
- An issue's own time or budget limit fails that issue; [anything else, such as a usage limit, stops the run](https://github.com/dsrosen6/skills/blob/00c7c3a05a883d9b880fb7bf97d5791102a0d9cd/plugins/cook/bin/cook#L179-L203).
- [One review](https://github.com/dsrosen6/skills/blob/00c7c3a05a883d9b880fb7bf97d5791102a0d9cd/plugins/cook/bin/cook#L397-L404) follows once everything has landed. It gates nothing, and the reviewer [reads the builder's notes](https://github.com/dsrosen6/skills/blob/00c7c3a05a883d9b880fb7bf97d5791102a0d9cd/plugins/cook/prompts/review.md?plain=1#L6).
- It never pushes. [A guard refuses `git push` and `gh` commands that write](https://github.com/dsrosen6/skills/blob/00c7c3a05a883d9b880fb7bf97d5791102a0d9cd/plugins/cook/bin/cook#L127-L137).

Compared with the loops above, it has no schedule, no PR, no gating review, no check of usage before starting and no notification.

## Other write-ups

All self-reported; no code was read.

- [Seven days unattended](https://dev.to/mjmirza/3-patterns-broke-when-i-ran-claude-code-unattended-for-7-days-5apl) (June 2026, 47 sessions). A stale lock blocked a queue for about 70 minutes. Rare commits meant an interruption lost hours of work. Resuming some interrupted sessions failed with an API error.
- [Six months on an old laptop](https://dev.to/suzu/how-i-run-claude-code-247-on-a-2015-macbook-the-framework-that-survived-6-months-296n) (May 2026, launchd, claims 857 sessions and 840 merged PRs). `git stash` lost track of work between sessions. Session summaries were partly made up. 33 branches were pushed without a PR. One session spent 40 turns asking whether to proceed. Its repo could not be read, so the numbers are unconfirmed.

## systemd facts worth carrying over

From the url-explainer note, which cites the man pages; not tested here.

- `Type=oneshot` [has no start timeout by default, and `RuntimeMaxSec=` does nothing for it](https://github.com/slangben/url-explainer/blob/f5c42d5bde953fb6f44fddbc4c6795c6c0f2bcb8/docs/research/headless-claude-runner.md?plain=1#L152), so `TimeoutStartSec=` has to be set.
- `flock -n -E 75` with `SuccessExitStatus=75` [keeps a skipped run from showing as failed](https://github.com/slangben/url-explainer/blob/f5c42d5bde953fb6f44fddbc4c6795c6c0f2bcb8/docs/research/headless-claude-runner.md?plain=1#L151).
- A Bash deny rule [is not a security boundary](https://github.com/slangben/url-explainer/blob/f5c42d5bde953fb6f44fddbc4c6795c6c0f2bcb8/docs/research/headless-claude-runner.md?plain=1#L82).
- The wrapper can [look for work itself and exit without calling Claude](https://github.com/slangben/url-explainer/blob/f5c42d5bde953fb6f44fddbc4c6795c6c0f2bcb8/docs/research/headless-claude-runner.md?plain=1#L229) when there is none.

## Not verified

- No loop was run, so timing, race conditions and real behaviour at a usage limit are untested.
- Run counts, costs and merge rates are the authors' own, apart from the public PR counts.
- Whether agent-loop has been used for weeks on a real project. Nothing public shows it.
- autonomous-delivery's failures come from its own playbook; no public runs were found to check them against.
- Statements that something was "not found" come from searching the code, not from proof that it is absent.
- Not read: [snarktank/ralph](https://github.com/snarktank/ralph) and [frankbria/ralph-claude-code](https://github.com/frankbria/ralph-claude-code), both widely starred and driven by a prompt or task file.
