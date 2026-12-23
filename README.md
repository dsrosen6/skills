# skills

A Claude Code plugin marketplace: one plugin a tool, each in its own folder under `plugins/`.

| Plugin | What it does |
| --- | --- |
| [`cook`](plugins/cook/README.md) | Builds a repo's ready issues unattended, one fresh session an issue, and leaves what passed the repo's checks on a branch for the maintainer to review. |

## Adding it

In Claude Code:

```
/plugin marketplace add dsrosen6/skills
/plugin install cook@dsrosen6
```

or from a shell:

```sh
claude plugin marketplace add dsrosen6/skills
claude plugin install cook@dsrosen6
```

## Updates

The plugins carry no version number, so every commit to this repo is a new version of each. Claude Code doesn't fetch them by itself for a marketplace like this one unless auto-update is turned on for it (`/plugin`, Marketplaces). By hand:

```
/plugin marketplace update dsrosen6
```

## Working on it

```sh
claude plugin validate .
claude plugin validate plugins/cook
shellcheck plugins/cook/bin/cook plugins/cook/bin/guard plugins/cook/templates/config.sh
```

`claude --plugin-dir plugins/cook` starts a session with the working copy of a plugin loaded.
