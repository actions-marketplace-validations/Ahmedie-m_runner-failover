# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.1] - 2026-12-25

### Fixed

- An expired or wrong `RUNNER_STATUS_TOKEN` no longer fails the run: the runner is chosen as without a token, and a
  warning says so.
- Pinning the workflow to a commit or a full version now pins all of its code. Its planning step was still taken from
  the moving `v0`.

### Changed

- README: pass `RUNNER_STATUS_TOKEN` by name instead of with `secrets: inherit`, so that the workflow gets no other secret.

## [0.2.0] - 2026-12-20

### Changed

- The runner check's jobs are named "GitHub-hosted available?" (was `probe`) and "Use own machine" (was `local`),
  so a refused probe's red X reads as "no"; after a refusal a notice and the run summary say which runner was used
  and why. Job ids and outputs are unchanged; the check names in the Actions UI change, so update any required
  status checks that named `runner / probe` or `runner / local`.
- README: what happens when GitHub refuses a job and every machine is offline (the run waits up to GitHub's
  24-hour queue limit), why a refused "GitHub-hosted available?" job shows a red X, and two Windows setup steps outside a job's scripts
  (LF line endings, calling Git for Windows' bash by path).
- Author and copyright name: Ahmed Abdelhalim (was the GitHub handle).

## [0.1.0] - 2026-12-19

First public release.

### Added

- `.github/workflows/runner-failover.yml`: one runner choice for every job in a workflow. Inputs `github` (a GitHub-hosted label), `machines`
  (your self-hosted runners, one per line, labels separated by commas) and `first` (`github` or `machines`).
  A probe detects jobs GitHub refuses for billing or quota; with only machines listed, or after a refusal, the check
  runs on one of your machines at no Actions cost. Optional `RUNNER_STATUS_TOKEN` skips offline machines.
- The `runner-failover` action (`Ahmedie-m/runner-failover@v0`): `written_for: linux | windows` adapts Linux (bash)
  and Windows (PowerShell 7) scripts for the other operating systems.
- Tests for the adaptation on Linux, macOS and Windows, and end-to-end tests for each setup.

[Unreleased]: https://github.com/Ahmedie-m/runner-failover/compare/v0.2.1...HEAD
[0.2.1]: https://github.com/Ahmedie-m/runner-failover/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/Ahmedie-m/runner-failover/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/Ahmedie-m/runner-failover/releases/tag/v0.1.0
