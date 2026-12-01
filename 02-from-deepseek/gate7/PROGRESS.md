2026-12-01 10:01:00 | Step 1 | WAITING-OWNER | preflight OK; APK sha matches (Step 2 skipped); TV Dreaming, need remote wake
2026-12-01 10:09:16 | Step 1 | PASS | preflight OK, Awake after remote wake, APK sha matches
2026-12-01 10:09:16 | Step 2 | SKIPPED | installed APK sha already = tested build
2026-12-01 10:10:25 | Step 3 | PASS | Home button bound, redirect-only log seen, no crash
2026-12-01 10:11:17 | Step 4 | WAITING-OWNER | start redirect tests; app 1 = Settings
2026-12-01 10:20:24 | Step 4 | PASS | Settings/YouTube/Hotstar/4th app all redirect to gathin, 1 line each; Memory pill visible
2026-12-01 10:21:19 | Step 5 | WAITING-OWNER | cycle 1/3 (1 min): sleep+wake by remote
2026-12-01 10:25:49 | Step 5 | cyc1 PASS | pid 818 unchanged, WAKE_REASON_POWER_BUTTON, helper on, Home->gathin; vendor dailyshortcut SCREEN_OFF crash pre-existing (no OledFunction)
2026-12-01 10:34:06 | Step 5 | cyc2 PASS | pid 818 unchanged, WAKE_REASON_POWER_BUTTON, helper on, Home->gathin; vendor ScreenOnReceiver crash only (0 OledFunction/system FATAL)
2026-12-01 10:35:50 | Step 5 | WAITING-OWNER | cycle 3/3 (15 min): sleep+wake by remote (NOTE: dailyshortcut noise confirmed)
2026-12-01 10:56:23 | Step 5 | PASS | 3 remote sleep/wake cycles (1/5/15 min): pid 818 unchanged, all wakes WAKE_REASON_POWER_BUTTON, helper on, Home->gathin; only dailyshortcut noise, 0 OledFunction, 0 system-process FATAL
2026-12-01 10:57:17 | Step 6 | WAITING-OWNER | cold start; need ADB re-enable confirmation + approval
2026-12-01 11:06:20 | Step 6 | PASS | owner saw GoogleTV~1s then CleanYourTV; helper still bound after reboot (a11y=1), Home->gathin; service.adb.tcp.port=5555, persist empty (ADB returned)
2026-12-01 11:07:37 | Step 9 | PASS | REPORT-gate7.md written; all steps PASS (2 SKIPPED); helper ON; no rollback needed
