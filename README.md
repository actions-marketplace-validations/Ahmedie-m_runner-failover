# runner-failover

<img src="docs/diagram.png" alt="A GitHub Actions job refused by GitHub-hosted runners runs on your own self-hosted machine instead, on Linux, Windows or macOS" width="100%">

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![test](https://github.com/Ahmedie-m/runner-failover/actions/workflows/test.yml/badge.svg)](https://github.com/Ahmedie-m/runner-failover/actions/workflows/test.yml)

Failover for GitHub Actions runners: when GitHub refuses a job, run it on your own machine, on any OS.

runner-failover is a reusable GitHub Actions workflow. It tries your runners in the order you choose, GitHub-hosted
first or your own self-hosted machine first, and runs every job on the first one that can take it. It also adapts
Linux and Windows scripts, so the fallback machine can run a different operating system.

Built for the day this appears in every run:

> The job was not started because recent account payments have failed or your spending limit needs to be increased.
> Please check the 'Billing & plans' section in your settings

## Why

- **Your Actions minutes ran out, or a payment failed.** GitHub refuses every hosted job until billing is fixed.
  With runner-failover your CI keeps running on your own machine instead of stopping.
- **GitHub has no built-in fallback.** `runs-on` picks one runner; if GitHub refuses it, the job fails.
- **Your spare machine runs a different OS.** Your scripts assume Ubuntu, your spare machine is a Windows PC.
  `written_for: linux` runs them there anyway.

## Quick start

Add one job that picks the runner, and point the other jobs' `runs-on` at it. Nothing else in the workflow changes.

```yaml
jobs:
  runner:
    uses: Ahmedie-m/runner-failover/.github/workflows/runner-failover.yml@v0
    with:
      github: ubuntu-latest
      machines: Windows

  build:
    needs: runner
    runs-on: ${{ fromJSON(needs.runner.outputs.labels) }}
    steps:
      - uses: actions/checkout@v5
      - run: make test
```

| Input | Meaning |
|---|---|
| `github` | A GitHub-hosted runner label, for example `ubuntu-latest`. Leave it out to use only your machines. |
| `machines` | Your self-hosted runners, in order, one per line. Each line is one machine: its exact labels, separated by commas (`self-hosted` is added for you). |
| `first` | `github` (default) or `machines`: which side is tried first. |
| `RUNNER_STATUS_TOKEN` (secret, optional) | A fine-grained token with read access to the repository's administration; offline machines are then skipped instead of waiting. Pass it by name, below. If it expires, the run goes on without it and shows a warning. |

```yaml
    secrets:
      RUNNER_STATUS_TOKEN: ${{ secrets.RUNNER_STATUS_TOKEN }}
```

Output `labels`: the chosen runner, for `runs-on: ${{ fromJSON(needs.runner.outputs.labels) }}`.

## Use cases

**1. GitHub refuses your jobs (billing, minutes or spending limit).** GitHub-hosted first, your machine as backup.

```yaml
github: ubuntu-latest
machines: Windows
```

Jobs run on GitHub while it accepts them and move to your machine while it refuses. Cost: one probe minute per run.

**2. Save Actions minutes.** Your machine first, GitHub-hosted when it is off.

```yaml
github: ubuntu-latest
machines: Linux
first: machines
```

Jobs run free on your machine. With `RUNNER_STATUS_TOKEN` an offline machine is skipped; without it, jobs wait for
the machine. Cost: one probe minute per run (the check that notices your machine is off).

**3. Your own machines only.** For example a Linux server first and a Windows PC second.

```yaml
machines: |
  Linux, X64
  Windows
```

No GitHub-hosted runner is used at all; the check runs on one of your machines. Cost: none.

**4. Your scripts assume one OS but the machine runs another.** Add the runner-failover action as a step, below.
Works with any of the setups above.

## Run the same scripts on any OS

Add the action as the first step after checkout and say which OS your scripts were written for:

```yaml
    steps:
      - uses: actions/checkout@v5
      - uses: Ahmedie-m/runner-failover@v0
        with:
          written_for: linux
      - run: ./scripts/test.sh
        shell: bash
```

| `written_for` | Meaning |
|---|---|
| `portable` (default) | Nothing is changed. |
| `linux` | bash scripts written for Linux; adapted on macOS and Windows. Use `shell: bash`. |
| `windows` | PowerShell scripts; run with PowerShell 7 everywhere. Use `shell: pwsh` and start the step with `. $env:RUNNER_FAILOVER_PS_CAVEATS`. |

Runners of the OS a script was written for run it untouched.

### How scripts are adapted

runner-failover leans on maintained open-source tools and only covers what differs between operating systems:

- **Linux scripts on Windows** run in Git for Windows' bash with its GNU tools. `apt-get install` goes to
  Chocolatey or Scoop, `sudo` and `python3` work, and `systemctl` or `service` fail with a clear message.
- **Linux scripts on macOS** get Homebrew's GNU coreutils, sed, findutils and grep, and `apt-get install` goes to
  Homebrew.
- **Windows scripts on Linux and macOS** run on PowerShell 7. The aliases it drops there (`ls`, `cat`, `rm`, `sort`
  and others) and variables such as `USERPROFILE` and `TEMP` are restored.

Two Windows differences sit outside a job's scripts, so runner-failover cannot adapt them; set them up once:

- **Line endings.** Git for Windows' default settings check text files out with CRLF, so formatters and hash checks
  that pass on Linux fail on Windows. Add `* text=auto eol=lf` to the repository's `.gitattributes`.
- **`bash` from other programs.** A program that starts plain `bash` (a Python `subprocess` call, for example) can get
  the WSL launcher in `C:\Windows\System32`, because Windows searches System32 before `PATH`. Call Git for Windows'
  `bin\bash.exe` by its full path; it sits next to `git` (`<Git>\cmd\git.exe`, `<Git>\bin\bash.exe`).

## How it compares

| | runner-failover | Tools that check runner status first |
|---|---|---|
| Order | Any: GitHub-hosted first, your machine first, or a mix of three | Your machine first, GitHub-hosted if it is offline |
| Detects a refused job (billing, quota) | Yes, by probing | No |
| Needs a token | No (optional, to skip offline machines) | Yes |
| Adapts scripts to another OS | Yes | No |
| Cost | One probe minute per run when the list has a GitHub-hosted entry and GitHub accepts jobs; otherwise none | One status-check job per run |

## FAQ

**What happens when my GitHub Actions minutes run out?** GitHub refuses to start hosted jobs in private
repositories until the bill or spending limit is fixed. runner-failover sends those jobs to your self-hosted runner.

**Does a failed job get retried on the next runner?** No. A job that started and failed is a real failure. Only a
job GitHub never started falls through, so the run fails only when every runner is exhausted.

**What if my own machine is offline?** A job for an offline self-hosted runner waits in the queue until the machine
comes back; GitHub does not refuse it. With `RUNNER_STATUS_TOKEN`, offline machines are skipped up front.

**What if GitHub refuses the job and every machine is offline?** The run waits. After a refusal the runner choice
itself runs on one of your machines, so with none online it stays queued, and `timeout-minutes` does not count
queue time. GitHub cancels a self-hosted job after 24 hours in the queue
([Actions limits](https://docs.github.com/en/actions/reference/limits)). Keep at least one machine online, for
example started at logon or as a service, and check the run if CI looks stuck.

**Why is there a red X on "GitHub-hosted available?" in a run that worked?** That job is how a refusal is detected:
when GitHub refuses it (billing or quota), the red X means "no", and "Use own machine" takes over. GitHub Actions
has no allowed-to-fail state for jobs, and a refused job never starts, so it cannot show as anything else. The run
does not fail because of it; a notice and the run summary say which runner was used and why.

**Can I use it in a public repository?** Use self-hosted runners only in private repositories. GitHub recommends
against them on public ones, where a fork's pull request could run code on your machine.

**Do I need a runner per repository?** On a personal account, yes: a self-hosted runner is registered per
repository, and one machine can host several. In an organization one runner can serve many repositories.

## Test

`node --test tests/plan.test.mjs` tests how the runner is chosen. `bash tests/linux-scripts.test.sh` and
`pwsh -File tests/windows-scripts.test.ps1` test the adaptation on the machine they run on. CI runs these on Linux,
macOS and Windows, and one job on the GitHub-hosted runner that runner-failover picked.

## Contributing

Issues and pull requests are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md). Report security problems privately,
as [SECURITY.md](SECURITY.md) describes. Changes are listed in [CHANGELOG.md](CHANGELOG.md).

## License

[MIT](LICENSE). The MIT licence is also the end-user licence for the GitHub Marketplace listing.
runner-failover collects no data: it runs inside your own workflows and talks only to the GitHub API, with your token.
