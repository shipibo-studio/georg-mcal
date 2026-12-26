# Security policy

## Reporting a vulnerability

If you find a security vulnerability, **do not open a public issue** and do not describe it in a pull request.

Report it privately through GitHub: **[Report a vulnerability](https://github.com/shipibo-studio/georg-mcal/security/advisories/new)**, or email **security@dasgeorg.cc**.

Please include:

- A description of the vulnerability
- Steps to reproduce it
- Its potential impact
- Suggested mitigations, if any

We acknowledge reports within **48 business hours** and reply with a remediation timeline.

We appreciate good-faith reports. Please do not access, modify or extract third-party data during your research, and do not disclose the finding publicly until a fix is available.

## Scope

Georg mcal reads the calendars of the person using it, so these are in scope in
particular:

- Calendar data leaving the machine. The app is sandboxed and has no network
  entitlement, so any path out is a vulnerability.
- Any change to a calendar: the app only reads.
- An invitation written by someone else that makes *Join* open anything but a meeting on
  a known video call service, or that disguises what a row says.
- An Apple event reaching an app other than Calendar, or doing more than showing a day.

## Supported versions

| Version | Supported |
| --- | --- |
| Latest | Yes |
| Older | No |

## Automated scanning

- **gitleaks** (secrets) and **semgrep** (static analysis) run on every pull request, on every push to `main`, and weekly.
- **GitGuardian** monitors the repository for leaked secrets.
- **Dependabot** keeps the SHA-pinned GitHub Actions up to date. The app has no
  third-party runtime dependencies.
