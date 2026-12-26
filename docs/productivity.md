# Productivity workflows

These are independent tools, not applications authored by or redistributed with this repository. Download from the maintainers' official locations.

| Tool | Use | Official project |
| --- | --- | --- |
| Mole | Inspect disk usage and review cleanup candidates | https://github.com/tw93/Mole |
| Clop | Compress a copy of an image, video or PDF on demand | https://lowtechguys.com/clop |
| IINA | Local media playback | https://iina.io/ |
| Kokoro Voice | Optional on-device system text-to-speech extension | https://github.com/keyboardsamurai/kokoro-voice |

## Storage and network

Use `./bin/mac-check` first; it has no deletion capability. Treat available-space figures as estimates: APFS volumes share capacity, and caches and purgeable storage can change. Keep backups before any cleanup. In Mole, review candidate lists and paths before consciously approving deletion. Do not assume every cache or development directory is disposable.

For network trouble, compare gateway versus external probes with `./bin/mac-check --network`. Gateway loss can suggest a local Wi-Fi or router problem; external loss alone may also reflect ICMP filtering. Retest at different times and compare wired or alternative connections if possible.

## Optional apps

- Clop: begin with manual-only compression, test disposable copies, and check dimensions, quality, and original preservation.
- IINA: test a known local video and separate subtitle file before changing default file associations.
- Kokoro Voice: verify requirements and install only from the upstream project. Model weights and third-party audio are not included here.

None of these steps requires publishing your actual configurations, test media, installed app bundles, or private logs.
