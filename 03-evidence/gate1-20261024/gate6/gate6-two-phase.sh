#!/usr/bin/env bash
set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="${CLEANYOURTV_ROOT:-$(cd "$SCRIPT_DIR/../../.." && pwd)/CleanYourTV}"
: "${TV_HOST:?set TV_HOST to the TV IP address, e.g. TV_HOST=192.168.1.50 $0 phase-a}"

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
STATE_DIR="${STATE_DIR:-$SCRIPT_DIR/state}"
RECORD_DIR="${RECORD_DIR:-$SCRIPT_DIR/recovery}"
PHASE="${1:-}"
APPLY="${APPLY:-0}"
CONFIRM_A="${CONFIRM_GATE6_PHASE_A:-0}"
CONFIRM_B="${CONFIRM_GATE6_PHASE_B:-0}"
STATE_FILE="${STATE_FILE:-}"
HOSTTAG="$(printf '%s' "$TV_HOST" | tr -c 'A-Za-z0-9._-' '_')"
STAMP="$(date +%Y%m%d-%H%M%S)"

HOME_BEFORE=""
FOCUSED_BEFORE=""
LAUNCHERX_STATE=""
SETUPWRAITH_STATE=""
GATHIN_STATE=""
ACCESS_ENABLED=""
SERVICES=""
WIFI_OWNERS=""
STATE=""
ORIG_LAUNCHERX_STATE=""
ORIG_SETUPWRAITH_STATE=""
ORIG_GATHIN_STATE=""
ORIG_ACCESSIBILITY_ENABLED=""
ORIG_ENABLED_ACCESSIBILITY_SERVICES=""

say() { printf '%s\n' "$*"; }
ok() { printf 'ok: %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }

usage() {
  printf 'usage:\n'
  printf '  TV_HOST=<ip> %s phase-a\n' "$0"
  printf '  TV_HOST=<ip> APPLY=1 CONFIRM_GATE6_PHASE_A=YES %s phase-a\n' "$0"
  printf '  TV_HOST=<ip> %s phase-b [STATE_FILE=<phase-a-state.env>]\n' "$0"
  printf '  TV_HOST=<ip> APPLY=1 CONFIRM_GATE6_PHASE_B=YES %s phase-b STATE_FILE=<phase-a-state.env>\n' "$0"
}

abort() {
  printf 'ERROR: %s\n' "$*" >&2
  printf 'No further package changes were made by this step.\n' >&2
  if [ -n "${STATE_FILE:-}" ]; then
    printf 'Phase A, if applied, remains in effect. Undo: TV_HOST=%s STATE_FILE=%s bash %s\n' "$TV_HOST" "$STATE_FILE" "$RECOVER_SCRIPT" >&2
  fi
  exit 1
}

abort_b_prechange() {
  printf 'ERROR: %s\n' "$*" >&2
  printf 'No package changes were made in Phase B. Phase A remains applied.\n' >&2
  printf 'To undo Phase A: TV_HOST=%s STATE_FILE=%s bash %s\n' "$TV_HOST" "$STATE_FILE" "$RECOVER_SCRIPT" >&2
  exit 1
}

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

home_process() {
  tvq 'dumpsys activity activities' | awk '/mHomeProcess:/{print; exit}'
}

adb_alive() {
  [ "$(tvq 'echo gate6-ok')" = gate6-ok ]
}

tv_awake() {
  tvq 'dumpsys power' | awk '/mWakefulness=Awake/{found=1} END{exit found?0:1}'
}

tv_dreaming() {
  case "$(focused_app)" in
    *DreamActivity*) return 0 ;;
    *) return 1 ;;
  esac
}

focused_is_gathin() {
  case "$1" in
    *"$GATHIN_HOME"*|*"$GATHIN/"*) return 0 ;;
    *) return 1 ;;
  esac
}

pkg_restore_cmd() {
  local pkg="$1" state="$2"
  case "$state" in
    0) printf 'pm default-state --user 0 %s' "$pkg" ;;
    1) printf 'pm enable --user 0 %s' "$pkg" ;;
    2) printf 'pm disable --user 0 %s' "$pkg" ;;
    3) printf 'pm disable-user --user 0 %s' "$pkg" ;;
    4) printf 'pm disable-until-used --user 0 %s' "$pkg" ;;
    *) printf '# inspect and restore %s by hand' "$pkg" ;;
  esac
}

print_local_commands() {
  local lx sw flag
  lx="$(pkg_restore_cmd "$STOCK" "${ORIG_LAUNCHERX_STATE:-${LAUNCHERX_STATE:-1}}")"
  sw="$(pkg_restore_cmd "$WIZARD" "${ORIG_SETUPWRAITH_STATE:-${SETUPWRAITH_STATE:-0}}")"
  flag="${ORIG_ACCESSIBILITY_ENABLED:-${ACCESS_ENABLED:-0}}"
  printf '%s\n' \
    "---- gate6 local recovery commands ----" \
    "# Network ADB is required. If it is gone, use USB ADB; USB recovery is NOT verified." \
    "TV_HOST=$TV_HOST STATE_FILE=${STATE_FILE:-$STATE} bash $RECOVER_SCRIPT" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'settings get secure enabled_accessibility_services'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'settings get secure accessibility_enabled'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py '$lx'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'cmd package set-home-activity --user 0 $STOCK_HOME'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n $STOCK_HOME'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py '$sw'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'cmd package set-home-activity --user 0 $STOCK_HOME'" \
    "TV_HOST=$TV_HOST $PY -I $ROOT/tools/tv.py 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'" \
    "# If enabled_accessibility_services names HomeKeyService, remove only those entries, then" \
    "# set accessibility_enabled to $flag, or to 0 when no services remain." \
    "# USB form:" \
    "adb devices" \
    "adb shell '$lx'" \
    "adb shell 'cmd package set-home-activity --user 0 $STOCK_HOME'" \
    "adb shell 'am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n $STOCK_HOME'" \
    "adb shell '$sw'" \
    "adb shell 'cmd package set-home-activity --user 0 $STOCK_HOME'" \
    "adb shell 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'" \
    "---------------------------------------"
}

fail_after_change() {
  local reason="$1" rc=0
  printf 'ERROR: %s\n' "$reason" >&2
  if ! adb_alive; then
    printf 'ERROR: ADB is not answering at %s. Remote recovery is impossible.\n' "$TV_HOST" >&2
    printf 'ADB/USB access is required; use the local commands below.\n' >&2
    print_local_commands >&2
    exit 1
  fi
  printf 'Running every recovery step through %s\n' "$RECOVER_SCRIPT" >&2
  TV_HOST="$TV_HOST" STATE_FILE="${STATE_FILE:-$STATE}" bash "$RECOVER_SCRIPT"
  rc=$?
  if [ "$rc" -eq 0 ]; then
    printf 'Recovery reports complete. Do not reboot.\n' >&2
  else
    printf 'Recovery is INCOMPLETE (exit %d). Use the local commands below; do not reboot.\n' "$rc" >&2
    print_local_commands >&2
  fi
  exit 1
}

check_wifi_owners() {
  WIFI_OWNERS="$(tvq 'dumpsys wifi' | grep -o 'cname=[^ ]*' | sort -u | tr '\n' ' ')"
  [ -n "$WIFI_OWNERS" ] || abort "could not read saved-Wi-Fi owners; refusing to disable setupwraith"
  case "$WIFI_OWNERS" in
    *setupwraith*) abort "setupwraith owns a saved Wi-Fi network; forget and re-join it in Settings before retrying" ;;
  esac
}

check_gathin() {
  is_installed "$GATHIN" || abort "$GATHIN is not installed"
  is_enabled "$GATHIN" || abort "$GATHIN is not enabled"
  GATHIN_STATE="$(pkg_state "$GATHIN")" || abort "could not read gathin state"
  case "$GATHIN_STATE" in
    0|1) ;;
    *) abort "gathin is in enablement state $GATHIN_STATE, not enabled/default" ;;
  esac
}

capture_phase_a_state() {
  HOME_BEFORE="$(home_now)"
  FOCUSED_BEFORE="$(focused_app)"
  LAUNCHERX_STATE="$(pkg_state "$STOCK")" || abort "could not read launcherx state"
  SETUPWRAITH_STATE="$(pkg_state "$WIZARD")" || abort "could not read setupwraith state"
  ACCESS_ENABLED="$(tvq 'settings get secure accessibility_enabled')"
  SERVICES="$(tvq 'settings get secure enabled_accessibility_services')"
  check_gathin

  case "$LAUNCHERX_STATE" in
    0|1) ;;
    *) abort "launcherx is in enablement state $LAUNCHERX_STATE, not enabled/default" ;;
  esac
  case "$SETUPWRAITH_STATE" in
    0|1) ;;
    3) abort "setupwraith is already disabled-user; no original state can be captured" ;;
    *) abort "setupwraith is in enablement state $SETUPWRAITH_STATE, not enabled/default" ;;
  esac
  case "$ACCESS_ENABLED" in
    0|1) ;;
    *) abort "could not read a valid accessibility_enabled value (got '${ACCESS_ENABLED:-unknown}')" ;;
  esac
  [ -n "$SERVICES" ] || abort "could not read enabled_accessibility_services"
  case "$HOME_BEFORE" in
    "$STOCK"/*) ;;
    *) abort "HOME does not resolve to $STOCK_HOME (got '${HOME_BEFORE:-unknown}')" ;;
  esac

  check_wifi_owners
}

save_phase_a_state() {
  local lx_cmd sw_cmd
  mkdir -p "$STATE_DIR" "$RECORD_DIR" || abort "could not create state/recovery directories"
  STATE="$STATE_DIR/gate6-state-$HOSTTAG-$STAMP.env"
  {
    printf 'GATE6_PHASE=A\n'
    printf 'GATE6_STAMP=%q\n' "$STAMP"
    printf 'TV_HOST=%q\n' "$TV_HOST"
    printf 'HOME_BEFORE=%q\n' "$HOME_BEFORE"
    printf 'FOCUSED_BEFORE=%q\n' "$FOCUSED_BEFORE"
    printf 'LAUNCHERX_STATE=%q\n' "$LAUNCHERX_STATE"
    printf 'SETUPWRAITH_STATE=%q\n' "$SETUPWRAITH_STATE"
    printf 'GATHIN_STATE=%q\n' "$GATHIN_STATE"
    printf 'ACCESSIBILITY_ENABLED=%q\n' "$ACCESS_ENABLED"
    printf 'ENABLED_ACCESSIBILITY_SERVICES=%q\n' "$SERVICES"
    printf 'WIFI_OWNERS=%q\n' "$WIFI_OWNERS"
    printf 'STOCK_HOME=%q\n' "$STOCK_HOME"
    printf 'GATHIN_HOME=%q\n' "$GATHIN_HOME"
  } > "$STATE" || abort "could not write the state file"

  lx_cmd="$(pkg_restore_cmd "$STOCK" "$LAUNCHERX_STATE")"
  sw_cmd="$(pkg_restore_cmd "$WIZARD" "$SETUPWRAITH_STATE")"
  {
    printf '%s\n' "# gate6 Phase A recovery for $TV_HOST ($STAMP)"
    printf '%s\n' "# Written before setupwraith was disabled."
    printf '%s\n' "# If network ADB is gone, USB ADB is required; USB recovery is NOT verified."
    printf 'TV_HOST=%s STATE_FILE=%s bash %s\n' "$TV_HOST" "$STATE" "$RECOVER_SCRIPT"
    printf '%s\n' ""
    printf '%s\n' "# Manual equivalent, one command at a time:"
    printf "TV_HOST=%s %s -I %s '%s'\n" "$TV_HOST" "$PY" "$ROOT/tools/tv.py" "$lx_cmd"
    printf "TV_HOST=%s %s -I %s 'cmd package set-home-activity --user 0 %s'\n" "$TV_HOST" "$PY" "$ROOT/tools/tv.py" "$STOCK_HOME"
    printf "TV_HOST=%s %s -I %s 'am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n %s'\n" "$TV_HOST" "$PY" "$ROOT/tools/tv.py" "$STOCK_HOME"
    printf "TV_HOST=%s %s -I %s '%s'\n" "$TV_HOST" "$PY" "$ROOT/tools/tv.py" "$sw_cmd"
    printf "TV_HOST=%s %s -I %s 'cmd package set-home-activity --user 0 %s'\n" "$TV_HOST" "$PY" "$ROOT/tools/tv.py" "$STOCK_HOME"
    printf "TV_HOST=%s %s -I %s 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'\n" "$TV_HOST" "$PY" "$ROOT/tools/tv.py"
    printf '%s\n' ""
    printf '%s\n' "# Original state:"
    printf '#   launcherx=%s setupwraith=%s gathin=%s\n' "$LAUNCHERX_STATE" "$SETUPWRAITH_STATE" "$GATHIN_STATE"
    printf '#   accessibility_enabled=%s services=%s\n' "$ACCESS_ENABLED" "$SERVICES"
    printf '#   wifi_cnames=%s\n' "$WIFI_OWNERS"
  } > "$RECORD_DIR/gate6-phase-a-recovery-$HOSTTAG-$STAMP.txt" || abort "could not write the recovery record"

  [ -s "$STATE" ] || abort "state file is empty"
  [ -s "$RECORD_DIR/gate6-phase-a-recovery-$HOSTTAG-$STAMP.txt" ] || abort "recovery record is empty"
  STATE_FILE="$STATE"
}

find_phase_a_state() {
  local f found=""
  local files=( "$STATE_DIR"/gate6-state-"$HOSTTAG"-*.env )
  [ -e "${files[0]}" ] || return 1
  for f in "${files[@]}"; do
    [ -r "$f" ] || continue
    grep -qx 'GATE6_PHASE=A' "$f" || continue
    found="$f"
  done
  [ -n "$found" ] || return 1
  printf '%s\n' "$found"
}

load_phase_a_state() {
  local requested v
  if [ -z "$STATE_FILE" ]; then
    STATE_FILE="$(find_phase_a_state)" || abort "no Phase A state file found; pass STATE_FILE=<path>"
  fi
  [ -r "$STATE_FILE" ] || abort "state file is not readable: $STATE_FILE"
  requested="$TV_HOST"
  . "$STATE_FILE"
  [ "${TV_HOST:-}" = "$requested" ] || abort "state file is for TV_HOST='${TV_HOST:-unknown}', not '$requested'"
  TV_HOST="$requested"
  [ "${GATE6_PHASE:-}" = A ] || abort "state file is not a Phase A state file"
  for v in LAUNCHERX_STATE SETUPWRAITH_STATE GATHIN_STATE ACCESSIBILITY_ENABLED ENABLED_ACCESSIBILITY_SERVICES HOME_BEFORE; do
    [ -n "${!v:-}" ] || abort "state file is missing $v"
  done
  case "$LAUNCHERX_STATE" in
    0|1) ;;
    *) abort "state file has unsupported original launcherx state '$LAUNCHERX_STATE'" ;;
  esac
  case "$SETUPWRAITH_STATE" in
    0|1) ;;
    *) abort "state file has unsupported original setupwraith state '$SETUPWRAITH_STATE'" ;;
  esac
  case "$GATHIN_STATE" in
    0|1) ;;
    *) abort "state file has unsupported original gathin state '$GATHIN_STATE'" ;;
  esac
  ORIG_LAUNCHERX_STATE="$LAUNCHERX_STATE"
  ORIG_SETUPWRAITH_STATE="$SETUPWRAITH_STATE"
  ORIG_GATHIN_STATE="$GATHIN_STATE"
  ORIG_ACCESSIBILITY_ENABLED="$ACCESSIBILITY_ENABLED"
  ORIG_ENABLED_ACCESSIBILITY_SERVICES="$ENABLED_ACCESSIBILITY_SERVICES"
}

dry_run_a() {
  say "gate6 PHASE A DRY RUN: only setupwraith would be disabled."
  say "launcherx and HOME are not changed in Phase A."
  if adb_alive; then
    say "Current HOME: $(home_now)"
    say "Current launcherx state: $(pkg_state "$STOCK")"
    say "Current setupwraith state: $(pkg_state "$WIZARD")"
    say "Current gathin state: $(pkg_state "$GATHIN")"
    say "Current mFocusedApp: $(focused_app)"
    say "Current Wi-Fi creators: $(tvq 'dumpsys wifi' | grep -o 'cname=[^ ]*' | sort -u | tr '\n' ' ')"
    tv_awake || say "WARNING: the TV is not Awake; wake it before applying."
    if tv_dreaming; then
      say "WARNING: the screensaver is active; wake the TV before applying."
    fi
  else
    say "TV not answering at $TV_HOST; current states were not read."
  fi
  say "Apply order:"
  say "  1. verify gathin is installed/enabled and HOME currently resolves to launcherx"
  say "  2. capture exact original states and Wi-Fi ownership"
  say "  3. write the state file and recovery record"
  say "  4. pm disable-user --user 0 $WIZARD"
  say "  5. verify setupwraith=3, ADB alive, launcherx unchanged, HOME still launcherx"
  say "  6. stop; do not run Phase B in this run"
  say "Apply aborts if Wi-Fi ownership cannot be read or names setupwraith."
  say "Apply also aborts if the TV is not Awake or its screensaver is active."
  say "To apply:"
  say "  APPLY=1 CONFIRM_GATE6_PHASE_A=YES TV_HOST=$TV_HOST bash $0 phase-a"
  say "Then stop and verify the TV, Wi-Fi, and ADB before Phase B."
}

dry_run_b() {
  local found=""
  say "gate6 PHASE B DRY RUN: only launcherx would be disabled."
  if [ -z "$STATE_FILE" ]; then
    found="$(find_phase_a_state)" || true
    if [ -n "$found" ]; then
      STATE_FILE="$found"
    fi
  fi
  if [ -n "$STATE_FILE" ]; then
    say "Phase A state file: $STATE_FILE"
  else
    say "No Phase A state file found; Phase B cannot apply without one."
  fi
  if adb_alive; then
    say "Current HOME: $(home_now)"
    say "Current launcherx state: $(pkg_state "$STOCK")"
    say "Current setupwraith state: $(pkg_state "$WIZARD")"
    say "Current gathin state: $(pkg_state "$GATHIN")"
    say "Current mFocusedApp: $(focused_app)"
    tv_awake || say "WARNING: the TV is not Awake; wake it before applying."
    if tv_dreaming; then
      say "WARNING: the screensaver is active; wake the TV before applying."
    fi
  else
    say "TV not answering at $TV_HOST; current states were not read."
  fi
  say "Apply order:"
  say "  1. require setupwraith=3 and launcherx still at its original state"
  say "  2. require HOME still resolves to launcherx"
  say "  3. start gathin and require Status: ok"
  say "  4. pm disable-user --user 0 $STOCK; require state 3"
  say "  5. set HOME to $GATHIN_HOME; verify resolver, mFocusedApp, mHomeProcess, PID"
  say "  6. wait 3 seconds and verify again"
  say "Apply aborts if the TV is not Awake or its screensaver is active."
  say "To apply:"
  if [ -n "$STATE_FILE" ]; then
    say "  APPLY=1 CONFIRM_GATE6_PHASE_B=YES TV_HOST=$TV_HOST STATE_FILE=$STATE_FILE bash $0 phase-b"
  else
    say "  APPLY=1 CONFIRM_GATE6_PHASE_B=YES TV_HOST=$TV_HOST STATE_FILE=<phase-a-state.env> bash $0 phase-b"
  fi
  say "Rollback: TV_HOST=$TV_HOST STATE_FILE=<phase-a-state.env> bash $RECOVER_SCRIPT"
}

apply_a() {
  local out after resolved focused
  if [ "$APPLY" != 1 ] || [ "$CONFIRM_A" != YES ]; then
    dry_run_a
    exit 0
  fi
  [ -r "$RECOVER_SCRIPT" ] || abort "recovery script is missing or unreadable: $RECOVER_SCRIPT"
  adb_alive || abort "the TV is not answering at $TV_HOST; check TV_HOST and the debugging prompt"
  tv_awake || abort "the TV is not Awake; wake it with the remote and rerun"
  if tv_dreaming; then
    abort "the TV is showing its screensaver; wake it with the remote and rerun"
  fi

  capture_phase_a_state
  save_phase_a_state
  say "State: $STATE"
  say "Recovery record: $RECORD_DIR/gate6-phase-a-recovery-$HOSTTAG-$STAMP.txt"
  say "Original states: launcherx=$LAUNCHERX_STATE setupwraith=$SETUPWRAITH_STATE gathin=$GATHIN_STATE"
  say "Wi-Fi creators: $WIFI_OWNERS"

  say "Disabling setupwraith only: $WIZARD"
  out="$(tvq "pm disable-user --user 0 $WIZARD")"
  printf '%s\n' "$out"

  after="$(pkg_state "$WIZARD")"
  [ "$after" = 3 ] || fail_after_change "setupwraith state is '${after:-unknown}', wanted 3"
  ok "setupwraith is disabled-user (3)"

  adb_alive || fail_after_change "ADB stopped answering after setupwraith was disabled"

  after="$(pkg_state "$STOCK")"
  [ "$after" = "$LAUNCHERX_STATE" ] || fail_after_change "launcherx state changed to '${after:-unknown}', wanted $LAUNCHERX_STATE"
  ok "launcherx is unchanged (state $after)"

  resolved="$(home_now)"
  case "$resolved" in
    "$STOCK"/*) ok "HOME still resolves to $resolved" ;;
    *) fail_after_change "HOME resolves to '${resolved:-unknown}', not $STOCK_HOME" ;;
  esac

  focused="$(focused_app)"
  case "$focused" in
    *setupwraith/.RecoveryActivity*|*FallbackHome*)
      fail_after_change "mFocusedApp is $focused" ;;
    "")
      warn "mFocusedApp could not be read; resolver is still stock" ;;
    *)
      ok "mFocusedApp is not RecoveryActivity/FallbackHome" ;;
  esac

  say "PHASE A COMPLETE. Stop here."
  say "Do not run Phase B until the TV, Wi-Fi, and ADB have been checked and explicitly approved."
  say "Do not reboot."
  say "Phase B state file: $STATE_FILE"
  say "Undo Phase A: TV_HOST=$TV_HOST STATE_FILE=$STATE_FILE bash $RECOVER_SCRIPT"
}

apply_b() {
  local out after resolved focused pid_before pid_after home_proc rec_b
  if [ "$APPLY" != 1 ] || [ "$CONFIRM_B" != YES ]; then
    dry_run_b
    exit 0
  fi
  [ -r "$RECOVER_SCRIPT" ] || abort "recovery script is missing or unreadable: $RECOVER_SCRIPT"
  load_phase_a_state
  adb_alive || abort "the TV is not answering at $TV_HOST; do not retry blindly"
  tv_awake || abort "the TV is not Awake; wake it with the remote and rerun"
  if tv_dreaming; then
    abort "the TV is showing its screensaver; wake it with the remote and rerun"
  fi

  after="$(pkg_state "$WIZARD")"
  [ "$after" = 3 ] || abort "setupwraith is in state '${after:-unknown}', not 3; Phase A is not in effect"
  after="$(pkg_state "$STOCK")"
  [ "$after" = "$ORIG_LAUNCHERX_STATE" ] || abort "launcherx is in state '${after:-unknown}', wanted original $ORIG_LAUNCHERX_STATE"
  resolved="$(home_now)"
  case "$resolved" in
    "$STOCK"/*) ok "HOME still resolves to launcherx" ;;
    *) abort "HOME resolves to '${resolved:-unknown}', not $STOCK_HOME" ;;
  esac
  check_gathin
  [ "$GATHIN_STATE" = "$ORIG_GATHIN_STATE" ] || abort "gathin state is $GATHIN_STATE, wanted original $ORIG_GATHIN_STATE"

  say "Starting $GATHIN_HOME before disabling launcherx."
  out="$(tvq "am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n $GATHIN_HOME")"
  printf '%s\n' "$out"
  if printf '%s\n' "$out" | grep -qi '^Error'; then
    abort_b_prechange "gathin printed an Error line; launcherx has not been disabled"
  fi
  case "$out" in
    *'Status: ok'*) ;;
    *) abort_b_prechange "gathin did not report Status: ok; launcherx has not been disabled" ;;
  esac
  pid_before="$(tvq 'pidof com.gathin.tvhome')"

  say "Disabling launcherx: $STOCK"
  out="$(tvq "pm disable-user --user 0 $STOCK")"
  printf '%s\n' "$out"
  after="$(pkg_state "$STOCK")"
  [ "$after" = 3 ] || fail_after_change "launcherx state is '${after:-unknown}', wanted 3"
  ok "launcherx is disabled-user (3)"

  say "Setting HOME to $GATHIN_HOME"
  out="$(tvq "cmd package set-home-activity --user 0 $GATHIN_HOME")"
  printf '%s\n' "$out"

  resolved="$(home_now)"
  case "$resolved" in
    "$GATHIN"/*) ok "HOME resolves to $resolved" ;;
    *) fail_after_change "HOME resolves to '${resolved:-unknown}', not $GATHIN_HOME" ;;
  esac

  focused="$(focused_app)"
  if ! focused_is_gathin "$focused"; then
    say "mFocusedApp is not gathin yet; starting it once more."
    tvq "am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n $GATHIN_HOME" >/dev/null
    sleep 2
    focused="$(focused_app)"
  fi
  if ! focused_is_gathin "$focused"; then
    fail_after_change "mFocusedApp is '${focused:-unknown}', not $GATHIN_HOME"
  fi
  case "$focused" in
    *setupwraith/.RecoveryActivity*|*FallbackHome*)
      fail_after_change "mFocusedApp is $focused" ;;
  esac
  ok "mFocusedApp is gathin"

  sleep 3

  resolved="$(home_now)"
  case "$resolved" in
    "$GATHIN"/*) ok "HOME still resolves to $resolved after 3s" ;;
    *) fail_after_change "HOME changed to '${resolved:-unknown}' after 3s" ;;
  esac

  focused="$(focused_app)"
  if ! focused_is_gathin "$focused"; then
    fail_after_change "mFocusedApp changed to '${focused:-unknown}' after 3s"
  fi
  case "$focused" in
    *setupwraith/.RecoveryActivity*|*FallbackHome*)
      fail_after_change "mFocusedApp is $focused after 3s" ;;
  esac
  ok "mFocusedApp is still gathin after 3s"

  home_proc="$(home_process)"
  case "$home_proc" in
    *"$GATHIN"*) ok "mHomeProcess is gathin" ;;
    *) fail_after_change "mHomeProcess is '${home_proc:-unknown}', not gathin" ;;
  esac

  pid_after="$(tvq 'pidof com.gathin.tvhome')"
  [ -n "$pid_after" ] || fail_after_change "gathin has no process after the handover"
  if [ -n "$pid_before" ] && [ "$pid_after" != "$pid_before" ]; then
    fail_after_change "gathin restarted during the handover ($pid_before -> $pid_after)"
  fi
  ok "gathin process is stable (pid $pid_after)"

  after="$(pkg_state "$GATHIN")"
  [ "$after" = "$ORIG_GATHIN_STATE" ] || fail_after_change "gathin state changed to '${after:-unknown}'"
  ok "gathin state is unchanged ($after)"

  after="$(pkg_state "$WIZARD")"
  [ "$after" = 3 ] || fail_after_change "setupwraith did not stay at state 3"
  after="$(pkg_state "$STOCK")"
  [ "$after" = 3 ] || fail_after_change "launcherx did not stay at state 3"

  mkdir -p "$RECORD_DIR" || true
  rec_b="$RECORD_DIR/gate6-phase-b-$HOSTTAG-$STAMP.txt"
  {
    printf 'Phase B complete for %s (%s)\n' "$TV_HOST" "$STAMP"
    printf 'State file: %s\n' "$STATE_FILE"
    printf 'launcherx=3 setupwraith=3 gathin=%s\n' "$GATHIN_STATE"
    printf 'HOME resolves to %s\n' "$resolved"
    printf 'mFocusedApp: %s\n' "$focused"
    printf 'mHomeProcess: %s\n' "$home_proc"
    printf 'gathin pid: %s\n' "$pid_after"
  } > "$rec_b" || warn "could not write $rec_b"

  say "Handover complete. launcherx=3 setupwraith=3 gathin=home."
  say "Press Home on the physical remote and check D-pad navigation and Wi-Fi now."
  say "Do not reboot to verify: a reboot is not required and is not performed here."
  say "Rollback triggers: resolved HOME not gathin; mFocusedApp RecoveryActivity or FallbackHome;"
  say "blank screen or launcher loop; launcher crash/restart; physical Home unavailable;"
  say "remote navigation broken; Wi-Fi/ADB drops."
  say "Recovery: TV_HOST=$TV_HOST STATE_FILE=$STATE_FILE bash $RECOVER_SCRIPT"
  say "RISK: network ADB can still drop. USB recovery is NOT verified on this TV."
}

case "$PHASE" in
  phase-a) apply_a ;;
  phase-b) apply_b ;;
  *) usage; exit 2 ;;
esac
