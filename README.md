# PFGameMonetization

A Swift package with the monetization engine PopAppFactory's games share. It covers a 7-day free
week, then a monthly subscription or a lifetime purchase through StoreKit 2. It holds the rule
that decides whether a game can be played, and the cards that offer the purchase. PopAppFactory's
apps link it: the CombineRIBs and SpriteKit apps first, starting with Mathlandia, then the Duet
apps.

**Status, 2026-12-19:** placeholder. The repository holds its rules, and no code or
`Package.swift` yet.

The repository is public so that apps and their CI resolve it with no credential ([Why it is
public](#why-it-is-public)). The code is proprietary: see [License](#license). The repository
takes no issues and no pull requests from outside PopAppFactory
([CONTRIBUTING.md](CONTRIBUTING.md)).

## Why it is public

- **Apps resolve it with no credential**, as they resolve the public foundation packages, such as
  [modaal-foundation-core](https://github.com/modaal-agent/modaal-foundation-core). A private
  package would need a token minted from a GitHub App in every app's CI job, and read access for
  every developer.
- **Rulesets.** PopAppFactory is on GitHub Free. On a private repository there, the rulesets API
  and the branch-protection API both answered 403 on 2026-12-19: "Upgrade to GitHub Pro or make
  this repository public to enable this feature". A public repository gets both, and
  [CONTRIBUTING.md](CONTRIBUTING.md) lists the rulesets that hold `main` and the version tags.
- **CI.** GitHub's macOS runners bill nothing for a public repository. Every job runs there, and
  none on a PopAppFactory machine.
- **The cost.** Anyone can read the code and fork it on GitHub, and an outsider can open a pull
  request whenever no interaction limit holds. [LICENSE](LICENSE) reserves every other right, and
  [SECURITY.md](SECURITY.md) shows what an outsider's pull request can run.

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
| `CONTRIBUTING.md` | how a change is made and checked, what CI runs, and the GitHub settings and rulesets |
| `SECURITY.md` | how to report a vulnerability, what counts as one, and who can run code on CI |

## Contributing

[CONTRIBUTING.md](CONTRIBUTING.md) covers how a change is made and checked.
Vulnerabilities go through [SECURITY.md](SECURITY.md).

## License

Proprietary. Copyright (c) 2026 FabFun KVK 92807224, all rights reserved, apart from the rights
GitHub's Terms of Service give GitHub users to view and fork a public repository. See
[LICENSE](LICENSE).

- [GitHub's Terms of Service](https://docs.github.com/en/site-policy/github-terms/github-terms-of-service),
  §D.5: "By setting your repositories to be viewed publicly, you agree to allow others to view and
  'fork' your repositories". [GitHub's licensing guide](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/licensing-a-repository):
  without a licence, "you retain all rights to your source code".
- MIT and Apache-2.0 would let anyone reuse the code in their own apps. A source-available licence,
  such as PolyForm Strict, grants limited use, such as non-commercial use. FabFun wants no reuse, so
  `LICENSE` grants use only to FabFun and those it authorises in writing.
