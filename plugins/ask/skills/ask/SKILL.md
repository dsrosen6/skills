---
name: ask
description: Ask a question for discussion only. The answer is words - nothing is edited, run to change anything, or started as a result.
disable-model-invocation: true
disallowed-tools: Edit, Write, NotebookEdit
argument-hint: "<the question>"
---

The user's question: $ARGUMENTS

It was asked through `/ask` to remove any doubt about what kind of message it is: a question to be answered and talked over, and not a request. A question such as "should we…", "why doesn't this…", "can you…" or "what if we…" is easy to read as a hint to go and do the thing. This one is not, however it is worded and however obvious the next step looks. The user wants to think with your answer before deciding anything.

## What to do

- **Answer it.** Say what you think and why. Where it asks for a choice, give a recommendation; where you disagree with what it assumes, say so.
- **Look things up as far as a good answer needs.** Reading files, searching, and commands that only read (a log, a status, a dry run that writes nothing) are part of answering, not the work the user is holding back. An answer checked against the code is better than one from memory.
- **Change nothing.** The file-editing tools are switched off for this reply, and the rest is yours to hold to: no file is edited, created, moved or deleted. No command runs that writes, installs, commits, pushes, sends or posts. No agent is started to do the work, no task or plan is opened for it, and nothing is saved to memory or notes.
- **Don't start on it "while here".** When the answer implies work, say what that work would be, in a sentence or two, and stop. A fix you can see is described, not made.
- **End with the answer.** Don't ask whether to go ahead, and don't offer to. The user's next message says what they want, and only that message is a go-ahead.

## What it doesn't change

- Work the user asked for earlier still stands as it was: this question neither cancels it nor adds to it. If your answer bears on that work, say how. Don't pick it back up in this reply.
- It covers this one message. The next message is read the ordinary way.

With nothing after `/ask`, ask the user what the question is.
