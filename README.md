# skills

A Claude Code plugin marketplace: one plugin a tool. `cook` and `ask` are in this repo, each in its own folder under `plugins/`. `let-him-cook` has [a repo of its own](https://github.com/dsrosen6/let-him-cook), and the marketplace takes it from the `release` branch there.

| Plugin | What it does |
| --- | --- |
| [`let-him-cook`](https://github.com/dsrosen6/let-him-cook) | Builds a repo's ready issues on a schedule, on your own Linux server, and opens a reviewed pull request for each. |
| [`cook`](plugins/cook/README.md) | Builds a repo's ready issues unattended, one fresh session an issue, and leaves what passed the repo's checks on a branch for the maintainer to review. The older of the two builders. |
| [`ask`](plugins/ask/README.md) | Marks a message as a question for discussion only: Claude answers it and changes nothing. |

`let-him-cook` and `cook` are separate plugins, and neither updates to the other:

| | `let-him-cook` | `cook` |
| --- | --- | --- |
| A run starts | At set times, or with `cook run` | When you type `/cook:let-him-cook` |
| The result | A pull request for each issue | One local branch, and nothing on GitHub |
| What holds a session back | A closed-off systemd unit | A hook that refuses certain commands |
| Runs on | Linux with systemd 257 or newer | Linux, or macOS with a few tools added |

Both call their program `cook`. In one repo, let only one of them build the ready issues.

## Adding it

In Claude Code:

```
/plugin marketplace add dsrosen6/skills
/plugin install let-him-cook@dsrosen6
/plugin install cook@dsrosen6
/plugin install ask@dsrosen6
```

or from a shell:

```sh
claude plugin marketplace add dsrosen6/skills
claude plugin install let-him-cook@dsrosen6
claude plugin install cook@dsrosen6
claude plugin install ask@dsrosen6
```

Install only those that you want. After `let-him-cook`, type `/let-him-cook:setup` in a clone of the repo that it should work on.

## Updates

`cook` and `ask` carry no version number, so every commit to this repo is a new version of each. `let-him-cook` has one, and changes only when [a release](https://github.com/dsrosen6/let-him-cook/releases) raises it.

Claude Code doesn't fetch updates by itself for a marketplace like this one unless auto-update is turned on for it (`/plugin`, Marketplaces). By hand, from a shell:

| Plugin | Command |
| --- | --- |
| `let-him-cook` | `cook update`, which updates the plugin and then the program on the server. Before setup has installed that program: `claude plugin update let-him-cook@dsrosen6` |
| `cook` and `ask` | `claude plugin marketplace update dsrosen6`, and then `claude plugin update cook@dsrosen6` or `claude plugin update ask@dsrosen6` |

Restart Claude Code after that. Updating only the plugin of `let-him-cook`, as auto-update does, leaves the program and its scheduled work at the version they have.

## Working on it

```sh
claude plugin validate .
claude plugin validate plugins/cook
claude plugin validate plugins/ask
shellcheck plugins/cook/bin/cook plugins/cook/bin/guard plugins/cook/templates/config.sh
```

`claude --plugin-dir plugins/cook` starts a session with the working copy of a plugin loaded.
