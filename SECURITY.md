# Security Policy

## Supported versions

Security fixes are provided for the latest released version on the default
branch.

## Reporting a vulnerability

Please use GitHub's private vulnerability reporting feature on the repository's
Security tab. Do not open a public issue for a vulnerability that could expose
credentials or allow local data access.

Never attach a real `auth.json`, access token, refresh token, API key, or
complete profile directory to an issue, discussion, or pull request.

## Scope

This project launches the official installed Codex Desktop executable with
isolated directories. It does not implement authentication, proxy model traffic,
or store credentials itself.

Each profile directory can still contain sensitive cached credentials and chat
history. Treat it like a password, do not sync it to public storage, and remove
profiles that are no longer needed.

The launcher relies on an internal desktop setting,
`CODEX_ELECTRON_USER_DATA_PATH`. Review and re-test the isolation behavior after
major Codex Desktop updates.
