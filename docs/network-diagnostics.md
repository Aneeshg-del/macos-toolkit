# Opt-in Network Diagnostics (`--network`)

Network probes are **strictly opt-in**. Default, `--help`, `--share`, `--ai-readiness`, and `--cleanup-preview` never call `route`, `ping`, or `networkQuality`.

## Destinations & approximate cost

| Probe | Destination | Data / time budget |
|---|---|---|
| `gateway` | Detected IPv4 default gateway (via `/sbin/route -n get -inet default`) | 4 ICMP packets (~<1 KB), `-W 1000`, `-t 8` (max 8 s) |
| `external_probe_a` | `1.1.1.1` (Cloudflare) | 4 ICMP packets (~<1 KB), `-n` (no DNS), max 8 s |
| `external_probe_b` | `8.8.8.8` (Google) | 4 ICMP packets (~<1 KB), `-n` (no DNS), max 8 s |
| `networkQuality` | Apple `networkQuality -s` (**only with `--network --network-quality`**) | **High:** typically 30–60 s and tens/hundreds of MB depending on link speed |

`--network-quality` is separated from `--network` because Apple's `networkQuality` has no portable timeout flag. Passing `--network-quality` without `--network` exits with code `2`.

## Interpreting results cautiously

- Missing metrics are reported as `unavailable` (never `0`).
- **Packet loss or `no_reply` alone does not prove an ISP outage:** home routers, corporate firewalls, or VPNs routinely drop or rate-limit ICMP.
- If the gateway shows `no_reply` while external probes return `ok`, the router likely filters local ICMP.
- In `--share` mode, local gateway IPs, SSIDs, hostnames, interface identifiers, and raw errors are omitted; probes use generic labels (`gateway`, `external_probe_a`, `external_probe_b`).
- Hosted CI never executes live network probes.
