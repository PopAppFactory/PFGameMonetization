# PFGameMonetization

A Swift package with the monetization engine PopAppFactory's games share. It covers a 7-day free
week, then a monthly subscription or a lifetime purchase through StoreKit 2. It holds the rule
that decides whether a game can be played, and the cards that offer the purchase, with a layer
for apps built on CombineRIBs and SpriteKit.

**Status, 2026-12-20:** in development. No version is tagged yet.

Public so that apps and their CI resolve it without credentials. The code is proprietary: see
[LICENSE](LICENSE).

## Build and test

With Xcode 27.2 and its iOS 27.2 simulator, from the repository root:

```bash
bash scripts/check-agent-rules.sh   # CLAUDE.md is byte-identical to AGENTS.md
bash scripts/check-headers.sh       # every Swift file starts with the FabFun header
xcodebuild test -scheme PFGameMonetization-Package \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' \
  -onlyUsePackageVersionsFromResolvedFile -skipPackagePluginValidation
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
| `Package.swift`, `Package.resolved` | the package's three products, and the versions its own CI resolves |
| `Sources/PFGameMonetizationCore` | the core: the access rule, the stores, the model, the flow's rules and the texts |
| `Sources/PFGameMonetizationSpriteKitRIBs` | the layer for apps on CombineRIBs and SpriteKit |
| `Sources/PFGameMonetizationTesting` | test doubles for the apps' tests |
| `Tests/` | the package's tests |
| `scripts/check-agent-rules.sh` | compares `CLAUDE.md` with `AGENTS.md` |
| `scripts/check-headers.sh` | checks that every Swift file starts with the FabFun header |
| `.github/workflows/agent-rules.yml` | runs `check-agent-rules.sh` on GitHub's `ubuntu-latest` |
| `.github/workflows/ci.yml` | the header check, the build and the tests on GitHub's `xcode-27` runner |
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
