# PFGameMonetization

A Swift package with the monetization engine PopAppFactory's games share. It covers a 7-day free
week, then a monthly subscription or a lifetime purchase through StoreKit 2. It holds the rule
that decides whether a game can be played, and the cards that offer the purchase. PopAppFactory's
apps link it: the CombineRIBs and SpriteKit apps first, starting with Mathlandia, then the Duet
apps.

**Status, 2026-12-19:** placeholder. The repository holds its rules and its plan, and no code or
`Package.swift` yet.

The repository is public so that apps and their CI resolve it with no credential. The code is
proprietary: see [License](#license). The repository takes no issues and no pull requests from
outside PopAppFactory ([CONTRIBUTING.md](CONTRIBUTING.md)).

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

A version is a tag `MAJOR.MINOR.PATCH` with no `v`. While on 0.x, a minor version may change the
API, so `.upToNextMinor` takes patch versions only. No credential is needed.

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
| `specs/NNN-slug/spec.md` | the plan behind a change too big to carry in a commit message |

[specs/001-repository-and-ci/spec.md](specs/001-repository-and-ci/spec.md) explains why the
repository is public, what its CI may run, and its GitHub settings.

## Contributing

[CONTRIBUTING.md](CONTRIBUTING.md) covers how a change is made and checked.
Vulnerabilities go through [SECURITY.md](SECURITY.md).

## License

Proprietary. Copyright (c) 2026 FabFun KVK 92807224, all rights reserved, apart from the rights
GitHub's Terms of Service give GitHub users to view and fork a public repository. See
[LICENSE](LICENSE).
