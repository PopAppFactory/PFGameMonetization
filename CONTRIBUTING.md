# Contributing

How a change to PFGameMonetization is made, checked and reviewed.

For the rules an agent working here follows, see [AGENTS.md](AGENTS.md), the same file as
[CLAUDE.md](CLAUDE.md).

The repository takes no contribution from outside PopAppFactory. Issues, Discussions and the wiki
are off. A pull request from an account without write access is closed unmerged, and its workflow
runs are never approved. Report a vulnerability as [SECURITY.md](SECURITY.md) says.

## Making a change

- Start each change in its own worktree, on a branch from `main` named after its topic:
  `git worktree add .claude/worktrees/<branch> -b <branch> main`.
- Push the branch and open a pull request into `main`. The `main` ruleset refuses a direct push, and
  allows the merge once both checks below pass.
- Merge with a merge commit, `--no-ff`: "Create a merge commit" on GitHub, or
  `gh pr merge <number> --merge`. The ruleset allows no squash and no rebase, so every commit of the
  branch stays in `main`'s history.
- Remove the worktree and the branch after the merge:
  `git worktree remove .claude/worktrees/<branch>` and `git branch -d <branch>`.
- Describe the change in its own words in its commit message and pull request. Everything here
  is public: name no private repository, path, document or plan.
- Run the checks below before the pull request is opened.
- Change a dependency, or its version, with `Package.resolved` in the same commit. CI resolves
  from that file alone.

## Releasing a version

- Add the version's entry to `CHANGELOG.md` in a pull request, and merge it.
- Tag the merged commit on `main` with `MAJOR.MINOR.PATCH`, no `v`, and push the tag:
  `git tag 0.1.0 <commit> && git push origin 0.1.0`.
- A pushed tag is permanent. The `versions` ruleset refuses to move or delete it, and each app's
  `Package.resolved` records the commit it named. Fix a bad version with the next patch version.

## Checks

- `bash scripts/check-agent-rules.sh` fails when `CLAUDE.md` differs from `AGENTS.md`. Fix a failure
  with `cp AGENTS.md CLAUDE.md`. CI runs it as the job "Agent rules files are byte-identical", in
  `agent-rules.yml`, on `ubuntu-latest`.
- `bash scripts/check-headers.sh` fails when a Swift file lacks the FabFun header that
  `AGENTS.md` ("Licence") gives.
- `xcodebuild test -scheme PFGameMonetization-Package -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' -onlyUsePackageVersionsFromResolvedFile -skipPackagePluginValidation`
  builds the package and runs its tests.
- `bash Playground/scripts/generate-project.sh`, then
  `xcodebuild test -project Playground/Playground.xcodeproj -scheme Playground -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' -onlyUsePackageVersionsFromResolvedFile -skipPackagePluginValidation`
  builds the playground app and runs its unit and UI tests.
- `ci.yml`'s job "Build and test" runs the three above on GitHub's `xcode-27` runner, with the
  Xcode its `DEVELOPER_DIR` names.
- The tests in `E2E/` need an app that sells the two products, so CI does not run them. After a
  change to one, run it on an app that takes the folder in.

## CI

Both workflows run on GitHub's runners, and on no PopAppFactory machine.

- **Triggers:** `push`, `pull_request` and `workflow_dispatch` only. `pull_request_target` and
  `workflow_run` run with this repository's token while a fork's pull request is their subject.
- **Actions:** GitHub-owned only, each pinned to a full commit SHA, with its tag in a comment. The
  repository's Actions setting refuses any other action and any unpinned reference.
- **Xcode:** `ci.yml` sets `DEVELOPER_DIR` to a path the runner image carries, with no setup action.
  The `xcode-27` image's
  [readme](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md)
  lists its Xcode versions and simulators.
- **Token:** `contents: read`, in each workflow and by default. It cannot approve a pull request,
  and checkout keeps no credential.
- **Secrets:** none. The repository holds no Actions secret, variable or environment.
- **Code scanning:** CodeQL's default setup analyses the workflow files, on each push and pull
  request to `main` and weekly. GitHub runs it as its own workflow, under the same Actions
  settings, and its results are not a required check.
- **Dependencies:** CI resolves only the versions `Package.resolved` holds, with
  `xcodebuild -onlyUsePackageVersionsFromResolvedFile`. A dependency changes only by a writer's
  commit. Dependabot alerts are on, and Dependabot pull requests off.
- **Build plugin:** the core's texts are compiled by xcstrings-tool-plugin's `XCStringsToolPlugin`,
  which runs its prebuilt `xcstrings-tool` binary at build time. `Package.resolved` pins the
  plugin's commit, and the plugin's manifest pins the binary by its checksum. Each `xcodebuild`
  passes `-skipPackagePluginValidation`, so the plugin runs without a prompt to trust it.
- **XcodeGen:** the playground's project is written by XcodeGen 2.45.4. CI downloads the release's
  zip and checks it against the SHA-256 in `ci.yml` before it runs; a new version changes only by
  a writer's commit.
- `agent-rules.yml` runs on `ubuntu-latest`: its `cmp` needs no Mac, and the job starts faster.

[SECURITY.md](SECURITY.md) shows who can run code on CI, and with what rights.

## Why the repository is public

- **Apps resolve it with no credential**, as they resolve the public foundation packages, such as
  [modaal-foundation-core](https://github.com/modaal-agent/modaal-foundation-core). A private
  package would need a token in every app's CI job, and read access for every developer.
- **What it costs.** Anyone can read the code and fork it on GitHub, and an outsider can open a
  pull request whenever no interaction limit holds. [LICENSE](LICENSE) reserves every other right,
  and [SECURITY.md](SECURITY.md) shows what an outsider's pull request can run.

## The repository on GitHub

An organization owner applies these settings, then reads each one back with `gh api`. They were
applied on 2026-12-19, to the empty repository, before `main` was first pushed, so the first
workflow runs met them. Immutable releases, code scanning and the required checks' source were
added the same day.

```bash
R=PopAppFactory/PFGameMonetization
gh repo create $R --public --disable-issues --disable-wiki \
  --description "PopAppFactory's shared game monetization package. Not open source; no outside contributions."
gh repo edit $R --enable-projects=false --enable-discussions=false --delete-branch-on-merge \
  --enable-secret-scanning --enable-secret-scanning-push-protection \
  --enable-merge-commit --enable-squash-merge=false --enable-rebase-merge=false
# No outside pull requests, issues or comments for six months; renew before it ends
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
# Dependabot: alerts yes, pull requests no
gh api -X PUT repos/$R/vulnerability-alerts
gh api -X DELETE repos/$R/automated-security-fixes
# The one way in from outside: a private vulnerability report
gh api -X PUT repos/$R/private-vulnerability-reporting
# A published release's tag and assets can no longer change
gh api -X PUT repos/$R/immutable-releases
# Code scanning: CodeQL's default setup, on the workflow files
gh api -X PATCH repos/$R/code-scanning/default-setup \
  -f state=configured -f 'languages[]=actions' -f query_suite=default
```

- **The interaction limit** lasts at most six months. An organization owner renews it before it
  ends, with the `interaction-limits` command above. `gh api repos/$R/interaction-limits` prints
  when it ends. While no limit holds, an outsider can open a pull request: its workflow runs wait
  for an approval nobody gives, and it is closed unmerged.
- Whether a limit also stops a pull request from an account that forked the repository before the
  limit was set is not measured. The first limit was set before any fork existed.
- **Secret scanning** and its push protection are on. Its non-provider patterns and validity
  checks are off: they are not available to this repository.

### Rulesets

The rulesets go on after `main` is first pushed: the `main` ruleset refuses a direct push, the one
that creates `main` included.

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
          { "context": "Agent rules files are byte-identical", "integration_id": 15368 },
          { "context": "Build and test", "integration_id": 15368 } ] } }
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
  commit, as `git merge --no-ff` makes. The repository's merge settings allow nothing else either,
  so every commit of a branch stays in `main`'s history. The required checks are the jobs' `name:`
  lines in `agent-rules.yml` and `ci.yml`, so renaming a job means editing this ruleset in the same
  change. A pull request needs no approval: GitHub does not count an author's approval of their own
  pull request, and the writers work alone.
- **`versions`:** a pushed version tag can be neither moved nor deleted. Each app's
  `Package.resolved` records the commit a tag named, and SwiftPM fails the resolve when the tag
  names another.
- **The required checks' source:** `integration_id` 15368 is GitHub Actions, so a status of the
  same name from any other app does not count.
- Only accounts with write access can merge, so no outsider can merge whatever the rules say.

## Licensing

FabFun KVK 92807224 holds every right, as [LICENSE](LICENSE) says. A change made by someone with
write access is made for FabFun, under the same terms.
