# Gate 6 evidence report — TV HOME ownership

Read-only reconstruction. No package, HOME/role, accessibility, setting, network, or repo state was changed while producing this report. Device: `192.168.1.6:5555`, Skyworth `SW-22AE NF`, board `SW6H`, Android 11 / SDK 30, build `RTT2.220103.001`.

Paths used below:

- `BASE` = `/Users/maheshkotnis/Documents/Projects/CleanYourTV-baselines/gate1-20261024`
- `G6` = `BASE/gate6`
- `MYTV` = `/var/folders/qp/scp571m57hn1z6dx1204x5vr0000gn/T/opencode/cleanyourtv/my-tv`
- `DB` = `~/.local/share/opencode/opencode.db`

## Bottom line

1. **Preferred-HOME-only fails.** `gathin` is the preferred HOME and the `android.app.role.HOME` holder, but `resolve-activity` and the live home stack still name `launcherx` at priority 2. The preference/role are configuration; they do not override the enabled stock launcher on this firmware.
2. **The picker does not change effective Home.** Selecting the app labelled **Home** in the system picker left Google TV as the visible launcher in every post-selection screenshot.
3. **Disabling only `launcherx` did make `setupwraith/.RecoveryActivity` the resolver winner**, and the installer rolled back. This is directly captured in the saved session log for two runs on 2026-10-23 (15:20:43 and 15:31:34). The evidence is resolver-level; no `mFocusedApp` capture exists for that window.
4. **Rollback restored stock Home and accessibility.** The saved recovery record and the post-rollback captures show `launcherx` Home, `accessibility_enabled=0`, `enabled_accessibility_services=null`. One numeric-state caveat remains (see Item 4).
5. **The 2026-10-24 12:25:59 system_server crash was caused by the MediaTek `OledFunction` path**, not by `HomeKeyService`: `OledFunction.startOledService` threw `SecurityException` while binding `com.mediatek.OledFuctionService/.OledService` during screen-on. `HomeKeyService` is only correlated in time and is not in the crash stack or nearby log lines.

## Evidence table

| Claim | Observed? | Citation | Confidence |
|---|---|---|---|
| Resolved HOME is `launcherx/.home.HomeActivity`, priority 2 | Yes, direct query | `BASE/gate6-01-current-readonly.txt:1-3`; live query 2026-10-24 13:42 IST | High |
| HOME candidates are launcherx 2, setupwraith 1, gathin 0, FallbackHome -1000 | Yes, direct query | `BASE/gate6-01-current-readonly.txt:4-17` | High |
| Preferred HOME is `gathin/.MainActivity`, `mAlways=true`, selected from all four | Yes, direct query | `BASE/gate6-01-current-readonly.txt:84-86`; `BASE/gate6-02-preferred-home.txt:1-5`; live `dumpsys package preferred-activities` | High |
| `android.app.role.HOME` holder is `com.gathin.tvhome` | Yes, `dumpsys role` | live `dumpsys role` 2026-10-24; `G6/current-state-report.md` also reports it | High |
| Preference + role do **not** change effective HOME while launcherx is enabled | Yes, direct comparison | `BASE/gate6-01-current-readonly.txt:1-3` vs `:84-86`; `docs/TROUBLESHOOTING.md:256-270`; `PROMPT.md:126-128` | High |
| Picker labelled Google TV / Home / Setup Wizard; Home was checked/focused | Yes, UI dump + screenshots | `MYTV/home-picker.xml` (text nodes: `Default home app`, `Google TV`, `Home`, `Setup Wizard`); `MYTV/shots/home-picker.png` (16:00) | High |
| Post-selection screenshots still show Google TV launcher | Yes, visual | `MYTV/shots/picker-after-select.png` (16:13), `home-after-picker-up.png` (16:03), `home-after-force-stop.png` (15:36), `home-preferred-test.png` (15:34) | High |
| With only launcherx disabled, resolver returned `setupwraith/.RecoveryActivity`; installer rolled back | Yes, saved command output | `DB` part `prt_1682b7eff0017qUwIhNcTLD8d0` (2026-10-23 15:20:43); part `prt_168356f370019zg47unL8kMeKb` (15:31:34); `launcher/build-and-install.sh:89,124-125,130-160` | High (resolver); Medium (focus) |
| Rollback restored `launcherx` Home and accessibility 0/null | Yes, post-rollback captures | `BASE/gate4-98-rollback-verify.txt`; `BASE/gate4-111-rollback-complete.txt`; `BASE/gate4-132-final-state.txt` | High |
| 12:25:59 system_server crash is an `OledFunction` SecurityException | Yes, crash buffer | `BASE/gate4-128-filtered-device-log.txt:307-319`; `BASE/gate4-129-crash-buffer.txt:138-161` | High |
| `HomeKeyService` caused that crash | No; contradicted | Crash stack has no HomeKeyService; no HomeKeyService lines at 12:25:59; enabled 12:03-12:05, removed by 12:27 | High that it is **not** the cause |
| Current packages are installed; launcherx enabled=1, setupwraith enabled=0, gathin enabled=0 | Yes, direct query | `BASE/gate6-01-current-readonly.txt:87`; `BASE/gate4-07-state.txt:7,9,11`; live `dumpsys package` / `pm list packages -e/-d` | High |
| Accessibility is `enabled=0`, services `null`; stay-on is 0 | Yes, direct query | `BASE/gate6-01-current-readonly.txt:90-93`; live `settings get` 2026-10-24 | High |

## Item 1 — Why preferred-HOME-only does not override launcherx

### Observed state

`BASE/gate6-01-current-readonly.txt:1-3`:

```text
HOME_RESOLVE
priority=2 preferredOrder=0 match=0x108000 specificIndex=-1 isDefault=true
com.google.android.apps.tv.launcherx/.home.HomeActivity
```

`BASE/gate6-01-current-readonly.txt:4-17` lists four enabled HOME candidates:

```text
#0 launcherx/.home.HomeActivity        priority=2
#1 setupwraith/.RecoveryActivity       priority=1
#2 gathin/.MainActivity                priority=0
#3 tv.settings/.system.FallbackHome    priority=-1000
```

The preferred-activity table still names gathin (`BASE/gate6-01-current-readonly.txt:84-86`):

```text
Preferred Activities User 0:
        4743fac com.gathin.tvhome/.MainActivity
            com.gathin.tvhome/.MainActivity
```

The live preferred record (read-only query) contains:

```text
android.intent.action.MAIN:
  4743fac com.gathin.tvhome/.MainActivity
   mMatch=0x100000 mAlways=true
    Selected from:
      com.google.android.apps.tv.launcherx/.home.HomeActivity
      com.google.android.tungsten.setupwraith/.RecoveryActivity
      com.gathin.tvhome/.MainActivity
      com.android.tv.settings/.system.FallbackHome
    Action: "android.intent.action.MAIN"
    Category: "android.intent.category.HOME"
    Category: "android.intent.category.DEFAULT"
```

`dumpsys role` also names gathin:

```text
name=android.app.role.HOME
holders=com.gathin.tvhome
```

Yet `resolve-activity` still returns launcherx at priority 2, and the live home stack/process is launcherx.

### Explanation

`cmd package set-home-activity` writes the preferred-activity record (and the role holder is gathin), but it does **not** change the effective HOME while the stock launcher remains enabled. This firmware resolves HOME from the enabled candidate table, where `launcherx` is priority 2 and gathin is priority 0. Gathin is a non-system app; its manifest `android:priority="3"` is not reflected in `dumpsys` (it still reports 0), matching the documented Google TV behavior. The preference/role are configuration, not ownership. The effective owner is the resolver/home stack, which is launcherx.

This is the same failure documented in:

- `docs/TROUBLESHOOTING.md:256-270` — `set-home-activity` prints `Success` without changing anything; `android:priority` is ignored for non-system apps; role/resolver may disagree with the real Home; `mFocusedApp` is the ground truth.
- `PROMPT.md:126-128` — `set-home-activity` prints `Success` and changes nothing; confirm with `dumpsys activity activities | grep mFocusedApp`.
- `docs/devices/tcl-75c63b.md` (Home handover section) — the setter reported `Success` while `resolve-activity` still returned launcherx at priority 2.

Confidence: **high** for the observed discrepancy; **high** for the documented mechanism on Google TV builds. The exact internal reason the preferred record is ignored is not visible in the dumps; the practical rule is: preference/role ≠ effective HOME.

## Item 2 — Visual evidence

Screenshots are in `MYTV/shots/`:

| File | Time | What it shows |
|---|---|---|
| `home-preferred-test.png` | 15:34 | Google TV launcher, Apps tab |
| `home-after-force-stop.png` | 15:36 | Google TV home, hero content, “Google TV” branding |
| `home-picker.png` | 16:00 | “Default home app” overlay over Google TV content; radio list Google TV (unchecked), Home (checked, focused), Setup Wizard (unchecked) |
| `picker-focus-up.png` | 16:01 | Picker with focus moved up |
| `home-after-picker-up.png` | 16:03 | Full Google TV home (Home/Movies/Shows/Apps, “Google TV” branding) |
| `picker-current.png` | 16:07 | Picker state |
| `picker-immediate.png` | 16:10 | Picker still over Google TV content |
| `picker-after-select.png` | 16:13 | No overlay; full Google TV home with Home/Movies/Shows/Apps tabs and “Google TV” branding |

`MYTV/home-picker.xml` confirms the dialog package and labels:

```text
package="com.google.android.permissioncontroller"
text="Default home app"
text="Google TV"
text="Home"
text="Setup Wizard"
text="Apps, often called launchers, that replace the Home screens..."
```

Conclusion: selecting the entry labelled **Home** (gathin) did not change the visible launcher. Every post-selection capture still shows the Google TV launcher UI; none shows gathin’s UI. Confidence: **high** for the visual outcome. The picker’s checked dot is not proof of effective ownership (the same mismatch as Item 1).

## Item 3 — Only launcherx disabled: did RecoveryActivity take HOME?

### Direct local evidence

Two runs of `launcher/build-and-install.sh` on **2026-10-23** are preserved in the opencode session DB:

- `DB` part `prt_1682b7eff0017qUwIhNcTLD8d0`, 15:20:43 — first run.
- `DB` part `prt_168356f370019zg47unL8kMeKb`, 15:31:34 — second run, after adding `android:priority="3"` to gathin’s HOME filter.

The saved batch output for each run contains, in order:

```text
$ pm disable-user --user 0 com.google.android.apps.tv.launcherx
Package com.google.android.apps.tv.launcherx new state: disabled-user
$ cmd package set-home-activity --user 0 com.gathin.tvhome/.MainActivity
Success
ERROR: Home resolves to com.google.android.tungsten.setupwraith/.RecoveryActivity, not to the new launcher.
com.google.android.apps.tv.launcherx owns Home again.
On Google TV this usually means com.google.android.tungsten.setupwraith also claims Home: add it to
your debloat list (see README, Troubleshooting), apply the list, then run this script again.
```

The script disables only `STOCK_LAUNCHER` (`launcher/build-and-install.sh:89`):

```sh
DISABLE_STOCK="pm disable-user --user 0 $STOCK_LAUNCHER"
```

It then sets gathin Home (`:125`) and checks Home via `query_home`, which is `resolve-activity` (`:130-131`, `:167`). On mismatch it calls `rollback_home` (`:137-160`), which re-enables launcherx, sets its Home, and verifies it. The “owns Home again” line is the rollback’s success message.

Setupwraith was **not** disabled in these runs: it is absent from `MYTV/debloat-batch1.txt` and `MYTV/debloat-batch2.txt`, and the only `pm disable-user` in the handover batch is launcherx. Therefore the sequence is exactly the requested case: only launcherx disabled, setupwraith enabled, gathin enabled, set-home-activity Success, resolver → `setupwraith/.RecoveryActivity`, rollback.

### Correlation vs. proof

- **Proved:** after disabling only launcherx and setting gathin Home, the script’s `resolve-activity` check returned `com.google.android.tungsten.setupwraith/.RecoveryActivity`; the script treated that as failure and rolled back.
- **Not captured:** `dumpsys activity activities | grep mFocusedApp` during the failure window. The script checks the resolver, not focus. `docs/TROUBLESHOOTING.md:266-270` explicitly warns that the resolver winner is not necessarily the focused activity. So “RecoveryActivity took HOME” is **resolver-level** here; a physical HOME press landing on RecoveryActivity is not in the saved local log.
- **Corroboration:** the user’s later statement (`DB` part `prt_16cdf82c80012R73nLlyWLlXL3`, 2026-10-24) says disabling launcherx alone previously caused `setupwraith/.RecoveryActivity` to become HOME. The analogous device note `docs/devices/master-g-2k-smart-tv.md` (Home takeover) says: “With only `launcherx` disabled, Home fell to `setupwraith`’s `RecoveryActivity` (it opened the last Settings screen).” That is a different TV, so it is precedent, not this TV’s proof.
- **Further repo precedent (other devices):** `docs/TROUBLESHOOTING.md:256-270` (Google TV, Xiaomi MiTV-MOOR2) and `:397-402` (Xiaomi MiTV-MZTU0) document the same takeover and crash-loop pattern.

Confidence: **high** that the resolver returned RecoveryActivity; **medium** that it was the actually focused Home at that instant. The report should not upgrade the resolver result to a captured `mFocusedApp` fact.

## Item 4 — Exact rollback to original state

### Saved recovery record

`~/.cleanyourtv/dual-handover-recovery-192.168.1.6-20261023-163133.txt`:

```text
# Recovery for the dual-package handover on 192.168.1.6 (20261023-163133)
# Run this from the repo root. It enables the stock launcher and setupwraith again.
TV_HOST=192.168.1.6 bash /private/var/folders/.../my-tv/recover-dual.sh

# Manual equivalent:
TV_HOST=192.168.1.6 .../tools/tv.py 'pm enable --user 0 com.google.android.tungsten.setupwraith'
TV_HOST=192.168.1.6 .../tools/tv.py 'pm enable --user 0 com.google.android.apps.tv.launcherx'
TV_HOST=192.168.1.6 .../tools/tv.py 'cmd package set-home-activity --user 0 com.google.android.apps.tv.launcherx/.home.HomeActivity'
TV_HOST=192.168.1.6 .../tools/tv.py 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'

# Original state:
#   launcherx=enabled setupwraith=enabled gathin=enabled
#   accessibility_enabled=0 services=null
```

`MYTV/homekey-backup/dual-state-20261023-163133.txt`:

```text
timestamp=20261023-163133
tv_host=192.168.1.6
home_before=com.google.android.apps.tv.launcherx/.home.HomeActivity
launcherx_before=enabled
setupwraith_before=enabled
gathin_before=enabled
accessibility_enabled=0
enabled_accessibility_services=null
```

`MYTV/recover-dual.sh` also removes `HomeKeyService` from `enabled_accessibility_services`, sets `accessibility_enabled` to 1 only if other services remain (otherwise 0), runs `pm enable` for wizard and stock, resolves stock HOME, runs `set-home-activity`, starts HOME, and verifies (`recover-dual.sh:20-57`).

### Evidence the rollback was performed

- `BASE/gate4-98-rollback-verify.txt`: HOME `launcherx/.home.HomeActivity`; accessibility `null` / `0`; bound/enabled services empty.
- `BASE/gate4-111-rollback-complete.txt`: `ACCESSIBILITY_ENABLED 0`, `ENABLED_SERVICES null`, `HOME_RESOLVED` launcherx, `mFocusedApp` launcherx.
- `BASE/gate4-132-final-state.txt`: `STAYON 0`, `ACCESS 0 null`, `mWakefulness=Awake`, display ON, `mResumedActivity`/`mFocusedApp` launcherx.

### Numeric-state caveat

“enabled” in the recovery record means “not disabled” (`pm list packages -e` includes the package), not necessarily numeric state 1. The captured numeric states before the dual test were:

- `launcherx` `enabled=1` (`BASE/gate4-07-state.txt:7`)
- `setupwraith` `enabled=0` (`BASE/gate4-07-state.txt:9`)
- `gathin` `enabled=0` (`BASE/gate4-07-state.txt:11`)

`pm enable` sets numeric state 1. So the saved manual equivalent is exact for launcherx but would change setupwraith from default 0 to explicit 1. The current state is back to `setupwraith enabled=0` (`BASE/gate6-01-current-readonly.txt` and live query), which means a later `pm default-state` (or equivalent) was used, or the build normalized it; that step is not recorded in the recovery file. The recovery record is sufficient to restore **Home and accessibility**, but it does not by itself prove exact numeric restoration of setupwraith.

## Item 5 — OledFunction incident (2026-10-24 12:25:59)

### Observed timeline

From `BASE/gate4-128-filtered-device-log.txt:307-319` and `BASE/gate4-129-crash-buffer.txt:138-161`:

```text
12:25:56.600 W WindowManager: removeWindowToken: Attempted to remove non-existing token ...
12:25:58.399 I PowerManagerService: Waking up from Asleep (uid=2000, reason=WAKE_REASON_UNKNOWN, details=PowerCommand)...
12:25:59.045 E AndroidRuntime: *** FATAL EXCEPTION IN SYSTEM PROCESS: android.ui
12:25:59.045 E AndroidRuntime: java.lang.SecurityException: Unable to find app for caller
  android.app.ActivityThread$ApplicationThread@26070fe (pid=794) when binding service
  Intent { cmp=com.mediatek.OledFuctionService/.OledService }
12:25:59.045 E AndroidRuntime:  at com.android.server.policy.OledFunction.startOledService(OledFunction.java:63)
12:25:59.045 E AndroidRuntime:  at com.android.server.policy.PhoneWindowManager.finishScreenTurningOn(PhoneWindowManager.java:6311)
12:25:59.045 E AndroidRuntime:  at com.android.server.policy.PhoneWindowManager.finishWindowsDrawn(PhoneWindowManager.java:6279)
12:25:59.045 E AndroidRuntime:  at com.android.server.policy.PhoneWindowManager$PolicyHandler.handleMessage(PhoneWindowManager.java:938)
```

Consequences in the same buffer:

```text
12:25:59.378 29916 E AndroidRuntime: FATAL EXCEPTION: main
12:25:59.378 29916 E AndroidRuntime: Process: com.gathin.tvhome, PID: 29916
12:25:59.378 29916 E AndroidRuntime: DeadSystemException: The system died; earlier logs will point to the root cause
12:25:59.666  1275 E AndroidRuntime: Process: com.mediatek.tv.service, PID: 1275
12:25:59.673  1811 E AndroidRuntime: Process: com.smartdevice.livetv, PID: 1811
12:25:59.693  1762 E AndroidRuntime: Process: com.google.android.katniss:interactor, PID: 1762
```

system_server restarted: the crash is logged under PID 794; later logs are under PID 3718 (`BASE/gate4-128-filtered-device-log.txt:338`; `BASE/gate4-126-recovery-logcat.txt:338-344`), with `BOOT_COMPLETED` at 12:26:21.639. The gathin/mediatek/livetv/katniss failures are `DeadSystemException` consequences of system_server dying, not independent causes.

### Causation vs. correlation

- **Causation (proved by the stack):** system_server’s `OledFunction.startOledService` tried to bind `com.mediatek.OledFuctionService/.OledService` during `finishScreenTurningOn` after a `PowerCommand` wake, threw `SecurityException: Unable to find app for caller ...`, and killed the system process. This is a platform/MediaTek OLED-function path.
- **Correlation only:** `HomeKeyService` had been enabled earlier (12:03-12:05, `BASE/gate4-05-accessibility-after.txt:1-4`) and was removed by the rollback by 12:27 (`BASE/gate4-98-rollback-verify.txt`, `BASE/gate4-111-rollback-complete.txt`). No capture proves its state at 12:25:59, and there are no `HomeKeyService` log lines around the crash. It is not in the stack and should **not** be named as the cause.
- **Later, separate events:** at 12:34:15 the power key was pressed, 12:34:16 the device went to sleep, 12:34:18 `com.smartdevice.dailyshortcut` crashed, and the device woke around 12:34:30 (`BASE/gate4-128-filtered-device-log.txt:561-570`). These are post-incident and not part of the 12:25:59 system_server crash.

## Item 6 — Current state snapshot

Read-only query on **2026-10-24 13:42 IST**, matching the earlier `gate6-01` capture:

| Package | Installed | `pm list -e` | `pm list -d` | `dumpsys package` User 0 | HOME activity | HOME priority |
|---|---:|---:|---:|---|---|---:|
| `com.google.android.apps.tv.launcherx` | yes | yes | no | `enabled=1` | `.home.HomeActivity` | 2 |
| `com.google.android.tungsten.setupwraith` | yes | yes | no | `enabled=0` (default) | `.RecoveryActivity` | 1 |
| `com.gathin.tvhome` | yes | yes | no | `enabled=0` (default) | `.MainActivity` | 0 |

`com.android.tv.settings/.system.FallbackHome` is also an enabled HOME candidate at priority -1000 (`BASE/gate6-01-current-readonly.txt:16-17`); its package list state was not separately queried in this snapshot.

Other observed state:

```text
resolve-activity: priority=2 ... com.google.android.apps.tv.launcherx/.home.HomeActivity
preferred HOME:   com.gathin.tvhome/.MainActivity (mAlways=true)
role HOME holder: com.gathin.tvhome (dumpsys role)
home stack:       Stack #1 type=home ... A=10045:com.google.android.apps.tv.launcherx
mResumedActivity/mFocusedApp: com.google.android.apps.tv.dreamx/...DreamActivity (transient at 13:42;
                              earlier query: com.github.damontecres.wholphin/.MainActivity)
accessibility_enabled=0
enabled_accessibility_services=null
stay_on_while_plugged_in=0
```

Interpretation: the device is in the same split-brain state as Item 1. Configuration (preferred activity + role) says gathin; the resolver and the live home stack say launcherx. The current foreground app is not HOME, so no physical HOME press was performed (read-only investigation). The effective Home under a HOME press is inferred from the resolver/home stack, not directly re-tested in this snapshot.

Note: `cmd role get-role-holders android.app.role.HOME` returns `Unknown command: get-role-holders` on this Android 11 TV, but `dumpsys role` does report `holders=com.gathin.tvhome`. Do not use the missing `cmd role` subcommand as evidence that no role exists.

## Consolidated timeline

| Time (IST) | Event | Evidence |
|---|---|---|
| 2026-10-23 15:00 / 15:04 | Debloat batch 1 / batch 2; neither list contains setupwraith or launcherx | `MYTV/debloat-batch1.txt`, `MYTV/debloat-batch2.txt`; `DB` parts at 15:00:14, 15:04:31 |
| 2026-10-23 15:20:43 | First build-and-install: only launcherx disabled; set-home Success; resolver → RecoveryActivity; rollback | `DB` part `prt_1682b7eff0017qUwIhNcTLD8d0` |
| 2026-10-23 15:31:34 | Second run after adding gathin HOME priority 3; same result | `DB` part `prt_168356f370019zg47unL8kMeKb` |
| 2026-10-23 15:34 | Preferred-HOME test screenshot (Google TV Apps) | `MYTV/shots/home-preferred-test.png` |
| 2026-10-23 15:36 | Force-stop stock launcher; Google TV returns | `MYTV/shots/home-after-force-stop.png` |
| 2026-10-23 16:00-16:13 | Picker test: Home checked, selected; post-selection still Google TV | `MYTV/shots/home-picker.png`, `picker-focus-up.png`, `home-after-picker-up.png`, `picker-current.png`, `picker-immediate.png`, `picker-after-select.png`; `MYTV/home-picker.xml` |
| 2026-10-23 16:31:33 | Dual-handover recovery record / original state captured | `~/.cleanyourtv/dual-handover-recovery-192.168.1.6-20261023-163133.txt`; `MYTV/homekey-backup/dual-state-20261023-163133.txt` |
| 2026-10-24 12:03-12:05 | HomeKeyService enabled | `BASE/gate4-05-accessibility-after.txt:1-4` |
| 2026-10-24 12:25:58.399 | Wake from asleep (`PowerCommand`) | `BASE/gate4-128-filtered-device-log.txt:308` |
| 2026-10-24 12:25:59.045 | system_server fatal SecurityException in `OledFunction.startOledService` | `BASE/gate4-128-filtered-device-log.txt:309-319` |
| 2026-10-24 12:25:59.378-693 | gathin / mediatek.tv.service / livetv / katniss DeadSystemException | `BASE/gate4-128-filtered-device-log.txt:325-335` |
| 2026-10-24 12:26:21.639 | BOOT_COMPLETED under new system_server PID 3718 | `BASE/gate4-126-recovery-logcat.txt:338-344` |
| 2026-10-24 12:27 | Rollback verified: launcherx Home, accessibility 0/null | `BASE/gate4-98-rollback-verify.txt`, `BASE/gate4-111-rollback-complete.txt`, `BASE/gate4-132-final-state.txt` |
| 2026-10-24 12:34:15-30 | Power key, sleep, dailyshortcut crash, wake (separate) | `BASE/gate4-128-filtered-device-log.txt:561-570` |
| 2026-10-24 13:16 | `gate6-01` capture | `BASE/gate6-01-current-readonly.txt` |
| 2026-10-24 13:42 | Live read-only confirmation | query output in this report |

## Gaps / cannot prove

1. **No `mFocusedApp` capture during the launcherx-only failure.** The 15:20/15:31 evidence is `resolve-activity` output. The docs say resolver winner may differ from focus, so the report cannot claim a captured focused `RecoveryActivity`; it can claim the resolver returned it and the installer rolled back.
2. **No log of a physical HOME press landing on RecoveryActivity.** The user-reported statement and the master-g-2k device note corroborate the pattern, but they are not a local keypress capture.
3. **No exact numeric-state restoration path for setupwraith.** The recovery file uses `pm enable` (state 1); the original/current state is 0. A later `pm default-state` (or equivalent) is implied by the current state but not recorded in the recovery file.
4. **No proof that HomeKeyService participated in the 12:25:59 crash.** The stack points to OledFunction; HomeKeyService is only correlated in time. The report treats the OledFunction SecurityException as the proven cause and HomeKeyService as not implicated.
5. **No current physical HOME press.** The investigation was read-only; the effective Home at 13:42 is inferred from `resolve-activity` and the home stack, not from a new keypress.
6. **The 12:34 dailyshortcut crash was not analyzed** beyond noting it is separate from the 12:25:59 system_server crash.
7. **Role command gap.** `cmd role get-role-holders` is unavailable on this build; `dumpsys role` was used instead. The role holder is gathin, but the role is not effective ownership (see Item 1).

## Provenance warnings

- `G6/current-state-report.md` and `G6/scripts-notes.md` were produced by another process, not by this reconstruction. `current-state-report.md`’s role claim is consistent with `dumpsys role`; an earlier draft of `scripts-notes.md` named a TCL 75C63B target, which was not this device, and has been corrected to the Skyworth `SW-22AE NF` / SW6H. Do not use those files as primary evidence for device identity or for the 15:20/15:31 attempt.
- The primary evidence for Item 3 is the opencode session DB part IDs above, not the other-agent summaries.
