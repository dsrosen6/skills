# skills

A Claude Code plugin marketplace: one plugin a tool. Each has its own folder under `plugins/`.

| Plugin | What it does |
| --- | --- |
| [`ask`](plugins/ask/README.md) | Marks a message as a question for discussion only: Claude answers it and changes nothing. |

The older `cook` plugin has been retired. To remove it: `claude plugin uninstall cook@dsrosen6`.

## Adding it

In Claude Code:

```
/plugin marketplace add dsrosen6/skills
/plugin install ask@dsrosen6
```

or from a shell:

```sh
claude plugin marketplace add dsrosen6/skills
claude plugin install ask@dsrosen6
```

## Updates

`ask` carries no version number, so every commit to this repo is a new version of it.

Claude Code doesn't fetch updates by itself for a marketplace like this one unless auto-update is turned on for it (`/plugin`, Marketplaces). By hand, from a shell:

```sh
claude plugin marketplace update dsrosen6
claude plugin update ask@dsrosen6
```

Restart Claude Code after that.

## Working on it

```sh
claude plugin validate .
claude plugin validate plugins/ask
```

`claude --plugin-dir plugins/ask` starts a session with the working copy of a plugin loaded.
