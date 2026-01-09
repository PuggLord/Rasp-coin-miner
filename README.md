# Pi 5 XMRig Background Miner

This project documents and automates running **XMRig** on a **Raspberry Pi 5** in the background. It is designed to be a "set and forget" solution that handles the specific quirks of the Pi 5 hardware, specifically ensuring stability and preventing OOM (Out of Memory) kills.

**Disclaimer:** This is for educational and hobbyist purposes. Monitor your hardware temperatures.

## Why this exists: The Pi 5 OOM Issue

The Raspberry Pi 5 has a known issue when running RandomX (Monero) mining algorithms where the system can run out of memory (OOM) due to how memory is allocated for NUMA nodes, even though the Pi 5 is not a NUMA system in the traditional sense.

Without specific flags, XMRig may attempt to allocate 2080MB for the RandomX dataset in a way that the kernel kills the process. This project enforces the critical fix:

```bash
--randomx-no-numa
```

This flag disables NUMA support for the RandomX dataset, preventing the OOM killer from terminating the miner.

## Prerequisites

1.  **Raspberry Pi 5** (4GB or 8GB model recommended).
2.  **Raspberry Pi OS** (64-bit).
3.  **XMRig Built**: You must have XMRig compiled.
    ```bash
    # Quick build guide
    sudo apt-get install git build-essential cmake libuv1-dev libssl-dev libhwloc-dev
    git clone https://github.com/xmrig/xmrig.git
    mkdir xmrig/build && cd xmrig/build
    cmake ..
    make -j$(nproc)
    ```
    *Assumed path:* `~/xmrig/build/xmrig` (configurable).

## Quick Start

1.  **Clone this repository** (if you haven't already):
    ```bash
    git clone <repo_url> pi5-xmrig-background
    cd pi5-xmrig-background
    ```

2.  **Configure**:
    ```bash
    cp config/xmrig.env.example .env
    nano .env
    ```
    *   Set your `WALLET` address.
    *   Verify `XMRIG_BIN` points to your xmrig executable.
    *   `THREADS` defaults to 3. This is recommended for the Pi 5 to allow you to still use the device for other tasks and manage thermals. Set to 4 for max performance.

3.  **Run (Background)**:
    ```bash
    ./scripts/start.sh
    ```
    This will start XMRig in the background using `nohup`. Logs are written to `logs/xmrig.log`.

4.  **Check Status**:
    ```bash
    ./scripts/status.sh
    ```

5.  **Stop**:
    ```bash
    ./scripts/stop.sh
    ```

## Usage

### Foreground Mode
To test your configuration or see immediate output:
```bash
./scripts/start.sh --foreground
```
(Press `Ctrl+C` to stop)

### Background Mode (Default)
Running `./scripts/start.sh` without arguments creates a background process. It saves a PID file to `run/xmrig.pid`.

### Systemd Service (Auto-start on boot)
To install XMRig as a system service so it runs automatically on boot:

1.  Configure `.env` as usual.
2.  Run the install script:
    ```bash
    sudo ./scripts/install-service.sh
    ```
    *This copies your `.env` to `/etc/xmrig.env` (securely) and installs the systemd unit.*

3.  Manage the service:
    ```bash
    sudo systemctl start xmrig
    sudo systemctl status xmrig
    sudo systemctl stop xmrig
    ```
    To view service logs: `journalctl -u xmrig -f`

## Configuration

All configuration is handled via the `.env` file.

| Variable | Description | Default |
|----------|-------------|---------|
| `XMRIG_BIN` | Path to xmrig binary | `~/xmrig/build/xmrig` |
| `POOL` | Mining pool address | `gulf.moneroocean.stream:10128` |
| `WALLET` | Monero wallet address | (Required) |
| `RIG_ID` | Worker name | `pi5` |
| `THREADS` | CPU threads to use | `3` |
| `EXTRA_ARGS`| Additional XMRig flags | `--randomx-no-numa` |

## Troubleshooting

*   **Process doesn't start**: Check `logs/xmrig.log`.
*   **"command not found"**: Ensure `XMRIG_BIN` in `.env` is correct and executable.
*   **Hashrate is low**: ensure huge pages are enabled (`sudo sysctl -w vm.nr_hugepages=1280` or run as root). Note that the systemd service runs as root by default to enable MSR hacks and huge pages. The `start.sh` script runs as your current user.

## License

MIT
