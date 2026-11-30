#!/usr/bin/env bash
# gate6 recovery: put the Skyworth SW-22AE NF (SW6H, Android 11) back on the
# stock Google TV Home.
#
# Restores, in this order:
#   1. accessibility, only if HomeKeyService is present (other services are preserved)
#   2. launcherx to the enablement state captured before the handover (currently enabled=1)
#   3. launcherx as HOME, then start it and verify HOME resolves to it
#   4. setupwraith to the enablement state captured before the handover (currently default 0)
#   5. HOME to launcherx again, then verify HOME resolves to it
#
# Every step is attempted even when an earlier one fails; the exit status is 1 and the
# output says INCOMPLETE when anything failed. No uninstall, no pm clear, no reboot, and
# no package other than launcherx and setupwraith is changed.
#
# Usage:
#   TV_HOST=192.168.1.50 bash gate6-recover-home.sh
#   TV_HOST=192.168.1.50 STATE_FILE=/path/to/gate6-state-....env bash gate6-recover-home.sh
#
# It talks to the TV over network ADB through tools/tv.py. If network ADB has already
# dropped, this script cannot recover remotely; the printed adb commands need USB ADB,
# and USB recovery has NOT been verified on this TV.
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

HOSTTAG="$(printf '%s' "$TV_HOST" | tr -c 'A-Za-z0-9._-' '_')"
STATE_DIR="${STATE_DIR:-$SCRIPT_DIR/state}"
STATE_FILE="${STATE_FILE:-}"
FAILURES=0

say() { printf '%s\n' "$*"; }
ok()  { printf 'ok: %s\n' "$*"; }
fail() {
  FAILURES=$((FAILURES + 1))
  printf 'FAIL: %s\n' "$*" >&2
}

tvq() { "${TV[@]}" "$1" 2>/dev/null | tr -d '\r'; }

pkg_state() {
  local out line
  out="$(tvq "dumpsys package $1")" || return 1
  line="$(printf '%s\n' "$out" | awk '/User 0:/ && /installed=/ {print; exit}')"
  [ -n "$line" ] || return 1
  printf '%s\n' "$line" | sed -n 's/.*enabled=\([0-9][0-9]*\).*/\1/p'
}

home_now() {
  tvq 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME' \
    | awk 'NF {last=$0} END {print last}'
}

focused_app() {
  tvq 'dumpsys activity activities' | awk '/mFocusedApp=/{print; exit}'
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

print_local_commands() {
  local lx_cmd sw_cmd
  lx_cmd="$(launcherx_restore_command "${ORIG_LAUNCHERX_STATE:-1}")"
  sw_cmd="$(wizard_restore_command "${ORIG_SETUPWRAITH_STATE:-0}")"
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
    "# accessibility_enabled to ${ORIG_ACCESSIBILITY_ENABLED:-0} (or 0 when no services remain)." \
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

restore_pkg_state() {
  local pkg="$1" want="$2" got
  case "$want" in
    0) tvq "pm default-state --user 0 $pkg" >/dev/null ;;
    1) tvq "pm enable --user 0 $pkg" >/dev/null ;;
    2) tvq "pm disable --user 0 $pkg" >/dev/null ;;
    3) tvq "pm disable-user --user 0 $pkg" >/dev/null ;;
    4) tvq "pm disable-until-used --user 0 $pkg" >/dev/null ;;
    ''|*[!0-9]*)
      fail "no captured enablement state for $pkg"
      return 1 ;;
    *)
      fail "unsupported captured enablement state '$want' for $pkg"
      return 1 ;;
  esac
  got="$(pkg_state "$pkg")"
  if [ -z "$got" ]; then
    fail "could not read $pkg state after restoring it"
    return 1
  fi
  if [ "$got" = "$want" ]; then
    ok "$pkg restored to state $want"
    return 0
  fi
  fail "$pkg is in state $got after restore, wanted $want"
  return 1
}

restore_accessibility() {
  local current new part old_ifs enabled flag
  current="$(tvq 'settings get secure enabled_accessibility_services')"
  case "$current" in
    '')
      fail "could not read enabled_accessibility_services"
      return 1 ;;
    *HomeKeyService*) ;;
    *)
      ok "HomeKeyService not present; accessibility left unchanged"
      return 0 ;;
  esac

  new=""
  old_ifs="$IFS"
  IFS=':'
  for part in $current; do
    case "$part" in
      ''|*HomeKeyService*) continue ;;
    esac
    new="${new:+$new:}$part"
  done
  IFS="$old_ifs"

  if [ -n "$new" ] && [ "$new" != null ]; then
    case "${ORIG_ACCESSIBILITY_ENABLED:-1}" in
      0) enabled=0 ;;
      *) enabled=1 ;;
    esac
  else
    enabled=0
  fi

  tvq "settings put secure enabled_accessibility_services '$new'" >/dev/null
  tvq "settings put secure accessibility_enabled $enabled" >/dev/null

  current="$(tvq 'settings get secure enabled_accessibility_services')"
  flag="$(tvq 'settings get secure accessibility_enabled')"
  case "$current" in
    *HomeKeyService*)
      fail "HomeKeyService is still in enabled_accessibility_services"
      return 1 ;;
  esac
  if [ "$flag" != "$enabled" ]; then
    fail "accessibility_enabled is '${flag:-unknown}', wanted $enabled"
    return 1
  fi
  ok "accessibility restored without HomeKeyService (accessibility_enabled=$enabled)"
  return 0
}

set_stock_home() {
  local resolved
  tvq "cmd package set-home-activity --user 0 $STOCK_HOME" >/dev/null
  sleep 1
  resolved="$(home_now)"
  case "$resolved" in
    "$STOCK"/*)
      ok "HOME resolves to $resolved"
      return 0 ;;
    *)
      fail "HOME resolves to '${resolved:-unknown}', wanted $STOCK_HOME"
      return 1 ;;
  esac
}

verify_stock_home() {
  local resolved
  resolved="$(home_now)"
  case "$resolved" in
    "$STOCK"/*)
      ok "verified HOME resolves to $resolved"
      return 0 ;;
    *)
      fail "verified HOME resolves to '${resolved:-unknown}', wanted $STOCK_HOME"
      return 1 ;;
  esac
}

start_stock() {
  local out
  out="$(tvq "am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n $STOCK_HOME")"
  if printf '%s\n' "$out" | grep -qi '^Error'; then
    fail "launcherx start printed an Error line"
    return 1
  fi
  case "$out" in
    *'Status: ok'*)
      ok "launcherx started with Status: ok"
      return 0 ;;
    *)
      fail "launcherx did not report Status: ok"
      return 1 ;;
  esac
}

# Pick the state written by gate6-handover-home.sh before it changed anything. Without it,
# fall back to the states recorded in gate6-01-current-readonly.txt for this TV and say so.
if [ -z "$STATE_FILE" ]; then
  STATE_FILE="$(ls -t "$STATE_DIR"/gate6-state-"$HOSTTAG"-*.env 2>/dev/null | sed -n '1p')"
fi

REQUESTED_TV_HOST="$TV_HOST"
if [ -n "$STATE_FILE" ] && [ -r "$STATE_FILE" ]; then
  # shellcheck disable=SC1090
  . "$STATE_FILE"
  if [ "${TV_HOST:-}" != "$REQUESTED_TV_HOST" ]; then
    say "note: $STATE_FILE was captured for '${TV_HOST:-unknown}'; using TV_HOST=$REQUESTED_TV_HOST"
  fi
  TV_HOST="$REQUESTED_TV_HOST"
  ORIG_LAUNCHERX_STATE="${LAUNCHERX_STATE:-1}"
  ORIG_SETUPWRAITH_STATE="${SETUPWRAITH_STATE:-0}"
  ORIG_ACCESSIBILITY_ENABLED="${ACCESSIBILITY_ENABLED:-0}"
  ORIG_ENABLED_ACCESSIBILITY_SERVICES="${ENABLED_ACCESSIBILITY_SERVICES:-null}"
  say "State file: $STATE_FILE"
else
  ORIG_LAUNCHERX_STATE=1
  ORIG_SETUPWRAITH_STATE=0
  ORIG_ACCESSIBILITY_ENABLED=0
  ORIG_ENABLED_ACCESSIBILITY_SERVICES=null
  say "WARNING: no captured state file found; using the current known baseline"
  say "         launcherx=1 (enabled), setupwraith=0 (default), accessibility_enabled=0"
fi

say "gate6 recovery for TV_HOST=$TV_HOST"
say "launcherx original state=$ORIG_LAUNCHERX_STATE; setupwraith original state=$ORIG_SETUPWRAITH_STATE"
say "RISK: network ADB may disappear if setupwraith owns the saved Wi-Fi; USB recovery is NOT verified."
print_local_commands

if ! adb_alive; then
  say "ERROR: the TV is not answering at $TV_HOST. Recovery cannot run remotely."
  say "ADB/USB access is required; use the local commands above."
  exit 1
fi

say "1/5 accessibility"
restore_accessibility || true

say "2/5 launcherx package state"
restore_pkg_state "$STOCK" "$ORIG_LAUNCHERX_STATE" || true

say "3/5 launcherx HOME"
set_stock_home || true
start_stock || true
verify_stock_home || true

say "4/5 setupwraith package state"
restore_pkg_state "$WIZARD" "$ORIG_SETUPWRAITH_STATE" || true

say "5/5 HOME again"
set_stock_home || true
verify_stock_home || true

FOCUSED="$(focused_app)"
case "$FOCUSED" in
  *setupwraith/.RecoveryActivity*|*FallbackHome*)
    fail "mFocusedApp is $FOCUSED" ;;
  *"$STOCK_HOME"*|*"$STOCK/"*)
    ok "mFocusedApp is the stock launcher" ;;
  *)
    say "note: mFocusedApp is '${FOCUSED:-unknown}'; HOME resolution is the file's check" ;;
esac

if [ "$FAILURES" -ne 0 ]; then
  say "INCOMPLETE: $FAILURES recovery step(s) failed. Do not reboot."
  print_local_commands
  exit 1
fi

say "Recovery complete. HOME resolves to $STOCK_HOME."
say "Re-enable setupwraith before a factory reset."
exit 0
