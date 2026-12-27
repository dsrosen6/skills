Pull request {{PR}}, built for issue {{N}}, conflicts with `{{BASE}}`. You are on its branch, and the runner has started merging `{{BASE}}` into it. These files have conflicts:

{{FILES}}

Finish the merge so that what each side meant still holds. `git log --merge -p` shows the commits behind the conflicts. Look beyond the marked lines too: code that merged cleanly can still be wrong now, such as a call to something the other side renamed. Change only what the merge needs, then commit it as a merge.

When the two sides want different things and you would have to pick one, use `question`.

In the form, `title`, `choices`, `how_to_try` and `missing` replace what the pull request says now. Under `decisions` put only new ones: the runner keeps the open ones, with their numbers. Leave the review findings listed in the pull request as they are.

<pull_request number="{{PR}}">
{{PR_TEXT}}
</pull_request>

<issue number="{{N}}">
{{ISSUE}}
</issue>
