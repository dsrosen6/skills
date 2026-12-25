# Sessions can't reach what they must not do

A job's sessions and checks run as a separate user in a root-owned systemd system unit, with no GitHub credential and no network except a proxy to listed hosts. The runner, outside that unit, makes every change on GitHub. Checking the commands a session types doesn't hold a hard limit, because a script gets past it, and a GitHub credential that can push a branch can also push the base branch and merge unless branch rules stop it.

## Considered options

- **Deny rules and hooks, as in `cook`.** No root needed, but they stop only the usual form of a command.
- **A session that pushes its own branch, held by branch rules.** Private repos on GitHub Free don't have them.
- **A hardened user unit with Claude Code's sandbox.** Less root, but it runs as the maintainer, and the sandbox covers only shell commands.
- **systemd's address filter in place of the proxy.** Blocking loopback would also break tests that start a local server.

## Consequences

- Setup needs root once, and again when an update changes the unit.
- A session can only ask for a push, a pull request, a comment or a label. The runner needs a way to receive those requests and refuse what a job doesn't list.
- Tools installed in a home folder are out of a job's reach.
- Each internet host a repo's build needs has to be granted by name.
