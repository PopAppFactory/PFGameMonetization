# PFGameMonetization

A Swift package with the monetization engine PopAppFactory's games share. It covers a 7-day free
week, then a monthly subscription or a lifetime purchase through StoreKit 2. It holds the rule
that decides whether a game can be played, and the cards that offer the purchase, with a layer
for apps built on CombineRIBs and SpriteKit.

**Status, 2026-12-19:** placeholder. The repository holds its rules, and no code or
`Package.swift` yet.

Public so that apps and their CI resolve it without credentials. The code is proprietary: see
[LICENSE](LICENSE).

## Build and run

Nothing builds yet. The one check:

```bash
bash scripts/check-agent-rules.sh   # CLAUDE.md is byte-identical to AGENTS.md
```

## Using it from an app

Once a version is tagged, add it to the app's `Package.swift`:

```swift
.package(
  url: "https://github.com/PopAppFactory/PFGameMonetization.git",
  .upToNextMinor(from: "0.1.0")),
```

A version is a tag `MAJOR.MINOR.PATCH` with no `v`, as the foundation packages tag theirs. While
on 0.x, a minor version may change the API, so `.upToNextMinor` takes patch versions only. No
credential is needed.

The `Package.resolved` at this repository's root pins its own CI. SwiftPM reads only the root
package's lockfile, so each app pins this package's dependencies in its own.

## Layout

| path | what |
| --- | --- |
| `AGENTS.md` | the rules an agent working in this repository follows |
| `CLAUDE.md` | a byte-identical copy of `AGENTS.md`, the file Claude Code reads |
| `LICENSE` | the terms: proprietary, all rights reserved |
| `CHANGELOG.md` | what each tagged version changes |
| `scripts/check-agent-rules.sh` | compares `CLAUDE.md` with `AGENTS.md` |
| `.github/workflows/agent-rules.yml` | runs that check on GitHub's `ubuntu-latest` |
| `.github/workflows/ci.yml` | the build and the tests on GitHub's `xcode-27` runner; prints the toolchain until `Package.swift` lands |
| `CONTRIBUTING.md` | how a change is made and checked, what CI runs, the GitHub settings and rulesets, and why the repository is public |
| `SECURITY.md` | how to report a vulnerability, what counts as one, and who can run code on CI |

## Contributing

The repository takes no issues and no pull requests from outside PopAppFactory.
[CONTRIBUTING.md](CONTRIBUTING.md) covers how a change is made and checked, and why the repository
is public. Vulnerabilities go through [SECURITY.md](SECURITY.md).

## License

Proprietary. Copyright (c) 2026 FabFun KVK 92807224, all rights reserved, apart from the right
[GitHub's Terms of Service](https://docs.github.com/en/site-policy/github-terms/github-terms-of-service)
(§D.5) give GitHub users to view and fork a public repository. See [LICENSE](LICENSE).
