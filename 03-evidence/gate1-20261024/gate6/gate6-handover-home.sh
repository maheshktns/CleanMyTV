#!/usr/bin/env bash
# gate6 handover for the Skyworth SW-22AE NF (SW6H, Android 11): make
# com.gathin.tvhome the only Home.
#
# SUPERSEDED: use gate6-two-phase.sh. This all-in-one version disables both
# packages in one run and is blocked from applying unless ALLOW_ALL_IN_ONE=1.
#
# Final package states:
#   com.google.android.apps.tv.launcherx          disabled-user (3)
#   com.google.android.tungsten.setupwraith       disabled-user (3)
#   com.gathin.tvhome                             left enabled/default, owns HOME
#
# This is a dry run unless BOTH are set:
#   APPLY=1 CONFIRM_GATE6_HANDOVER=YES
#
# Apply order:
#   1. verify gathin is installed/enabled and `am start -W` says Status: ok
#   2. capture the exact original package states, accessibility, and Wi-Fi owner
#   3. write the state file and recovery record, and verify the recovery script exists
#   4. disable setupwraith, then verify state 3
#   5. disable launcherx, then verify state 3
#   6. set gathin as HOME
#   7. verify resolved HOME and mFocusedApp, without a reboot
#
# On any failure after a change, every recovery step is run by gate6-recover-home.sh.
# If network ADB drops, remote recovery is impossible: the script prints the exact local
# commands and states that ADB/USB access is required. USB recovery is NOT verified.
#
# No uninstall, no pm clear, no reboot, and no package other than launcherx and setupwraith
# is changed. Accessibility is not touched by this script.
set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="${CLEANYOURTV_ROOT:-$(cd "$SCRIPT_DIR/../../.." && pwd)/CleanYourTV}"
: "${TV_HOST:?set TV_HOST to the TV IP address, e.g. TV_HOST=192.168.1.50 $0}"

PY="${PY:-$ROOT/tools/venv/bin/python}"
[ -x "$PY" ] || { echo "ERROR: missing $PY" >&2; exit 1; }
[ -f "$ROOT/tools/tv.py" ] || { echo "ERROR: missing $ROOT/tools/tv.py" >&2; exit 1; }
TV=("$PY" -I "$ROOT/tools/tv.py")

STOCK="com.google.android.apps.tv.launcherx"
STOCK_HOME="com.google.android.apps.tv.launcherx/.home.HomeActivity"
WIZARD="com.google.android.tungsten.setupwraith"
GATHIN="com.gathin.tvhome"
GATHIN_HOME="com.gathin.tvhome/.MainActivity"

RECOVER_SCRIPT="$SCRIPT_DIR/gate6-recover-home.sh"
STATE_DIR="$SCRIPT_DIR/state"
RECORD_DIR="$SCRIPT_DIR/recovery"
APPLY="${APPLY:-0}"
CONFIRM="${CONFIRM_GATE6_HANDOVER:-0}"
HOSTTAG="$(printf '%s' "$TV_HOST" | tr -c 'A-Za-z0-9._-' '_')"
STAMP="$(date +%Y%m%d-%H%M%S)"

HOME_BEFORE=""
LAUNCHERX_STATE=""
SETUPWRAITH_STATE=""
GATHIN_STATE=""
ACCESS_ENABLED=""
SERVICES=""
WIFI_OWNERS=""
GATHIN_PID_BEFORE=""
STATE=""
REC=""

say()  { printf '%s\n' "$*"; }
ok()   { printf 'ok: %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }

tvq() { "${TV[@]}" "$1" 2>/dev/null | tr -d '\r'; }

pkg_state() {
  local out line
  out="$(tvq "dumpsys package $1")" || return 1
  line="$(printf '%s\n' "$out" | awk '/User 0:/ && /installed=/ {print; exit}')"
  [ -n "$line" ] || return 1
  printf '%s\n' "$line" | sed -n 's/.*enabled=\([0-9][0-9]*\).*/\1/p'
}

is_installed() {
  tvq "pm list packages $1" | grep -qx "package:$1"
}

is_enabled() {
  tvq "pm list packages -e $1" | grep -qx "package:$1"
}

home_now() {
  tvq 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME' \
    | awk 'NF {last=$0} END {print last}'
}

focused_app() {
  tvq 'dumpsys activity activities' | awk '/mFocusedApp=/{print; exit}'
}

focused_is_gathin() {
  case "$1" in
    *"$GATHIN_HOME"*|*"$GATHIN/"*) return 0 ;;
    *) return 1 ;;
  esac
}

adb_alive() {
  [ "$(tvq 'echo gate6-ok')" = gate6-ok ]
}

wizard_restore_command() {
  case "${1:-}" in
    0) printf 'pm default-state --user 0 %s' "$WIZARD" ;;
    1) printf 'pm enable --user 0 %s' "$WIZARD" ;;
    2) printf 'pm disable --user 0 %s' "$WIZARD" ;;
    3) printf 'pm disable-user --user 0 %s' "$WIZARD" ;;
    4) printf 'pm disable-until-used --user 0 %s' "$WIZARD" ;;
    *) printf '# unknown original setupwraith state; inspect and restore by hand' ;;
  esac
}

launcherx_restore_command() {
  case "${1:-}" in
    0) printf 'pm default-state --user 0 %s' "$STOCK" ;;
    1) printf 'pm enable --user 0 %s' "$STOCK" ;;
    2) printf 'pm disable --user 0 %s' "$STOCK" ;;
    3) printf 'pm disable-user --user 0 %s' "$STOCK" ;;
    4) printf 'pm disable-until-used --user 0 %s' "$STOCK" ;;
    *) printf 'pm enable --user 0 %s' "$STOCK" ;;
  esac
}

print_local_recovery() {
  local lx_cmd sw_cmd
  lx_cmd="$(launcherx_restore_command "${LAUNCHERX_STATE:-1}")"
  sw_cmd="$(wizard_restore_command "${SETUPWRAITH_STATE:-0}")"
  printf '%s\n' \
    "---- gate6 local recovery commands ----" \
    "# Network ADB is required for these. If it is gone, use USB ADB;" \
    "# USB recovery has NOT been verified on this TV." \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'settings get secure enabled_accessibility_services'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'settings get secure accessibility_enabled'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py '$lx_cmd'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'cmd package set-home-activity --user 0 $STOCK_HOME'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n $STOCK_HOME'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py '$sw_cmd'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'cmd package set-home-activity --user 0 $STOCK_HOME'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'" \
    "# If accessibility names HomeKeyService, remove only those entries, then set" \
    "# accessibility_enabled to ${ACCESS_ENABLED:-0} (or 0 when no services remain)." \
    "# USB form of the same package steps:" \
    "adb devices" \
    "adb shell '$lx_cmd'" \
    "adb shell 'cmd package set-home-activity --user 0 $STOCK_HOME'" \
    "adb shell 'am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n $STOCK_HOME'" \
    "adb shell '$sw_cmd'" \
    "adb shell 'cmd package set-home-activity --user 0 $STOCK_HOME'" \
    "adb shell 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'" \
    "---------------------------------------"
}

abort_prechange() {
  printf 'ERROR: %s\n' "$*" >&2
  printf 'No package changes were made.\n' >&2
  exit 1
}

fail_after_change() {
  local reason="$1" rc=0
  printf 'ERROR: %s\n' "$reason" >&2
  if ! adb_alive; then
    printf 'ERROR: ADB is not answering at %s. This script cannot recover remotely.\n' "$TV_HOST" >&2
    printf 'ADB/USB access is required; run these from a local terminal:\n' >&2
    print_local_recovery >&2
    exit 1
  fi
  printf 'Running every recovery step through %s\n' "$RECOVER_SCRIPT" >&2
  TV_HOST="$TV_HOST" STATE_FILE="$STATE" bash "$RECOVER_SCRIPT"
  rc=$?
  if [ "$rc" -eq 0 ]; then
    printf 'Recovery reports complete. Do not reboot.\n' >&2
  else
    printf 'Recovery is INCOMPLETE (exit %d). Use the commands below; do not reboot.\n' "$rc" >&2
    print_local_recovery >&2
  fi
  exit 1
}

save_state_and_record() {
  local sw_cmd lx_cmd
  mkdir -p "$STATE_DIR" "$RECORD_DIR" || return 1
  STATE="$STATE_DIR/gate6-state-$HOSTTAG-$STAMP.env"
  REC="$RECORD_DIR/gate6-recovery-$HOSTTAG-$STAMP.txt"
  {
    printf 'GATE6_STATE=1\n'
    printf 'STAMP=%q\n' "$STAMP"
    printf 'TV_HOST=%q\n' "$TV_HOST"
    printf 'HOME_BEFORE=%q\n' "$HOME_BEFORE"
    printf 'LAUNCHERX_STATE=%q\n' "$LAUNCHERX_STATE"
    printf 'SETUPWRAITH_STATE=%q\n' "$SETUPWRAITH_STATE"
    printf 'GATHIN_STATE=%q\n' "$GATHIN_STATE"
    printf 'ACCESSIBILITY_ENABLED=%q\n' "$ACCESS_ENABLED"
    printf 'ENABLED_ACCESSIBILITY_SERVICES=%q\n' "$SERVICES"
    printf 'WIFI_OWNERS=%q\n' "$WIFI_OWNERS"
    printf 'STOCK_HOME=%q\n' "$STOCK_HOME"
    printf 'GATHIN_HOME=%q\n' "$GATHIN_HOME"
  } > "$STATE" || return 1

  sw_cmd="$(wizard_restore_command "$SETUPWRAITH_STATE")"
  lx_cmd="$(launcherx_restore_command "$LAUNCHERX_STATE")"
  {
    printf '%s\n' "# gate6 handover recovery for $TV_HOST ($STAMP)"
    printf '%s\n' "# Written before any package change. Use it only when the TV still answers ADB."
    printf '%s\n' "# If network ADB is gone, USB ADB is required; USB recovery is NOT verified."
    printf 'TV_HOST=%s STATE_FILE=%s bash %s\n' "$TV_HOST" "$STATE" "$RECOVER_SCRIPT"
    printf '%s\n' ""
    printf '%s\n' "# Manual equivalent, one command at a time (do not batch):"
    printf "TV_HOST=%s %s -I %s '%s'\n" "$TV_HOST" "$PY" "$ROOT/tools/tv.py" "$lx_cmd"
    printf "TV_HOST=%s %s -I %s 'cmd package set-home-activity --user 0 %s'\n" "$TV_HOST" "$PY" "$ROOT/tools/tv.py" "$STOCK_HOME"
    printf "TV_HOST=%s %s -I %s 'am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n %s'\n" "$TV_HOST" "$PY" "$ROOT/tools/tv.py" "$STOCK_HOME"
    printf "TV_HOST=%s %s -I %s '%s'\n" "$TV_HOST" "$PY" "$ROOT/tools/tv.py" "$sw_cmd"
    printf "TV_HOST=%s %s -I %s 'cmd package set-home-activity --user 0 %s'\n" "$TV_HOST" "$PY" "$ROOT/tools/tv.py" "$STOCK_HOME"
    printf "TV_HOST=%s %s -I %s 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'\n" "$TV_HOST" "$PY" "$ROOT/tools/tv.py"
    printf '%s\n' ""
    printf '%s\n' "# Accessibility: if enabled_accessibility_services names HomeKeyService, remove"
    printf '%s\n' "# only the entries containing HomeKeyService, then set accessibility_enabled to"
    printf '# %s when other services remain, or 0 when none remain.\n' "${ACCESS_ENABLED:-0}"
    printf '%s\n' "# Empty list only when HomeKeyService was the only service:"
    printf "%s\n" "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'settings get secure enabled_accessibility_services'"
    printf '%s\n' ""
    printf '%s\n' "# Captured before the handover:"
    printf '#   home=%s\n' "$HOME_BEFORE"
    printf '#   launcherx=%s setupwraith=%s gathin=%s\n' "$LAUNCHERX_STATE" "$SETUPWRAITH_STATE" "$GATHIN_STATE"
    printf '#   accessibility_enabled=%s services=%s\n' "$ACCESS_ENABLED" "${SERVICES:-none}"
    printf '#   wifi_cnames=%s\n' "${WIFI_OWNERS:-none}"
  } > "$REC" || return 1

  [ -s "$STATE" ] && [ -s "$REC" ]
}

dry_run() {
  say "gate6 handover DRY RUN: no changes will be made on the TV."
  say "Targets: launcherx=$STOCK_HOME setupwraith=$WIZARD gathin=$GATHIN_HOME"
  if adb_alive; then
    say "Current HOME: $(home_now)"
    say "Current launcherx state: $(pkg_state "$STOCK")"
    say "Current setupwraith state: $(pkg_state "$WIZARD")"
    say "Current gathin state: $(pkg_state "$GATHIN")"
    say "Current mFocusedApp: $(focused_app)"
    say "Current Wi-Fi creators: $(tvq 'dumpsys wifi' | grep -o 'cname=[^ ]*' | sort -u | tr '\n' ' ')"
  else
    say "TV not answering at $TV_HOST; current states were not read."
  fi
  say "Planned apply order:"
  say "  1. verify $GATHIN is installed/enabled and am start -W says Status: ok"
  say "  2. capture original states and the Wi-Fi owner"
  say "  3. write $STATE_DIR/gate6-state-... and a recovery record; verify $RECOVER_SCRIPT"
  say "  4. pm disable-user --user 0 $WIZARD; verify state 3"
  say "  5. pm disable-user --user 0 $STOCK; verify state 3"
  say "  6. cmd package set-home-activity --user 0 $GATHIN_HOME"
  say "  7. verify resolved HOME and mFocusedApp are gathin; verify process is stable"
  say "No reboot is needed or performed."
  say "Apply refuses to disable setupwraith if no Wi-Fi owner can be read, or if a saved"
  say "network belongs to setupwraith. Even then, Wi-Fi/ADB can drop; recovery is remote"
  say "only while ADB answers, and USB recovery is NOT verified."
  say "Run this with the TV awake and on its Home screen."
  say "To apply:"
  say "  APPLY=1 CONFIRM_GATE6_HANDOVER=YES TV_HOST=$TV_HOST bash $0"
  say "Recovery (already written): TV_HOST=$TV_HOST bash $RECOVER_SCRIPT"
}

if [ "$APPLY" != 1 ] || [ "$CONFIRM" != YES ]; then
  dry_run
  exit 0
fi

if [ "${ALLOW_ALL_IN_ONE:-0}" != 1 ]; then
  say "This all-in-one handover is superseded and is blocked from applying."
  say "Use: TV_HOST=$TV_HOST bash $SCRIPT_DIR/gate6-two-phase.sh phase-a"
  say "Then verify and run gate6-two-phase.sh phase-b."
  say "Deliberate override only: ALLOW_ALL_IN_ONE=1"
  exit 2
fi

[ -r "$RECOVER_SCRIPT" ] || abort_prechange "recovery script is missing or unreadable: $RECOVER_SCRIPT"
if ! adb_alive; then
  abort_prechange "the TV is not answering at $TV_HOST; check TV_HOST and the debugging prompt"
fi

HOME_BEFORE="$(home_now)"
LAUNCHERX_STATE="$(pkg_state "$STOCK")" || LAUNCHERX_STATE=""
SETUPWRAITH_STATE="$(pkg_state "$WIZARD")" || SETUPWRAITH_STATE=""
GATHIN_STATE="$(pkg_state "$GATHIN")" || GATHIN_STATE=""
ACCESS_ENABLED="$(tvq 'settings get secure accessibility_enabled')"
SERVICES="$(tvq 'settings get secure enabled_accessibility_services')"
WIFI_OWNERS="$(tvq 'dumpsys wifi' | grep -o 'cname=[^ ]*' | sort -u | tr '\n' ' ')"

[ -n "$LAUNCHERX_STATE" ] || abort_prechange "could not read launcherx enablement state"
[ -n "$SETUPWRAITH_STATE" ] || abort_prechange "could not read setupwraith enablement state"
[ -n "$GATHIN_STATE" ] || abort_prechange "could not read gathin enablement state"

if ! is_installed "$GATHIN"; then
  abort_prechange "$GATHIN is not installed"
fi
if ! is_enabled "$GATHIN"; then
  abort_prechange "$GATHIN is not enabled"
fi
case "$GATHIN_STATE" in
  0|1) ;;
  *) abort_prechange "$GATHIN is in enablement state $GATHIN_STATE, not enabled/default" ;;
esac

say "Current HOME: ${HOME_BEFORE:-unknown}"
say "Original states: launcherx=$LAUNCHERX_STATE setupwraith=$SETUPWRAITH_STATE gathin=$GATHIN_STATE"
say "Accessibility: enabled=${ACCESS_ENABLED:-unknown} services=${SERVICES:-none}"
say "Wi-Fi creators: ${WIFI_OWNERS:-none}"

if [ -z "$WIFI_OWNERS" ]; then
  abort_prechange "could not read saved-Wi-Fi owners (dumpsys wifi returned no cname=); refusing to disable setupwraith"
fi
case "$WIFI_OWNERS" in
  *setupwraith*)
    abort_prechange "setupwraith owns a saved Wi-Fi network; forget and re-join it in Settings before retrying" ;;
esac
say "Wi-Fi ownership check passed: no setupwraith-owned saved network."

say "Starting $GATHIN_HOME before any package change."
START_OUT="$(tvq "am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n $GATHIN_HOME")"
printf '%s\n' "$START_OUT"
if printf '%s\n' "$START_OUT" | grep -qi '^Error'; then
  abort_prechange "gathin printed an Error line; nothing was disabled"
fi
case "$START_OUT" in
  *'Status: ok'*) ;;
  *) abort_prechange "gathin did not report Status: ok; nothing was disabled" ;;
esac
GATHIN_PID_BEFORE="$(tvq 'pidof com.gathin.tvhome')"

if ! save_state_and_record; then
  abort_prechange "could not write the recovery state/record; nothing was disabled"
fi
say "State: $STATE"
say "Recovery record: $REC"
say "Recovery script: $RECOVER_SCRIPT"

say "Disabling setupwraith first: $WIZARD"
DISABLE_WIZARD_OUT="$(tvq "pm disable-user --user 0 $WIZARD")"
printf '%s\n' "$DISABLE_WIZARD_OUT"
SETUPWRAITH_STATE_AFTER="$(pkg_state "$WIZARD")"
if [ "$SETUPWRAITH_STATE_AFTER" != 3 ]; then
  fail_after_change "setupwraith state is '${SETUPWRAITH_STATE_AFTER:-unknown}', wanted 3"
fi
ok "setupwraith is disabled-user (3)"

say "Disabling launcherx: $STOCK"
DISABLE_STOCK_OUT="$(tvq "pm disable-user --user 0 $STOCK")"
printf '%s\n' "$DISABLE_STOCK_OUT"
LAUNCHERX_STATE_AFTER="$(pkg_state "$STOCK")"
if [ "$LAUNCHERX_STATE_AFTER" != 3 ]; then
  fail_after_change "launcherx state is '${LAUNCHERX_STATE_AFTER:-unknown}', wanted 3"
fi
ok "launcherx is disabled-user (3)"

say "Setting HOME to $GATHIN_HOME"
SETHOME_OUT="$(tvq "cmd package set-home-activity --user 0 $GATHIN_HOME")"
printf '%s\n' "$SETHOME_OUT"

RESOLVED="$(home_now)"
case "$RESOLVED" in
  "$GATHIN"/*) ok "HOME resolves to $RESOLVED" ;;
  *) fail_after_change "HOME resolves to '${RESOLVED:-unknown}', not $GATHIN_HOME" ;;
esac

FOCUSED="$(focused_app)"
if ! focused_is_gathin "$FOCUSED"; then
  say "mFocusedApp is not gathin yet; starting it once more."
  tvq "am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n $GATHIN_HOME" >/dev/null
  sleep 2
  FOCUSED="$(focused_app)"
fi
if ! focused_is_gathin "$FOCUSED"; then
  fail_after_change "mFocusedApp is '${FOCUSED:-unknown}', not $GATHIN_HOME"
fi
case "$FOCUSED" in
  *setupwraith/.RecoveryActivity*|*FallbackHome*)
    fail_after_change "mFocusedApp is $FOCUSED" ;;
esac
ok "mFocusedApp is gathin"

sleep 3

RESOLVED="$(home_now)"
case "$RESOLVED" in
  "$GATHIN"/*) ok "HOME still resolves to $RESOLVED after 3s" ;;
  *) fail_after_change "HOME changed to '${RESOLVED:-unknown}' after 3s" ;;
esac

FOCUSED="$(focused_app)"
if ! focused_is_gathin "$FOCUSED"; then
  fail_after_change "mFocusedApp changed to '${FOCUSED:-unknown}' after 3s"
fi
case "$FOCUSED" in
  *setupwraith/.RecoveryActivity*|*FallbackHome*)
    fail_after_change "mFocusedApp is $FOCUSED after 3s" ;;
esac

GATHIN_PID_AFTER="$(tvq 'pidof com.gathin.tvhome')"
if [ -z "$GATHIN_PID_AFTER" ]; then
  fail_after_change "gathin has no process after the handover"
fi
if [ -n "$GATHIN_PID_BEFORE" ] && [ "$GATHIN_PID_AFTER" != "$GATHIN_PID_BEFORE" ]; then
  fail_after_change "gathin restarted during the handover ($GATHIN_PID_BEFORE -> $GATHIN_PID_AFTER)"
fi
ok "gathin process is stable (pid $GATHIN_PID_AFTER)"

GATHIN_STATE_AFTER="$(pkg_state "$GATHIN")"
case "$GATHIN_STATE_AFTER" in
  0|1) ok "gathin is still enabled/default (state $GATHIN_STATE_AFTER)" ;;
  *) fail_after_change "gathin state changed to '${GATHIN_STATE_AFTER:-unknown}'" ;;
esac

if [ "$(pkg_state "$WIZARD")" != 3 ]; then
  fail_after_change "setupwraith did not stay at state 3"
fi
if [ "$(pkg_state "$STOCK")" != 3 ]; then
  fail_after_change "launcherx did not stay at state 3"
fi

say "Handover complete. launcherx=3 setupwraith=3 gathin=home."
say "Press Home on the physical remote and check D-pad navigation and Wi-Fi now."
say "Do not reboot to verify: a reboot is not required and is not performed here."
say "Rollback triggers: resolved HOME not gathin; mFocusedApp RecoveryActivity or"
say "FallbackHome; blank screen or launcher loop; launcher crash/restart; physical Home"
say "unavailable; remote navigation broken; Wi-Fi/ADB drops."
say "Recovery: TV_HOST=$TV_HOST STATE_FILE=$STATE bash $RECOVER_SCRIPT"
say "RISK: network ADB may disappear if setupwraith owned the saved Wi-Fi. USB recovery"
say "      is NOT verified on this TV; if ADB drops, ADB/USB access is required."
exit 0
