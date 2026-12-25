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

**Approved copy**:
The version of a job that a person has accepted and that the runner carries out. The committed version may differ from it until a person applies the change.
_Avoid_: Installed job, deployed job, cache

**Runner**:
The shared program that carries out a job. It is the same for every repo, and it is not a Claude session.
_Avoid_: Driver, orchestrator, daemon

**Hard limit**:
An action a job is blocked from taking, whatever its instructions or an issue say. A person may lift one for a job; a job never changes its own.
_Avoid_: Rule, guideline, guardrail
