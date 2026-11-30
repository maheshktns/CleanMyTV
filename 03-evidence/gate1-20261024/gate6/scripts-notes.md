# gate6 handover and recovery notes

Files:

- `gate6-two-phase.sh` — preferred handover: `phase-a` disables only
  setupwraith, `phase-b` disables launcherx after the Phase A checkpoint.
- `gate6-handover-home.sh` — superseded all-in-one draft. Dry run still works;
  apply is blocked unless `ALLOW_ALL_IN_ONE=1`.
- `gate6-recover-home.sh` — restores launcherx/setupwraith and the stock Home.
- `gate6-usb-recovery-checklist.md` — pre-handover USB ADB test checklist.
- `scripts-notes.md` — this file.

Only read-only dry runs were made against the TV. No apply mode was run, and no
package, HOME, accessibility, Wi-Fi, or settings change was made. `bash -n`
passed on all three scripts. See “Verification performed” below.

## Assumptions

- The scripts live in `.../CleanYourTV-baselines/gate1-20261024/gate6/` and the
  CleanYourTV checkout is next to `CleanYourTV-baselines` under the same
  `Projects` directory. The repo root is resolved as
  `${CLEANYOURTV_ROOT:-<gate6>/../../.. + /CleanYourTV}`. Set
  `CLEANYOURTV_ROOT` if the checkout is somewhere else.
- `TV_HOST` is required and uses the existing `tools/tv.py` convention
  (`TV_HOST=192.168.1.50`). The Python is `tools/venv/bin/python`; `PY` can
  override it. `tools/tv.py` talks ADB over TCP (normally port 5555).
- The target is the Skyworth `SW-22AE NF` / `SW6H` / Android 11 baseline
  recorded in `gate6-01-current-readonly.txt`: launcherx enabled=1,
  setupwraith enabled=0 (default), gathin enabled=0 (default), and four HOME
  candidates with launcherx at priority 2. The scripts query the live values;
  this file is only the baseline they are expected to match.
- Phase A changes only `com.google.android.tungsten.setupwraith`; Phase B
  changes only `com.google.android.apps.tv.launcherx` and HOME. They are
  separate approvals with a mandatory stop between them.
- Both phases refuse to apply while the TV is `Dreaming` or not `Awake`. The
  current dry run caught `mWakefulness=Dreaming` with the screensaver focused,
  so the TV must be woken with the remote before either phase.
- Phase A writes the original states before its change. Phase B loads that same
  state file and must not recapture the original states; otherwise setupwraith
  would be recorded as already disabled.
- `gathin` is already installed and enabled. Handover never calls
  `pm enable`/`pm default-state` for gathin; it only verifies the package and
  starts it.
- Android package enablement states are numeric: 0 = default, 1 = enabled,
  2 = disabled, 3 = disabled-user, 4 = disabled-until-used. Recovery maps the
  captured state to `pm default-state`, `pm enable`, `pm disable`,
  `pm disable-user`, or `pm disable-until-used` respectively. State 2/4 may be
  refused for the shell user; that is reported as incomplete rather than
  silently accepted.
- The current launcherx state is 1, so recovery uses `pm enable` for it. The
  current setupwraith state is 0, so recovery uses `pm default-state` for it.
  This is read from the state file, not assumed: if the captured state differs,
  the captured value wins.
- Recovery looks for the newest
  `gate6/state/gate6-state-<host>-*.env`, or uses `STATE_FILE=` if given. If no
  state file exists it warns and falls back to the known current baseline
  (launcherx=1, setupwraith=0, accessibility_enabled=0), then reports every
  step separately. A missing state file is not treated as proof that the
  baseline values are still correct.
- `accessibility_enabled`/`enabled_accessibility_services` are only touched by
  recovery, and only when `HomeKeyService` appears in the list. Other services
  are copied through verbatim. The global flag is restored to the captured
  value when other services remain, and set to 0 when none remain.
- `mFocusedApp` is read from `dumpsys activity activities`. `resolve-activity`
  alone is not accepted as proof of the handover.
- The handover writes runtime state under `gate6/state/` and a runbook under
  `gate6/recovery/`. Those directories are created on apply, not by this draft.

## Exact command order

### Phase A (`gate6-two-phase.sh phase-a`)

Dry run (default): read-only queries for HOME, package states, `mFocusedApp`,
and Wi-Fi creators; print the plan; exit 0. No files are written and no package
is changed.

Apply requires both `APPLY=1` and `CONFIRM_GATE6_PHASE_A=YES`.

1. Refuse to start if `gate6-recover-home.sh` is not readable, or if the TV
   does not answer `echo gate6-ok`.
2. Capture `HOME`, launcherx/setupwraith/gathin numeric states, accessibility
   settings, and `dumpsys wifi | grep -o 'cname=...'`.
3. Refuse to change anything if no Wi-Fi owner was read, or if any saved
   network belongs to setupwraith.
4. Require HOME to resolve to launcherx, launcherx and setupwraith to be in
   state 0/1, and gathin to be installed/enabled in state 0/1.
5. Write the state file and recovery record, then verify both are non-empty.
6. `pm disable-user --user 0 com.google.android.tungsten.setupwraith`; require
   state 3.
7. Verify ADB still answers, launcherx is unchanged, HOME still resolves to
   launcherx, and `mFocusedApp` is not `RecoveryActivity`/`FallbackHome`.
8. Stop. Do not run Phase B in the same run, do not reboot, and do not change
   launcherx or HOME.

If a step after the package change fails, Phase A runs
`gate6-recover-home.sh` with the saved state. If ADB is already gone, it cannot
recover remotely; it prints the exact local commands and says ADB/USB access is
required.

### Phase B (`gate6-two-phase.sh phase-b`)

Dry run (default): loads or reports the Phase A state, prints current states and
the plan; exit 0. No files are written and no package is changed.

Apply requires `APPLY=1`, `CONFIRM_GATE6_PHASE_B=YES`, and a Phase A state file
(`STATE_FILE=<path>`, or the newest matching state file is used).

1. Load the Phase A state and require `GATE6_PHASE=A`; do not recapture the
   original states.
2. Require setupwraith to still be state 3, launcherx to be at its original
   state, and HOME still to resolve to launcherx.
3. Require gathin to still be installed/enabled at its original state.
4. `am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n com.gathin.tvhome/.MainActivity`.
   Require `Status: ok` and no `Error`. If this fails, launcherx is untouched.
5. `pm disable-user --user 0 com.google.android.apps.tv.launcherx`; require
   state 3.
6. `cmd package set-home-activity --user 0 com.gathin.tvhome/.MainActivity`.
7. Verify `resolve-activity` names gathin; verify `mFocusedApp` and
   `mHomeProcess` name gathin. If focus is wrong, start gathin once and re-read.
   Reject `RecoveryActivity` and `FallbackHome`.
8. Wait 3 seconds; verify HOME, `mFocusedApp`, `mHomeProcess`, the gathin PID
   (non-empty and unchanged), gathin’s original state, and both target states
   still 3.
9. Stop. No reboot, no force-stop, no data clearing.

If a step after launcherx is disabled fails, Phase B runs
`gate6-recover-home.sh` with the Phase A state. That recovery restores the
original setupwraith state (0), launcherx (1), and launcherx HOME. If ADB is
already gone, it cannot recover remotely.

### Superseded all-in-one

`gate6-handover-home.sh` still has the old single-run logic, but apply is
blocked unless `ALLOW_ALL_IN_ONE=1`. Do not use it. It remains only for
reference and dry-run inspection.

### Recovery (`gate6-recover-home.sh`)

Runs with `set -u` and `set -o pipefail`, never `set -e`, so a failed step does
not stop the rest. Every step increments a failure counter; the script exits 1
and prints `INCOMPLETE` if any step failed.

1. Load the state file (or warn and use the current baseline).
2. If `HomeKeyService` is in `enabled_accessibility_services`, remove only the
   colon-separated entries containing it; keep every other entry. Set
   `accessibility_enabled` to the captured flag if entries remain, otherwise 0.
   If the service is absent, leave accessibility alone.
3. Restore launcherx to its captured state. For the current baseline that is
   `pm enable --user 0 com.google.android.apps.tv.launcherx` (state 1). A
   captured state 0 would use `pm default-state`.
4. `cmd package set-home-activity --user 0 com.google.android.apps.tv.launcherx/.home.HomeActivity`.
5. `am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n com.google.android.apps.tv.launcherx/.home.HomeActivity`;
   check for `Status: ok` and no `Error`.
6. Verify `resolve-activity` names launcherx.
7. Restore setupwraith to its captured state. For the current baseline that is
   `pm default-state --user 0 com.google.android.tungsten.setupwraith` (state 0).
   A captured state 1 would use `pm enable`; 3 uses `pm disable-user`.
8. Set launcherx Home again and verify `resolve-activity` again. Reject
   `mFocusedApp` showing `setupwraith/.RecoveryActivity` or `FallbackHome`; a
   different foreground app is reported as a note because the file verifies
   HOME resolution.
9. If any step failed, print the local commands and exit 1.

Recovery prints the exact network-ADB commands at the start and again on an
incomplete run, plus the `adb shell` equivalents. The accessibility note says
to remove only entries containing `HomeKeyService` and to restore the captured
flag, rather than clearing unrelated services.

## Intentionally omitted

- No uninstall, `pm uninstall`, `pm clear`, data clearing, cache wiping, or
  factory reset.
- No reboot, power key, sleep/wake, or boot verification.
- No `am force-stop`, `am kill`, or process killing.
- No appops changes, no permission grants, no `cmd package compile`, no
  location grant, no accessibility helper enablement.
- No changes to `com.gathin.tvhome` package state; it stays enabled/default.
- No changes to any package other than launcherx and setupwraith.
- No debloat list, no Wi-Fi/network changes, no `settings put` in handover.
- No `cmd role get-role-holders` (this build answers
  `Unknown command: get-role-holders`, per `gate6-01-current-readonly.txt`).
- No automatic retry of the handover, and no reboot-based retry.
- No claim that USB recovery or physical-remote testing was done.

## Risks not resolved by these scripts

- **Network ADB can disappear when setupwraith is disabled.** If a Wi-Fi network
  saved during first-run setup belongs to setupwraith, Android can delete that
  network when the package is disabled. Phase A reads `dumpsys wifi` and
  **aborts** when no owner can be read or when a saved network names
  setupwraith. The current read-only check found four saved-network creator
  records, all `android.uid.system`; none named setupwraith. The SSID-to-record
  mapping was not read, so this lowers but does not eliminate the risk.
- **USB recovery is not verified on this TV.** The checklist is
  `gate6-usb-recovery-checklist.md`; it has not been run. USB debugging may not
  work through the TV’s available ports. If network ADB drops, the scripts
  cannot recover remotely; the printed `adb shell` commands require USB ADB
  and a working local `adb` install.
- **Phase A is the new blast-radius limit.** If Phase A passes but Phase B
  fails, launcherx and stock HOME remain intact. If Phase A itself loses ADB,
  the TV is still on launcherx HOME and can be used with the physical remote.
- If ADB drops mid-recovery, the recovery script keeps trying, but every
  remaining step fails; it then reports `INCOMPLETE` and prints the local
  commands. It cannot execute them without ADB.
- A physical Home/remote failure, blank screen, or launcher loop after a
  successful script exit is still possible. The rollback triggers are: resolved
  HOME not gathin; `mFocusedApp` is `setupwraith/.RecoveryActivity` or
  `FallbackHome`; blank/loop; launcher crash/restart; physical Home
  unavailable; remote navigation broken; Wi-Fi/ADB drop. Recovery is the same
  script, with the state file it wrote.
- Re-enable setupwraith before a factory reset; otherwise the first-run wizard
  and its Cast credentials are absent.

## Verification performed

`bash -n gate6-two-phase.sh` → 0
`bash -n gate6-recover-home.sh` → 0
`bash -n gate6-handover-home.sh` → 0

Read-only dry runs on 2026-10-24:

- `gate6-phase-a-dryrun.txt`: HOME launcherx; launcherx=1, setupwraith=0,
  gathin=0; one Wi-Fi creator record, `android.uid.system`; TV was
  `mWakefulness=Dreaming` with the screensaver focused, so apply would abort
  until it is woken.
- `gate6-phase-b-dryrun.txt`: no Phase A state file exists yet; same package
  states; apply would refuse until Phase A is completed.

No package, HOME, accessibility, Wi-Fi, or settings change was made. No script
was executed in apply mode. USB ADB was not tested.
