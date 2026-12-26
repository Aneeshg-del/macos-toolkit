#!/bin/bash
# Synthetic, offline fixture tests for bin/mac-check.
# Sources pure functions so normal execution never enables command overrides.
set -eu

root="$(cd "$(dirname "$0")/.." && pwd)"
script="$root/bin/mac-check"

pass_count=0
fail_count=0

ok() {
  pass_count=$((pass_count + 1))
  printf 'PASS: %s\n' "$1"
}

fail() {
  fail_count=$((fail_count + 1))
  printf 'FAIL: %s\n' "$1" >&2
}

assert_eq() {
  local name="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    ok "$name"
  else
    fail "$name (expected='$expected', actual='$actual')"
  fi
}

assert_contains() {
  local name="$1" needle="$2" haystack="$3"
  case "$haystack" in
    *"$needle"*) ok "$name" ;;
    *) fail "$name (missing '$needle')" ;;
  esac
}

assert_not_contains() {
  local name="$1" needle="$2" haystack="$3"
  case "$haystack" in
    *"$needle"*) fail "$name (unexpected '$needle')" ;;
    *) ok "$name" ;;
  esac
}

# 1. Bash 3.2 syntax check
if /bin/bash -n "$script" 2>/dev/null || bash -n "$script"; then
  ok "syntax check"
else
  fail "syntax check"
fi

# 2. CLI help and invalid/conflicting flags
if bash "$script" --help | grep -q 'Usage: mac-check'; then
  ok "--help exits 0 and prints usage"
else
  fail "--help output"
fi

for bad_args in "--nope" "--help --share" "--help --network"; do
  # shellcheck disable=SC2086
  if bash "$script" $bad_args >/dev/null 2>&1; then
    fail "expected exit 2 for '$bad_args'"
  else
    st=$?
    assert_eq "exit 2 for '$bad_args'" "2" "$st"
  fi
done

# 3. Source bin/mac-check for isolated fixture tests (no real network or system leakage).
# shellcheck source=../bin/mac-check
. "$script"

# Spy overrides inside test process ONLY; normal execution has zero override hooks.
FIXTURE_TMP="$(mktemp -d)"
trap 'rm -rf "$FIXTURE_TMP"' EXIT
SPY_LOG="$FIXTURE_TMP/net_calls"
: > "$SPY_LOG"

net_call_count() {
  /usr/bin/wc -l < "$SPY_LOG" 2>/dev/null | /usr/bin/tr -d ' ' 2>/dev/null || wc -l < "$SPY_LOG" | tr -d ' '
}

reset_spy() {
  : > "$SPY_LOG"
}

FIXTURE_OS="Darwin"
FIXTURE_VER="15.2.1"
FIXTURE_ARCH="arm64"
FIXTURE_MEM="8589934592"
FIXTURE_DF="Filesystem 1024-blocks Used Available Capacity Mounted on
/dev/diskSECRET 239331776 140000000 99331776 59% /Users/SECRET_USER/Mount"
FIXTURE_VM="Mach Virtual Memory Statistics: (page size of 16384 bytes)
Pages free: 4000."
FIXTURE_BATT="Now drawing from 'Battery Power'
 -InternalBattery-0 (id=SECRET_UUID)	84%; discharging; 3:12 remaining"

FIXTURE_PRESSURE="2"
FIXTURE_SWAP="total = 6144.00M  used = 5059.00M  free = 1085.00M  (encrypted)"
FIXTURE_IOREG='  "BatteryInstalled" = Yes
  "Serial" = "SECRET_SERIAL_12345"
  "DeviceName" = "SECRET_DEVICE"
  "CycleCount" = 142
  "DesignCapacity" = 5100
  "AppleRawMaxCapacity" = 4680'

run_cmd() {
  case "$1" in
    /usr/bin/uname)
      if [ "${2:-}" = "-s" ]; then printf '%s\n' "$FIXTURE_OS"; else printf '%s\n' "$FIXTURE_ARCH"; fi
      ;;
    /usr/bin/sw_vers) printf '%s\n' "$FIXTURE_VER" ;;
    /usr/sbin/sysctl)
      case "${3:-}" in
        hw.memsize) printf '%s\n' "$FIXTURE_MEM" ;;
        kern.memorystatus_vm_pressure_level) printf '%s\n' "$FIXTURE_PRESSURE" ;;
        vm.swapusage) printf '%s\n' "$FIXTURE_SWAP" ;;
        *) return 1 ;;
      esac
      ;;
    /bin/df) printf '%s\n' "$FIXTURE_DF" ;;
    /usr/bin/vm_stat) printf '%s\n' "$FIXTURE_VM" ;;
    /usr/bin/pmset) printf '%s\n' "$FIXTURE_BATT" ;;
    /usr/sbin/ioreg) printf '%s\n' "$FIXTURE_IOREG" ;;
    *) return 1 ;;
  esac
}

run_net_cmd() {
  printf '%s\n' "$1" >> "$SPY_LOG"
  return 1
}

# 4. Non-Darwin behavior retained
FIXTURE_OS="Linux"
if main >/dev/null 2>&1; then
  fail "non-Darwin should fail"
else
  assert_eq "non-Darwin exits 1" "1" "$?"
fi
FIXTURE_OS="Darwin"

# 5. Default mode makes zero network calls
reset_spy
out_default="$(main)"
assert_eq "default makes 0 network calls" "0" "$(net_call_count)"
assert_contains "default has System section" "=== System ===" "$out_default"
assert_contains "default has Storage section" "=== Storage ===" "$out_default"
assert_contains "default has Memory counters section" "=== Memory counters ===" "$out_default"
assert_contains "default has Battery section" "=== Battery ===" "$out_default"

# 6. --share privacy sentinel test (normal data)
reset_spy
out_share="$(main --share)"
assert_eq "--share makes 0 network calls" "0" "$(net_call_count)"
assert_contains "--share schema_version" "schema_version: 2" "$out_share"
assert_contains "--share os_version" "os_version: 15.2.1" "$out_share"
assert_contains "--share architecture" "architecture: arm64" "$out_share"
assert_contains "--share physical_memory_bytes" "physical_memory_bytes: 8589934592" "$out_share"
assert_contains "--share storage_total_kib" "storage_total_kib: 239331776" "$out_share"
assert_contains "--share storage_available_kib" "storage_available_kib: 99331776" "$out_share"
assert_contains "--share battery_charge" "battery_charge: 84%" "$out_share"
for sentinel in "diskSECRET" "SECRET_USER" "SECRET_UUID" "/Users/" "192.168." "Battery Power"; do
  assert_not_contains "--share excludes $sentinel" "$sentinel" "$out_share"
done

# 7. --share malformed/missing data falls back to unavailable (never raw output)
FIXTURE_VER="SERIAL_XYZ999"
FIXTURE_ARCH="MY_HOSTNAME.local"
FIXTURE_MEM="not_a_number SECRET_STDERR"
FIXTURE_DF="corrupt df SERIAL_ABC /Users/private"
FIXTURE_BATT="150%; UUID=DEAD-BEEF"
out_bad="$(main --share)"
assert_contains "malformed os_version fallback" "os_version: unavailable" "$out_bad"
assert_contains "malformed arch fallback" "architecture: unavailable" "$out_bad"
assert_contains "malformed mem fallback" "physical_memory_bytes: unavailable" "$out_bad"
assert_contains "malformed storage total fallback" "storage_total_kib: unavailable" "$out_bad"
assert_contains "malformed storage avail fallback" "storage_available_kib: unavailable" "$out_bad"
assert_contains "malformed battery fallback" "battery_charge: unavailable" "$out_bad"
for sentinel in "SERIAL_XYZ999" "MY_HOSTNAME" "SECRET_STDERR" "SERIAL_ABC" "/Users/private" "DEAD-BEEF"; do
  assert_not_contains "malformed --share excludes $sentinel" "$sentinel" "$out_bad"
done

# 8. Issue #2: 8 GB arm64 AI readiness, memory pressure, swap, battery health & privacy
FIXTURE_VER="15.2.1"
FIXTURE_ARCH="arm64"
FIXTURE_MEM="8589934592"
FIXTURE_DF="Filesystem 1024-blocks Used Available Capacity Mounted on
/dev/disk3s5 239331776 140000000 99331776 59% /System/Volumes/Data"
FIXTURE_PRESSURE="2"
FIXTURE_SWAP="total = 6144.00M  used = 5059.00M  free = 1085.00M  (encrypted)"
FIXTURE_BATT="Now drawing from 'Battery Power'
 -InternalBattery-0 (id=SECRET_UUID)	84%; discharging; 3:12 remaining"
FIXTURE_IOREG='  "BatteryInstalled" = Yes
  "Serial" = "SECRET_SERIAL_12345"
  "DeviceName" = "SECRET_DEVICE"
  "CycleCount" = 142
  "DesignCapacity" = 5100
  "AppleRawMaxCapacity" = 4680'
reset_spy
out_ai8="$(main --share --ai-readiness)"
assert_eq "--share --ai-readiness makes 0 network calls" "0" "$(net_call_count)"
assert_contains "8GB memory_pressure warn" "memory_pressure_level: warn" "$out_ai8"
assert_contains "8GB swap total" "swap_total_mib: 6144.00" "$out_ai8"
assert_contains "8GB swap used" "swap_used_mib: 5059.00" "$out_ai8"
assert_contains "8GB storage gib" "storage_available_gib: 94.7" "$out_ai8"
assert_contains "8GB battery cycles" "battery_cycle_count: 142" "$out_ai8"
assert_contains "8GB battery ratio pct" "battery_capacity_ratio_pct: 91" "$out_ai8"
assert_contains "8GB battery neutral high_estimate" "battery_capacity_estimate: high_estimate" "$out_ai8"
assert_not_contains "no service_recommended claim" "service_recommended" "$out_ai8"
assert_contains "8GB ai readiness tier" "ai_readiness_tier: constrained_8gb_small_quantized_1b_4b" "$out_ai8"
assert_not_contains "ioreg serial stripped" "SECRET_SERIAL_12345" "$out_ai8"
assert_not_contains "ioreg device stripped" "SECRET_DEVICE" "$out_ai8"

# 9. Higher RAM Intel desktop without battery
FIXTURE_ARCH="x86_64"
FIXTURE_MEM="25769803776"
FIXTURE_PRESSURE="1"
FIXTURE_SWAP="total = 0.00M  used = 0.00M  free = 0.00M"
FIXTURE_BATT="Now drawing from 'AC Power'"
FIXTURE_IOREG='  "BatteryInstalled" = No'
out_desk="$(main --share --ai-readiness)"
assert_contains "desktop intel arch" "architecture: x86_64" "$out_desk"
assert_contains "desktop 24GB tier" "ai_readiness_tier: comfortable_24_32gb_quantized_14b" "$out_desk"
assert_contains "desktop pressure normal" "memory_pressure_level: normal" "$out_desk"
assert_contains "desktop battery not_present" "battery_capacity_estimate: not_present" "$out_desk"

# 10. Weird / missing pressure, swap, ioreg output
FIXTURE_PRESSURE="weird"
FIXTURE_SWAP="not swap"
FIXTURE_IOREG='  "CycleCount" = -5
  "DesignCapacity" = 0
  "AppleRawMaxCapacity" = abc'
out_weird="$(main --share --ai-readiness)"
assert_contains "weird pressure unavailable" "memory_pressure_level: unavailable" "$out_weird"
assert_contains "weird swap total unavailable" "swap_total_mib: unavailable" "$out_weird"
assert_contains "weird battery estimate unavailable" "battery_capacity_estimate: unavailable" "$out_weird"

# 10b. Neutral capacity estimate bands & mismatched >200% ratio rejection
assert_eq "ratio 70% moderate_estimate" "70 moderate_estimate" "$(estimate_battery_capacity_ratio 5000 3500)"
assert_eq "ratio 55% low_estimate" "55 low_estimate" "$(estimate_battery_capacity_ratio 5000 2750)"
assert_eq "ratio >200% mismatched unavailable" "unavailable unavailable" "$(estimate_battery_capacity_ratio 1000 2500)"

# 11. Issue #3: Bounded read-only cleanup preview on synthetic home tree
syn_home="$FIXTURE_TMP/syn_home"
ext_dir="$FIXTURE_TMP/external_secret"
mkdir -p "$syn_home/Library/Caches/Homebrew" "$syn_home/Library/Logs" "$syn_home/.npm" "$ext_dir"
# Synthetic payload (~64 KiB) + special filename with spaces/newline
dd if=/dev/zero of="$syn_home/Library/Caches/Homebrew/blob.bin" bs=1024 count=64 >/dev/null 2>&1
printf 'special\n' > "$syn_home/Library/Logs/space name"$'\n'"line.log"
# External directory target symlink escape (MUST be skipped!)
printf 'SECRET_EXT\n' > "$ext_dir/secret.txt"
ln -s "$ext_dir" "$syn_home/Library/Caches/pip"
# Non-directory where directory expected (MUST be skipped_not_dir!)
printf 'not a dir\n' > "$syn_home/.npm/_cacache"
# Unreadable subdirectory inside xcode_derived_data (skip chmod assertion if running as root)
mkdir -p "$syn_home/Library/Developer/Xcode/DerivedData/locked"
printf 'x\n' > "$syn_home/Library/Developer/Xcode/DerivedData/locked/item"
before_snap="$(find -P "$syn_home" -print | sort)"
reset_spy
# Call real run_cmd for du inside cleanup preview only; restore mock afterwards.
run_cmd() {
  case "$1" in
    /usr/bin/du|du) "$@" ;;
    /usr/bin/uname) if [ "${2:-}" = "-s" ]; then printf '%s\n' "Darwin"; else printf '%s\n' "arm64"; fi ;;
    *) return 1 ;;
  esac
}
out_cp="$(run_cleanup_preview 1 "$syn_home")"
assert_eq "cleanup preview makes 0 network calls" "0" "$(net_call_count)"
assert_contains "cleanup user_caches ok" "cleanup_user_caches_status: ok" "$out_cp"
assert_contains "cleanup user_logs ok" "cleanup_user_logs_status: ok" "$out_cp"
assert_contains "cleanup homebrew_cache subset note" "cleanup_homebrew_cache_note: subset_of_user_caches" "$out_cp"
assert_contains "cleanup pip symlink skipped" "cleanup_pip_cache_status: skipped_symlink" "$out_cp"
assert_contains "cleanup npm not dir skipped" "cleanup_npm_cache_status: skipped_not_dir" "$out_cp"
assert_contains "cleanup xcode_archives missing" "cleanup_xcode_archives_status: missing" "$out_cp"
assert_not_contains "cleanup --share hides syn_home path" "$syn_home" "$out_cp"
assert_not_contains "cleanup --share hides special filename" "space name" "$out_cp"
assert_not_contains "cleanup --share hides external target" "external_secret" "$out_cp"
assert_not_contains "cleanup emits no rm directive" "rm -" "$out_cp"
hb_kib="$(printf '%s\n' "$out_cp" | awk -F': ' '/^cleanup_homebrew_cache_kib:/ {print $2}')"
if [[ "$hb_kib" =~ ^[0-9]+$ ]] && [ "$hb_kib" -ge 64 ] && [ "$hb_kib" -le 128 ]; then
  ok "cleanup homebrew size within expected KiB bounds ($hb_kib)"
else
  fail "cleanup homebrew size out of bounds ($hb_kib)"
fi
# Test unreadable subdirectory yields partial status when non-root
if [ "$(id -u)" -ne 0 ]; then
  chmod 000 "$syn_home/Library/Developer/Xcode/DerivedData/locked"
  out_partial="$(run_cleanup_preview 1 "$syn_home")"
  chmod 755 "$syn_home/Library/Developer/Xcode/DerivedData/locked"
  assert_contains "cleanup unreadable dir yields partial" "cleanup_xcode_derived_data_status: partial" "$out_partial"
fi
# Test symlinked base home refused
ln -s "$syn_home" "$FIXTURE_TMP/home_link"
out_link="$(run_cleanup_preview 1 "$FIXTURE_TMP/home_link")"
assert_contains "cleanup symlinked home refused" "cleanup_preview_status: home_unavailable_or_symlink" "$out_link"
# Test bounded entry cap triggers skipped_bound_exceeded
OLD_CAP="$CLEANUP_MAX_ENTRIES"
CLEANUP_MAX_ENTRIES=1
out_bound="$(run_cleanup_preview 1 "$syn_home")"
CLEANUP_MAX_ENTRIES="$OLD_CAP"
assert_contains "cleanup entry bound enforced" "cleanup_user_caches_status: skipped_bound_exceeded" "$out_bound"
# Verify before/after synthetic tree contents completely unchanged
after_snap="$(find -P "$syn_home" -print | sort)"
assert_eq "cleanup preview leaves fixture tree unchanged" "$before_snap" "$after_snap"
# Verify --help documents preview-only cleanup
if bash "$script" --help | grep -q 'never deletes'; then
  ok "--help notes preview-only cleanup"
else
  fail "--help missing preview-only note"
fi

# 12. Issue #4: Opt-in network diagnostics fixtures (zero live network traffic)
if bash "$script" --network-quality >/dev/null 2>&1; then
  fail "--network-quality without --network should fail"
else
  assert_eq "--network-quality requires --network (exit 2)" "2" "$?"
fi

# Restore mock run_cmd for network fixture tests
run_cmd() {
  case "$1" in
    /usr/bin/uname) if [ "${2:-}" = "-s" ]; then printf '%s\n' "Darwin"; else printf '%s\n' "arm64"; fi ;;
    /usr/bin/sw_vers) printf '%s\n' "15.2.1" ;;
    /usr/sbin/sysctl)
      case "${3:-}" in
        hw.memsize) printf '%s\n' "8589934592" ;;
        kern.memorystatus_vm_pressure_level) printf '%s\n' "1" ;;
        vm.swapusage) printf '%s\n' "total = 1024.00M  used = 128.00M  free = 896.00M" ;;
        *) return 1 ;;
      esac
      ;;
    /bin/df) printf '%s\n' "$FIXTURE_DF" ;;
    /usr/bin/vm_stat) printf '%s\n' "$FIXTURE_VM" ;;
    /usr/bin/pmset) printf '%s\n' "Now drawing from 'AC Power'" ;;
    /usr/sbin/ioreg) printf '%s\n' '  "BatteryInstalled" = No' ;;
    *) return 1 ;;
  esac
}

PING_OK='PING 1.1.1.1 (1.1.1.1): 56 data bytes
--- 1.1.1.1 ping statistics ---
4 packets transmitted, 4 packets received, 0.0% packet loss
round-trip min/avg/max/stddev = 10.2/12.5/15.8/1.9 ms'

PING_PARTIAL='--- 8.8.8.8 ping statistics ---
4 packets transmitted, 2 packets received, 50.0% packet loss
round-trip min/avg/max/stddev = 20.0/25.0/30.0/5.0 ms'

PING_LOSS='--- 192.168.1.1 ping statistics ---
4 packets transmitted, 0 packets received, 100.0% packet loss'

FIXTURE_ROUTE="   route to: default
    gateway: 192.168.1.1
  interface: en0
SECRET_SSID=OfficeWiFi"

run_net_cmd() {
  printf '%s\n' "$1" >> "$SPY_LOG"
  case "$1" in
    /sbin/route) printf '%s\n' "$FIXTURE_ROUTE" ;;
    /sbin/ping)
      local tgt="" a
      for a in "$@"; do tgt="$a"; done
      case "$tgt" in
        192.168.1.1) printf '%s\n' "$PING_LOSS"; return 2 ;;
        1.1.1.1) printf '%s\n' "$PING_OK"; return 0 ;;
        8.8.8.8) printf '%s\n' "$PING_PARTIAL"; return 0 ;;
        *) return 1 ;;
      esac
      ;;
    /usr/bin/networkQuality) printf '%s\n' 'SECRET_NQ_RAW'; return 0 ;;
    *) return 1 ;;
  esac
}

reset_spy
out_net="$(main --share --network)"
assert_eq "--share --network invokes route+3 pings (4 calls, no nq)" "4" "$(net_call_count)"
assert_contains "net gateway no_reply" "net_gateway_status: no_reply" "$out_net"
assert_contains "net gateway 100% loss" "net_gateway_loss_pct: 100.0" "$out_net"
assert_contains "net gateway missing rtt is unavailable not 0" "net_gateway_rtt_avg_ms: unavailable" "$out_net"
assert_contains "net ext_a ok" "net_external_probe_a_status: ok" "$out_net"
assert_contains "net ext_a avg rtt" "net_external_probe_a_rtt_avg_ms: 12.5" "$out_net"
assert_contains "net ext_b partial_loss" "net_external_probe_b_status: partial_loss" "$out_net"
assert_contains "net ext_b loss_pct" "net_external_probe_b_loss_pct: 50.0" "$out_net"
assert_contains "net interp gw filtered" "net_interpretation: gateway_icmp_may_be_filtered_external_reachable" "$out_net"
assert_contains "net nq not_requested" "net_network_quality_status: not_requested" "$out_net"
for secret in "192.168.1.1" "en0" "OfficeWiFi" "SECRET_SSID" "SECRET_NQ_RAW"; do
  assert_not_contains "--share --network excludes $secret" "$secret" "$out_net"
done

# Gateway absent, timeout, and malformed ping (missing values must be unavailable, not 0)
FIXTURE_ROUTE="no default route"
run_net_cmd() {
  printf '%s\n' "$1" >> "$SPY_LOG"
  case "$1" in
    /sbin/route) printf '%s\n' "$FIXTURE_ROUTE"; return 1 ;;
    /sbin/ping)
      local tgt="" a
      for a in "$@"; do tgt="$a"; done
      case "$tgt" in
        1.1.1.1) printf '%s\n' 'garbled ping output SECRET_RAW'; return 142 ;;
        8.8.8.8) printf '%s\n' 'partial line only'; return 1 ;;
      esac
      ;;
  esac
}
reset_spy
out_net_fail="$(main --share --network)"
assert_contains "absent gateway skipped" "net_gateway_status: skipped_no_gateway" "$out_net_fail"
assert_contains "timeout ping classified timeout" "net_external_probe_a_status: timeout" "$out_net_fail"
assert_contains "timeout ping sent unavailable" "net_external_probe_a_sent: unavailable" "$out_net_fail"
assert_contains "malformed ping unavailable" "net_external_probe_b_status: unavailable" "$out_net_fail"
assert_contains "malformed ping recv unavailable" "net_external_probe_b_received: unavailable" "$out_net_fail"
assert_not_contains "malformed ping hides raw text" "SECRET_RAW" "$out_net_fail"

# 13. Interrupt trap restoration (normal exit and simulated INT/TERM in real child shells)
trap 'printf "ORIG_INT\n"' INT
trap 'printf "ORIG_TERM\n"' TERM
run_network_section 1 0 >/dev/null
assert_contains "INT trap restored on normal exit" "ORIG_INT" "$(trap -p INT)"
assert_contains "TERM trap restored on normal exit" "ORIG_TERM" "$(trap -p TERM)"
trap - INT TERM

int_out="$(bash -c '
  . "$1"
  trap "printf \"CALLER_INT\\n\"" INT
  trap "printf \"CALLER_TERM\\n\"" TERM
  run_net_cmd() {
    case "$1" in
      /sbin/route) kill -INT "$$"; sleep 0.05; return 130 ;;
      *) return 1 ;;
    esac
  }
  rc=0
  run_network_section 1 0 >/dev/null 2>&1 || rc=$?
  printf "RC=%s INT=%s TERM=%s\n" "$rc" "$(trap -p INT)" "$(trap -p TERM)"
' _ "$script")"
assert_contains "INT trap restored on interrupt" "CALLER_INT" "$int_out"
assert_contains "TERM trap restored on interrupt" "CALLER_TERM" "$int_out"
assert_contains "INT returns 130 from run_network_section" "RC=130" "$int_out"

# 14. End-to-end INT/TERM propagation through collect_report -> main (no false completion)
e2e_int_rc=0
e2e_int_out="$(bash -c '
  . "$1"
  run_cmd() {
    case "$1" in
      /usr/bin/uname) if [ "${2:-}" = "-s" ]; then printf "Darwin\n"; else printf "arm64\n"; fi ;;
      /usr/bin/sw_vers) printf "15.2.1\n" ;;
      /usr/sbin/sysctl) printf "8589934592\n" ;;
      *) return 1 ;;
    esac
  }
  run_net_cmd() {
    case "$1" in
      /sbin/route) kill -INT "$$"; sleep 0.05; return 130 ;;
      *) return 1 ;;
    esac
  }
  main --share --network 2>/dev/null
' _ "$script")" || e2e_int_rc=$?
assert_eq "main --share --network INT exits 130" "130" "$e2e_int_rc"
assert_contains "interrupted --share reports interrupted" "report_status: interrupted" "$e2e_int_out"
assert_not_contains "interrupted --share never claims complete" "report_status: complete" "$e2e_int_out"

e2e_term_rc=0
e2e_term_out="$(bash -c '
  . "$1"
  run_cmd() {
    case "$1" in
      /usr/bin/uname) if [ "${2:-}" = "-s" ]; then printf "Darwin\n"; else printf "arm64\n"; fi ;;
      /usr/bin/sw_vers) printf "15.2.1\n" ;;
      /usr/sbin/sysctl) printf "8589934592\n" ;;
      *) return 1 ;;
    esac
  }
  run_net_cmd() {
    case "$1" in
      /sbin/route) kill -TERM "$$"; sleep 0.05; return 143 ;;
      *) return 1 ;;
    esac
  }
  main --network 2>/dev/null
' _ "$script")" || e2e_term_rc=$?
assert_eq "main --network TERM exits 143" "143" "$e2e_term_rc"
assert_contains "terminated default reports interrupted" "Report interrupted; output may be incomplete." "$e2e_term_out"
assert_not_contains "terminated default never claims complete" "Report complete." "$e2e_term_out"

# 15. INT/TERM during optional networkQuality propagates exit code, restores traps, no false completion
nq_int_rc=0
nq_int_out="$(bash -c '
  . "$1"
  has_network_quality() { return 0; }
  trap "printf \"CALLER_INT\\n\"" INT
  trap "printf \"CALLER_TERM\\n\"" TERM
  run_cmd() {
    case "$1" in
      /usr/bin/uname) if [ "${2:-}" = "-s" ]; then printf "Darwin\n"; else printf "arm64\n"; fi ;;
      /usr/bin/sw_vers) printf "15.2.1\n" ;;
      /usr/sbin/sysctl) printf "8589934592\n" ;;
      *) return 1 ;;
    esac
  }
  run_net_cmd() {
    case "$1" in
      /sbin/route) printf "no default route\n"; return 1 ;;
      /sbin/ping) printf "4 packets transmitted, 4 packets received, 0.0%% packet loss\nround-trip min/avg/max/stddev = 10.0/12.0/14.0/1.0 ms\n"; return 0 ;;
      /usr/bin/networkQuality) kill -INT "$$"; sleep 0.05; return 130 ;;
      *) return 1 ;;
    esac
  }
  main --share --network --network-quality 2>/dev/null
  rc=$?
  printf "TRAP_INT=%s TRAP_TERM=%s\n" "$(trap -p INT)" "$(trap -p TERM)"
  exit "$rc"
' _ "$script")" || nq_int_rc=$?
assert_eq "networkQuality INT exits 130" "130" "$nq_int_rc"
assert_contains "networkQuality INT reports interrupted" "report_status: interrupted" "$nq_int_out"
assert_not_contains "networkQuality INT omits nq status" "net_network_quality_status:" "$nq_int_out"
assert_not_contains "networkQuality INT never claims complete" "report_status: complete" "$nq_int_out"
assert_contains "networkQuality INT restores INT trap" "CALLER_INT" "$nq_int_out"
assert_contains "networkQuality INT restores TERM trap" "CALLER_TERM" "$nq_int_out"

nq_term_rc=0
nq_term_out="$(bash -c '
  . "$1"
  has_network_quality() { return 0; }
  trap "printf \"CALLER_INT\\n\"" INT
  trap "printf \"CALLER_TERM\\n\"" TERM
  run_cmd() {
    case "$1" in
      /usr/bin/uname) if [ "${2:-}" = "-s" ]; then printf "Darwin\n"; else printf "arm64\n"; fi ;;
      /usr/bin/sw_vers) printf "15.2.1\n" ;;
      /usr/sbin/sysctl) printf "8589934592\n" ;;
      *) return 1 ;;
    esac
  }
  run_net_cmd() {
    case "$1" in
      /sbin/route) printf "no default route\n"; return 1 ;;
      /sbin/ping) printf "4 packets transmitted, 4 packets received, 0.0%% packet loss\nround-trip min/avg/max/stddev = 10.0/12.0/14.0/1.0 ms\n"; return 0 ;;
      /usr/bin/networkQuality) kill -TERM "$$"; sleep 0.05; return 143 ;;
      *) return 1 ;;
    esac
  }
  main --network --network-quality 2>/dev/null
  rc=$?
  printf "TRAP_INT=%s TRAP_TERM=%s\n" "$(trap -p INT)" "$(trap -p TERM)"
  exit "$rc"
' _ "$script")" || nq_term_rc=$?
assert_eq "networkQuality TERM exits 143" "143" "$nq_term_rc"
assert_contains "networkQuality TERM reports interrupted" "Report interrupted; output may be incomplete." "$nq_term_out"
assert_not_contains "networkQuality TERM omits incomplete message" "networkQuality did not complete." "$nq_term_out"
assert_not_contains "networkQuality TERM never claims complete" "Report complete." "$nq_term_out"
assert_contains "networkQuality TERM restores INT trap" "CALLER_INT" "$nq_term_out"
assert_contains "networkQuality TERM restores TERM trap" "CALLER_TERM" "$nq_term_out"

printf '\nFixture summary: %d passed, %d failed\n' "$pass_count" "$fail_count"
[ "$fail_count" -eq 0 ]
