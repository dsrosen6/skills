# The runner uses an approved copy of a job, not the committed files

A job of the scheduled automation plugin is committed to the repo it works on, where it has history and review, but the runner reads only an approved copy on the server. A person updates that copy with an explicit apply, which shows what changed. Without the copy, a job could change its own limits, schedule or instructions by getting a change to those files onto the base branch, through an auto-merged pull request or a direct push.

## Considered options

- **Read the committed files directly.** One copy and no apply step, but whatever reaches the base branch takes effect unseen.
- **Keep the files on the server only.** Nothing in the repo can change a job, but there is no history, no review, and nothing to restore from.

## Consequences

- Merging a change to a job does nothing until it is applied. The runner has to say when the two versions differ, or the change looks lost.
- The copy protects only as far as a session can't write to it or run apply itself. That needs its own enforcement.
