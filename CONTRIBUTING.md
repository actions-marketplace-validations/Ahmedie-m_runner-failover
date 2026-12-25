# Contributing to runner-failover

Thanks for helping. Issues and pull requests are welcome.

1. Open an issue first for anything bigger than a small fix, so we can agree on the approach.
2. Keep each pull request small and focused on one change.
3. Run the tests on your machine: `node --test tests/plan.test.mjs`, `bash tests/linux-scripts.test.sh` and
   `pwsh -File tests/windows-scripts.test.ps1`.
4. Lint workflows with [actionlint](https://github.com/rhysd/actionlint) and shell scripts with
   [ShellCheck](https://www.shellcheck.net/).
5. Add a line to `CHANGELOG.md` under "Unreleased".

The tests run on GitHub-hosted runners only.
