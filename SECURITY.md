# Security policy

## Reporting a vulnerability

Please report security problems privately through GitHub: open the repository's **Security** tab and choose
**Report a vulnerability**. Do not open a public issue. You can expect a first reply within 7 days.

## Supported versions

Security fixes go into the latest release and the moving `v0` tag.

## Using self-hosted runners safely

Use self-hosted runners only in private repositories, or make sure pull requests from forks can never reach them
(this repository's own workflows use GitHub-hosted runners only). GitHub's guidance:
[Security hardening for self-hosted runners](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions#hardening-for-self-hosted-runners).
