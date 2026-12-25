# Where a systemd unit can find plugin code

Research for [issue #6](https://github.com/dsrosen6/skills/issues/6), 2026-12-25. Claude Code 2.1.358, systemd 259, Linux.

Each claim links its source. **Observed** marks what was seen in a throwaway config directory; [How this was tested](#how-this-was-tested) describes the setup.

## What this means for the design

Facts and constraints only. The choices belong to other tickets.

- **No documented path under `~/.claude/plugins/` is both fixed and safe to put in a unit.** The installed copy's path contains its version, and each update makes a new one.
- **In this marketplace, every commit is a new version of every plugin**, even a commit that only touches docs or another plugin. A unit that names a versioned path is out of date after the next update.
- **An out-of-date path fails late.** The old copy keeps running old code for at least 14 days. Then it is deleted, and the unit fails to start.
- **Cleanup can't see a unit.** It spares versions that a Claude session is using. A runner started by systemd isn't one, and its folder can be deleted while it runs.
- **A scheduled `claude -p` session can update the plugin while it runs, and can delete old versions.** The update happens only with auto-update turned on, which is off by default for this marketplace. The docs describe it for interactive sessions only, but headless ones did it too.
- **Disabling the plugin doesn't stop a unit.** Neither does uninstalling it, until the cleanup. None of the [documented hook events](https://code.claude.com/docs/en/hooks) fires on uninstall, so the plugin can't remove its own units then.
- **`CLAUDE_PLUGIN_ROOT`, `CLAUDE_PLUGIN_DATA` and the plugin's `bin/` on `PATH` don't exist in a unit.**
- **The data directory has a fixed path but is deleted on uninstall**, so a runner kept there disappears at once, with no 14-day delay.
- **Two things can be relied on from a unit:** a file that setup writes outside `~/.claude/plugins/`, and `claude plugin list --json`, which gives the current install path.

## Where installed plugins live

| Path under `~/.claude/plugins/` | Holds | Fixed path? |
| :- | :- | :- |
| `cache/<marketplace>/<plugin>/<version>/` | The installed copy, and older ones awaiting cleanup | No |
| `data/<plugin>-<marketplace>/` | The plugin's persistent data | Yes, until uninstall |
| `marketplaces/<marketplace>/` | A clone of the whole marketplace repo | Yes, but see below |
| `installed_plugins.json` | The version and `installPath` of each install | Yes, but its format isn't documented as an interface |

Source: [Find plugins on disk](https://code.claude.com/docs/en/plugins/loading#find-plugins-on-disk). The root moves with [`CLAUDE_CONFIG_DIR` or `CLAUDE_CODE_PLUGIN_CACHE_DIR`](https://code.claude.com/docs/en/env-vars#variables).

**The marketplace clone is not the installed plugin.** Observed: `claude plugin marketplace update` replaced the clone with the newest commit while the installed plugin stayed on the old one. A unit pointed there would run code nobody had installed yet. The command reported "Replacing the existing marketplace clone", so the folder is swapped, not edited in place. Removing the marketplace deleted it.

**A marketplace added from a local folder is different.** Its plugins [load in place](https://code.claude.com/docs/en/plugins/loading#in-place-and-copied-plugins) from that folder. Observed: `installed_plugins.json` still gave a `cache/` path, while the session ran the file in the source folder. The docs carve out the same exception for [`installPath`](https://code.claude.com/docs/en/plugins/cli-reference#plugin-list).

### Versions when no version number is set

A version comes from `plugin.json`, then from the marketplace entry. With neither, a plugin at a relative path in a Git-hosted marketplace gets a commit SHA, shortened to 12 characters ([How Claude Code computes the version](https://code.claude.com/docs/en/plugins/loading#how-claude-code-computes-the-version)). This repo's [`marketplace.json`](https://github.com/dsrosen6/skills/blob/main/.claude-plugin/marketplace.json) and plugin manifests set no version.

The docs call it "the commit SHA of the installed directory", which could mean the last commit that touched the plugin. It is the marketplace repo's current commit:

- Observed: a commit that added only a top-level README moved a plugin from `d4df2e11ea19` to `f15dc11d0938`, with identical code.
- Observed in a real install of this marketplace: `ask` moved to `0bd1114dedb1`, a commit that changed only `plugins/cook/`.

Setting `version` holds the path still until the number changes, and also [holds back every update until then](https://code.claude.com/docs/en/plugins/loading#how-claude-code-computes-the-version). The path still changes at each release.

## What happens to the path

| Event | The versioned path a unit was given | Data directory |
| :- | :- | :- |
| Update | Stays, marked `.orphaned_at`; deleted once the mark is 14 days old | Kept |
| Disable | Stays and still runs; not marked | Kept (not tested) |
| Uninstall | Stays, marked; deleted as above | Deleted, unless `--keep-data` |
| Marketplace removed | Its plugins are uninstalled; the versioned folder was still there afterwards | Deleted where possible |

Sources: [Cleanup of previous versions](https://code.claude.com/docs/en/plugins/loading#cleanup-of-previous-versions), [What an uninstall deletes and keeps](https://code.claude.com/docs/en/plugins/cli-reference#what-an-uninstall-deletes-and-keeps), [plugin marketplace remove](https://code.claude.com/docs/en/plugins/cli-reference#plugin-marketplace-remove). The states of the versioned folder were also observed, as was the data directory's deletion on uninstall.

### When old versions are deleted

- The docs say a background cleanup removes a version once its mark is [at least 14 days old](https://code.claude.com/docs/en/plugins/loading#cleanup-of-previous-versions). Observed: folders marked 15 days ago went and folders marked 13 days ago stayed. The age is the marker file's modification time, not the timestamp inside it.
- **A headless session runs the cleanup.** Observed with `claude -p`. A very short session sometimes left some of the folders for the next one. `claude plugin list` deleted nothing, and neither did one `--bare` session.
- The cleanup [skips versions a session on the same machine is using](https://code.claude.com/docs/en/plugins/loading#cleanup-of-previous-versions). Observed: a script running from a 15-day-old version, with no Claude session attached, kept running while its folder was deleted. Any file it opened later would be missing. `cook` already [reads its prompts at the start](https://github.com/dsrosen6/skills/blob/main/plugins/cook/bin/cook) for this reason.
- The cleanup [runs only while at least one plugin is installed](https://code.claude.com/docs/en/plugins/loading#cleanup-of-previous-versions). After the last uninstall, old folders stay. Observed.
- A version folder with no install record gets marked too. Observed. Copying a runner into `cache/` by hand doesn't keep it.

This area changes between releases. Cleanup deleted versions still in use before [2.1.136](https://code.claude.com/docs/en/changelog), and the active version when install metadata was missing before 2.1.142. Before 2.1.247, a second install of a plugin without a version could delete and recreate its live folder.

### If the installed version's folder is missing

Observed: with the folder deleted by hand, the next `claude -p` session ran without the plugin and restored the folder in the background, so the session after it was normal. It restored the installed commit, not the newest one, which has been the behaviour [since 2.1.283](https://code.claude.com/docs/en/changelog). A unit that starts in that gap finds nothing.

## Variables and `bin/` outside a session

- `CLAUDE_PLUGIN_ROOT` and `CLAUDE_PLUGIN_DATA` are [substituted in plugin content and exported to hook, MCP and LSP processes](https://code.claude.com/docs/en/plugins/components#path-variables-and-persistent-data). Nothing sets them for a unit. Observed: they were also unset in the Bash tool's environment, so a script that a skill runs gets them only if the skill's text passes them on.
- A setup skill can read both paths while it runs, because they are substituted in its text. `CLAUDE_PLUGIN_ROOT` is then the versioned path, correct only until the next update.
- `bin/` is [on the `PATH` of the Bash tool's shell while the plugin is enabled](https://code.claude.com/docs/en/plugins/components#executables), after the user's own entries. Observed: a `claude -p` session found the command, the same command wasn't found outside a session, and it wasn't found in a session once the plugin was disabled.
- The data directory is `data/<id>/`, where `<id>` is `plugin@marketplace` with [other characters replaced by `-`](https://code.claude.com/docs/en/plugins/components#path-variables-and-persistent-data). It is created on first reference, not at install. Observed.
- In a unit, a command must be [an absolute path, or a bare name in systemd's fixed search path](https://www.freedesktop.org/software/systemd/man/latest/systemd.service.html#Command%20lines), which covers `/usr/local/bin` and `/usr/bin` and no folder in the home directory unless `ExecSearchPath=` adds one. [`%h`](https://www.freedesktop.org/software/systemd/man/latest/systemd.unit.html#Specifiers) stands for the home directory. When the program can't be executed, the unit fails with [status 203, `EXEC`](https://www.freedesktop.org/software/systemd/man/latest/systemd.exec.html#Process%20Exit%20Codes).

### Asking for the current path

[`claude plugin list --json`](https://code.claude.com/docs/en/plugins/cli-reference#plugin-list) always includes `id`, `version`, `scope`, `enabled` and `installPath`. Observed: it worked with no login or API key and took about 0.2 seconds. It needs `claude` itself to be found, and it can list one plugin more than once, because it prints one entry per installation.

### Loading the plugin from elsewhere

A session can load a plugin from any folder with [`--plugin-dir`](https://code.claude.com/docs/en/plugins/cli-reference#flags-that-load-a-plugin-for-one-session), without installing it. Observed: `claude -p --plugin-dir <copy>` ran the copy's `bin/` command in place of the installed version's. A runner kept outside the cache can therefore give its sessions matching skills.

## Whether a headless session updates plugins

Yes, if auto-update is on for the marketplace and the session lasts long enough. This goes beyond the docs, which describe auto-update only for [an interactive session, up to ten minutes after the first message](https://code.claude.com/docs/en/plugins/loading#when-auto-update-runs).

Observed on 2.1.358, each session starting with a newer commit waiting:

| Session | Auto-update | Result |
| :- | :- | :- |
| Interactive | On | Updated 6.6 minutes after the first message |
| `claude -p`, three runs | On | Updated after 5.2, 8.0 and 8.2 minutes |
| `claude -p`, held 11 minutes | Off | Not updated |
| `claude -p`, held 11 minutes | On, with `DISABLE_AUTOUPDATER=1` | Not updated |
| `claude -p --bare`, held 11 minutes | On | Not updated |

- Auto-update is [off by default for third-party marketplaces](https://code.claude.com/docs/en/plugins/install#keep-plugins-updated), so each user of this one has to turn it on.
- The update marks the version the job started from as orphaned. A session keeps using the version it loaded, as the docs say for [updates during a running session](https://code.claude.com/docs/en/plugins/loading#updates-during-a-running-session). A runner that looks up the path again halfway through a job can get a different version.
- A session that ends sooner than the random delay doesn't update anything, so whether a given job does so depends on its length and on chance.

Other ways the path changes without someone updating that plugin on that machine:

- Any other session on the same account, when auto-update is on.
- `claude plugin update`, which any session with shell access can run. Observed: it also updates a disabled plugin.
- [`forceRemoveDeletedPlugins`](https://code.claude.com/docs/en/plugins/host-marketplace), if a marketplace sets it, uninstalls plugins the marketplace has dropped. This marketplace doesn't set it.

`DISABLE_AUTOUPDATER=1` [turns plugin auto-update off too](https://code.claude.com/docs/en/plugins/loading#when-auto-update-runs), unless `FORCE_AUTOUPDATE_PLUGINS=1` is set. It covers only the sessions that have it in their environment, so setting it in a unit doesn't cover other sessions on the account.

## How other plugins handle it

Read from source at the linked commits, not run. This is a sample from GitHub code search, not a survey.

| Plugin | What the unit runs | After an update |
| :- | :- | :- |
| [claudeclaw](https://github.com/sbusso/claudeclaw/blob/1395af4ed2b9be6dd6dc35a3c6596d0eaa80d753/setup/service.ts#L268) | The versioned path, written at setup | Stale until setup runs again |
| [claude-ops](https://github.com/davepoon/buildwithclaude/blob/56e14e8695a76fa3b9637abc22dca2524e7365d1/plugins/claude-ops/skills/ops-daemon/SKILL.md) (launchd) | The versioned path | An `upgrade` command points it at the new one. Its docs call a stale path "the most common failure mode" |
| [self-improvement-loop](https://github.com/kolezka/self-improvement-loop/blob/73cdca6f195b9b2f5648b3f6f8d140b2240a6149/scripts/sil) | A small script copied to `~/.local/bin` | The script reads `installed_plugins.json` at each start and runs the current version |
| [ccboard](https://github.com/rpandox/ccboard/blob/3a46679afa5323f3e6586e86750d3ed4aed217b6/bin/ccboard-mem-run) (runs another plugin's worker) | A script outside the cache | The script picks the newest cached version without an `.orphaned_at` file. Exits 78 if there is none |
| [token-optimizer](https://github.com/alexgreensh/token-optimizer/blob/201e8ab6c545a3d83bb42ff7f8490c73c5627fb7/skills/token-optimizer/scripts/_measure/daemon.py#L2158) | A launcher and a generated program in its data directory | The unit's path doesn't change; the plugin has to refresh the files |

These use three approaches:

1. **Name the versioned path** and repair it after each update. Simple, and it goes stale silently.
2. **Name a small fixed script that finds the current version at each start.** The schedule follows plugin updates, so a job's behaviour can change with no action in its repo. It fails if the plugin is uninstalled. Two details matter here:
   - ccboard's rule of sorting by version number can't work for this marketplace, because commit SHAs have no order.
   - ccboard's marker rule isn't enough alone. Observed: updating one plugin also created a new version folder for another plugin that wasn't updated, and that folder had no marker until a later session added one.
3. **Copy the program somewhere fixed.** The schedule keeps working through update and disable, and changes only when the copy is refreshed. It survives uninstall too, unless the copy is in the data directory. Something has to notice when the copy is old.

## Not verified

- No systemd unit was installed or started. What systemd does with a missing path comes from its manual.
- Marker ages were set by hand; no 14-day wait took place.
- Sessions talked to a stand-in for the model API, with an API key. Sessions signed in to a claude.ai account may do more in the background, such as [syncing account plugins](https://code.claude.com/docs/en/plugins/loading#synced-plugins).
- Headless auto-update rests on three runs of one version. The docs don't promise it, so a later release could change it either way.
- The `--bare`, auto-update off and `DISABLE_AUTOUPDATER` results are one run each.
- Project and local install scopes, managed settings and seed directories weren't tested.
- `.orphaned_at`, `.in_use` and the layout of `installed_plugins.json` are internals. The docs mention the first and the last, but promise neither.

## How this was tested

A throwaway marketplace with two plugins and no version numbers, served over HTTP by a local Git server, was installed into an empty `CLAUDE_CONFIG_DIR` in a temporary directory. Each session ran with a clean environment against a local stand-in for the model API. New commits were pushed between steps, and the version folders, markers and install records were listed after each one. For the update tests, sessions were held open by a slow reply from the stand-in, each with its own config directory, and `autoUpdate` was set in its settings and marketplace record.

The layout was also compared, read-only, with a real install of this marketplace.
