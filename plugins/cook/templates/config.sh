# shellcheck shell=bash disable=SC2034,SC2016
# What `cook` needs to know about this repo. Bash sources it, in the main
# checkout, each time a cook starts. /cook:setup wrote it; edit it freely.

# Work lands on a `<prefix><date>` branch made from the base; an earlier one
# that hasn't landed on the base yet is carried on with.
BASE=main
COOK_PREFIX=cook-

# Only issues with this label are built. Empty builds any open issue.
READY_LABEL=ready-for-agent

# Limits of one session: its cost as Claude Code counts it, and its time.
BUDGET_USD=40
TIMEOUT=4h
# The longest either check below may take.
GATE_TIMEOUT=90m
# How often the session that built an issue is asked to fix a failed check.
RETRIES=2
# The model of every session, or empty for the default; `cook --model` goes
# over it.
MODEL=
# 1 to end with a review of what landed, written to review.md.
REVIEW=1
# 1 to end by starting a session that gets the results ready and waits for
# the maintainer, when started from a terminal.
BACK=1

# Commands no session may run, as an extended regular expression matched
# against each shell command's text. Every cook refuses `git push` and any
# `gh` command that writes without being told; this adds what this repo and
# this machine need kept safe (an install over a copy in use, a service, a
# deploy, a publish). Empty adds nothing.
GUARD=''

# The check a commit must pass to land on the cook branch: the fast one. It
# runs in the issue's worktree, in a shell of its own that has COOK_BRANCH and
# BASE and nothing else from this file. GATE_DOES says what it runs, in a few
# words, to the sessions.
GATE_DOES='nothing yet'
gate() {
	:
}

# The check the cook branch must pass before any of it lands on the base: the
# slow, whole one, run once in the cook branch's worktree after the last
# issue, in a shell of its own as above. FINAL_DOES says what it runs.
FINAL_DOES='nothing yet'
final() {
	:
}

# The issue tracker, which is GitHub through `gh` unless this says otherwise.
# How a session reads issue <id> with its comments, and how the planning
# session lists the issues that are ready, both in words:
READ_ISSUE='run `gh issue view <id> --json title,body,comments`'
LIST_READY='run `gh issue list --state open --label ready-for-agent --json number,title`'
# For another tracker, set these too (the plugin's README says what each must
# do): NEEDS, the commands the two functions use; issue_info <id>, which
# prints `open` or `closed` and then the issue's labels, one a line; and
# issue_blockers <id>, which prints the ids of the open issues blocking it.
# NEEDS=gh
# issue_info() { ...; }
# issue_blockers() { ...; }
