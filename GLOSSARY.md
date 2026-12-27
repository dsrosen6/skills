# Skills marketplace

The language of the plugins in this repo, and of the unattended work they set up in other repos.

## Scheduled automation

**Job**:
One scheduled piece of automation in a repo, with its own schedule, models, limits and instructions. A repo may have several.
_Avoid_: Task, loop, workflow, routine

**Issue job**:
A job that takes a ready issue through building, checks and review to a pull request, in an order the runner fixes.
_Avoid_: Build job, pipeline

**Open job**:
A job whose work is described almost entirely by its own instructions, for anything an issue job doesn't fit.
_Avoid_: Custom job, generic job, script

**Ready**:
The mark a person with write access puts on an issue so that scheduled runs may build it. It accepts the issue's text as it stands at that moment.
_Avoid_: Approved (see approved copy), triaged, queued

**Waiting**:
The mark the runner puts on an issue or pull request that can't go on without a person.
_Avoid_: Blocked (an issue held back by another issue), stuck, needs info

**Approved copy**:
The version of a job that a person has accepted and that the runner carries out. The committed version may differ from it until a person applies the change.
_Avoid_: Installed job, deployed job, cache

**Runner**:
The shared program that carries out a job. It is the same for every repo, and it is not a Claude session.
_Avoid_: Driver, orchestrator, daemon

**Clash**:
A rule, setting or habit of a repo that would make a job fail or do the wrong thing, or that would undo its work. A person decides whether to change it, work around it or leave it.
_Avoid_: Finding (the reviewer's), conflict (a git conflict), problem

**Finding**:
One thing the reviewer says is wrong with built work, marked must fix or minor. Only a must-fix finding sends the work back.
_Avoid_: Comment, issue (a GitHub issue), nit

**Fix round**:
One return of built work to the builder to deal with must-fix findings, followed by the checks and a new review.
_Avoid_: Iteration, retry (another try after a crash or a failed check), review cycle

**Run**:
One issue or one pull request, taken by the runner from start to finish. It begins within a shift or by hand.
_Avoid_: Session (a run has several), build (only one kind of run), cycle

**Shift**:
Everything one start time of a job's schedule sets off: one run after another, until nothing is left or the job has to hold back.
_Avoid_: Run, batch, pass, tick

**Follow-up**:
One run that continues a pull request the runner has already opened, because a maintainer commented, it has a conflict, or a person started it.
_Avoid_: Fix round (which happens within a run), rework, revision

**Trial run**:
The first run of a new job, started by hand and watched, before a person turns the schedule on. It proves that the job works, not that the code it built is good.
_Avoid_: Test run, dry run (it opens a real pull request), rehearsal

**Rehearsal**:
A scheduled start that ends before any issue or pull request is worked on, to show that the job could work and what it would pick. Its only real Claude session is a very short one that reads usage.
_Avoid_: Trial run (which builds something), dry run, preflight

**Stand-in session**:
Claude Code run by the runner against an imitation of the Claude API, to show that the two still work together. No model takes part and no usage is spent.
_Avoid_: Fake session, test session, rehearsal (which includes one)

**Unfinished work**:
Changes a run made that never reached a pull request, because the run failed, was cancelled or gave up. They exist only on the server.
_Avoid_: Leftovers, failed build (only one kind), draft

**Broken**:
The state of a job that can't work until a person fixes something other than an issue or pull request, such as an expired sign-in.
_Avoid_: Failed (one run can fail in a job that works), waiting, down

**Paused**:
The state of a job whose scheduled runs a person has turned off. Runs can still be started by hand.
_Avoid_: Stopped (which happens to one run), disabled, off

**Hard limit**:
An action a job is blocked from taking, whatever its instructions or an issue say. A person may lift one for a job; a job never changes its own.
_Avoid_: Rule, guideline, guardrail

**Lift**:
To let the runner do something for a job that a hard limit otherwise refuses, such as changing CI workflow files. Only a person lifts a limit.
_Avoid_: Override, disable, allow

**Grant**:
Access to something outside its own work that a person gives a job's sessions, such as an internet host. It never lifts a hard limit.
_Avoid_: Permission, exception, allowlist entry

**Job account**:
The separate user on the server that a job's sessions and checks run as. It holds none of the maintainer's credentials.
_Avoid_: Bot, service user, machine account (a GitHub identity)

**Job unit**:
The restricted place on the server where a job's sessions and checks run. Nothing outside the job's own work is reachable from it unless granted.
_Avoid_: Container, sandbox, jail
