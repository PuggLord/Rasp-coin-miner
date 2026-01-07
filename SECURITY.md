# Security Policy

## Reporting a Vulnerability

Please do not open GitHub issues for security vulnerabilities. If you find a security issue in the scripts or configuration, please exercise responsible disclosure.

## Secrets Management

**IMPORTANT:**
- **NEVER** commit your `.env` file or any file containing your wallet address, pool passwords, or private keys to the repository.
- This repository uses `.gitignore` to exclude `.env` files, but you should always double-check before pushing.

## XMRig Security

- This project assumes you are downloading and building [XMRig](https://github.com/xmrig/xmrig) from the official source.
- Verify the checksums of any binaries you download.
- Running mining software involves high CPU usage; monitor your hardware temperatures to prevent overheating.
