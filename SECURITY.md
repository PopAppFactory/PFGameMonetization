# Security

Report a vulnerability privately, with GitHub's private vulnerability reporting: open the
repository's **Security** tab and choose **Report a vulnerability**. Only the repository's admins
read the report. Put nothing about it in a pull request or a fork, since anyone can read those.

Issues and pull requests are closed to outsiders, so a private report is the one way in. Someone
who finds a flaw in the purchase rules can report it there; with reporting off, they would have no
channel at all.

Supported: the newest version tag. A fix ships as the next patch version, and each app takes it in
its own update.

## What counts as a vulnerability here

- **A game playable without paying**: with no purchase, no active subscription, no running free
  week and no earlier purchase of the app. Examples are an unverified StoreKit transaction or
  `AppTransaction` that counts, a refunded purchase that still counts, and a free week that
  restarts after a reinstall.
- **The package's Keychain items readable by another app, or leaving the device in a backup.** The
  package keeps the free week's end and the answer on an earlier purchase there.
- **A purchase, or a link out of the app, reachable without the app's parents' gate.** The apps are
  in the App Store's Kids category.
- **Any data about play, or about the child, leaving the device.** The package collects none.
- **A secret, key or token in the repository or its history.**
- **A workflow that runs code from outside PopAppFactory with this repository's token**, or that
  uses an action GitHub does not own.

## Who can run code on CI

| who | what runs | with what |
| --- | --- | --- |
| a writer, pushing a branch or opening a pull request from one | the branch's workflows | a read-only token; no secret exists |
| an outsider, opening a pull request from a fork while no interaction limit holds | nothing, until a writer approves the run; nobody does | if approved, GitHub's read-only fork token and no secret |
| anyone, in their own fork | the fork's workflows, in the fork's account | the fork's own rights |

[CONTRIBUTING.md](CONTRIBUTING.md), "CI", lists the rules every workflow follows, and "The
repository on GitHub" the settings that hold them.
