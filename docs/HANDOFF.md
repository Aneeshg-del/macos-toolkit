# Agent Handoff Log

Structured handoff log for agents and human maintainers collaborating on `macos-toolkit`. Never commit credentials, personal data, private absolute paths, raw device serials, or unverified test claims.

## Conventions

- Branch off `main` (e.g., `feat/v0.2-diagnostics`).
- Preserve Bash 3.2 compatibility and read-only safety invariants listed in [AGENTS.md](../AGENTS.md).
- Record exact commands, exit codes, and pass/fail counts.
- Human maintainer approves merges and releases.

## Active handoffs

### 2026-12-26 — v0.2 diagnostics implementation (`feat/v0.2-diagnostics`)

- **Base commit:** `fc098e1` (`main`)
- **Environment:** macOS 27.3 (`26C60`), `arm64`, 8 GB RAM, `/bin/bash` 3.2.57(1)-release
- **Commits (one per issue):**
  - `84ad72c` — Issue #1: `--share` privacy mode, fixture test foundation, `AGENTS.md`, `docs/HANDOFF.md`, `docs/report-format.md`, deduped CI
  - `786b5e7` — Issue #2: storage GiB, memory pressure & swap, filtered `ioreg` battery fields, `--ai-readiness`
  - `9b01fda` — Issue #3: bounded read-only `--cleanup-preview` with symlink/volume/entry-count guards & `docs/cleanup-preview.md`
  - `d28fcfe` — Issue #4: bounded opt-in `--network`, explicit `--network-quality`, parseable ping summary, cautious interpretations & `docs/network-diagnostics.md`
- **Verification (actual local results):**
  - `/bin/bash tests/smoke.sh` -> **PASS** (exit 0)
  - `/bin/bash tests/fixtures.sh` -> **PASS** (exit 0) — **93 passed, 0 failed**
  - `/bin/bash bin/mac-check --share --ai-readiness` -> **PASS** (exit 0, local M2 8 GB read-only smoke; no network)
- **Known limitations:**
  - Live `--network` and `--network-quality` probes were not executed (no live network in tests/CI).
  - Battery fields were unavailable inside the sandboxed AC-only local run (covered via synthetic laptop & desktop fixtures).
  - Intel (`x86_64`) and macOS 14/15 physical hardware were not tested locally (covered via synthetic fixtures and hosted macOS CI).
  - `--cleanup-preview` reports observed disk usage only; APFS snapshots/clones/hard links can reduce actually reclaimable space.
- **Approvals:**
  - Maintainer review and approval required before merging or publishing any release.

### 2026-12-26 — v0.2.0 release prep (`chore/v0.2.0-release-prep`)

- **Base commit:** `c4b9dd2` (`main`, post-merge of PR #5)
- **Verified baseline:** Post-merge `102/102` fixture checks passed on `c4b9dd2`.
- **Changes:**
  - Propagated `INT` (`130`) and `TERM` (`143`) exit codes from `run_network_section` through `collect_report` and `main`; prevented interrupted reports from claiming completion (`report_status: interrupted` / `Report interrupted; output may be incomplete.`).
  - Added targeted `INT`/`TERM` propagation and non-completion regression tests in `tests/fixtures.sh` (`109/109` passed locally, including Bash 3.2 trap-flag fix since `return` inside `trap` does not exit the enclosing function in Bash 3.2).
  - Added `CHANGELOG.md`, exact clone/run commands in `README.md`, and required `smoke.sh` + `fixtures.sh` in `CONTRIBUTING.md`.
- **Approvals:**
  - No merge, tag, or release performed; awaits maintainer review and approval.
