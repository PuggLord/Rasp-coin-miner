# Raspberry Pi 5 Monero Mining (Learning Project)

This repository documents a beginner-friendly, reproducible setup for running **XMRig on a Raspberry Pi 5** to mine Monero (XMR) **for learning purposes**.

This project is not about profit. A Raspberry Pi will not earn meaningful money mining. The goal is to learn:
- Linux process management
- Building software from source
- CPU and memory behavior
- Why certain workloads fail (OOM killer)
- Running long-lived background services

The project includes a critical fix required on the Raspberry Pi 5.

## What Makes This Repo Different

By default, XMRig can crash on Raspberry Pi 5 due to how memory is allocated. This repo documents:
- Why that crash happens
- How to fix it correctly
- How to run XMRig safely in the background

Key fix:

`--randomx-no-numa`

This prevents Linux from killing the process due to excessive memory allocation.

## Start Here

Read **INSTRUCTIONS.md** first:
- ./INSTRUCTIONS.md

## What's Included

- INSTRUCTIONS.md — beginner walkthrough
- Background execution using nohup
- Optional systemd service guidance
- Safety notes for thermals and memory
- Troubleshooting steps

## Disclaimer

This repository does not contain wallet addresses, secrets, or private keys. Never commit wallet addresses or credentials to GitHub.

## License

MIT
