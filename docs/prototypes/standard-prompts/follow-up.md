Continue pull request {{PR}}, which was built for issue {{N}}. You are on its branch, with its commits in place: `git diff {{BASE}}...HEAD`. The maintainer has commented.

Take each new comment for what it is:

- **It asks for a change:** make it.
- **It answers a numbered decision:** do what it says and put the number under `settled`. When the answer keeps what is built, the code stays as it is.
- **It asks a question:** answer it in `reply` and leave the code alone.
- **You can't tell which:** ask in `reply` and leave the code alone.

The branch may already do what a comment asks, because the maintainer can push to it too. Do only what is still missing. Where a comment and the issue disagree, the comment wins.

Answer every comment in `reply`, in one text. In the form, `title`, `choices`, `how_to_try` and `missing` replace what the pull request says now. Under `decisions` put only new ones: the runner keeps the open ones, with their numbers. The review findings listed in the pull request also stay as they are, unless a comment asks for one to be fixed.

<comments>
{{COMMENTS}}
</comments>

<pull_request number="{{PR}}">
{{PR_TEXT}}
</pull_request>

<issue number="{{N}}">
{{ISSUE}}
</issue>
