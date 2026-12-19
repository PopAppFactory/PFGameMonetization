# 001 — A public repository that takes no outside contributions, with CI on GitHub's runners

**Status:** Written 2026-12-19, not implemented. Phase 1 is this repository's first commit.
**Baseline:** `main`, no commits yet. **Obsoletes:** nothing here. It revises E1's choice of this
repository's name and licence, which E1's own repository records (§3, phase 4).

**Relates to:**

- E1 — the plan this package serves. It chose a public repository, so that every app resolves the
  package with no credential, named `PopAppPremium`, under the MIT licence.
- §7 — every external reference this spec makes.

---

## 0. TL;DR

1. **The repository is public, in the PopAppFactory organization** (D1). Apps and their CI resolve
   it with no credential, as they resolve the public foundation packages (§1.2). Its CI runs on
   GitHub's macOS runners, which bill nothing for a public repository.
2. **It takes no contribution from outside PopAppFactory** (§2.2). Issues, Discussions, the wiki
   and Projects are off. GitHub cannot turn pull requests off on a public repository. A six-month
   interaction limit stops outsiders from opening one, and phase 2 renews it.
3. **No outside code runs with this repository's rights** (§2.1). The workflows trigger on `push`,
   `pull_request` and `workflow_dispatch` only, use GitHub-owned actions pinned to a commit, and
   read no secret. A workflow run for an outsider's pull request waits for an approval nobody gives.
4. **Rulesets hold `main` and the version tags** (§2.3). GitHub Free offers them for public
   repositories. `main` takes changes through a pull request with both checks passing, and a
   pushed version tag cannot move.
5. **The licence is proprietary, all rights reserved** (D2), apart from the view-and-fork rights
   that GitHub's Terms of Service give every GitHub user on a public repository (E2).
6. **Four phases** (§3): this skeleton, the repository and its settings on GitHub, the first CI
   run, and E1's revision.

---

## 1. Current state (measured 2026-12-19)

### 1.1 GitHub

- PopAppFactory is on GitHub Free. On one of its private repositories, the rulesets API and the
  branch-protection API both answered 403: "Upgrade to GitHub Pro or make this repository public
  to enable this feature" (E3). A public repository gets both.
- GitHub's `xcode-27` runner is a standard arm64 macOS runner (E4 `README.md` line 30). It carries
  Xcode 27.0 to 27.3, with 27.2 at `/Applications/Xcode_27.2.app` and 27.1 as the default (E4
  `images/macos/xcode-27-arm64-Readme.md` lines 160–163).
- GitHub's Terms of Service, §D.5: "By setting your repositories to be viewed publicly, you agree
  to allow others to view and 'fork' your repositories" (E2). GitHub's licensing guide: without a
  licence, "you retain all rights to your source code", and on a public repository other users
  "have the right to view and fork your repository" (E5).

### 1.2 The apps that will link the package

- The first app to link it is Mathlandia, then the other SpriteKit apps, then the Duet apps (E1).
  They build with Xcode 27.2 (E1).
- They resolve the foundation packages from public URLs with no credential, such as
  `https://github.com/modaal-agent/modaal-foundation-core.git`, at `.upToNextMinor(from:)`. That
  package tags versions without a `v`: `0.1.0` and `0.1.1` (E6).

### 1.3 Not measured

- Whether every `gh api` call in §2.2 and §2.3 takes the fields as written. Phase 2 reads each
  setting back and compares it with this spec.
- Whether an interaction limit also stops a pull request from an account that forked the
  repository before the limit was set. Phase 2 sets the limit before the first push, so no fork
  exists yet.

---

## 2. Design

### 2.1 What runs on CI, and with what rights

| who | what runs | with what |
| --- | --- | --- |
| a writer, pushing a branch or opening a pull request from one | the branch's workflows | a read-only token; no secret exists |
| an outsider, opening a pull request from a fork while no interaction limit holds | nothing, until a writer approves the run; nobody does | if approved, GitHub's read-only fork token and no secret |
| anyone, in their own fork | the fork's workflows, in the fork's account | the fork's own rights |

- **Triggers:** `push`, `pull_request` and `workflow_dispatch`. `pull_request_target` and
  `workflow_run` run with this repository's token while a fork's pull request is their subject,
  so `AGENTS.md` forbids them.
- **Actions:** GitHub-owned only, each pinned to a full commit SHA. The repository's Actions
  setting refuses any other action and any unpinned reference (§2.2). Xcode is chosen with
  `DEVELOPER_DIR`, with no setup action (D4).
- **Token:** `contents: read` by default and in each workflow. It cannot approve a pull request.
  Checkout keeps no credential.
- **Dependencies:** CI resolves only the versions `Package.resolved` holds
  (`-onlyUsePackageVersionsFromResolvedFile`, in Xcode 27.2's `xcodebuild -help`). No bot opens
  dependency pull requests (D5).
- **Where it runs:** GitHub's runners. No PopAppFactory machine runs a job of this repository.

### 2.2 GitHub settings

Phase 2 runs these as an organization owner, then reads each setting back with `gh api`.

```bash
R=PopAppFactory/PFGameMonetization
gh repo create $R --public --disable-issues --disable-wiki \
  --description "PopAppFactory's shared game monetization package. Not open source; no outside contributions."
gh repo edit $R --enable-projects=false --enable-discussions=false --delete-branch-on-merge \
  --enable-secret-scanning --enable-secret-scanning-push-protection \
  --enable-merge-commit --enable-squash-merge=false --enable-rebase-merge=false
# No outside pull requests, issues or comments for six months; renew before it ends (Q2)
gh api -X PUT repos/$R/interaction-limits -f limit=collaborators_only -f expiry=six_months
# A workflow run for any outside contributor's pull request waits for approval
gh api -X PUT repos/$R/actions/permissions/fork-pr-contributor-approval \
  -f approval_policy=all_external_contributors
# Actions: GitHub-owned actions only, pinned to a full commit SHA
gh api -X PUT repos/$R/actions/permissions \
  -F enabled=true -f allowed_actions=selected -F sha_pinning_required=true
gh api -X PUT repos/$R/actions/permissions/selected-actions \
  -F github_owned_allowed=true -F verified_allowed=false -f 'patterns_allowed[]'
# The token a workflow gets: read only, and it cannot approve pull requests
gh api -X PUT repos/$R/actions/permissions/workflow \
  -f default_workflow_permissions=read -F can_approve_pull_request_reviews=false
# Dependabot: alerts yes, pull requests no (D5)
gh api -X PUT repos/$R/vulnerability-alerts
gh api -X DELETE repos/$R/automated-security-fixes
# The one way in from outside: a private vulnerability report (D6)
gh api -X PUT repos/$R/private-vulnerability-reporting
```

- Run these on the empty repository, then push `main`. The push runs both workflows, and they
  meet the final settings. Add §2.3's rulesets after the push: the `main` ruleset refuses a
  direct push, the one that creates `main` included.
- The repository holds no Actions secret, variable or environment.
- An interaction limit lasts at most six months (Q2). When one lapses, an outsider can open a pull
  request again. Its workflow runs wait for approval; close it unmerged.

### 2.3 Rulesets

```bash
gh api -X POST repos/$R/rulesets --input - <<'JSON'
{
  "name": "main",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "bypass_actors": [],
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    { "type": "pull_request", "parameters": {
        "required_approving_review_count": 0,
        "allowed_merge_methods": ["merge"],
        "dismiss_stale_reviews_on_push": false,
        "require_code_owner_review": false,
        "require_last_push_approval": false,
        "required_review_thread_resolution": false } },
    { "type": "required_status_checks", "parameters": {
        "strict_required_status_checks_policy": false,
        "required_status_checks": [
          { "context": "Agent rules files are byte-identical" },
          { "context": "Build and test" } ] } }
  ]
}
JSON
gh api -X POST repos/$R/rulesets --input - <<'JSON'
{
  "name": "versions",
  "target": "tag",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["refs/tags/*.*.*"], "exclude": [] } },
  "bypass_actors": [],
  "rules": [ { "type": "update" }, { "type": "deletion" } ]
}
JSON
```

- **`main`:** every change arrives by pull request, with both jobs passing, and merges with a merge
  commit, as `git merge --no-ff` makes. The repository's merge settings allow nothing else either
  (§2.2), so every commit of a branch stays in `main`'s history. The required checks
  are the jobs' `name:` lines in `agent-rules.yml` and `ci.yml`, so renaming a job means editing
  this ruleset in the same change. A pull request needs no approval: GitHub does not count an
  author's approval of their own pull request, and the writers work alone.
- **`versions`:** a pushed version tag can be neither moved nor deleted. Each app's
  `Package.resolved` records the commit a tag named, and SwiftPM fails the resolve when the tag
  names another.
- Only accounts with write access can merge, so no outsider can merge whatever the rules say.

### 2.4 CI

- **`ci.yml`**, job "Build and test": `runs-on: xcode-27`, with
  `DEVELOPER_DIR=/Applications/Xcode_27.2.app/Contents/Developer`, the apps' Xcode (§1.2). On
  `pull_request`, on push to `main` and on `workflow_dispatch`. Until `Package.swift` lands, it
  prints the toolchain. It fails once `Package.swift` exists and the step is unchanged, so the
  commit that adds `Package.swift` has to write the build and the tests.
- **`agent-rules.yml`**, job "Agent rules files are byte-identical": `cmp` on `ubuntu-latest`.

### 2.5 Apps and dev machines

- An app adds `.package(url: "https://github.com/PopAppFactory/PFGameMonetization.git",
  .upToNextMinor(from: "<version>"))`. Its CI and its developers need no credential.
- A version is a tag `MAJOR.MINOR.PATCH` with no `v`, as the foundation packages tag theirs.
- `Package.resolved` at the root is committed. SwiftPM reads only the root package's
  `Package.resolved`, so it pins this repository's CI and has no effect on an app.

### 2.6 What the public can read

Every file on every branch, every commit message and every pull request is public, and stays
readable in forks after a history rewrite. `AGENTS.md` §"Public-facing text is hermetic" holds the
rules. The apps' repositories are private, so their paths, their specs and their numbering stay
out of this repository. A local pointer to them goes in `CLAUDE.local.md`, which `.gitignore`
ignores.

---

## 3. Phasing

| phase | what lands | who | why here |
| --- | --- | --- | --- |
| 1 | `AGENTS.md`, `CLAUDE.md`, `README.md`, `CONTRIBUTING.md`, `SECURITY.md`, `LICENSE`, `CHANGELOG.md`, `.gitignore`, `scripts/check-agent-rules.sh`, `agent-rules.yml`, `ci.yml`, this spec | an agent; an owner commits | the rules and the licence exist before any code is public |
| 2 | the repository on GitHub with §2.2's settings, the push of `main`, then §2.3's rulesets; every setting read back | an organization owner | the settings hold before the first workflow run |
| 3 | both jobs pass on the push of `main` | GitHub | `main`'s ruleset requires both checks |
| 4 | E1 revised in its own repository: this name, this owner and this licence | an agent there | E1 is in progress, so its rules edit it in place |

The package's code is a later spec here.

### 3.1 What each phase landed

| phase | landed | departures from the plan |
| --- | --- | --- |

---

## 4. Decisions

**D1 — Public, in PopAppFactory, with CI on GitHub's runners.** The owner chose it on 2026-12-19.

- *Public* costs: anyone can read the code and fork it on GitHub (E2), and outsiders can open pull
  requests whenever no interaction limit holds (§2.2).
- *Private* costs: every app's CI job needs a token minted from a GitHub App to resolve the
  package, and every developer needs read access. PopAppFactory's plan gives a private repository
  no rulesets (§1.1). Its macOS CI would run on PopAppFactory's own Mac, or bill GitHub macOS
  minutes.

**D2 — Proprietary, all rights reserved, apart from GitHub's view-and-fork rights.**

- *MIT* and *Apache-2.0* let anyone reuse the code in their own apps.
- A *source-available* licence, such as PolyForm Strict, grants limited use, such as
  non-commercial use. The owner wants no reuse.
- `LICENSE` reserves every right to FabFun KVK 92807224, names the rights GitHub's Terms grant (E2
  §D.5), and allows use by FabFun and those it authorises in writing. Source files carry the header
  `AGENTS.md` gives. The holder's legal name was Q1.

**D3 — The rulesets protect `main` and the tags.** Who can run code with this repository's
rights is set by §2.1, and holds with or without them.

**D4 — No setup actions; the rules check on Linux.** The apps' workflows use the third-party
`maxim-lobanov/setup-xcode`. Here `DEVELOPER_DIR` names a path the runner image carries (§1.1).
The `cmp` job needs no Mac, and `ubuntu-latest` starts faster than a macOS runner.

**D5 — Dependencies change only by a writer's commit.** CI fails rather than resolve a version
`Package.resolved` does not hold. Dependabot alerts stay on, since they open no pull request.

**D6 — A private vulnerability report is the one way in from outside.** Issues and pull requests
are closed to outsiders (§2.2). Someone who finds a flaw in the purchase rules reports it in
private, and only the repository's admins read it. Turning reporting off leaves no channel at all.

---

## 5. Non-goals

- The package's code, its module names, and its build and test steps. A later spec here takes them
  from E1, with the rename from `PopAppPremium` to this repository's name.
- Each app's change to link the package. Each app makes it in its own repository.
- A self-hosted runner. A public repository's pull requests come from strangers whenever no
  interaction limit holds, and GitHub's runners bill nothing here (D1).

---

## 6. Open questions

**6.1 (Q1) — What is the copyright holder's legal name?** `LICENSE` says "PopAppFactory". Needs an
answer before phase 1's commit, since phase 2 publishes it.
*Answered 2026-12-19 by the owner:* "FabFun KVK 92807224". `LICENSE`, `README.md`, `CONTRIBUTING.md`
and the source header in `AGENTS.md` name it.

**6.2 (Q2) — Who renews the interaction limit every six months, and how are they reminded?** A
workflow could renew it only with an admin token stored as a secret, which §2.2 rules out. Needs
an answer before the first limit ends, six months after phase 2.
*Answered 2026-12-19 by the owner:* an organization owner renews it by hand, with §2.2's
`interaction-limits` command, from a dated task in PopAppFactory's private task list.

---

## 7. External references

| id | reference | public | URL and pin | cited in |
| --- | --- | --- | --- | --- |
| E1 | *Redacted:* the plan of the first app to adopt this package, for a free week and Premium, with its decisions on where the package lives, its name, its licence and the order the apps adopt it; read 2026-12-19 | no | — | header, §0, §1.2, §3, §5 |
| E2 | GitHub Terms of Service, §D.5 "License Grant to Other Users" | yes | https://docs.github.com/en/site-policy/github-terms/github-terms-of-service; read 2026-12-19 | §0, §1.1, D1, D2 |
| E3 | GitHub REST API, "Get all repository rulesets", the page GitHub's 403 answer named | yes | https://docs.github.com/rest/repos/rules#get-all-repository-rulesets; read 2026-12-19 | §1.1 |
| E4 | `actions/runner-images`: `README.md` line 30, the `xcode-27` label; `images/macos/xcode-27-arm64-Readme.md` lines 160–163, its Xcode versions | yes | https://github.com/actions/runner-images at `693a7c7`; read 2026-12-19 | §1.1 |
| E5 | GitHub Docs, "Licensing a repository" | yes | https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/licensing-a-repository; read 2026-12-19 | §1.1 |
| E6 | `modaal-agent/modaal-foundation-core`, its tags `0.1.0` and `0.1.1` | yes | https://github.com/modaal-agent/modaal-foundation-core; `0.1.1` at `7a73190`; read 2026-12-19 | §1.2 |
| E7 | `actions/checkout`, the action both workflows run | yes | https://github.com/actions/checkout; tag `v7.0.1`, `3d3c42e` | §2.1 |
