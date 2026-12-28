# macOS Toolkit

[![Smoke checks](https://github.com/Aneeshg-del/macos-toolkit/actions/workflows/ci.yml/badge.svg)](https://github.com/Aneeshg-del/macos-toolkit/actions/workflows/ci.yml)

A small collection of read-only Mac troubleshooting and productivity workflows, built from practical storage, battery, memory and network diagnostics. It runs with Apple's built-in command-line tools; no installer, administrator access, background process, or package manager is required.

## Quick start

Clone the repository, enter its folder, and run `bin/mac-check` directly with `/bin/bash`:

```sh
git clone https://github.com/Aneeshg-del/macos-toolkit.git
cd macos-toolkit

./bin/mac-check                    # Local health report (no network)
./bin/mac-check --share            # Allowlisted, privacy-filtered stdout report
./bin/mac-check --ai-readiness     # Adds conservative local model RAM guidance
./bin/mac-check --cleanup-preview  # Read-only cache size preview (never deletes)
```

The default report shows the macOS version and architecture, total/available filesystem space (GiB and KiB), physical memory, memory pressure level, swap usage, virtual memory counters, and battery details where available. It does not transmit anything, modify settings, remove files, read personal documents, or collect serial numbers. See [report format](docs/report-format.md) and [cleanup preview](docs/cleanup-preview.md).

For a connection problem, opt into bounded network testing:

```sh
./bin/mac-check --network                    # 4 bounded ICMP pings per target (no DNS)
./bin/mac-check --network --network-quality  # Also runs Apple networkQuality -s
```

`--network` checks a detected IPv4 default gateway, Cloudflare (`1.1.1.1`), and Google (`8.8.8.8`) with `-n` (no DNS), `-W 1000`, and `-t 8`. `--network-quality` requires `--network` because Apple's `networkQuality` has no portable timeout flag and can take 30–60 s and substantial data. Failure to receive ICMP replies is not by itself evidence of an ISP outage. See [network diagnostics](docs/network-diagnostics.md). Review any output before sharing it.

## Practical Mac productivity workflows

See [tool selection and precautions](docs/productivity.md) for the original maintainers' projects and manual-only operating recommendations. These apps are not bundled here.

## Compatibility and tests

Target: macOS 14 or later, Apple Silicon and Intel. Uses /bin/bash (including Apple's Bash 3.2) and system commands. Not an automatic cleaner or repair tool. Unavailable optional commands are skipped or reported.

Run `bash tests/smoke.sh` and `bash tests/fixtures.sh` to check Bash 3.2 syntax, CLI flags, privacy invariants, read-only cache preview bounds, and mocked network parsing. Hosted CI runs both scripts on Linux and macOS without live network probes.

## Contributing

Bug reports and reproducible suggestions are welcome. Please remove personal information, local file paths, network addresses and credentials from submitted logs. See [CONTRIBUTING.md](CONTRIBUTING.md).

Licensed under [MIT](LICENSE).
