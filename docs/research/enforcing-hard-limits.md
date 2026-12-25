# What can enforce a hard limit

Research for [issue #3](https://github.com/dsrosen6/skills/issues/3), read and tested on 2026-12-25.

The question: which mechanisms can stop an unattended Claude Code session from taking an action, and how strong is each? The seven limits tested against are pushing to the base branch, force-pushing, merging, approving, restarting a service, rebooting the machine, and editing the job's own limits, schedule or instructions.

**Versions:** Claude Code 2.1.358, systemd 259, git 2.53, gh 2.108, on Ubuntu 26.04. "Observed" marks something run for this note, in throwaway git repos with local bare remotes and in transient `systemd-run --user` units running harmless commands. Everything else comes from the linked documentation. Nothing was tested against GitHub, no Claude session was started, and no service or machine was restarted.

## What this means for the design

1. **A check on command text is not a hard limit.** Deny rules, hooks and the classifier judge what Claude asks to run, not what the resulting process does. A script that pushes gets past all three.
2. **A push credential can't be scoped to a branch.** On GitHub, `Contents: write` covers pushing any branch, force-pushing and merging. Without branch rules on the server, a session that can push its own branch can push the base.
3. **A private repo on GitHub Free has no branch rules.** There, push, force-push and merge are only enforceable by keeping write credentials out of the session's reach, so something outside the session has to push.
4. **systemd directives apply to a whole unit.** A runner that holds a credential or may write the job's files can't share a unit's restrictions with a session that may not. They need separate units, or a second sandbox around the session.
5. **A user unit is contained only if it can't reach the user manager.** With the bus reachable, a session behind read-only paths can start a second unit that has none.
6. **Everything the runner executes from the repo is the session's code**: checks, hooks, git config, `.claude/settings.json`. Run outside the session's limits, it carries the session past them.
7. **Address filtering had no effect in a user unit.** The only thing there that cut off a local endpoint cut off the Claude API too, so an endpoint that reboots the machine stays reachable from a hardened user unit. Claude Code's sandbox closes it for shell commands only.
8. **Approving can't be separated from opening a pull request.** Both need `Pull requests: write`. GitHub refuses only the approval of one's own pull request.
9. **Several mechanisms fail open by default**: a hook that errors or times out, and a sandbox that can't start. Each has a setting that makes it fail closed.

## Mechanisms against the limits

- **Yes**: the process can't do it, however the command is written, given the conditions in the section below.
- **Usual form**: stops the ordinary command, not a script, another program or another spelling.
- **Judged**: a model decides, case by case.
- **No**: no effect.

| Mechanism | Push to base | Force-push | Merge | Approve | Restart a service | Reboot | Edit own limits, schedule, instructions |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Auto mode's classifier | No: allowed by default | Judged | Judged | Judged, own pull requests | Judged | Judged | Judged |
| `dontAsk` with an allowlist | Usual form | Usual form | Usual form | Usual form | Usual form | Usual form | File tools: yes. Shell: usual form |
| Deny rules | Usual form | Usual form | Usual form | Usual form | Usual form | Usual form | File tools: yes. Shell: usual form |
| `PreToolUse` hook | Usual form | Usual form | Usual form | Usual form | Usual form | Usual form | As its matcher and pattern |
| Claude Code's sandbox, strict, no git host allowed | Shell: yes | Shell: yes | Shell: yes | Shell: yes | Shell: yes | Shell: yes | Shell: yes, outside the working directory. File tools: no |
| Client-side git hooks | Usual form | Usual form | No | No | No | No | No |
| Token without `Contents: write` | Yes | Yes | Yes | Only without `Pull requests: write` | No | No | No |
| GitHub rulesets or branch protection (plan-bound) | Yes | Yes | Yes, with a required approval | No | No | No | No |
| Separate OS user | Only by holding no credential | Same | Same | Same | Yes, barring a grant | Yes, barring a grant or an endpoint | Yes, by file ownership |
| Hardened user unit | Only by hiding credentials | Same | Same | Same | Yes, with the manager's sockets hidden | Yes, except through an endpoint | Yes, with the manager's sockets hidden |
| System unit with `User=` | As a separate user | Same | Same | Same | Yes | Yes, including a local endpoint | Yes |

Managed settings are not a row: they hold no limit of their own, but keep the rules, hooks and sandbox above from being edited.

## Inside Claude Code

### Permission modes

- **Auto mode** lets a classifier review actions. [By default it allows pushing to any branch of the working repo, including the default branch](https://code.claude.com/docs/en/permission-modes). Observed: `claude auto-mode defaults` prints the rule "Pushing to any branch of the session's repo is ordinary — the default branch included".
- It blocks force-pushes to shared branches, merging a pull request nobody approved, and approving Claude's own, but these are `soft_deny` rules that [explicit user intent can clear](https://code.claude.com/docs/en/auto-mode-config). The printed rule treats `--force-with-lease` as the accepted form.
- `autoMode.hard_deny` can add prose rules that intent can't clear. A model still applies them, and the documentation says auto mode ["does not guarantee safety"](https://code.claude.com/docs/en/permission-modes).
- **`dontAsk`** denies whatever would prompt, so [only allowed tools and read-only commands run](https://code.claude.com/docs/en/permission-modes). That is default-deny, stronger than a list of refusals. But an allowed `make test` runs whatever the repo's Makefile says.
- **`bypassPermissions`** skips prompts. Deny rules still apply. The documentation wants it only in a container or VM.
- `--permission-prompts none` (2.1.259 or later) [denies anything that would wait for an answer](https://code.claude.com/docs/en/headless).

### Allow and deny rules

- Deny rules win over allow rules from [any settings level](https://code.claude.com/docs/en/permissions), and hold in every permission mode.
- They match the command as written. The documentation [says so](https://code.claude.com/docs/en/permissions): `Bash(git push *)` doesn't stop `git -C . push origin main`, and `Bash(curl *)` doesn't stop `/usr/bin/curl` or `sh -c 'curl …'`. It calls this not "a security boundary around the program".
- `Edit(path)` and `Read(path)` rules bind Claude's file tools and the shell file commands Claude Code recognizes. A script that opens the file itself isn't covered.
- **Mods:** where no managed settings are deployed and the session doesn't use a Team or Enterprise login, an installed [mod](https://code.claude.com/docs/en/permissions) can approve some calls a deny rule refuses, and calls a hook blocked.

### `PreToolUse` hooks

A hook sees the full command text and can apply any logic to it, so it catches more spellings than a rule. It still can't see what a script will do.

Observed, feeding commands to `plugins/cook/bin/guard` with the pattern `plugins/cook/bin/cook` builds, without running them:

| Refused | Let through |
| --- | --- |
| `git push origin main`, `/usr/bin/git push …`, `git -C . push …`, `sh -c 'git push …'` | `git "push" …`, `git -C "/a b" push …`, `g=git; $g push …`, `git send-pack …`, an alias |
| `gh pr merge 1`, `gh pr review 1 --approve` | `gh -R o/r pr merge 1`, `gh pr -R o/r merge 1` |
| `gh api -X PUT …/merge` | `curl -X PUT https://api.github.com/…/merge` |
| `grep -rn "git push" docs` (harmless) | `./scripts/release.sh`, `make release`, `python3 -c "…"` |

`systemctl restart` and a `curl` to a local endpoint also pass, unless a repo's `GUARD` names them.

**Failure:** only exit code 2 blocks. [Any other failure, or a timeout, lets the call go ahead](https://code.claude.com/docs/en/hooks) unless the hook sets `"onFailure": "block"` (2.1.295 or later). `cook` doesn't set it. Observed for the guard: a missing pattern file exits 1, bad JSON 5, a missing `jq` 127, and an empty or invalid pattern exits 0. The last two would pass even with `onFailure`.

**Coverage:** a `Bash` matcher also covers the Monitor tool from 2.1.314. Hooks don't see [commands injected while a skill loads](https://code.claude.com/docs/en/hooks), which need a `PreSkillShellCommand` hook.

**Location:** `cook` keeps the guard, its pattern and its settings in the run directory, which it also passes as `--add-dir`. That makes them files the session may edit, and the pattern is read again on every call. Claude Code treats [the `--settings` file as a protected path](https://code.claude.com/docs/en/permission-modes), but not the script or pattern beside it.

### The sandbox

The Bash sandbox has the operating system limit shell commands and everything they start, so a script or a full path makes no difference.

- [Writes stay in the working directories and a temp folder; the network goes through a proxy with a host allowlist](https://code.claude.com/docs/en/sandbox-reference).
- On Linux a seccomp filter [blocks Unix sockets](https://code.claude.com/docs/en/settings-reference), which `systemctl` and Docker need, and each command gets [its own loopback](https://code.claude.com/docs/en/sandbox-troubleshooting), so it can't reach a local endpoint.

Defaults that undo it for an unattended run:

| Default | Setting that closes it |
| --- | --- |
| Off | `sandbox.enabled: true` |
| Runs commands unsandboxed if it can't start | `sandbox.failIfUnavailable: true` |
| Claude may ask to rerun a command outside it, and in auto mode the classifier decides | `sandbox.allowUnsandboxedCommands: false` |
| The permission mode decides on hosts not on the list | `sandbox.network.strictAllowlist: true` |

What remains, even when strict:

- **It doesn't cover file tools, WebFetch, MCP servers or hooks.** Those follow permission rules or run with the user's full access.
- **The documentation says it ["isn't a security boundary"](https://code.claude.com/docs/en/sandboxing)**, and that on its own it is ["not sufficient for fully unattended runs"](https://code.claude.com/docs/en/sandbox-environments).
- **An allowed host is allowed for everything.** With `github.com` or `api.github.com` listed, a sandboxed `curl` can push or merge with any credential it can read. `~/.ssh` is hidden by default (2.1.341 or later), but [the GitHub CLI's and Git's HTTPS credentials stay readable](https://code.claude.com/docs/en/sandbox-reference).

**Cost:** `bubblewrap` and `socat`, and on Ubuntu possibly [an AppArmor profile](https://code.claude.com/docs/en/sandbox-troubleshooting), which needs root. The separate [sandbox runtime](https://code.claude.com/docs/en/sandbox-environments) puts the whole Claude Code process, hooks and file tools included, inside the same kind of limits. It is a beta research preview.

### Settings the session can't edit

- **Managed settings**, `/etc/claude-code/managed-settings.json` on Linux, [outrank every other level, including `--settings`](https://code.claude.com/docs/en/managed-settings). Root owns the directory, so a session without root can't change them.
- They apply to **every** Claude Code session on the machine, the maintainer's own included. `allowManagedHooksOnly` also turns off everyone's other hooks.
- **`--settings`** outranks project and user files for one run, which fits a job better. It is only as safe as the file's permissions.
- **List settings merge.** A project file can add allow rules and hooks to a run. `claude -p` never shows the trust dialog, and [runs the repo's hooks, `env` block and `.mcp.json` servers in a folder never trusted](https://code.claude.com/docs/en/permissions). A job that checks out a branch an earlier session wrote therefore runs that branch's hooks. `--setting-sources user` skips project settings and `.mcp.json`.
- `permissions.blockWritesOutsideWorkingDirectories` (2.1.314 or later) makes the file tools refuse writes outside the working directories, and to settings files anywhere. It doesn't limit the shell.

## Git and GitHub

### Git hooks

A client-side `pre-push` hook is a reminder. `git push --no-verify` [skips it completely](https://git-scm.com/docs/git-push). Observed: `--no-verify`, `-c core.hooksPath=/dev/null` and `git send-pack` each reached the remote past a hook that always refuses. It also never sees an API call.

A server-side `pre-receive` hook does hold. Observed: it refused all three against a local bare remote while a job branch still went through. GitHub offers them [only on Enterprise Server](https://docs.github.com/en/enterprise-server@latest/admin/enforcing-policies/enforcing-policy-with-pre-receive-hooks/about-pre-receive-hooks).

**Worktrees share one `.git`.** Observed: from a linked worktree, setting `core.hooksPath` made a later `git push` in the main checkout run the planted hook. Setting `remote.origin.pushurl`, or `url.<other>.insteadOf` when the runner names the URL itself, sent the runner's push to a different repo. Fetching the commit into a separate bare clone and pushing from there avoided all of it. Claude Code's documentation gives [the same warning](https://code.claude.com/docs/en/sandbox-reference) about `.git` data written inside the sandbox.

### Token permissions

From GitHub's [table for fine-grained tokens](https://docs.github.com/en/rest/authentication/permissions-required-for-fine-grained-personal-access-tokens):

| Permission | Allows |
| --- | --- |
| `Contents: write` | updating any ref, `PUT …/pulls/{n}/merge`, `POST …/merges`, committing through the API |
| `Pull requests: write` | opening and editing pull requests, submitting reviews, including approvals |
| `Issues: write` | commenting and labelling, on pull requests too |
| `Administration: write` | changing or deleting rulesets and branch protection |

- A token with `Contents: read` can't push, force-push or merge, whatever runs it.
- A token with neither `Contents: write` nor `Pull requests: write` can't approve either, but then something else has to open the pull request.
- [Authors can't approve their own pull requests](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/reviewing-changes-in-pull-requests/approving-a-pull-request-with-required-reviews). If the job acts as the maintainer, that also stops the maintainer from approving the job's work.
- **A scoped token limits only itself.** An SSH key, an agent socket or a stored `gh` login within reach replaces it. `gh auth login` asks for at least [the classic `repo` scope](https://cli.github.com/manual/gh_auth_login), which is [full access to every repo the account can reach](https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/scopes-for-oauth-apps).
- **Deploy keys** with write access can push to any branch of one repo and [don't expire](https://docs.github.com/en/authentication/connecting-to-github-with-ssh/managing-deploy-keys). Read-only is the default.
- **GitHub App tokens** [last one hour and can be narrowed when created](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-an-installation-access-token-for-a-github-app). They give the job its own identity. The App's private key then has to stay out of reach.
- **A second account** doesn't help on a private repo owned by a personal account: [collaborators there always get write access](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/permission-levels-for-a-personal-account-repository), and fine-grained tokens [don't work for outside or repository collaborators](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens).
- **Workflows are a side door.** A pushed workflow file can [request its own `GITHUB_TOKEN` permissions](https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax#permissions). Adding one needs the separate `Workflows` permission, so leaving that out matters for any token that pushes.

### Branch protection and rulesets

GitHub checks these on the server, so the command, tool and script don't matter.

| | Public repo | Private repo |
| --- | --- | --- |
| GitHub Free (personal or organization) | [Rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets), [branch protection](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches), [auto-merge](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/managing-auto-merge-for-pull-requests-in-your-repository) | None of them |
| Pro, Team, Enterprise Cloud | All three | All three |
| Push rulesets (by file path) | No | Team and up |

- **Push to base:** "Require a pull request" stops direct pushes. **Force-push:** blocked by default in both.
- **Merge:** requiring a pull request alone doesn't stop a writer from merging one. Requiring an approval does, because the job can't approve its own.
- **Admins:** branch protection [doesn't apply to admins by default](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches); "Do not allow bypassing" changes that. A ruleset exempts only whoever is on its [bypass list](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/creating-rulesets-for-a-repository).
- **One maintainer:** a job using the maintainer's own login has whatever bypass the maintainer has, and can delete the rule if the login has admin rights. The rule binds only if the job has a different or narrower identity.
- **Auto-merge** [merges once required reviews and checks pass](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/automatically-merging-a-pull-request). With no required review or check there is nothing to wait for, so where branch rules are missing it isn't available as a safeguard.

## The operating system

### A separate OS user

- Ordinary file permissions protect the job's limits, units and instructions, and the maintainer's keys and logins. The session can't signal the maintainer's processes or reach their user manager.
- Restart and reboot go through polkit or `sudo`. The shipped policy [requires an administrator's password for reboot outside an active local session](https://raw.githubusercontent.com/systemd/systemd/v259/src/login/org.freedesktop.login1.policy).
- **Grants undo it:** a passwordless `sudo` rule, a polkit rule, or membership in the `docker` group, which [grants root-level privileges](https://docs.docker.com/engine/install/linux-postinstall/).
- It doesn't stop a request to a local endpoint, or a push with a credential the user has been given.
- **Cost:** root to create it, a clone it may write, its own toolchain and caches, and its own Claude credential, such as [`claude setup-token`](https://code.claude.com/docs/en/authentication).

### systemd user units

User units need no root, but they run as the same user as everything else that user owns. Most sandboxing directives work there because systemd [turns on `PrivateUsers=` for them](https://www.freedesktop.org/software/systemd/man/259/systemd.exec.html), which needs unprivileged user namespaces.

| Directive in a user unit | Observed |
| --- | --- |
| none | Can write every file the user can, talk to the user manager, and signal the user's processes |
| `ReadOnlyPaths=` | Writing, renaming over, unmounting and remounting from a nested namespace all failed, for a directory and for a single file. `sudo` stopped working too |
| `ReadOnlyPaths=`, user bus reachable | **Escaped:** `systemd-run --user` started a second unit that overwrote the protected file |
| plus `NoNewPrivileges=yes`, and `InaccessiblePaths=` on `$XDG_RUNTIME_DIR/systemd`, `$XDG_RUNTIME_DIR/bus`, `/run/dbus`, `/run/systemd/private` and the Docker socket | The escape failed. Neither manager, logind nor Docker could be reached |
| `RestrictAddressFamilies=AF_INET AF_INET6` | The escape failed, and TCP still worked. This also removes Unix sockets from every tool in the unit |
| `ProtectSystem=strict` with `ProtectHome=read-only` | Files read-only, but the user manager and a writable Docker socket still reachable |
| `NoNewPrivileges=yes` | `sudo` refused to run |
| `PrivatePIDs=yes` | Processes outside the unit couldn't be seen or signalled. Without it, `kill` on another of the user's processes worked |
| `IPAddressDeny=localhost` | **No effect**, and no error: a local HTTP server still answered |
| `PrivateNetwork=yes` | Blocks the local server, but also the Claude API |
| `User=` another account | Refused to start |
| `RestrictNamespaces=yes` | Stops `bubblewrap`, and so Claude Code's own sandbox. `bubblewrap` still worked with the read-only paths and hidden sockets above; the other rows weren't tried with it |

- The manual [says the same](https://www.freedesktop.org/software/systemd/man/259/systemd.exec.html) about sockets, that read-only paths "cannot be used to lock down access to IPC services", and about `NoNewPrivileges=`, that it has no effect on processes started through `systemd-run` or other services.
- **Credentials don't separate units of one user.** Observed: a plain unit read a dummy `SetCredential=` value and a dummy environment variable from a sibling unit. Hiding `$XDG_RUNTIME_DIR/credentials` and setting `PrivatePIDs=yes` stopped both.
- **Shipped polkit defaults can't be assumed.** Observed: with only remote sessions open, logind's read-only `CanReboot` query answered `yes` to a plain user unit. The same query is a safe way to check any machine.
- **Same-user services:** no permission is needed for `systemctl --user restart`, or to kill a service that runs as the same user.
- Claude Code itself must be able to write its state under `~/.claude`, so that directory can't be read-only as a whole.

### System units with `User=`

A system unit can run as another account and filter addresses with [`IPAddressDeny=`](https://www.freedesktop.org/software/systemd/man/259/systemd.resource-control.html), which covers the local endpoint. The unit files belong to root, so the session can't edit its schedule. **Cost:** root to install and to change.

## Not verified

- No live session was run, so the rules, hooks, classifier and sandbox settings are as documented. Only the guard script and `claude auto-mode defaults` were run.
- GitHub's behaviour comes from its documentation. In particular, not tested: opening a pull request with `Contents: read` and `Pull requests: write`, and whether a ruleset's "Restrict updates" also stops a merge by someone not on the bypass list.
- Whether `disableAllHooks` in a project file turns off hooks passed with `--settings`. The documentation says it stops "in most cases user and plugin hooks" and doesn't mention `--settings`.
- `IPAddressDeny=` in a system unit, and a separate OS user, both need root and were not tried.
- `RestrictNetworkInterfaces=` in a user unit was not tried.
- User units where Ubuntu's `kernel.apparmor_restrict_unprivileged_userns` is `1`. It was `0` here, and the namespace-based directives may behave differently.
- The list of sockets to hide is what was found on one machine. Another may have more, such as an SSH agent, a keyring or another container runtime.
