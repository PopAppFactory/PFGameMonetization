# Contributing

How a change to PFGameMonetization is made, checked and reviewed.

For the rules an agent working here follows, see [AGENTS.md](AGENTS.md), the same file as
[CLAUDE.md](CLAUDE.md).

The repository takes no contribution from outside PopAppFactory. Issues, Discussions and the wiki
are off. A pull request from an account without write access is closed unmerged, and its workflow
runs are never approved. Report a vulnerability as [SECURITY.md](SECURITY.md) says.

## Making a change

- Start each change in its own worktree, on a branch from `main`:
  `git worktree add .claude/worktrees/<branch> -b <branch> main`. Name the branch after the spec's
  directory, `NNN-slug`, for a spec's work, and after its topic otherwise.
- Push the branch and open a pull request into `main`. The `main` ruleset refuses a direct push, and
  allows the merge once both checks below pass.
- Merge with a merge commit, `--no-ff`: "Create a merge commit" on GitHub, or
  `gh pr merge <number> --merge`. The ruleset allows no squash and no rebase, so every commit of the
  branch stays in `main`'s history.
- Remove the worktree and the branch after the merge: `git worktree remove .claude/worktrees/<branch>`
  and `git branch -d <branch>`.
- Write the spec first, in `specs/NNN-slug/spec.md`, when the change is too big to describe in a
  commit message.
- Run `bash scripts/check-agent-rules.sh` before the pull request is opened. The commit that adds
  `Package.swift` adds the build and test commands here.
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
- `ci.yml`'s job "Build and test" runs on GitHub's `xcode-27` runner, with the Xcode its
  `DEVELOPER_DIR` names. Until `Package.swift` lands, it prints the toolchain. It fails once
  `Package.swift` exists and its build step is unchanged.

## Licensing

FabFun KVK 92807224 holds every right, as [LICENSE](LICENSE) says. A change made by someone with
write access is made for FabFun, under the same terms.
