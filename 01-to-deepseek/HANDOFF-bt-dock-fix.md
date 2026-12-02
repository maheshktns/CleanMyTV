# Handoff: Bluetooth tile fix (4b) + Dock band looks (one rebuild)

From `02-from-deepseek/system-row-fixes/` (4a, 4c-4g passed):

1. **4b fix**: the Bluetooth tile opened the main Settings. Android 11 hid the Remotes & Accessories screen
   from the launcher (package visibility), so it fell back to Settings. The launcher now declares it and opens
   it directly.
2. **Dock band**: the owner could hardly tell Solid / Glass / Clear apart. Now:
   - **Glass**: the band exactly as it is today. This is the default.
   - **Solid**: a dark smoked band behind the dock apps.
   - **Clear**: no band, only a faint outline.

Base: the Mac must be at 6b74f7b **plus** `07-display-memory`, `09-system-row` and `10-system-row-fixes`
patches (all applied earlier, not committed). Do not revert any of them.

**Never** run: `am force-stop`, `pm disable`/`uninstall`, `build-and-install.sh`, `theme.sh`, any power/sleep keyevent.
If any command prints `Error`, or a STOP check fails: stop and report. Do not retry in a loop. Do not edit the code.

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }; export TV_HOST=192.168.1.6
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/bt-dock-fix-$(date +%Y%m%d-%H%M); mkdir -p "$EV"
APK=launcher/app/build/outputs/apk/release/app-release.apk
shasum -a 256 "$APK" | tee "$EV/s0-apk-sha.txt"          # record only
cp "$APK" "$EV/backup-app-release.apk"                    # rollback APK (the one on the TV now)
git apply --check -R "$X/10-system-row-fixes/system-row-fixes.patch" && echo "system-row-fixes present" | tee "$EV/s0-base.txt"   # STOP if this fails
P="$X/11-bt-dock-fix/bt-dock-fix.patch"
shasum -a 256 "$P" | tee "$EV/s0-patch-sha.txt"           # STOP unless f56694deaaf6e49ef4271d8675d5d3291ab5cd7ccbde5c6cb6ca1412d3995dde
```

## 1. Apply the patch and build

```sh
git apply --check "$P" > "$EV/s1-01-apply-check.txt" 2>&1; echo "exit $?" | tee -a "$EV/s1-01-apply-check.txt"
```

STOP if that is not `exit 0` (send `s1-01-apply-check.txt` and `git status --short`). Otherwise:

```sh
git apply "$P" && echo applied | tee "$EV/s1-02-apply.txt"
export JAVA_HOME="$(/usr/libexec/java_home -v 17 2>/dev/null)"
case "$("$JAVA_HOME/bin/java" -version 2>&1)" in *'version "17.'*) ;; *) export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ;; esac
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
cd launcher
./gradlew --no-daemon testReleaseUnitTest assembleRelease > "$EV/s1-03-build.txt" 2>&1; echo "exit $?" >> "$EV/s1-03-build.txt"
cd ..
tail -n 5 "$EV/s1-03-build.txt"
{ shasum -a 256 "$APK"; stat -f %z "$APK"; } | tee "$EV/s1-04-apk.txt"
```

Expected: `BUILD SUCCESSFUL`, `exit 0`, a new APK sha. STOP on a failure (send the last 60 lines of `s1-03-build.txt`).

## 2. Install and turn the Home-key helper back on

```sh
"$PY" tools/b64push.py "$APK" /data/local/tmp/tvhome.apk
tv 'pm install -r /data/local/tmp/tvhome.apk; rm -f /data/local/tmp/tvhome.apk' | tee "$EV/s2-01-install.txt"
tv 'am start -n com.gathin.tvhome/.MainActivity >/dev/null; sleep 4; s=$(settings get secure enabled_accessibility_services); case "$s" in *HomeKeyService*) n="$s" ;; null|"") n=com.gathin.tvhome/com.gathin.tvhome.HomeKeyService ;; *) n="$s:com.gathin.tvhome/com.gathin.tvhome.HomeKeyService" ;; esac; settings delete secure enabled_accessibility_services; sleep 2; settings put secure enabled_accessibility_services "$n"; settings put secure accessibility_enabled 1; echo "set $n"' | tee "$EV/s2-02-a11y.txt"
tv 'dumpsys accessibility | grep -E "Bound services|Crashed services"' | tee "$EV/s2-03-a11y.txt"
```

Expected: `Success`; Bound services contains `HomeKeyService`.

## 3. Owner checks (the owner holds the remote; take each screenshot when the owner says "done")

a. Owner: Home -> Down to the last row -> **Bluetooth**, press OK.

```sh
sleep 3; "$PY" tools/tv.py --screenshot "$EV/s3-01-bluetooth.png"
tv 'dumpsys activity activities | grep -m1 -E "mResumedActivity|topResumedActivity"' | tee "$EV/s3-02-bt-activity.txt"
```

Expected: the accessories screen (`AddAccessoryActivity`, "Searching for accessories" or similar), **not**
`MainSettings`. Owner says what opened, then presses Back. If it is still `MainSettings`, note it and carry on.

b. Owner: Display tile -> OK -> scroll to **Dock band** -> pick **Solid** -> Back to Home (dock visible).

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s3-03-dock-solid.png"
```

c. Same, pick **Glass** -> Back to Home.

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s3-04-dock-glass.png"
```

d. Same, pick **Clear** -> Back to Home.

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s3-05-dock-clear.png"
```

Expected: three clearly different docks: Solid = dark band, Glass = today's light band, Clear = no band (faint
outline only). The owner then sets the one they like.

```sh
tv 'logcat -d -b crash | grep -c com.gathin.tvhome' | tee "$EV/s3-06-crash-count.txt"
```

Expected: `0` (any other line count of crashes from other apps is not ours).

Write the owner's words for a to d (and which band they kept) in `"$EV/s3-07-owner-comments.txt"`.

## 4. Report

```sh
D="$X/02-from-deepseek/bt-dock-fix"; mkdir -p "$D"
cp "$EV"/*.txt "$EV"/*.png "$D/" 2>/dev/null
git -C "$X" add 02-from-deepseek/bt-dock-fix && git -C "$X" commit -qm "bt-dock-fix: result" && git -C "$X" push -q
```

Report: the sha lines, `exit` lines of s1-01 and s1-03, the new APK sha, the Bound services line,
`s3-02-bt-activity.txt`, the crash count, and the owner's comments.

## Rollback

- APK: `"$PY" tools/b64push.py "$EV/backup-app-release.apk" /data/local/tmp/tvhome.apk`, then the two `tv` lines of
  Step 2 (install + a11y).
- Source on the Mac: `git apply -R "$P"` (leaves the earlier patches in place).
