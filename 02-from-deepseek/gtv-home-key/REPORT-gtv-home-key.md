# Report — Home on Google TV returns to CleanYourTV

Date: 2026-12-03
TV: Skyworth SW-22AE NF, Android 11 (SDK 30). Applied the patch on top of `13-google-tv` (white banner).

## Result — all owner checks pass

- **a. The fix works.** Owner: Home → Google TV tile → 10 s (Google TV stayed up) → Home once. Back on CleanYourTV;
  `s3-03-log.txt` = `Google TV pass closed by the Home key`. `s3-02-resumed.txt` =
  `mResumedActivity: ...com.gathin.tvhome/.MainActivity`. Owner: "done."
- **b. App from Google TV still works.** Owner opened Prime Video from Google TV (it opened normally, not bounced),
  then Home → CleanYourTV. `s3-07-log.txt` = `Google TV pass closed by
  com.amazon.amazonvideo.livingroom/...MainActivity`, then `redirecting from ...launcherx...HomeActivity`.
  `s3-06-resumed.txt` = `...com.gathin.tvhome/.MainActivity`. Owner: "done."
- **c. Google TV still stays up.** After 30 s untouched, `s3-08-stays.txt` =
  `mResumedActivity: ...launcherx/.home.HomeActivity`. Owner: "done."
- **d. Bluetooth still works.** Accessories screen opened (`AddAccessoryActivity`); owner pressed Back (it needed a
  second Back to leave the screen). Crash count `0` (`s3-09-crash-count.txt`). Owner: "done."

## Patch / build / install

- Base check: `google-tv present` (`s0-base.txt`).
- Patch sha256: `8024b7be918bb77a38f7c3e2ac4d2f7d6aebdbdf3c612d8642f224532b95b884` (`s0-patch-sha.txt`) — matches.
- Apply check: `exit 0` (`s1-01-apply-check.txt`); applied, `homekey` count in `StockPass.java` = 2 (`s1-02-apply.txt`).
- Build: `BUILD SUCCESSFUL ... exit 0` (`s1-03-build.txt`).
- APK: `efc73f92c6e10885159fe170f365f6e93a77c05bdcaa23bc35b994d200e4dbbe`, 525,418 B (`s1-04-apk.txt`).
- Install: `Success` (`s2-01-install.txt`).
- Accessibility: `Bound services:{Service[label=Home button, ...]}`, `Crashed services:{}` (`s2-03-a11y.txt`).
- Permission: `android.permission.BLUETOOTH_ADMIN: granted=true` (`s2-04-bt-perm.txt`).
- Rollback APK saved: `3ce737f3…` (525,178 B), `backup-app-release.apk`.

## Notes

- `logcat -c` does not fully clear on this TV; as instructed, logs are cut by the `T1`/`T2` time markers
  (`s3-00-T1.txt`, `s3-04-T2.txt`) rather than a fresh buffer.
- Owner opened Prime Video in check b (handoff said "e.g. YouTube"); any app is allowed by the handoff.
- In check d the first Back left the accessories screen up, so a second Back was used to return to CleanYourTV;
  crash count remained 0.
- Dock band is still Glass (unchanged). No IP addresses are included here.
