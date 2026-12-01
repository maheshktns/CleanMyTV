# REPORT — Gate 7

Date / time: 2026-12-01 11:07 IST
Evidence folder: `CleanYourTV-baselines/gate7-20261201/`
Final state: helper ON

| Step | Result (PASS/FAIL/SKIPPED) | Evidence file(s) | Unexpected output (copy exact lines) |
|---|---|---|---|
| 1 Preflight | PASS | s1-* | First read `mWakefulness=Dreaming`; owner woke it with the remote; then `mWakefulness=Awake`. APK sha matched, so Step 2 skipped. |
| 2 Install (or skipped, sha already matched) | SKIPPED | (none) | Installed sha256 already `e47723f8414a368916134ac3888c4cea8e984fb0ff1641af9b2e8326abcadea5` = tested build. |
| 3 Redirect on | PASS | s3-* | `label=Home button`, `eventTypes=TYPE_WINDOW_STATE_CHANGED`, `Crashed services:{}`, log `redirect-only stock=com.google.android.apps.tv.launcherx`. |
| 4 Home: Settings | PASS | s4-settings-* | focus `com.gathin.tvhome/.MainActivity`; 1 new redirect line. |
| 4 Home: YouTube | PASS | s4-youtube-* | focus gathin; 1 new redirect line. |
| 4 Home: Hotstar | PASS | s4-hotstar-* | focus gathin; 1 new redirect line. |
| 4 Home: other app (name) | PASS | s4-extra-* | owner opened an app (name not reported); focus gathin; 1 new redirect line. |
| 4 Memory pill / recents visible (owner) | PASS | owner chat | Memory pill visible at top; owner could not clearly identify the recent-apps row but saw no problem. |
| 5 Sleep 1 min | PASS | s5-1-* | pid 818 unchanged; `WAKE_REASON_POWER_BUTTON`; helper on; Home->gathin. dailyshortcut SCREEN_OFF crash (pre-existing noise, see note). |
| 5 Sleep 5 min | PASS | s5-2-* | pid 818 unchanged; `WAKE_REASON_POWER_BUTTON`; helper on; Home->gathin. dailyshortcut noise only. |
| 5 Sleep 15 min | PASS | s5-3-* | pid 818 unchanged; `WAKE_REASON_POWER_BUTTON`; helper on; Home->gathin. dailyshortcut noise only. |
| 6 Cold start: what owner saw on screen | PASS | owner chat | Google TV for about a second or less, then CleanYourTV. |
| 6 Helper bound after cold start | PASS | s6-* | `accessibility_enabled=1`, `label=Home button` bound, Home->gathin after restart. |
| 6 ADB came back on its own (yes/no) | PASS (yes) | s6-05 | yes; `service.adb.tcp.port=5555`, `persist.adb.tcp.port` empty. |
| 8 Rollback (only if done) | N/A | not done | — |

How network ADB is enabled on this TV (owner's answer):
Owner confirmed they can re-enable network ADB from the TV menu (Settings > System > Developer options). The exact original enablement method was not stated. `persist.adb.tcp.port` is empty but `service.adb.tcp.port=5555`; ADB returned on its own after the cold start.

Owner comments (flash duration at boot, anything odd):
At boot Google TV shows for about a second or less, then CleanYourTV. Memory pill visible. No black screen or flicker reported.

Note on FATAL lines (no action requested):
Every SCREEN_OFF produced a `com.smartdevice.dailyshortcut` FATAL (`ScreenOnReceiver` / `ArtTimeVideoPlayManager` lateinit). This is the known Skyworth "Art Time" bug and pre-exists the helper (11-30, with HomeKeyService OFF). Across all cycles: `OledFunction` count = 0, `FATAL EXCEPTION IN SYSTEM PROCESS` count = 0, system_server PID stayed 818.

Questions for the reviewer (max 3):
1. Confirm the `dailyshortcut` SCREEN_OFF crash needs no action (treated as noise per NOTE-gate7.md).
2. Given `persist.adb.tcp.port` is empty, do you want a documented one-line recovery for re-enabling network ADB in a future gate?
