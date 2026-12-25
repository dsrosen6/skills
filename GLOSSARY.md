# Skills marketplace

The language of the plugins in this repo, and of the unattended work they set up in other repos.

## Scheduled automation

**Job**:
One scheduled piece of automation in a repo, with its own schedule, models, limits and instructions. A repo may have several.
_Avoid_: Task, loop, workflow, routine

**Runner**:
The shared program that carries out a job. It is the same for every repo, and it is not a Claude session.
_Avoid_: Driver, orchestrator, daemon

**Hard limit**:
An action a job is blocked from taking, whatever its instructions or an issue say. A person may lift one for a job; a job never changes its own.
_Avoid_: Rule, guideline, guardrail
