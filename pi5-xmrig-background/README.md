# pi5-xmrig-background

Small, minimal helper repo to **run XMRig on a Raspberry Pi 5 in the background** for learning/benchmarking purposes, with the **critical Pi 5 OOM fix** applied: **disable RandomX NUMA replication** via `--randomx-no-numa`.

This project:

- Uses a local `.env` file (gitignored) for user-specific settings (pool/wallet/rig ID).
- Starts XMRig safely with **3 threads by default** (reduces heat) and lets you opt into 4.
- Supports foreground runs, background runs (`nohup`), and a `systemd` service.
- Prevents “mysterious” OOM kills on Pi 5 by forcing `--randomx-no-numa`.

## Prereqs

- Raspberry Pi 5 (Raspberry Pi OS / Debian-based)
- XMRig already built on the Pi at `~/xmrig/build/xmrig` (or set `XMRIG_BIN` to your path)
- Basic tools: `bash`, `nohup`, `ps`, `tail` (standard on Debian)

## Quick start

From the repo root:

```bash
cp config/xmrig.env.example .env
nano .env
./scripts/start.sh
./scripts/status.sh
```

View logs:

```bash
tail -n 200 logs/xmrig.log
```

Stop:

```bash
./scripts/stop.sh
```

## The Raspberry Pi 5 OOM issue (RandomX + NUMA)

On some Raspberry Pi 5 setups, XMRig’s RandomX NUMA behavior can cause **multiple dataset allocations** (commonly reported as **8 “NUMA nodes” worth of RandomX dataset** allocations). That multiplies the memory required and can trigger the Linux OOM killer, abruptly terminating `xmrig` (you’ll see `Killed` or OOM messages in `dmesg`/`journalctl`).

The fix is to disable NUMA-aware dataset replication:

- **Use `--randomx-no-numa`**

This forces a single dataset allocation and avoids the runaway memory usage pattern that can lead to OOM kills on Pi 5.

This repo enforces that flag even if you forget to set it.

## Configuration (.env)

Create a local `.env` in the repo root (it is ignored by git):

- `XMRIG_BIN`: Path to your built xmrig binary (default assumption: `~/xmrig/build/xmrig`)
- `POOL`: Pool host:port
- `WALLET`: Your wallet address (**do not commit**)
- `RIG_ID`: Your rig identifier (default: `pi5`)
- `THREADS`: Default `3` (safe); can set `4`
- `EXTRA_ARGS`: Additional XMRig args (defaults include `--randomx-no-numa`)

## Running XMRig

### Foreground (interactive)

```bash
./scripts/start.sh --foreground
```

### Background (default: nohup)

```bash
./scripts/start.sh
```

Logs go to `logs/xmrig.log`. A PID file is stored in `run/xmrig.pid`.

### As a systemd service

This installs:

- `/etc/xmrig.env` (copied from your `.env`, permissions `0600`)
- `/etc/systemd/system/xmrig.service` (no secrets inside; it references `/etc/xmrig.env`)

```bash
sudo ./scripts/install-service.sh
sudo systemctl status xmrig.service
```

## Logs, stop, and status

- **Status**:

```bash
./scripts/status.sh
```

- **Follow logs**:

```bash
tail -f logs/xmrig.log
```

- **Stop**:

```bash
./scripts/stop.sh
```

For the systemd service:

```bash
sudo systemctl stop xmrig.service
sudo journalctl -u xmrig.service -n 200 --no-pager
```

## Troubleshooting

- **OOM kills**: Ensure `--randomx-no-numa` is present (this repo enforces it). Check:

```bash
dmesg | tail -n 100
```

- **Binary not found**: Verify `XMRIG_BIN` points to your built binary and is executable:

```bash
ls -l "$XMRIG_BIN"
```

- **Too hot / throttling**: Reduce `THREADS` to `2` or `3`, improve cooling, or set a lower CPU governor. Pi 5 can overheat under sustained load without adequate cooling.

## Safety / ethics

Mining consumes power and generates heat. Use this for learning/benchmarking on hardware you own and understand local policies and pool rules. See `SECURITY.md` for secret-handling guidance.

