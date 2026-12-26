# AGENTS.md

Shared instructions for coding and review agents collaborating on `macos-toolkit`. Preserve existing repository rules and human maintainer decisions.

## Compatibility & safety invariants

- Shell: `/bin/bash` (**Bash 3.2** compatible — no `mapfile`, `readarray`, `declare -A`, `${var,,}`, or `|&`).
- Target platform: macOS 14+, Apple Silicon (`arm64`) and Intel (`x86_64`), optimized for 8 GB RAM Macs.
- Read-only diagnostics only: **no** `rm`, `mv`, `trash`, `chmod`, `chown`, `sudo`, automatic deletions, or settings changes.
- Zero additional runtime dependencies, telemetry, or paid APIs.
- No network probes unless the user explicitly passes `--network`.
- Never enable environment-variable command overrides in normal execution. Use fixture-based function tests in `tests/fixtures.sh`.
- Never expose usernames, hostnames, serials, UUIDs, raw IPs, SSIDs, private paths, or raw command stderr in `--share` mode.
- Do not merge PRs, push directly to `main`, or publish releases without explicit maintainer approval.

## Repository map

| Area | Path |
|---|---|
| Diagnostic CLI | `bin/mac-check` |
| Smoke test | `tests/smoke.sh` |
| Synthetic fixture & privacy tests | `tests/fixtures.sh` |
| Report schema docs | `docs/report-format.md` |
| Cleanup preview docs | `docs/cleanup-preview.md` |
| Network diagnostics docs | `docs/network-diagnostics.md` |
| CI workflow | `.github/workflows/ci.yml` |
| Handoff log | `docs/HANDOFF.md` |

## Verification

```sh
bash -n bin/mac-check
bash tests/smoke.sh
bash tests/fixtures.sh
```
