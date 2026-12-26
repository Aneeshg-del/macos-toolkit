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
| `storage_total_kib` | Total capacity of target volume in KiB | `unavailable` |
| `storage_available_kib` | Available capacity of target volume in KiB | `unavailable` |
| `battery_charge` | Charge percentage (`0%`–`100%`) | `unavailable` |
| `report_status` | `complete` | — |
| `redaction_note` | Explicit caveat on externally appended text | — |

Optional sections (`--network`, etc.) add allowlisted keys documented alongside their respective flags.
