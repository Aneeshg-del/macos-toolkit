# Report Format (`--share`, schema version 2)

`bin/mac-check --share` writes structured, allowlisted `key: value` lines to **stdout only** (no automatic uploads or file writes).

## Privacy contract

Every value in `--share` mode passes an explicit validator (numeric, fixed enum, version pattern, or bounded status token). On missing, failing, or malformed command output, the field emits `unavailable` rather than raw stdout or stderr.

Excluded by design:
- Usernames, hostnames, serial numbers, hardware UUIDs
- Raw IP addresses, gateway addresses, SSIDs, interface identifiers
- Device paths, mount labels, private absolute paths
- Process arguments, command lines, raw `ioreg`/`df`/`ping` dumps, arbitrary stderr

**Caveat:** `mac-check` only controls the fields it emits. There is **no redaction guarantee** for any text externally appended to a report before sharing. Always review output before posting publicly.

## Core fields (`schema_version: 2`)

| Key | Description | Fallback |
|---|---|---|
| `schema_version` | Integer format version (`2`) | — |
| `tool` | Tool identifier (`mac-check`) | — |
| `mode` | Report mode (`share`) | — |
| `os_version` | Numeric macOS version (e.g. `15.1.0`) | `unavailable` |
| `architecture` | `arm64`, `x86_64`, or `i386` | `unavailable` |
| `physical_memory_bytes` | Physical RAM in bytes | `unavailable` |
| `physical_memory_gib` | Physical RAM in binary GiB | `unavailable` |
| `memory_pressure_level` | `normal`, `warn`, or `critical` | `unavailable` |
| `swap_total_mib` | Total swap in MiB | `unavailable` |
| `swap_used_mib` | Used swap in MiB | `unavailable` |
| `storage_total_kib` | Total capacity of target volume in KiB | `unavailable` |
| `storage_available_kib` | Available capacity of target volume in KiB | `unavailable` |
| `storage_total_gib` | Total capacity in binary GiB | `unavailable` |
| `storage_available_gib` | Available capacity in binary GiB | `unavailable` |
| `battery_present` | `yes`, `no`, or `unknown` | `unknown` |
| `battery_charge` | Charge percentage (`0%`–`100%`) | `unavailable` |
| `battery_power_source` | `ac`, `battery`, or `unknown` | `unknown` |
| `battery_charging_state` | `charging`, `discharging`, `charged`, `not_charging`, or `unavailable` | `unavailable` |
| `battery_cycle_count` | Battery cycle count integer | `unavailable` |
| `battery_capacity_ratio_pct` | Observed max/design capacity percentage estimate (0–200; rejects mismatched >200% or zero design values) | `unavailable` |
| `battery_capacity_estimate` | Neutral label: `high_estimate` (≥80%), `moderate_estimate` (60–79%), `low_estimate` (<60%), `not_present` — **not Apple's service diagnosis** | `unavailable` |

> **Battery field caveat:** `AppleRawMaxCapacity`, `NominalChargeCapacity`, and `DesignCapacity` meanings and scaling vary across macOS releases and Apple Silicon vs. Intel hardware. The reported capacity ratio is an informational estimate only and does **not** replace macOS System Settings battery health or Apple's service diagnosis.
| `ai_readiness_tier` | Included only with `--ai-readiness` | `unavailable` |
| `ai_readiness_note` | Conservative caveat (with `--ai-readiness`) | — |
| `report_status` | `complete` | — |
| `redaction_note` | Explicit caveat on externally appended text | — |

Optional sections (`--cleanup-preview`, `--network`, etc.) add allowlisted keys documented alongside their respective flags. See [cleanup-preview.md](cleanup-preview.md) and [network-diagnostics.md](network-diagnostics.md).

## Network fields (with `--network`)

| Key | Description |
|---|---|
| `network_mode` | `opt_in_bounded_icmp` |
| `net_<probe>_status` | `ok`, `partial_loss`, `no_reply`, `timeout`, `unavailable`, or `skipped_no_gateway` (`<probe>` = `gateway`, `external_probe_a`, `external_probe_b`) |
| `net_<probe>_sent` / `_received` | Packet counts or `unavailable` |
| `net_<probe>_loss_pct` | Packet loss percentage or `unavailable` |
| `net_<probe>_rtt_{min,avg,max}_ms` | Round-trip milliseconds or `unavailable` |
| `net_interpretation` | Fixed cautious summary token |
| `net_network_quality_status` | `not_requested`, `completed`, `incomplete`, or `unavailable` |

## Cleanup preview fields (with `--cleanup-preview`)

| Key | Description |
|---|---|
| `cleanup_preview_mode` | `read_only_observed_usage` |
| `cleanup_preview_caveat` | `not_guaranteed_reclaimable_review_manually` |
| `cleanup_<category>_status` | `ok`, `missing`, `skipped_symlink`, `skipped_not_dir`, `skipped_bound_exceeded`, `partial`, or `unavailable` |
| `cleanup_<category>_kib` | Observed size in KiB or `unavailable` |
| `cleanup_<category>_note` | Fixed overlap/category note (no filenames or paths) |
