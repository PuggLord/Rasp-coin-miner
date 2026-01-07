# Security notes

## Do not commit secrets

This repo is designed to keep user-specific settings out of git.

- Put your wallet/pool settings in a local `.env` file.
- **Never** commit `.env`, `/etc/xmrig.env`, wallet addresses, pool usernames, or any API keys.
- Review `git status` before committing.

## Verify what you run

XMRig is powerful software and should be treated like any other privileged binary.

- Build XMRig yourself from the official source and verify tags/releases.
- Avoid downloading random prebuilt binaries.
- Keep your OS packages up to date.

## Principle of least privilege

- Prefer running the service as a non-root user.
- Store `/etc/xmrig.env` as root-readable only (`0600`) if it contains sensitive identifiers.

