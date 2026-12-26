# Cleanup Candidate Preview (`--cleanup-preview`)

`bin/mac-check --cleanup-preview` is **strictly read-only**. It never deletes, moves, modifies, changes ownership, runs `sudo`, or prints deletion commands.

## Fixed allowlist

| Category ID | Relative path under `$HOME` | Notes |
|---|---|---|
| `user_caches` | `Library/Caches` | General app caches |
| `user_logs` | `Library/Logs` | App and user diagnostic logs |
| `xcode_derived_data` | `Library/Developer/Xcode/DerivedData` | Optional Xcode build cache (rebuilds take time/CPU) |
| `xcode_archives` | `Library/Developer/Xcode/Archives` | **Review only** — may hold release/dSYM archives needed for crash symbolication |
| `homebrew_cache` | `Library/Caches/Homebrew` | Subset of `user_caches` (do not double-count) |
| `pip_cache` | `Library/Caches/pip` | Subset of `user_caches` (do not double-count) |
| `npm_cache` | `.npm/_cacache` | Optional npm download cache |

Excluded by design: full-home or root scans, Documents/Desktop/Media, browser profiles, Keychains, Downloads, backups, Git repositories, AI model weights, and arbitrary app data.

## Safety guarantees

- Never follows symlinks on `$HOME`, checked relative parent components, or target directories (`skipped_symlink`). **Limitation:** symlinked ancestors *above* `$HOME` are not checked.
- Check-then-`du` is **not race-proof (TOCTOU)**; directories may change between inspection and measurement.
- Never crosses mounted volumes (`-xdev` / `du -P -x -s -k`).
- Skips missing directories (`missing`) and non-directories (`skipped_not_dir`).
- Stops safely on denied permissions and marks the result `partial` (also marks `partial` when `find` exits with a non-`SIGPIPE` error during enumeration).
- Caps enumeration at `50,000` entries per category (`skipped_bound_exceeded`). **Limitation:** an entry-count cap does **not** guarantee a hard wall-clock scan timeout on slow or heavily contended filesystems.
- `--share` emits category labels, status, observed KiB, and notes only — **no filenames or private paths**.

## APFS & manual review caveats

- **Observed disk usage ≠ guaranteed reclaimable bytes:** APFS snapshots, copy-on-write clones, hard links, and sparse files mean removing files may free less space than reported (or nothing immediately until snapshots purge).
- Clearing caches forces apps and build tools to re-download or recompile data, increasing CPU, battery, and network use.
- Review any directory manually inside Finder or the owning app's built-in settings before deciding whether to remove anything.
