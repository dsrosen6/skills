# Headless Claude Code under systemd

What a `claude -p` session needs to run reliably from a systemd user unit, and how it fails. Answers [#2](https://github.com/dsrosen6/skills/issues/2).

Checked on 2026-12-25 against Claude Code 2.1.358 and systemd 259 (259.5, Ubuntu). Claude Code ships almost daily, so treat every version named here as a floor, and check again before relying on anything marked undocumented.

**Observed** marks what was seen on that machine: three small `claude -p` runs and a few `sleep` units, all started as transient units with `systemd-run --user`. Everything else is cited. The systemd man pages were read on that machine, and the links go to the same version. Reports in the Claude Code issue tracker are one person's evidence unless said otherwise.

## What this means for the design

- **Exit code 0 doesn't prove the job was done.** A denied tool call, a mistyped or missing skill, an abandoned subagent and a SIGINT can all end in 0. The runner has to read the `result` message and check the work itself. [Details](#telling-success-from-failure)
- **No `result` message is a normal outcome.** After SIGTERM there is none, so the runner has to treat its absence as a failure.
- **`Type=oneshot` has no time limit by default, and `RuntimeMaxSec=` does nothing for it.** Only `TimeoutStartSec=` or a limit inside the runner stops a hung session. [Details](#timeouts-and-signals)
- **A normal login ends 30 days after it was made, however much it is used.** `claude setup-token` lasts a year. [Details](#sign-in)
- **The year-long token can't read the structured usage report.** With a normal login, `claude -p "/usage"` gives usage before a run at no model cost. By default a setup token carries too narrow a scope for that report. [Details](#reading-the-usage-limit)
- **Usage during a run comes from `rate_limit_event`,** whose per-window figures are undocumented and have gone missing in some releases. The runner has to work without them.
- **A timer never overlaps its own service, but by default it queues one more run.** A job that overruns its slot starts again the moment it ends. Different units don't exclude each other at all. [Details](#missed-and-overlapping-runs)
- **The user manager's `PATH` isn't the login shell's.** It may lack `~/.local/bin`, where the native installer puts `claude`. [Details](#environment)
- **In a folder that was never trusted, a repo's hooks still run but its allow rules don't.** [Details](#workspace-trust-and-first-run)
- **`--bare` can't use a subscription, and is due to become the default for `-p`.** The runner depends on that default not changing under it. [Details](#sign-in)

## Sign-in

### How long each credential lasts

| Credential | Lifetime | Where it lives |
| --- | --- | --- |
| `claude auth login` or `/login` | [30 days from the login][ci-host]. The short-lived access token refreshes by itself, but [using Claude Code doesn't extend the login][auth-ends]. | `~/.claude/.credentials.json`, mode 0600, or under `$CLAUDE_CONFIG_DIR` ([source][auth-storage]) |
| `claude setup-token` | [One year][auth-token]. Needs a paid subscription and a browser once. | Nowhere. It is printed, and the caller passes it as `CLAUDE_CODE_OAUTH_TOKEN`. |
| `ANTHROPIC_API_KEY` | Until revoked. Billed as API usage, not to the subscription. | Wherever the caller keeps it |

The 30-day figure is stated in the docs for a long-lived CI host, not on the authentication page. The actual end date can be read, from 2.1.318 on:

- `claude auth status` prints JSON with `loginExpiresAt` ([source][cli]).
- `-p` JSON results carry `credential_expires_at` ([changelog][changelog], 2.1.318). **Observed** in both `stream-json` results.
- `-p` with text output warns on stderr when the end is [under 10 days away][auth-ends].

`claude auth status` [exits 0 when logged in and 1 when not][cli], but that isn't proof the credential works: [#95217][i95217] shows it reporting `loggedIn: true` for a deliberately invalid key (2.1.271).

An expired login or token fails the run with `authentication_failed` and text such as `Failed to authenticate: OAuth session expired and could not be refreshed` ([source][err-login]). Nothing renews either credential without a person and a browser.

Several processes sharing one stored login share a refresh lock. A run can fail with [`another Claude Code process is refreshing it`][err-refresh], which the docs call transient. A setup token isn't refreshed, so it should avoid this; that is an inference.

### Which credential wins

[In order][auth-precedence]:

1. Bedrock, Vertex or Foundry, when their variables are set
2. `ANTHROPIC_AUTH_TOKEN`
3. `ANTHROPIC_API_KEY`, which `-p` always uses when present, without asking
4. `apiKeyHelper`
5. `CLAUDE_CODE_OAUTH_TOKEN`
6. Anthropic profiles that are named, or that use federation
7. The stored login

So a stray `ANTHROPIC_API_KEY` in the user manager's environment silently moves a job from the subscription to API billing. When `CLAUDE_CODE_OAUTH_TOKEN` is set and expires, Claude Code [keeps sending it][err-revoked] and doesn't fall back to the stored login.

### `--bare`

`--bare` [never reads a claude.ai login or `CLAUDE_CODE_OAUTH_TOKEN`][bare], and skips hooks, installed plugins, skill discovery and `CLAUDE.md`. The docs say it "will become the default for `-p` in a future release", with no date. How to opt out isn't documented; [#118389][i118389] asks.

### Where to keep the token

- `Environment=` in a unit is the wrong place. systemd says environment variables [aren't suitable for secrets][man-exec]: a unit's are readable over D-Bus and are passed down the process tree.
- `EnvironmentFile=` keeps the value out of the unit. **Observed:** `systemctl --user show` printed an `Environment=` value, but only the path of an `EnvironmentFile=`. The process still has the value in its environment.
- `LoadCredential=` puts the secret in a file only the unit can read, under `$CREDENTIALS_DIRECTORY` ([source][man-exec]). Claude Code has no option to read a token from a file, so something has to export it first.
- Set `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB=1` to [strip credentials from the commands Claude runs][scrub]. It leaves `GH_TOKEN` and `GITHUB_TOKEN` in place, and on Linux it also puts Bash commands in their own PID namespace.
- A `claude -p` started from inside a session's Bash command or hook [doesn't inherit `CLAUDE_CODE_OAUTH_TOKEN`][scrub], even with the scrub off.

## Environment

- **`PATH`.** The user manager's `PATH` is [set by the distribution][man-exec], and services inherit it. **Observed** on Ubuntu: it held the system directories and no `~/.local/bin`. The unit needs an absolute path to `claude`, and a `PATH` that covers everything Claude's commands use (`gh`, `git`, the repo's toolchain). [`environment.d`][man-envd] sets it for every user service, `Environment=PATH=` for one.
- **Shell startup files.** Claude's Bash tool [sources `~/.zshrc` or `~/.bashrc`][tools-shell], but the docs only say it takes aliases, functions and shell options from them. Don't count on it for `PATH`.
- **Session variables.** Claude Code [marks its subprocesses][envvars] with variables such as `CLAUDECODE`. The user manager's environment had none of them (**observed**), so a timer's run starts clean. A runner started by hand from inside a session inherits them.
- **Standard input.** systemd services get `/dev/null` by default, so reads [end at once][man-exec]. Older versions hung without explicit stdin (fixed in [2.1.79][changelog]).
- **Lingering.** Without it the user manager, and so the timer, runs only while the user is logged in. [`loginctl enable-linger`][man-loginctl] starts it at boot and keeps it after logout. `loginctl show-user <user> -p Linger` reports the state.
- **Network at boot.** `network-online.target` is a [system unit][man-special], which a user unit can't order itself after. A catch-up run just after boot can start before the network is up. This wasn't tested.
- **Updates.** A native install [updates itself in the background][setup] by moving the `~/.local/bin/claude` symlink, so two runs of a job may use different versions. `DISABLE_AUTOUPDATER=1` stops it, and `system/init` reports `claude_code_version` (**observed**).
- **Memory.** **Observed:** 174 MB peak for two trivial sessions and 525 MB for `/usage`. Real sessions will use more.

## Workspace trust and first run

`-p` never shows the trust dialog. In a folder that was never trusted ([source][untrusted]):

| The repo supplies | What `-p` does |
| --- | --- |
| Hooks, the `env` block and helper commands in its settings | Uses them |
| Servers in `.mcp.json` | Connects them without asking |
| `deny` and `ask` rules | Applies them |
| `permissions.allow` rules and `additionalDirectories` | Ignores them, with a warning on stderr |
| Project-scope plugins | [Doesn't load them][plugin-trust] |

Trust is [keyed on the root of the main checkout][trust], also for a session in a worktree, so accepting it once covers a job's worktrees. The docs also allow setting `projects["<path>"].hasTrustDialogAccepted` in `~/.claude.json` [by hand][err-trust]. Rules passed with `--allowedTools` don't depend on trust.

Two more things fail quietly:

- Settings files that don't validate are "silently ignored" in `-p` (`claude --help`).
- With no permission mode set, `-p` starts in Manual mode since 2.1.302, and [denies whatever would prompt][modes-p]. Before that the default varied by version and provider. Passing `--permission-mode` avoids the question.

Whether a user who never ran `claude` interactively can run `-p` wasn't tested. The docs don't list finished onboarding as a requirement. [#95217][i95217] blamed it for a silent exit and then withdrew that; see [below](#known-silent-exits-and-hangs).

## Plugins and skills

- Without `--bare`, `-p` [loads what an interactive session would][bare]. **Observed:** plugins installed at user scope loaded in the transient units.
- User-invoked skills [work in `-p`][p-commands] when the prompt starts with `/skill-name`. For a plugin that is `/plugin:skill`. **Observed:** a plugin skill marked `disable-model-invocation: true` ran from the prompt.
- Only the [first skill in the prompt][skills-first] is loaded, and the rest of the line becomes its arguments. Claude can't start a skill marked `disable-model-invocation: true` by itself, so a job that needs two such skills needs two runs.
- **A skill that isn't there doesn't fail the run.** Outside an interactive terminal, an unknown `/name` is [sent to Claude as an ordinary message][err-unknown] with a note that the command didn't run. A missing plugin therefore looks like a session that did something else.
- `system/init` is where to catch that: it lists `plugins`, `skills` and `slash_commands`, and [`plugin_errors`][init-fields] when a plugin failed to load. **Observed:** the probe plugin and its skill were listed there before the first turn.
- Plugins that are enabled but not yet installed [install in the background][envvars] and may miss the first turn. `CLAUDE_CODE_SYNC_PLUGIN_INSTALL=1` waits for them. Since [2.1.335][changelog], plugins fetched during a first headless start may not load until a later one.
- Since [2.1.346][changelog], text and JSON runs exit 1 when a skill can't build its prompt, for example because its shell command failed. Before that they exited 0.

## Telling success from failure

### The result message

With `--output-format json`, or `stream-json --verbose`, a finished run ends in a message of type `result` ([fields][sdk-result], [how to read it][handle-result]):

| Field | Meaning |
| --- | --- |
| `subtype` | `success`, `error_max_turns`, `error_max_budget_usd`, `error_during_execution` or `error_max_structured_output_retries` |
| `is_error` | `true` when the turn ended in an error. **A failed sign-in or a rate limit gives `subtype: "success"` with `is_error: true`.** |
| `api_error_status` | HTTP status of the API error that ended the run |
| `stop_reason` | `refusal` when the model declined |
| `permission_denials` | Tool calls that were refused |
| `terminal_reason` | Why the loop ended, such as `completed` |
| `total_cost_usd` | An estimate made locally, not a bill |

In `stream-json`, find it by `type`, not by position: other messages can follow it, and background work can lead to [more than one result][stream]. With `json` or text output, one late `rate_limit_event` can replace the result, so that a good run exits 1 with `No messages returned from query` ([#103253][i103253], open, 2.1.302). `stream-json` isn't affected.

### Exit codes

There is no table of exit codes. The docs promise only [0 on success and non-zero when the run fails][headless-basic].

| Situation | Exit code | Source |
| --- | --- | --- |
| Finished | 0 | **Observed** |
| Limit on turns or budget reached, or an API error | Non-zero | [Docs][handle-result] |
| SIGTERM | 143 | [Docs][sigterm], **observed** |
| SIGINT | 0, although the result says `is_error: true` | [#119757][i119757], open, 2.1.355 |
| `~/.claude.json` can't be parsed | 1 | [Docs][err-config] |
| Tool calls denied, but the session carried on | Follows the rest of the run; denials alone aren't documented as a failure | [Docs][p-prompts] |
| A subagent abandoned at the 10-minute wait limit | 0, with `Background tasks still running` on stderr | [Docs][bg-exit] |

`--max-turns` works in `-p` and is [documented][cli], but `claude --help` doesn't list it in 2.1.358. `--max-budget-usd` can be overshot, because it's [checked against a local estimate][cli].

### Known silent exits and hangs

None of these was reproduced. "Closed" here means closed for inactivity, not fixed.

| Report | What happened | Where it stands |
| --- | --- | --- |
| [#95217][i95217] | Under a systemd service account, exit 0 in half a second with no output and no API call | Seen on 2.1.152 and 2.1.271. Cause never found. [2.1.314][changelog] fixed "`claude -p` exiting with code 0 and no output when startup failed", which fits but isn't linked to it. Closed. |
| [#85040][i85040] | The session starts without its prompt, replies "what would you like help with?" and exits 0. 8 times in 10 days. | Seen on 2.1.215, macOS. No matching fix found in the changelog. Closed. |
| [#79610][i79610] | Hangs with dead connections, no output and no retry. One process ignored SIGTERM. | Seen on 2.1.215 and 2.1.216, macOS. Later versions add [stall timers](#timers-inside-claude-code), and [2.1.288][changelog] fixes ignored SIGTERMs. No fix names the report. Closed. |
| [#90800][i90800] | Every command except `--version` spins at full CPU with no output | Linux, 2.1.232 to 2.1.251, with a later report from a container. Open, with no known fix. |
| [#103820][i103820] | At the weekly limit, exit 1 with no `rate_limit_event`, no message and no result | Seen on 2.1.303 and 2.1.304, with a similar report on 2.1.310. Open. |

Taken together: a run can fail with exit 0 and an answer that looks like prose, and a hang can happen before anything is written, even a log. Only an outside time limit catches the second.

## Timeouts and signals

### In systemd

- For `Type=oneshot` the start timeout is [off by default][man-service], and the whole run counts as starting. `RuntimeMaxSec=` [has no effect][man-service] on it. `TimeoutStartSec=` is the setting that works.
- At the limit systemd sends SIGTERM, then [SIGCONT right after it][man-kill], and SIGKILL once `TimeoutStopSec=` has passed (90 seconds by default on the machine tested).
- `KillMode=control-group`, the default, [signals every process in the unit's cgroup][man-kill] at once: the runner, Claude and anything Claude started. With `mixed`, only the main process gets SIGTERM, and the rest get the final SIGKILL.
- A oneshot unit that ends on a SIGTERM counts as failed. `SuccessExitStatus=` [doesn't include the usual signals][man-service] for this type.
- `ExecStopPost=` runs [even when the start timed out][man-service], with the outcome in [`$SERVICE_RESULT`][man-exec] (`timeout`, `exit-code` and so on). `OnFailure=` units get the same as `$MONITOR_SERVICE_RESULT`.

### In Claude Code

On SIGTERM, Claude Code [kills the running command's process tree, runs `SessionEnd` hooks and exits 143][sigterm]. It records no result for the turn. `SessionEnd` hooks share [1.5 seconds][hooks-end] unless a hook's own timeout or `CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS` raises that.

**Observed,** with `TimeoutStartSec=30` and Claude in the middle of a Bash command:

- the unit failed with result `timeout`, and Claude exited 143, 0.24 seconds after the limit
- the `SessionEnd` hook ran, and the command left no process behind
- the `stream-json` output held the killed command's tool result, but **no `result` message**

Versions matter here. Before [2.1.212][changelog], SIGTERM could orphan the running command's processes. Before [2.1.288][changelog], `-p` occasionally ignored SIGTERM when a supervisor sent SIGCONT with it, which is exactly what systemd does.

SIGINT [ends the turn][sigterm] and does produce a result, but exits 0 ([#119757][i119757]).

### Timers inside Claude Code

- Stalled API connections [abort after 3 to 5 minutes][watchdogs], and are usually retried. The first-byte deadline dates from [2.1.242][err-noresponse].
- API errors are [retried up to 10 times][retries], shown as `system/api_retry` events.
- Bash commands get [2 minutes by default and 10 at most][envvars] in the foreground.
- After the last turn, `-p` [waits up to 10 minutes][bg-exit] for background work, and longer for a background command of the main conversation. `CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS` changes the limit.

None of these limits the whole run.

## Missed and overlapping runs

- **Missed.** `Persistent=true` [starts the service once][man-timer] when the timer is activated, if at least one run was missed while it was inactive. It applies only to `OnCalendar=`. Five missed runs give one.
- **Overlap within a unit.** If the service is still running when its timer elapses, it is [left running][man-timer], with no second instance.
- **What follows an overrun.** By default the timer then [starts the service again as soon as it finishes][man-timer]. `DeferReactivation=true` waits for the next slot instead. It needs [systemd 257][man-timer].

  **Observed** with a 13-second service on a 10-second timer: by default each run started about 20 milliseconds after the last one ended. With `DeferReactivation=true` each waited for the next 10-second mark.
- **Overlap between units.** systemd doesn't stop two services from running together. `flock -n` fails at once when a lock is held, and [`-E` picks its exit code][man-flock].
- **Skipping without failing.** An `ExecCondition=` that exits 1 to 254 [skips the run without marking the unit failed][man-service]. For the main command, `SuccessExitStatus=` adds a code that counts as success.
- **Accuracy.** A timer may fire up to [a minute late][man-timer] (`AccuracySec=`). `RandomizedDelaySec=` spreads jobs on the same schedule.

## Reading the usage limit

A subscription has a rolling session window of five hours and weekly windows. The session and weekly limits are [shared by all models][err-limit] and by everything else the account does.

### Before a run

`claude -p "/usage" --output-format stream-json --verbose` answers without calling a model. The report is in [`usage_report`][usage-report] on the `assistant` message:

```json
{
  "rate_limits": {
    "limits": [
      { "kind": "session", "group": "session", "percent": 10, "resets_at": "2026-01-01T00:00:00+00:00", "severity": "normal", "is_active": false },
      { "kind": "weekly_all", "group": "weekly", "percent": 20, "resets_at": "2026-01-05T00:00:00+00:00", "severity": "normal", "is_active": true }
    ]
  }
}
```

(Made-up figures.) **Observed** with a stored login: exit 0, `num_turns: 0`, `total_cost_usd: 0`, 2.8 seconds.

Its limits:

- The docs call the type [experimental][usage-type]. It arrived with [Agent SDK 0.3.273][usage-report].
- **A setup token doesn't qualify by default,** because it carries only the `user:inference` scope ([source][usage-report]). The text of the answer still arrives. [2.1.323][changelog] says `/usage` keeps the session and weekly bars for such tokens, so the text may hold the figures; this wasn't tested.
- The usage endpoint has its own rate limit. When it refuses, `/usage` may show figures [up to 60 minutes old][costs].
- The text also names the skills, plugins and files behind recent usage, from every project on the machine. It doesn't belong in a public log.

The [status line's `rate_limits`][statusline] carry the same percentages, but reach a status line script only after the session's first response.

### During a run

With `stream-json`, a `rate_limit_event` line reports the limit. The docs disagree on when: ["when the session encounters a rate limit"][sdk-rate] for TypeScript, ["when rate limit status changes"][sdk-rate-py] for Python. **Observed:** one event in each of the two runs that called a model, soon after the first reply, with status `allowed`.

- Documented: `status` (`allowed`, `allowed_warning` or `rejected`), `resetsAt`, and `utilization`, which is a fraction from 0 to 1.
- **Observed but undocumented:** `rateLimitType`, and `unifiedWindows`, which holds `utilization`, `resetsAt` and `status` for `five_hour` and `seven_day`. The documented top-level `utilization` was absent.
- The five-hour window has been missing from these events ([#113447][i113447] on 2.1.334, [#115892][i115892] on 2.1.335, both open). It was present here on 2.1.358.
- [#103253][i103253] shows later events in the same run when a figure moved by a point, so a long run may get updates. The docs don't promise it.
- Whether a setup token gets the same event wasn't tested.

### At the limit

The run ends with `You've hit your session limit` or the weekly equivalent, and [requests are blocked until the reset time][err-limit]. `is_error` is `true`, apart from the case in [#103820][i103820].

`CLAUDE_CODE_RETRY_WATCHDOG=1` makes the session [wait for the reset instead][retry-tune], and `CLAUDE_CODE_RETRY_WATCHDOG_MAX_USAGE_LIMIT_WAIT_MS` (2.1.301) caps that wait. Without a cap it can outlast the unit's time limit. It is reported not to wait on some subscriptions without usage credits ([#104690][i104690], open, 2.1.309).

## Tied to a version

| Version | What changed |
| --- | --- |
| Claude Code 2.1.212 | SIGTERM no longer orphans the running command's processes |
| 2.1.242 | Requests with no response are dropped sooner than the 10-minute timeout |
| 2.1.259 | `--permission-prompts none` |
| 2.1.288 | SIGTERM followed by SIGCONT is no longer sometimes ignored |
| 2.1.302 | `-p` starts in Manual mode when none is set |
| 2.1.314 | A failed startup exits 1 with an error, not 0 with nothing |
| 2.1.318 | Login end date in `claude auth status` and in results |
| 2.1.346 | A skill that can't build its prompt exits 1 |
| systemd 257 | `DeferReactivation=` |

The Claude Code rows come from the [changelog][changelog], except 2.1.242 ([source][err-noresponse]) and 2.1.259 ([source][p-prompts]). The systemd row is from [systemd.timer(5)][man-timer].

## Not verified

- Any behaviour with a setup token: the runs here used a stored login.
- A run that reaches its usage limit, or whose credential has expired.
- A Unix user that has never run `claude` interactively.
- A boot-time catch-up run before the network is up.
- When `--bare` becomes the default for `-p`, and how to opt out.
- Whether the closed reports above are fixed in 2.1.358.

An [earlier write-up of the same question][lead] for Claude Code 2.1.337 and systemd 255 was used as a lead. Its claims repeated here were checked against the sources above.

[auth-ends]: https://code.claude.com/docs/en/authentication#check-when-a-stored-login-ends
[auth-precedence]: https://code.claude.com/docs/en/authentication#authentication-precedence
[auth-storage]: https://code.claude.com/docs/en/authentication#credential-management
[auth-token]: https://code.claude.com/docs/en/authentication#generate-a-long-lived-token
[bare]: https://code.claude.com/docs/en/headless#start-faster-with-bare-mode
[bg-exit]: https://code.claude.com/docs/en/headless#background-tasks-at-exit
[changelog]: https://code.claude.com/docs/en/changelog
[ci-host]: https://code.claude.com/docs/en/self-hosted-environments-testing#long-lived-ci-host
[cli]: https://code.claude.com/docs/en/cli-reference
[costs]: https://code.claude.com/docs/en/costs
[envvars]: https://code.claude.com/docs/en/env-vars
[err-config]: https://code.claude.com/docs/en/errors#configuration-error-in-claude-json
[err-limit]: https://code.claude.com/docs/en/errors#youve-hit-your-session-limit
[err-login]: https://code.claude.com/docs/en/errors#login-expired
[err-noresponse]: https://code.claude.com/docs/en/errors#no-response-from-api
[err-refresh]: https://code.claude.com/docs/en/errors#could-not-refresh-your-login-because-another-claude-code-process-is-refreshing-it
[err-revoked]: https://code.claude.com/docs/en/errors#oauth-token-revoked-or-expired
[err-trust]: https://code.claude.com/docs/en/errors#workspace-has-not-been-trusted
[err-unknown]: https://code.claude.com/docs/en/errors#unknown-command
[handle-result]: https://code.claude.com/docs/en/agent-sdk/agent-loop#handle-the-result
[headless-basic]: https://code.claude.com/docs/en/headless#basic-usage
[hooks-end]: https://code.claude.com/docs/en/hooks#sessionend
[init-fields]: https://code.claude.com/docs/en/headless#read-session-metadata
[modes-p]: https://code.claude.com/docs/en/permission-modes#which-mode-a-non-interactive-run-starts-in
[p-commands]: https://code.claude.com/docs/en/headless#create-a-commit
[p-prompts]: https://code.claude.com/docs/en/headless#turn-off-permission-prompts-in-unattended-runs
[plugin-trust]: https://code.claude.com/docs/en/plugins/loading
[retries]: https://code.claude.com/docs/en/errors#automatic-retries
[retry-tune]: https://code.claude.com/docs/en/errors#tune-retry-behavior
[scrub]: https://code.claude.com/docs/en/env-vars#what-the-subprocess-environment-scrub-removes
[sdk-rate]: https://code.claude.com/docs/en/agent-sdk/typescript#sdkratelimitevent
[sdk-rate-py]: https://code.claude.com/docs/en/agent-sdk/python#ratelimitevent
[sdk-result]: https://code.claude.com/docs/en/agent-sdk/typescript#sdkresultmessage
[setup]: https://code.claude.com/docs/en/setup#auto-updates
[sigterm]: https://code.claude.com/docs/en/headless#stop-a-run-with-sigterm
[skills-first]: https://code.claude.com/docs/en/skills
[statusline]: https://code.claude.com/docs/en/statusline#rate-limit-usage
[stream]: https://code.claude.com/docs/en/headless#stream-responses
[tools-shell]: https://code.claude.com/docs/en/tools-reference
[trust]: https://code.claude.com/docs/en/permissions#project-allow-rules-and-workspace-trust
[untrusted]: https://code.claude.com/docs/en/permissions#what-runs-before-you-trust-a-folder
[usage-report]: https://code.claude.com/docs/en/agent-sdk/typescript#sdkassistantmessage
[usage-type]: https://code.claude.com/docs/en/agent-sdk/typescript#sdkusagereport
[watchdogs]: https://code.claude.com/docs/en/network-config#streaming-idle-watchdogs
[man-envd]: https://www.freedesktop.org/software/systemd/man/259/environment.d.html
[man-exec]: https://www.freedesktop.org/software/systemd/man/259/systemd.exec.html
[man-flock]: https://man7.org/linux/man-pages/man1/flock.1.html
[man-kill]: https://www.freedesktop.org/software/systemd/man/259/systemd.kill.html
[man-loginctl]: https://www.freedesktop.org/software/systemd/man/259/loginctl.html
[man-service]: https://www.freedesktop.org/software/systemd/man/259/systemd.service.html
[man-special]: https://www.freedesktop.org/software/systemd/man/259/systemd.special.html
[man-timer]: https://www.freedesktop.org/software/systemd/man/259/systemd.timer.html
[i79610]: https://github.com/anthropics/claude-code/issues/79610
[i85040]: https://github.com/anthropics/claude-code/issues/85040
[i90800]: https://github.com/anthropics/claude-code/issues/90800
[i95217]: https://github.com/anthropics/claude-code/issues/95217
[i103253]: https://github.com/anthropics/claude-code/issues/103253
[i103820]: https://github.com/anthropics/claude-code/issues/103820
[i104690]: https://github.com/anthropics/claude-code/issues/104690
[i113447]: https://github.com/anthropics/claude-code/issues/113447
[i115892]: https://github.com/anthropics/claude-code/issues/115892
[i118389]: https://github.com/anthropics/claude-code/issues/118389
[i119757]: https://github.com/anthropics/claude-code/issues/119757
[lead]: https://github.com/slangben/url-explainer/blob/research/headless-claude-runner/docs/research/headless-claude-runner.md
