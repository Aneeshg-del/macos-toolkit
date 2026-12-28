# Changelog

Notable changes to `macos-toolkit`. No releases are published without maintainer approval.

## [0.2.0] — Unreleased (release prep)

### Added
- Privacy-first `--share` mode (`schema_version: 2`) emitting strictly allowlisted `key: value` output to stdout only ([docs/report-format.md](docs/report-format.md)).
- Extended `Storage` (GiB + KiB + APFS caveat), `Memory counters` (memory pressure level and swap usage), and narrowly filtered `Battery` fields (charge, power source, charging state, cycle count, neutral capacity ratio estimate — never raw `ioreg` dumps or serials).
- Optional `--ai-readiness` conservative local model memory-budget guidance (no downloads or provider calls).
- Bounded, read-only `--cleanup-preview` for a small fixed allowlist of user cache directories with symlink, non-directory, volume-boundary, and 50,000-entry guards ([docs/cleanup-preview.md](docs/cleanup-preview.md)).
- Bounded opt-in `--network` (`-n -c 4 -W 1000 -t 8`, no DNS, parseable ping summary, cautious interpretations, generic `--share` labels) and explicit `--network-quality` sub-option requiring `--network` ([docs/network-diagnostics.md](docs/network-diagnostics.md)).
- Synthetic offline fixture suite (`tests/fixtures.sh`), `AGENTS.md`, `docs/HANDOFF.md`, and deduplicated Linux + macOS GitHub Actions checks.

### Fixed
- Propagate `INT` (`130`) and `TERM` (`143`) exit codes from `run_network_section` through `collect_report` and `main`, restoring prior signal traps on both normal and interrupted exits.
- Interrupted reports no longer claim `report_status: complete` or `Report complete.` (they emit `report_status: interrupted` or `Report interrupted; output may be incomplete.`).

## [0.1.0] — Initial baseline
- Read-only `bin/mac-check` with local health summary, opt-in `--network` probes, `tests/smoke.sh`, and hosted macOS smoke checks.
