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
assert_contains "8GB battery condition good" "battery_condition_estimate: good" "$out_ai8"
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
assert_contains "desktop battery not_present" "battery_condition_estimate: not_present" "$out_desk"

# 10. Weird / missing pressure, swap, ioreg output
FIXTURE_PRESSURE="weird"
FIXTURE_SWAP="not swap"
FIXTURE_IOREG='  "CycleCount" = -5
  "DesignCapacity" = 0
  "AppleRawMaxCapacity" = abc'
out_weird="$(main --share --ai-readiness)"
assert_contains "weird pressure unavailable" "memory_pressure_level: unavailable" "$out_weird"
assert_contains "weird swap total unavailable" "swap_total_mib: unavailable" "$out_weird"
assert_contains "weird battery condition unavailable" "battery_condition_estimate: unavailable" "$out_weird"

printf '\nFixture summary: %d passed, %d failed\n' "$pass_count" "$fail_count"
[ "$fail_count" -eq 0 ]
