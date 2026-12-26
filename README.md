# macOS Toolkit

[![Smoke checks](https://github.com/Aneeshg-del/macos-toolkit/actions/workflows/ci.yml/badge.svg)](https://github.com/Aneeshg-del/macos-toolkit/actions/workflows/ci.yml)

A small collection of read-only Mac troubleshooting and productivity workflows, built from practical storage, battery, memory and network diagnostics. It runs with Apple's built-in command-line tools; no installer, administrator access, background process, or package manager is required.

## Quick start

Download or clone the repository, open Terminal in its folder, and run:

```sh
./bin/mac-check
```

The default report shows the macOS version and architecture, available filesystem space, physical memory, virtual memory counters, and battery percentage where available. It does not transmit anything, modify settings, remove files, read personal documents or collect serial numbers.

For a connection problem, opt into network testing:

```sh
./bin/mac-check --network
```

This additionally checks a detected IPv4 default gateway, pings Cloudflare (1.1.1.1) and Google (8.8.8.8), and runs Apple's networkQuality test if available. Network mode sends diagnostic traffic and may consume data. Failure to receive ICMP replies is not by itself evidence that the internet is down. Compare repeated measurements and run the test without VPN when appropriate. Review any output before sharing it.

## Practical Mac productivity workflows

See [tool selection and precautions](docs/productivity.md) for the original maintainers' projects and manual-only operating recommendations. These apps are not bundled here.

## Compatibility and tests

Target: macOS 14 or later, Apple Silicon and Intel. Uses /bin/bash (including Apple's Bash 3.2) and system commands. Not an automatic cleaner or repair tool. Unavailable optional commands are skipped or reported.

Run `bash tests/smoke.sh` to check syntax, help, and argument handling. On macOS it also runs the read-only health report. Network tests are opt-in. Hosted CI runs the smoke checks on macOS; it does not perform the opt-in network probes.

## Contributing

Bug reports and reproducible suggestions are welcome. Please remove personal information, local file paths, network addresses and credentials from submitted logs. See [CONTRIBUTING.md](CONTRIBUTING.md).

Licensed under [MIT](LICENSE).
