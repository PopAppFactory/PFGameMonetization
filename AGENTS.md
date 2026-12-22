# Agent rules

Rules for an agent working in PFGameMonetization. They add to [CONTRIBUTING.md](CONTRIBUTING.md)
and do not summarize it.

`AGENTS.md` and `CLAUDE.md` are one file kept in two places, byte for byte. Edit `AGENTS.md`,
then `cp AGENTS.md CLAUDE.md`. `bash scripts/check-agent-rules.sh` fails when the two differ.

**Read first, by question:**

| you need | read |
| --- | --- |
| what this repository is, how an app links it, and how to build it | [README.md](README.md) |
| how a change is made, checked and reviewed; what CI runs; the GitHub settings and rulesets; why the repository is public | [CONTRIBUTING.md](CONTRIBUTING.md) |
| how a vulnerability is reported, what counts as one, and who can run code on CI | [SECURITY.md](SECURITY.md) |
| what each release changed | [CHANGELOG.md](CHANGELOG.md) |
| the plan behind a change, on a machine that has it | `CLAUDE.local.md`, when it exists; it is never committed |

Run from the repository root:

```bash
bash scripts/check-agent-rules.sh   # CLAUDE.md is byte-identical to AGENTS.md; agent-rules.yml runs it
bash scripts/check-headers.sh       # every Swift file starts with the FabFun header; ci.yml runs it
xcodebuild test -scheme PFGameMonetization-Package \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' \
  -onlyUsePackageVersionsFromResolvedFile -skipPackagePluginValidation   # the package's tests; ci.yml runs them
bash Playground/scripts/generate-project.sh   # writes the playground's project with XcodeGen; ci.yml runs it
xcodebuild test -project Playground/Playground.xcodeproj -scheme Playground \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' \
  -onlyUsePackageVersionsFromResolvedFile -skipPackagePluginValidation   # the playground's unit and UI tests; ci.yml runs them
```

A change to a command here changes `ci.yml` in the same commit, and the reverse.

## State a rule once

- The files that must equal `AGENTS.md` are `COPIES` in `scripts/check-agent-rules.sh`.
- The Xcode CI builds with is `DEVELOPER_DIR` in `.github/workflows/ci.yml`, on the runner its
  `runs-on` names. Other documents name the job, not the version.
- The checks the `main` ruleset requires are the jobs' `name:` lines in `.github/workflows/`.
  Renaming a job means changing the ruleset in the same change (CONTRIBUTING.md, "Rulesets").

## What goes in which document

- **README.md**: what this repository is, how an app links it, how to build it, and its layout,
  for someone who meets the repository for the first time.
- **CONTRIBUTING.md**: how a change is made, checked and reviewed; what CI runs; the repository's
  GitHub settings and rulesets; why the repository is public; and the licensing of a contribution.
- **SECURITY.md**: how a vulnerability is reported, what counts as one here, and who can run code
  on CI with what rights.
- **CHANGELOG.md**: what each release changes, for a consumer who pins a version.
- **AGENTS.md / CLAUDE.md**: rules only, and one file in two places. A paragraph explaining
  what something *is* goes in one of the other documents.
- **LICENSE**: the terms. No other document restates them.
- **CLAUDE.local.md**: one person's pointers to private material on their machine, the plans for
  this code among them. Git ignores it.

## Writing style

**Scope: every piece of prose an agent writes here**: documents, code comments, commit messages,
pull-request descriptions, review comments, and replies in chat.

1. **Every sentence gives the reader a fact they can check or an action they can take**, with the
   referent named: the file, the line, the command, the number, the date. Delete a sentence that
   does neither.
2. **Write the way you would say it to a colleague.** Reread each sentence, and rewrite any you
   would not say aloud.
3. **Use short words, short sentences and short paragraphs.** Split a sentence over 25 words, and
   keep a paragraph to five sentences.
4. **Cut needless words**: "in order to", "just", "simply", "please note", "it is important to
   note", and "additionally" at the start of a sentence.
5. **Use the active voice, and start a statement with its verb.** Write "is" where "serves as" or
   "stands as" appears, and rewrite "there is" and "there are" around the subject.
6. **Say what is.** Replace "it's not X, it's Y", "not just X but Y", and any phrasing that names
   only what is absent, with a statement of what is there.
7. **Be definite, specific and concrete**: the number instead of the adjective, the path instead of
   "the config", the date instead of "recently".
8. **Use no figure of speech you have seen in print, and no metaphor as the only statement of a
   point.** Documents do not owe, want or know things: name who does the work, and where.
9. **Use no jargon, buzzwords or extravagant adjectives**, such as leverage, robust, streamline,
   empower, tackle, facilitate, vibrant, groundbreaking and pivotal.
10. **Do not inflate significance.** Nothing "underscores", "highlights" or "marks a turning
    point". Give the value before, the value after, and the date it was measured.
11. **Write no rhythm devices**: no list of three kept for its cadence, no aphoristic pairing, no
    dramatic reversal, no contrast standing in for content, no closing line that draws a moral.
    End when the content ends.
12. **Say what the reader is to do, and where**: the command to run, the file to edit, the person
    to ask.

Break any of these rules sooner than write something unclear.

*Maintained by the `writing-style` skill down to this line. This repository's own lines go below.*

## Git and pull requests

- **Commit, amend, push or rewrite history only when the user confirms it in the current turn.**
  A request to write the code, or approval of an earlier commit, does not cover the next commit.
  When the work is ready, stop, summarize what changed, and ask.
- **Leave the index and the working tree as the user left them.** Run `git add`, `git reset`,
  `git stash` or `git checkout -- <path>` only when the user asks for it in this turn. What is
  staged is the reviewer's record of how far they have read. When a commit is confirmed and the
  index is partly staged, ask which scope to commit before running anything.
- **Write the subject line in the imperative, naming the change**: "Fail the build on a missing
  license header". Work that follows a spec carries the spec's directory name as a prefix,
  `[NNN-slug]`, starting with the commit that writes the spec. Work without a spec carries no prefix.
- **A change reaches the default branch through a pull request**, so CI runs before it lands.
  Create a branch when the work starts; when finished work sits on the default branch, ask which
  branch to move it to. Pushing, opening a pull request and merging each need their own go-ahead.

Decisions for this repository:

- **Default branch:** `main`.
- **Merge strategy:** Merge commits. Every commit on a branch is kept, with the merge commit that joined it.
- **Branch names:** A branch is named after its topic.

*Maintained by the `git-discipline` skill down to this line. This repository's own lines go below.*

In this repository:

- **Commit subjects carry no spec prefix**, whatever the rule above says of work that follows a
  spec. The plans for this code are private (§"Public-facing text is hermetic"), so no subject,
  branch or pull request names one.
- **Do each change in its own worktree, on its own branch from `main`**:
  `git worktree add .claude/worktrees/<branch> -b <branch> main`. Leave the main checkout on
  `main`. `.gitignore` ignores `.claude/worktrees/`.
- **Merge a pull request with a merge commit, `--no-ff`**: GitHub's "Create a merge commit", or
  `gh pr merge <number> --merge`. The `main` ruleset allows no other merge method and no direct
  push (CONTRIBUTING.md, "Rulesets"), so a local `git merge` into `main` cannot be pushed.
- **Bring `main` into the branch before the pull request merges** when they have diverged:
  `git merge --no-ff main` in the worktree, then the checks again.
- **Remove the worktree and the branch once the pull request has merged**, when the user confirms:
  `git worktree remove .claude/worktrees/<branch>` and `git branch -d <branch>`.
- **A version is a tag `MAJOR.MINOR.PATCH`, with no `v`**, on a commit on `main` whose
  `CHANGELOG.md` holds that version's entry. Push a tag only when the user confirms it in the
  current turn. The `versions` ruleset makes a pushed tag permanent (CONTRIBUTING.md, "Rulesets").

## The playground

- **Edit `Playground/project.yml`, never the generated `Playground.xcodeproj`.** `.gitignore`
  ignores the project. Run `bash Playground/scripts/generate-project.sh` after each change to
  `project.yml`.
- **Link no product of this package into a test target of an Xcode project**, such as the
  playground's. With Xcode 27.2 a clean build then fails (README.md, "Linking the test doubles").
  Link it into the app.

## Plans

- **This repository holds no specs.** The plan for a change too big to describe in a commit
  message is kept outside it, in a private repository. `CLAUDE.local.md` points to it on a machine
  that has it. Add no `specs/` directory.
- **A plan is not authorization to implement it.** Implement a phase when the user asks for it.
- **Describe each change in its own words** in its commit message and pull request, so a reader of
  this repository alone can follow it. Name no plan, and none of its numbers, sections or phases.

## Public-facing text is hermetic

The origin is public. Every file on every branch, every commit message and every pull request is
readable by anyone, and stays readable in forks after a history rewrite.

- **Name no private repository, private path, internal document or internal numbering**, in any
  file or commit message. The apps that link this package live in private repositories. Name an
  app by its App Store name, and state what its plan decided, without its path or its spec number.
- **Keep pointers to private material in `CLAUDE.local.md`**, which `.gitignore` ignores.
- **Write no internal decision log in public text**: no organization plan, billing, quota or dated
  API answer. Say what holds and what a reader needs; the reasoning behind it stays private.
- **Name no person's account and no account's security settings.** Write "an organization owner".
- **Commit no secret, key or token.** Product IDs, prices and art belong to each app, and stay in
  the app.

## CI and code from outside PopAppFactory

- **Trigger a workflow on `push`, `pull_request` or `workflow_dispatch` only.** `pull_request_target`
  and `workflow_run` run with this repository's token while a fork's pull request is their subject.
- **Use only actions owned by GitHub, pinned to a full commit SHA, with the tag in a comment.** The
  repository's Actions setting refuses any other (CONTRIBUTING.md, "CI"). Select Xcode with
  `DEVELOPER_DIR`, not with a setup action.
- **Give every workflow `permissions: contents: read`, and every checkout
  `persist-credentials: false`.**
- **Add no Actions secret, variable or environment.** No job here needs one.
- **Change a dependency or its version only in a commit that carries `Package.resolved`.** CI
  resolves from that file alone. Add no Dependabot or Renovate configuration.
- **Never approve a workflow run, review or merge for a pull request from outside PopAppFactory.**
  The repository takes no outside contribution (CONTRIBUTING.md): close such a pull request
  unmerged.

## Licence

- **Every source file starts with this header**, with the year the file is created in:

  ```swift
  // Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
  // Proprietary; see LICENSE in the repository root.
  ```

  The app templates write an MIT header. Never copy it here.
- **Take code or strings from another repository only when the user confirms that FabFun holds
  their rights**, per source. Leave a private source's name out of the commit.
