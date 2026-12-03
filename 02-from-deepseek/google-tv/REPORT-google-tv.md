# Report — Google TV tile (white-background banner) + permanent BLUETOOTH_ADMIN

Date: 2026-12-03
TV: Skyworth SW-22AE NF, Android 11 (SDK 30). Re-probed at the TV's current IP after the earlier Wi-Fi change.

This run uses the **updated** handoff/patch (commit "Google TV tile: white background"), so the Google TV logo now
sits on a **white** background as the owner asked. Patch sha256:
`a42afd46b9c71d2645ce410450b850ce2f6c11904d41abf3a4c15e1a182059ff` (`s0-patch-sha.txt`).
Only the banner image differs from the earlier dark-background patch; the text hunks are identical.

## Result — all owner checks pass

- **a. Tile present, white background.** Google TV tile appears among the apps and focuses; the logo is on white.
  Screenshot `s3-01-tile.png`. Owner: "done."
- **b. Google TV stays up.** Owner pressed OK; Google TV (`com.google.android.apps.tv.launcherx/.home.HomeActivity`)
  stayed foreground. `s3-03-resumed.txt` = `mResumedActivity: ...launcherx/.home.HomeActivity`. Owner: "done."
  `s3-04-log.txt` = no `redirecting from` / `Google TV pass` line in the 3b window.
- **c. Home resumes our helper.** Owner opened YouTube then pressed Home → back on CleanYourTV.
  `s3-06-resumed.txt` = `mResumedActivity: ...com.gathin.tvhome/.MainActivity`; `s3-07-log.txt` shows
  `Google TV pass closed by com.google.android.youtube.tv/...MainActivity` then
  `redirecting from com.google.android.apps.tv.launcherx.home.HomeActivity`. Owner: "done."
- **d. Bluetooth still works.** Home → last row → Bluetooth → OK opens the add-accessory screen:
  `s3-09-bt.txt` = `mResumedActivity: ...com.android.tv.settings/.accessories.AddAccessoryActivity`;
  `s3-08-bluetooth.png` = "Searching for accessories...". Owner pressed Back; returned to CleanYourTV. Owner: "done."
- **Crash count:** `0` (`s3-10-crash-count.txt`).

## How the white-background patch was swapped in

The working tree still had the earlier (dark) google-tv patch applied. To move to the updated patch without disturbing
the other uncommitted work (07/09/10/11):

- Saved the old patch from git history and reverse-applied it: `s0-revert-old.txt` = `exit 0`.
  After revert: `BLUETOOTH_ADMIN` count `0`, `TEST_REDIRECT_ONLY_STOCK` `1` (`s0-bt-count-after-revert.txt`).
- Applied the updated patch: apply-check `exit 0` (`s1-01-apply-check.txt`); `applied`, `BLUETOOTH_ADMIN` count `1`
  (`s1-02-apply.txt`).
- Banner is the new white image: file hash `6dd1c3a510f6e7d6e421063c98cdf9b33bcede54` (`s1-05-banner-hash.txt`).

## Build / install

- Build: `BUILD SUCCESSFUL ... exit 0` (`s1-03-build.txt`).
- APK: `3ce737f31e5e56ab7edb0bed78a06dc6f2d94bae563cd12cd59de6f3bc57dc3f`, 525,178 B (`s1-04-apk.txt`).
- Install: `Success` (`s2-01-install.txt`).
- Accessibility: `Bound services:{Service[label=Home button, ...]}`, `Crashed services:{}` (`s2-03-a11y.txt`).
- Permission: `android.permission.BLUETOOTH_ADMIN: granted=true` (`s2-04-bt-perm.txt`).

## Note on log capture

`logcat -c` does not fully clear on this TV, so the 3b/3c logs are cut by timestamp (`s3b-start-marker.txt`,
`s3c-start-marker.txt`) rather than from a fresh buffer. The markers make each window explicit in `s3-04-log.txt`
and `s3-07-log.txt`.

## Notes

- Dock band is still Glass (owner's choice; unchanged).
- The patch carries the BLUETOOTH_ADMIN permission in the code, so the Bluetooth tile keeps working without the
  former manual manifest line.
- No code committed to the source repo beyond applying the supplied patch. No IP addresses are included here.
