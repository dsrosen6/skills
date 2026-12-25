# GitHub identities for an unattended job

What a job can and can't do on GitHub when it acts as the maintainer's own account, as a machine account, or as a GitHub App.

Sources read on 2026-12-25, with `gh` 2.108.0 as the current release. Nothing here was tested with a real token: each claim comes from the linked page or source file, and a claim marked **Inference** or **Unverified** is not stated there. This file records facts and constraints. The choices belong to the tickets that use it.

## What this means for the design

- **No token permission allows pushing a branch and forbids merging.** Merging a pull request and pushing a branch need the same permission, `Contents: write`, and opening a pull request and approving one both need `Pull requests: write` ([PAT permissions][pat-perms], [App permissions][app-perms]). Only a branch rule or the runner can hold "never merge" and "never push to the base branch".
- **On GitHub Free, a private repo has no server-side gate.** Protected branches, rulesets, code owners and auto-merge all need a public repo or a paid plan ([protected branches][protected], [rulesets][rulesets], [code owners][codeowners], [auto-merge][automerge]). In that case the runner is the only thing enforcing the limits.
- **The author of a pull request can't approve it.** If the job uses the maintainer's account, the maintainer can't approve the job's work ([approving][approving]). With a machine account or an App as author, they can.
- **A job using the maintainer's account may tell nobody.** GitHub leaves your own activity out of your email by default ([GitHub blog][own-activity]), so that identity needs another way to report.
- **A machine account can't use a fine-grained token on someone else's personal repo.** It needs a classic token, whose narrowest scope for a private repo is `repo` ([PAT limits][pat], [scopes][scopes]).
- **An App token lasts one hour and `gh` won't renew it.** `gh` never refreshes a token given through `GH_TOKEN` ([gh 2.103.0][gh-2103]), so a longer job needs a new token partway through. Something on the server must also hold the App's private key, which doesn't expire.
- **A new `gh auth login` on the server stores a token that expires.** Killing `gh` during a refresh, or blocking its writes, can sign the server out ([gh issue 15361][gh-15361]). The runner's timeouts and any sandbox have to allow for that, or avoid it with `GH_TOKEN`.
- **`GH_TOKEN` doesn't change who an SSH remote pushes as.** The identity covers `git push` only if the remote is HTTPS and `gh` is the credential helper.
- **`gh pr merge --auto` can merge at once.** With no unmet requirement on the branch, `gh` merges immediately, even when a check that isn't required has not passed ([source][gh-merge]).

## Comparison

| | Maintainer's account | Machine account | GitHub App |
| --- | --- | --- | --- |
| Approve its own pull request | No | No | No (see [Approvals](#approvals-and-required-reviews)) |
| Maintainer can approve the job's pull request | No | Yes | Yes |
| Maintainer is notified | Not by email by default; inbox unverified | Yes, as a watcher, assignee, reviewer or by @mention | Same as a machine account |
| Narrowest credential, personal repo | Fine-grained token for one repo | Classic token with `repo`, on an account that can reach only that repo | Installation token for one repo and chosen permissions |
| Narrowest credential, organization repo | Fine-grained token for one repo | Fine-grained token if it is a member; classic if it is an outside collaborator | Same as above |
| Can change repo settings | Yes with an `Administration` permission or a broad token | No, as a collaborator on a personal repo | Only if granted `Administration` |
| Starts Actions workflows | Yes | Yes | Yes |
| Credential lifetime | Fine-grained or classic: chosen, may be unlimited. `gh` login: 8 hours, renewed by `gh` | Same | 1 hour, minted again from a private key that doesn't expire |
| `gh` support | Login or `GH_TOKEN` | Login or `GH_TOKEN` | `GH_TOKEN` only; `gh` can't mint the token |
| Commits link to | The maintainer | The machine account | `<app>[bot]`, if the commit email is set to the bot's |
| API limit | 5,000 requests an hour, shared with the maintainer's own use | 5,000 an hour of its own | At least 5,000 an hour of its own |
| Terms | Ordinary account | One free machine account per person | Not a user account; uses no seat |
| Setup only a person can do | Create the token | Create the account, accept the invitation, create the token | Register the App, create its key, install it |

## Approvals and required reviews

- Pull request authors can't approve their own pull requests ([approving][approving]). The docs state this once, for authors in general, and don't mention Apps separately.
- A required review must come from someone with write permission ([protected branches][protected]). On a personal repo, a collaborator's review counts towards whether a pull request can be merged ([personal repo permissions][personal-perms]), so a machine account's approval can count on a pull request that someone else opened.
- **An App's approval counting is only partly documented.** Two sources show it can. A 2022 changelog says Actions reviews, which come from an App token, could count towards required approvals, with a setting to stop it ([changelog][actions-approve]). Claude's docs say its App's approving review can meet a rule that requires one approval ([Claude Approvals][claude-approvals]). Against that, a community thread reports `github-actions[bot]` approvals not counting ([discussion 181487][disc-181487]). **Unverified** for a self-made App on a personal repo.
- A branch can also require approval from someone other than the last person to push ([protected branches][protected]).
- Repository owners and admins can merge without an approving review ([approving][approving]), because classic branch rules skip admins unless told otherwise ([protected branches][protected]). A job holding the maintainer's token may therefore get past the rules. **Unverified:** whether a fine-grained token without `Administration` still gets that bypass.
- Keeping the identities apart only helps if the credentials are apart. **Inference:** a job that opens a pull request as an App and can also read the maintainer's `gh` login can approve it as the maintainer.

## Notifications

- By default a person is notified about threads they are assigned to, are @mentioned in, opened or commented on, and about repos they watch. They automatically watch repos they create under their own account ([about notifications][notifications]).
- A review request notifies the reviewer. Making one needs write access ([requesting a review][request-review]) and, for a token, `Pull requests: write` ([App permissions][app-perms]).
- GitHub's emails cover everyone's activity "except your own" ([GitHub blog, 2016, updated 2019][own-activity]). "Your own updates" is still a separate email option ([configuring notifications][config-notifications]).
- **Unverified:** whether the web and mobile inbox also leave out your own activity. The docs read here don't say.
- Actions results have their own setting, for repos you watch, and it can cover failures only ([Actions notifications][actions-notifications]).

## Narrowest permissions

For a fine-grained token or an App, on one selected repo ([PAT permissions][pat-perms], [App permissions][app-perms]):

| Permission | Level | Needed for |
| --- | --- | --- |
| Contents | write | Pushing branches. Also allows merging a pull request |
| Issues | write | Creating issues, comments and labels |
| Pull requests | write | Opening pull requests, requesting reviewers. Also allows submitting reviews |
| Metadata | read | Basic repo lookups |
| Workflows | write | Only if the job may change files in `.github/workflows` ([Git access][app-choose]) |
| Commit statuses, Actions | read | Only if the job waits for CI |
| Checks | read | Same, but **Apps only** |

- Fine-grained tokens can't call the Checks API ([PAT limits][pat]). **Unverified:** how much of `gh pr checks` still works with one.
- Leaving out `Workflows` and `Administration` is a real limit: the job can't edit workflow files or change repo settings.
- **Fine-grained tokens don't work for a repo where the user is an outside or repository collaborator** ([PAT limits][pat]). A machine account on a personal repo is exactly that.
- The classic `repo` scope covers every repo the account can reach, including hooks and collaborators; `public_repo` limits it to public repos, and `workflow` is needed to change workflow files ([scopes][scopes]). For a machine account the reach is whatever it was invited to. For the maintainer's account it is everything they have.
- A `gh auth login` token is not narrow either: its minimum scopes are `repo`, `read:org` and `gist` ([gh auth login][gh-login]).
- A collaborator on a personal private repo always has write access. There is no read-only or triage level, and a collaborator can merge pull requests and turn on auto-merge for one ([personal repo permissions][personal-perms]).
- An App token can be cut down further when it is minted, to chosen repos and permissions ([installation tokens][app-token]). A runner could give a read-only job a read-only token.

## Actions workflows

- The rule that automation doesn't start workflows is only about `GITHUB_TOKEN`, the token Actions gives a workflow. GitHub names an App installation token or a personal access token as the way to have workflows run, and to have `pull_request` workflows run without an approval prompt ([triggering a workflow][trigger]). A job on a server doesn't use `GITHUB_TOKEN`, so all three identities start workflows.
- `[skip ci]` in a commit message stops `push` and `pull_request` workflows. Any required check from them then stays pending and blocks the merge ([skipping runs][skip-ci]).
- In a private repo, runs use up the account's included Actions usage ([plans][plans]). Standard runners are free in public repos ([Actions billing][actions-billing]).
- **Unverified:** workflows started by a push over SSH, with a user key or a deploy key.

## Token lifetime and renewal on a headless server

**Personal access tokens.** A fine-grained token can have no expiry, unless an organization sets a maximum; the link that pre-fills the form defaults to 30 days ([PATs][pat]). Any token unused for a year is revoked, and so is one pushed to a public repo ([expiry and revocation][token-expiry]). No renewal was found in the docs: when a token expires, a person makes a new one.

**GitHub App.** The server signs a JWT with the App's private key, valid for at most 10 minutes, and trades it for an installation token ([JWT][app-jwt]). That token expires after 1 hour ([installation tokens][app-token]). Nobody has to sign in again.

- Private keys don't expire and must be revoked by hand ([private keys][app-keys]). The key gives access to every account the App is installed on, so it outranks any token made from it ([App best practices][app-best]).
- The keyless alternative, workload federation, only accepts GitHub Actions as an issuer, so a server can't use it ([private keys][app-keys]).
- The server clock matters. GitHub suggests setting the JWT's issue time 60 seconds in the past ([JWT][app-jwt]).
- Installation tokens are changing format and may not be 40 characters long ([installation tokens][app-token]), so nothing should check their length.

**`gh auth login`.** From 2.108.0, a browser or device login stores an expiring access token and a refresh token by default ([gh auth docs][gh-docs]). The access token lasts 8 hours and the refresh token lasts 6 months without use ([OAuth expiry][oauth-expiry]). Older logins, `--with-token` and `GH_TOKEN` are unaffected ([gh issue 15361][gh-15361]). On a server:

- `gh` refreshes when a command needs the token and it is within 10 minutes of expiry ([source][gh-refreshable]). A server that runs a job at least every few months stays signed in.
- Each refresh replaces the refresh token. Killing `gh` partway can lose the login, and then a person has to sign in again ([gh auth login][gh-login]). **Inference:** a job timeout that ends in `SIGKILL` can do this.
- `gh` must be able to write to its config directory, its state directory and the keyring, if used. In a sandbox that blocks this it skips the refresh, and the job fails once the token expires ([gh issue 15361][gh-15361], [source][gh-refreshable]).
- One login copied to several machines breaks on all but the first to refresh ([gh issue 15361][gh-15361]).
- Without a system credential store, `gh` writes the token to a plain text file ([gh auth login][gh-login]). Keyring calls time out after 60 seconds ([source][gh-keyring]). **Unverified:** how a locked keyring behaves under a systemd user service.
- `gh auth login --no-expiring` asks for the older, non-expiring kind ([gh auth login][gh-login]).
- The manual calls an environment variable the most suitable method for headless use ([gh auth login][gh-login]).

## How `git push` and `gh` pick up the identity

- **`gh`** uses `GH_TOKEN`, then `GITHUB_TOKEN`, before any stored login ([gh environment][gh-env]). `GH_CONFIG_DIR` points it at a separate config directory, which keeps a job's login apart from the maintainer's.
- **`git` over HTTPS** asks its credential helper. `gh auth setup-git` makes that `gh` ([gh auth setup-git][gh-setup-git]). The helper then returns the same token `gh` would use, with the username `x-access-token` for an environment token ([source][gh-helper]). So one `GH_TOKEN` covers both, for a personal token or an App token.
- **`git` over SSH** uses an SSH key. The `gh` helper answers only for `https` ([source][gh-helper]), and personal access tokens only work over HTTPS ([PATs][pat]). With an SSH remote, `gh` could open the pull request as the App while `git push` goes out as whoever owns the key.
- `gh` can't sign in as an App. The request is open as [gh issue 8747][gh-8747], so the runner has to mint the token itself.
- An App token doesn't act as a user. `gh`'s own test suite leaves out tests that need a user when it runs with one, including creating an issue or pull request with `--assignee @me` ([acceptance tests][gh-acceptance]).
- GitHub recommends testing GraphQL calls with an App's permissions ([App permissions guide][app-choose]). Much of `gh` uses GraphQL, and some commands have asked for more than expected, for example [`gh pr edit`][gh-6274].

## Commit attribution

- The commit author comes from Git's `user.name` and `user.email`, not from the token ([commit email][commit-email]). A job with an App token still commits as the maintainer if it inherits their Git config.
- Opening, commenting and merging are attributed to the token's identity: a user's actions to that user ([account types][account-types]), an installation's to the App ([App installations][app-install-auth]).
- An App's bot commits as `<app>[bot] <ID+<app>[bot]@users.noreply.github.com>`, where the ID is the bot user's ID, not the App's ([create-github-app-token][create-app-token]). A user account's equivalent is `ID+USERNAME@users.noreply.github.com` ([email reference][email-ref]).
- Commits an App makes through the API, with no custom author, show as verified ([signature verification][signing]). **Inference:** ordinary `git commit` and `git push` don't get this, so a branch rule that requires signed commits needs a signing key on the server.
- `Co-authored-by` trailers credit a second identity ([co-authors][co-authors]).

## Terms on machine accounts

From the [Terms of Service][tos], section B:

- A person must create the account, accept the terms for it, give it a valid email address and answer for what it does. Accounts registered by bots are not permitted, so setup can't create one.
- A machine account may only be used for automated tasks.
- One person may have one free machine account besides their free personal account. **Inference:** someone who already has one reuses it, or pays for a second.

A machine account can be selected for mandatory two-factor authentication. Existing tokens keep working, but a locked account can't create new ones ([mandatory 2FA][mandatory-2fa]).

An App isn't a user account and doesn't use a seat ([when to build an App][app-when]). A user can register up to 100 Apps, turn webhooks off, and limit an App to their own account ([registering an App][app-register]). GitHub recommends an App for long-lived integrations and personal tokens for testing and short scripts ([when to build an App][app-when]).

## Auto-merge

| Repo | GitHub Free | Pro, Team, Enterprise Cloud |
| --- | --- | --- |
| Public | Available | Available |
| Private | **Not available** | Available |

Protected branches and rulesets follow the same table ([auto-merge][automerge], [protected branches][protected], [rulesets][rulesets]). What counts is the plan of the account that owns the repo (**Inference**). A merge queue needs an organization: any plan for a public repo, Enterprise Cloud for a private one ([merge queue][merge-queue]).

To use auto-merge:

1. Someone with maintainer permissions turns on **Allow auto-merge** for the repo ([managing auto-merge][manage-automerge]). On a personal repo that is the owner ([personal repo permissions][personal-perms]).
2. The base branch has a requirement that isn't met yet, such as a required review or check. The option appears only on a pull request that can't be merged immediately ([auto-merge][automerge]).
3. Someone with write permission turns it on for the pull request. A push from someone without write permission turns it off ([auto-merge][automerge]).

Limits that follow:

- With no branch rule there is nothing to wait for. `gh pr merge --auto` treats the states `CLEAN`, `HAS_HOOKS` and `UNSTABLE` as ready and merges straight away ([source][gh-merge]). `UNSTABLE` means mergeable with a commit status that isn't passing ([GraphQL reference][gql-pulls]).
- If the branch requires a review and the job uses the maintainer's account, the pull request waits for a review the maintainer can't give. As a machine account or an App, the maintainer's approval releases it.
- On a private repo on GitHub Free, GitHub won't hold the merge. Whatever merges, such as the runner, has to check CI itself first.
- Draft pull requests have a different table: public repos on Free and Pro, and private repos only on Team and Enterprise Cloud ([REST pull requests][rest-pulls]). A job on a personal private repo can't mark its pull request as a draft.
- **Unverified:** the exact permissions an App token needs to turn on auto-merge. The [GraphQL reference][gql-pulls] doesn't list them, and `gh pr merge --auto` with an App token has failed on a repo with a merge queue ([gh issue 7213][gh-7213]).

## API limits

- A user's personal tokens share one limit of 5,000 requests an hour. An App installation gets at least 5,000 of its own ([rate limits][rate-limits]).
- All identities also face secondary limits, including about 80 content-creating requests a minute and 500 an hour ([rate limits][rate-limits]).

## Not verified

- Whether a self-made App's approval counts as a required review on a personal repo.
- Whether the maintainer's inbox shows pull requests opened with their own token.
- Whether a fine-grained token without `Administration` keeps the owner's bypass of branch rules.
- What `gh pr checks` returns with a fine-grained token.
- What permissions an App needs to turn on auto-merge.
- Whether a push over SSH starts workflows.
- How a locked keyring behaves for `gh` under a systemd user service.

Each needs a test repo and a real credential.

[pat]: https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens
[pat-perms]: https://docs.github.com/en/rest/authentication/permissions-required-for-fine-grained-personal-access-tokens
[app-perms]: https://docs.github.com/en/rest/authentication/permissions-required-for-github-apps
[scopes]: https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/scopes-for-oauth-apps
[token-expiry]: https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/token-expiration-and-revocation
[oauth-expiry]: https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/authorizing-oauth-apps#expiring-access-tokens
[protected]: https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches
[rulesets]: https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets
[codeowners]: https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners
[automerge]: https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/automatically-merging-a-pull-request
[manage-automerge]: https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/managing-auto-merge-for-pull-requests-in-your-repository
[merge-queue]: https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/merging-a-pull-request-with-a-merge-queue
[approving]: https://docs.github.com/en/pull-requests/how-tos/review-pull-requests/approving-a-pull-request-with-required-reviews
[request-review]: https://docs.github.com/en/pull-requests/how-tos/create-pull-requests/requesting-a-pull-request-review
[personal-perms]: https://docs.github.com/en/account-and-profile/reference/permission-levels-for-a-personal-account-repository
[actions-approve]: https://github.blog/changelog/2022-01-14-github-actions-prevent-github-actions-from-approving-pull-requests
[claude-approvals]: https://code.claude.com/docs/en/approvals-github-rules
[disc-181487]: https://github.com/orgs/community/discussions/181487
[notifications]: https://docs.github.com/en/subscriptions-and-notifications/concepts/about-notifications
[config-notifications]: https://docs.github.com/en/subscriptions-and-notifications/get-started/configuring-notifications
[actions-notifications]: https://docs.github.com/en/subscriptions-and-notifications/how-tos/managing-github-actions-notifications
[own-activity]: https://github.blog/news-insights/the-library/email-updates-about-your-own-activity/
[trigger]: https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/trigger-a-workflow
[skip-ci]: https://docs.github.com/en/actions/how-tos/manage-workflow-runs/skip-workflow-runs
[plans]: https://docs.github.com/en/get-started/learning-about-github/githubs-plans
[actions-billing]: https://docs.github.com/en/billing/concepts/product-billing/github-actions
[app-token]: https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-an-installation-access-token-for-a-github-app
[app-install-auth]: https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/authenticating-as-a-github-app-installation
[app-jwt]: https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-a-json-web-token-jwt-for-a-github-app
[app-keys]: https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/managing-private-keys-for-github-apps
[app-best]: https://docs.github.com/en/apps/creating-github-apps/about-creating-github-apps/best-practices-for-creating-a-github-app
[app-choose]: https://docs.github.com/en/apps/creating-github-apps/registering-a-github-app/choosing-permissions-for-a-github-app
[app-when]: https://docs.github.com/en/apps/creating-github-apps/about-creating-github-apps/deciding-when-to-build-a-github-app
[app-register]: https://docs.github.com/en/apps/creating-github-apps/registering-a-github-app/registering-a-github-app
[rate-limits]: https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api
[rest-pulls]: https://docs.github.com/en/rest/pulls/pulls#create-a-pull-request
[gql-pulls]: https://docs.github.com/en/graphql/reference/pulls
[tos]: https://docs.github.com/en/site-policy/github-terms/github-terms-of-service
[account-types]: https://docs.github.com/en/get-started/learning-about-github/types-of-github-accounts
[mandatory-2fa]: https://docs.github.com/en/authentication/securing-your-account-with-two-factor-authentication-2fa/about-mandatory-two-factor-authentication
[commit-email]: https://docs.github.com/en/account-and-profile/how-tos/email-preferences/setting-your-commit-email-address
[email-ref]: https://docs.github.com/en/account-and-profile/reference/email-addresses-reference
[signing]: https://docs.github.com/en/authentication/managing-commit-signature-verification/about-commit-signature-verification#signature-verification-for-bots
[co-authors]: https://docs.github.com/en/pull-requests/committing-changes-to-your-project/creating-and-editing-commits/creating-a-commit-with-multiple-authors
[create-app-token]: https://github.com/actions/create-github-app-token
[gh-login]: https://cli.github.com/manual/gh_auth_login
[gh-setup-git]: https://cli.github.com/manual/gh_auth_setup-git
[gh-env]: https://cli.github.com/manual/gh_help_environment
[gh-docs]: https://docs.github.com/en/github-cli/github-cli/authenticating-with-github-cli
[gh-2103]: https://github.com/cli/cli/releases/tag/v2.103.0
[gh-15361]: https://github.com/cli/cli/issues/15361
[gh-8747]: https://github.com/cli/cli/issues/8747
[gh-7213]: https://github.com/cli/cli/issues/7213
[gh-6274]: https://github.com/cli/cli/issues/6274
[gh-helper]: https://github.com/cli/cli/blob/v2.108.0/pkg/cmd/auth/gitcredential/helper.go
[gh-merge]: https://github.com/cli/cli/blob/v2.108.0/pkg/cmd/pr/merge/merge.go
[gh-refreshable]: https://github.com/cli/cli/blob/v2.108.0/internal/config/refreshable.go
[gh-keyring]: https://github.com/cli/cli/blob/v2.108.0/internal/keyring/keyring.go
[gh-acceptance]: https://github.com/cli/cli/blob/v2.108.0/acceptance/README.md
