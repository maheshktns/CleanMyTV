# HANDOFF — Gate 7: make CleanYourTV the Home screen with the redirect (no package disabling)

From: reviewer (Copilot). To: the agent working in `/Users/maheshkotnis/Documents/Projects/CleanYourTV`.
Read this whole file before running anything. Follow the steps in order. Stop at every **STOP** line.

## 0. Decision (do not re-open it)

- **Gate 6 is cancelled.** Do not run any Gate 6 script or any `pm disable-user` / `pm disable` on
  `com.google.android.apps.tv.launcherx` or `com.google.android.tungsten.setupwraith`.
  Recovery is not proven, and the risks are Wi-Fi loss, broken Cast and a factory reset (docs/TROUBLESHOOTING.md).
- **Gate 4 already worked.** With `HomeKeyService` enabled in redirect-only mode, Home from Settings,
  YouTube, Hotstar and the Memory screen landed on `com.gathin.tvhome/.MainActivity`
  (`gate4-12/22/35/57-*-timing.txt`). The redirect also held after a remote sleep and wake (`gate4-93-after-power-focus.txt`).
- **The 12:25:59 system_server crash came right after an ADB-initiated wake, not a remote wake.**
  From `gate4-128-filtered-device-log.txt`:
  - 11:52:47 wake by `WAKE_REASON_POWER_BUTTON` (uid 1000): no crash.
  - 12:25:58.399 `Waking up from Asleep (uid=2000, reason=WAKE_REASON_UNKNOWN, details=PowerCommand)`:
    system_server crashed 0.6 s later, FATAL `SecurityException` in `OledFunction.startOledService`.
    uid 2000 is the ADB shell, and `details=PowerCommand` is what `svc power stayon ...` logs when it wakes the device.
  - 12:34:30 wake by `WAKE_REASON_POWER_BUTTON`: no crash.
  - The adb wake is the best explanation; it is not proven. Step 5 tests remote wakes with the helper on.
- **New rule: never wake, sleep or keep-awake the TV over ADB.** Forbidden commands:
  - `svc power ...`
  - `settings put global stay_on_while_plugged_in ...`
  - `input keyevent POWER|SLEEP|WAKEUP|26|223|224`
  - `cmd power ...`
  - `reboot` and `tools/tv.py --reboot`

  The owner uses the physical remote for every power action.
- Allowed key injection, only while the TV is awake: `input keyevent KEYCODE_HOME`, `KEYCODE_BACK`,
  `KEYCODE_DPAD_*` and `KEYCODE_DPAD_CENTER`.
- Do not edit source code and do not rebuild in this gate.

## 1. Conventions

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
export TV_HOST=192.168.1.6
PY=tools/venv/bin/python
tv() { "$PY" tools/tv.py "$@"; }
EV=/Users/maheshkotnis/Documents/Projects/CleanYourTV-baselines/gate7-$(date +%Y%m%d)
mkdir -p "$EV"
```

- Save every command's output to `$EV/<step>-<name>.txt`, as shown in each step.
- Each step lists its expected result. If the result differs, **STOP**, roll back if the helper is on (section 8),
  and write the report (section 9). Do not improvise a fix.
- Before any step marked **OWNER**, ask the owner in chat and wait for them to confirm it is done.

### Live progress: push after every step

The reviewer follows the run on GitHub. After **each** step (and right away on any STOP or rollback):

```sh
X=~/Documents/Projects/CleanMyTV; G=$X/02-from-deepseek/gate7
mkdir -p "$G"; cp "$EV"/*.txt "$G"/ 2>/dev/null
# append one line per step to the progress log, e.g.:
echo "$(date '+%F %T') | Step 3 | PASS | Home button bound, redirect-only log seen" >> "$G/PROGRESS.md"
grep -rlE '[A-Za-z0-9._%+-]+@gmail\.com' "$G" && echo "REDACT E-MAILS FIRST"
cd "$X" && git add 02-from-deepseek/gate7 && git commit -qm "gate7: step N <PASS|FAIL|STOP>" && git pull -q --rebase && git push -q; cd - >/dev/null
```

- Write the `PROGRESS.md` line with date and time, step, PASS, FAIL, STOP or WAITING-OWNER, and a few words.
- Write one line when you start waiting for the owner too, so the reviewer can see where you are.
- If the grep prints `REDACT E-MAILS FIRST`, replace each address with `<redacted-account>` before committing.
- Only `02-from-deepseek/gate7/` is committed. Never `git add` anything else, and never add `tools/adbkey`.
- At the start of every step, run `git -C ~/Documents/Projects/CleanMyTV pull -q`.
  If a file `01-to-deepseek/STOP` exists, stop at once, roll back (section 8) and tell the owner.
  If `01-to-deepseek/NOTE-gate7.md` exists, read it before continuing; it holds reviewer corrections.
- If the push fails because of a login, tell the owner once and keep working. Push again at the next step.

## 2. Step 1 — Read-only preflight

```sh
tv --probe                                                                > "$EV/s1-01-probe.txt"
tv 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME' > "$EV/s1-02-home.txt"
tv 'pm list packages -d | grep -E "launcherx|setupwraith|tvhome"; echo END' > "$EV/s1-03-disabled.txt"
tv 'settings get secure enabled_accessibility_services; settings get secure accessibility_enabled; settings get global stay_on_while_plugged_in' > "$EV/s1-04-a11y.txt"
tv 'appops get com.gathin.tvhome GET_USAGE_STATS'                         > "$EV/s1-05-usage.txt"
tv 'p=$(pm path com.gathin.tvhome | head -n1 | cut -d: -f2); sha256sum "$p"' > "$EV/s1-06-apk-sha.txt"
tv 'pidof system_server; uptime'                                          > "$EV/s1-07-ss-pid.txt"
tv 'dumpsys power | grep -E "mWakefulness|Display Power"'                 > "$EV/s1-08-power.txt"
```

Expected:
- `--probe` shows the Skyworth SW-22AE NF on Android 11.
- Home resolves to `com.google.android.apps.tv.launcherx/.home.HomeActivity`. This is normal, and it stays that way all gate.
- No disabled packages: only `END` is printed.
- Accessibility services `null`, flag `0` (or `null`), stay-on `0`.
- `GET_USAGE_STATS: allow`.
- `mWakefulness=Awake`. If it is `Dreaming` or `Asleep`, ask the **OWNER** to wake the TV with the remote. Never wake it yourself.

APK check:
- If the installed sha256 is `e47723f8414a368916134ac3888c4cea8e984fb0ff1641af9b2e8326abcadea5`
  (`app-release-memory-home.apk`, the build that passed Gate 4), skip to Step 3.
- Otherwise go to Step 2.

## 3. Step 2 — Install the Gate 4 build (only if the Step 1 sha differs)

Use exactly the tested APK. Do not rebuild, and do not use `launcher/build-and-install.sh`.
Even with `STOCK_LAUNCHER=none`, that script requires Home to resolve to `com.gathin.tvhome`.
On this TV Home never resolves there while launcherx is enabled, so the script exits before it enables the helper.

```sh
APK=/Users/maheshkotnis/Documents/Projects/CleanYourTV-candidate/app-release-memory-home.apk
shasum -a 256 "$APK"     # must print e47723f8414a368916134ac3888c4cea8e984fb0ff1641af9b2e8326abcadea5
"$PY" tools/b64push.py "$APK" /data/local/tmp/tvhome.apk
tv 'pm install -r /data/local/tmp/tvhome.apk; rm -f /data/local/tmp/tvhome.apk' > "$EV/s2-01-install.txt"
tv 'p=$(pm path com.gathin.tvhome | head -n1 | cut -d: -f2); sha256sum "$p"'  > "$EV/s2-02-apk-sha.txt"
tv 'appops get com.gathin.tvhome GET_USAGE_STATS'                              > "$EV/s2-03-usage.txt"
```

Expected:
- `Success`.
- The installed sha256 is `e47723f8…`.
- `GET_USAGE_STATS: allow` is still set.

Never run `pm uninstall`, because it loses the GET_USAGE_STATS grant.

## 4. Step 3 — Turn the redirect on

If Step 1 printed `null` for `enabled_accessibility_services`:

```sh
tv 'am start -n com.gathin.tvhome/.MainActivity >/dev/null; sleep 4; settings put secure enabled_accessibility_services com.gathin.tvhome/com.gathin.tvhome.HomeKeyService; settings put secure accessibility_enabled 1; echo done' > "$EV/s3-01-enable.txt"
sleep 5
tv 'dumpsys accessibility | grep -E "Bound services|Enabled services|Crashed services"' > "$EV/s3-02-a11y.txt"
tv 'logcat -d -s HomeKeyService | tail -n 20'                                         > "$EV/s3-03-log.txt"
```

If Step 1 showed another service in the list, append `:com.gathin.tvhome/com.gathin.tvhome.HomeKeyService`
to the existing value instead of replacing it, and note that in the report.

Expected:
- `Bound services` contains `label=Home button` and `eventTypes=TYPE_WINDOW_STATE_CHANGED`, the same as `gate4-05-accessibility-after.txt`.
- No HomeKeyService entry under `Crashed services`.
- The log contains `redirect-only stock=com.google.android.apps.tv.launcherx activities=[...]`.

## 5. Step 4 — Home redirect tests (TV awake)

For each app, in this order: Settings, YouTube, Hotstar, then one more app the owner uses:
1. **OWNER**: open the app with the remote.
2. **OWNER**: press Home on the remote.
3. Run:

```sh
sleep 2
tv 'dumpsys activity activities | grep -E "mResumedActivity|mFocusedApp"' > "$EV/s4-<app>-focus.txt"
tv 'logcat -d -s HomeKeyService | tail -n 5'                              > "$EV/s4-<app>-log.txt"
```

Expected: `mFocusedApp` is `com.gathin.tvhome/.MainActivity`. The log shows one new `redirecting from ...HomeActivity` line per press.

**STOP and roll back (section 8)** on any of these:
- More than 3 new redirect lines for one press (a loop).
- `mFocusedApp` is `setupwraith`'s RecoveryActivity or `FallbackHome`.
- The owner reports a black screen or flicker that does not settle.

Also ask the **OWNER** to confirm that the Memory pill and the recent-apps row show on the CleanYourTV Home.

## 6. Step 5 — Sleep and wake with the remote only

Run 3 cycles: 1 minute, 5 minutes, then **15 minutes**. The crash came after about 11 minutes asleep. For each cycle `<n>`:

1. `tv 'pidof system_server' > "$EV/s5-<n>-pid-before.txt"`
2. **OWNER**: press Power on the remote to sleep, wait the cycle time, then press Power on the remote to wake.
   Network ADB drops in standby, so send no commands while the TV is asleep.
3. After the owner confirms the TV is awake (wait 20 s for Wi-Fi):

```sh
tv 'pidof system_server'                                                > "$EV/s5-<n>-pid-after.txt"
tv 'logcat -b crash -d | grep -E "FATAL|OledFunction" | tail -n 5; echo END' > "$EV/s5-<n>-crash.txt"
tv 'logcat -d | grep -E "PowerManagerService: (Waking|Going)" | tail -n 4' > "$EV/s5-<n>-power.txt"
tv 'settings get secure enabled_accessibility_services; settings get secure accessibility_enabled' > "$EV/s5-<n>-a11y.txt"
```

4. **OWNER**: press Home. Then repeat the Step 4 focus check and save it as `s5-<n>-focus.txt`.

Expected:
- The system_server PID is unchanged.
- No new `FATAL`/`OledFunction` line. Lines dated `10-24` are old; compare timestamps.
- The last wake line says `WAKE_REASON_POWER_BUTTON`, not `uid=2000`.
- The helper is still enabled.
- Home lands on gathin.

If system_server restarts after a **remote** wake, **STOP**, roll back and report. That would be new evidence against the helper.

## 7. Step 6 — Cold start, the "startup page" (OWNER approval required)

Run this step only if Steps 3–5 all passed.

Risk: `persist.adb.tcp.port` is empty, so network ADB may not come back after a full restart.
The TV stays usable either way: launcherx is enabled and untouched, so the worst case is plain Google TV with no ADB.

1. Ask the owner how network ADB was turned on for this TV, and confirm they can turn it on again from the TV
   menu (Settings > System > Developer options). Record the answer in the report.
2. **OWNER**: power off with the remote, unplug the TV from mains for 30 s, plug it back in, and power on with the remote.
3. **OWNER**: report what appears on screen. Expected: Google TV for about a second or less, then CleanYourTV.
4. When ADB answers again, run:

```sh
tv 'settings get secure enabled_accessibility_services; settings get secure accessibility_enabled' > "$EV/s6-01-a11y.txt"
tv 'dumpsys accessibility | grep -E "Bound services|Enabled services"'      > "$EV/s6-02-a11y.txt"
tv 'dumpsys activity activities | grep -E "mResumedActivity|mFocusedApp"'   > "$EV/s6-03-focus.txt"
tv 'logcat -d -s HomeKeyService | tail -n 20'                               > "$EV/s6-04-log.txt"
tv 'getprop service.adb.tcp.port; getprop persist.adb.tcp.port'             > "$EV/s6-05-adbport.txt"
```

If ADB does not come back within 5 minutes, ask the owner to report what is on screen and to re-enable network
debugging. Then continue.

If the helper is not bound after the restart (Android 11 can reset `accessibility_enabled` at boot):
- Re-run Step 3 once and record the result.
- Then **STOP** and report. Do not add boot hacks or enable `RESTORE_KEY_SERVICES`; the reviewer will decide the fix.

## 8. Rollback (safe, needs no package changes)

Home ownership is never changed in this gate, so rollback only removes the helper:

```sh
tv 'settings delete secure enabled_accessibility_services; settings put secure accessibility_enabled 0; echo rolled-back' > "$EV/s8-rollback.txt"
tv 'dumpsys accessibility | grep -E "Bound services|Enabled services"; dumpsys activity activities | grep mFocusedApp' >> "$EV/s8-rollback.txt"
```

If Step 1 had other accessibility services, restore that exact value instead of deleting the setting.

Without ADB, the owner can do the same on the TV: Settings > System > Accessibility > **Home button** > off.
Do not run `pm enable`, `pm default-state`, `set-home-activity` or any Gate 6 recovery script; none of them are needed.

## 9. Report back

Write `REPORT-gate7.md` using the template in `REPORT-TEMPLATE.md`, which sits next to this file.
Save it in `$EV/`. Then copy `$EV/` into the exchange repo (https://github.com/maheshktns/CleanMyTV)
as `02-from-deepseek/gate7/`, commit and push. If you cannot push, the owner does it.
Never commit `tools/adbkey`, APKs or anything containing Google account e-mails.

Keep the report short: one row per step with PASS, FAIL or SKIPPED, the evidence file name, and the exact unexpected output if any.
Do not write a new analysis of Gates 1–6, and do not plan the next gate. The reviewer will.
