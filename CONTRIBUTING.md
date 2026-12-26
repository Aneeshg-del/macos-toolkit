# Contributing

Please open an issue describing the problem, macOS version and expected versus observed behavior. Redact account names, network details, commands containing credentials, and personal paths. Keep diagnostics read-only by default. For any new network probe, document its destination and require explicit opt-in. No telemetry, automatic cleanup or privilege escalation.

Changes should pass `bash tests/smoke.sh`. Use the system Bash 3.2-compatible syntax and keep dependencies minimal. Do not include third-party software, personal configuration or logs.
