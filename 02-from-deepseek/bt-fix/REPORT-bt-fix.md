# Report — Bluetooth tile (4b): BLUETOOTH_ADMIN fix

Date: 2026-12-02 (evening) / 2026-12-03 (TV clock)
TV: Skyworth SW-22AE NF, Android 11 (SDK 30). The TV's IP changed after a Wi-Fi change during this work;
re-probed and confirmed the same device before the final test.

## Result

The Bluetooth tile now opens the TV's add-accessory screen:
- Screenshot `f2-bluetooth-works.png` = "Searching for accessories..."
- `f2-resumed.txt`: `mResumedActivity: com.android.tv.settings/.accessories.AddAccessoryActivity`
- `f2-log.txt`: `getTopRunningTask: package=com.android.tv.settings activity=com.android.tv.settings.accessories.AddAccessoryActivity` (no BLUETOOTH_ADMIN denial)
- Owner: "works"

This is the "Searching for accessories" pairing screen, not the paired-devices overview
(the overview is a slice page inside Settings; see the failed attempt below).

## Fix applied

`launcher/app/src/main/AndroidManifest.xml`: added

    <uses-permission android:name="android.permission.BLUETOOTH_ADMIN" />

No logic change to `MainActivity.openBluetoothSettings()`; it still tries CONNECT_INPUT first. Android
grants BLUETOOTH_ADMIN automatically at install (normal permission), so nothing pops up on the TV.

- Build: `BUILD SUCCESSFUL`, exit 0 (`r-build.txt`)
- APK: `7df6cfe23f4fa74b20762d395cc5635fd382457c077b27b42122b04be4a0a0b3`, 514,934 B (`r-apk.txt`)
- Install: `Success`; a11y bound, `Crashed services:{}` (`r-a11y.txt`)
- Permission: `android.permission.BLUETOOTH_ADMIN: granted=true` (`r-permission.txt`)

## Attempt that did NOT work (kept for the record, as asked)

Goal was to open the owner's paired-devices overview directly. That page is `com.android.tv.settings/.MainSettings`
with a two-panel fragment whose arguments are:
`TAG_TARGET_URI=content://com.android.tv.settings.accessories.sliceprovider/general`,
`TAG_SCREEN_TITLE=Remotes & Accessories` (see `bt-diag/d3-wanted.txt`).

1. Tested by ADB: `am start -a android.settings.SETTINGS -n com.android.tv.settings/.MainSettings` with those
   two extras. It opened the overview (the same screen as `bt-diag/d3-wanted.png`).
2. Wired that intent into `openBluetoothSettings()` (guarded by `resolveContentProvider`), and added the slice
   provider authority to `<queries>`. Build `8e865fe3...`, 515,230 B; installed.
3. On the real tile press the slice did load: `f1-log.txt` shows
   `SliceFragment onCreate() mUriString=.../general`, `ConnectedDevices onBindSlice`, `Slice pinned`.
   But ~23 s later `Slice unpinned`, and the screen fell back to the main Settings list
   (`f1-after-tile.png` = Settings root). Owner: "Your solution didnt work."
4. Reverted that change (provider query + slice intent removed), then applied the BLUETOOTH_ADMIN fix above.

So the slice intent opens the overview briefly but the TV Settings app does not keep it on screen; the
add-accessory activity is the reliable target.

## Notes

- Dock band is still Glass (owner's choice; unchanged).
- No code committed to the source repo; change is in the working tree. No IP addresses are included here.
