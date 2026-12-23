# ask

Ask Claude a question and get an answer, with no chance of it being taken as a request.

A question like "should this be a separate module?" or "why doesn't the cache get cleared here?" is sometimes read as a hint, and Claude starts moving files or fixing the cache. Typed through this skill, the same question is answered and nothing else happens:

```
/ask should this be a separate module?
```

`/ask:ask` is its full name, for when another command is already called `/ask`.

Claude may read files, search and run commands that only read, since a checked answer is better than a guess. It edits nothing, runs nothing that writes, starts no agents and saves nothing. Where the answer implies work, it says what the work would be and stops. The next message is read the ordinary way, so "yes, do that" is all it takes to go ahead.

The skill starts only when typed. For that one reply Claude Code denies the file-editing tools outright (`Edit`, `Write`, `NotebookEdit`). Shell commands stay available, since reading needs them, so there the skill is an instruction to Claude and not a lock.

## Installing it

In Claude Code:

```
/plugin marketplace add dsrosen6/skills
/plugin install ask@dsrosen6
```

or in one step on Claude Code 2.1.275 or later: `/plugin install ask --marketplace dsrosen6/skills`.
