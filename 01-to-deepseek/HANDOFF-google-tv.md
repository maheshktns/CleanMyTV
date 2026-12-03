# Handoff: Google TV tile (+ the Bluetooth permission, made permanent)

The owner wants a way to reach the **Google TV home screen** (the "Switch Home app" button does nothing, which is
fine). This adds a **Google TV** tile among the apps, with the Google TV logo on a white background. It can be moved, docked or hidden
like any app. Pressing it opens Google TV, and Google TV stays up: the Home-key helper no longer bounces it back.
The helper resumes its normal job as soon as the owner opens an app from Google TV, comes back to CleanYourTV, or
the TV screen goes off.

The same patch also carries your BLUETOOTH_ADMIN fix (`02-from-deepseek/bt-fix/`), so it lives in the code, not
only in your working tree. The Bluetooth tile keeps working.

Base: the Mac at 6b74f7b **plus** the `07`, `09`, `10` and `11` patches (applied earlier, not committed), plus your
own manual BLUETOOTH_ADMIN line in `launcher/app/src/main/AndroidManifest.xml`. Step 0 removes that manual
line; the patch puts the same permission back.

**Never** run: `am force-stop`, `pm disable`/`uninstall`, `build-and-install.sh`, `theme.sh`, any power/sleep keyevent.
If any command prints `Error`, or a STOP check fails: stop and report. Do not retry in a loop. Do not edit the code
(except removing your own line in Step 0).

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }
export TV_HOST=<the TV's current IP, the one you found after the Wi-Fi change>
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/google-tv-$(date +%Y%m%d-%H%M); mkdir -p "$EV"
APK=launcher/app/build/outputs/apk/release/app-release.apk
cp "$APK" "$EV/backup-app-release.apk"                    # rollback APK (the one on the TV now, Bluetooth working)
git apply --check -R "$X/11-bt-dock-fix/bt-dock-fix.patch" && echo "bt-dock-fix present" | tee "$EV/s0-base.txt"   # STOP if this fails
P="$X/13-google-tv/google-tv.patch"
shasum -a 256 "$P" | tee "$EV/s0-patch-sha.txt"           # STOP unless a42afd46b9c71d2645ce410450b850ce2f6c11904d41abf3a4c15e1a182059ff
git diff launcher/app/src/main/AndroidManifest.xml > "$EV/s0-manual-bt-line.diff"   # your manual fix, kept for the record
```

Now open `launcher/app/src/main/AndroidManifest.xml` and **delete the BLUETOOTH_ADMIN line you added** (the
`<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" />` line, plus any comment or blank line you
added with it). Change nothing else. Then:

```sh
grep -c BLUETOOTH_ADMIN launcher/app/src/main/AndroidManifest.xml | tee "$EV/s0-bt-line-count.txt"   # STOP unless 0
grep -c TEST_REDIRECT_ONLY_STOCK launcher/app/src/main/AndroidManifest.xml | tee -a "$EV/s0-bt-line-count.txt"   # STOP unless 1
```

## 1. Apply the patch and build

```sh
git apply --check "$P" > "$EV/s1-01-apply-check.txt" 2>&1; echo "exit $?" | tee -a "$EV/s1-01-apply-check.txt"
```

STOP if that is not `exit 0` (send `s1-01-apply-check.txt`, `git status --short` and
`git diff launcher/app/src/main/AndroidManifest.xml`). Otherwise:

```sh
git apply "$P" && echo applied | tee "$EV/s1-02-apply.txt"
grep -c BLUETOOTH_ADMIN launcher/app/src/main/AndroidManifest.xml | tee -a "$EV/s1-02-apply.txt"   # expect 1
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
tv 'dumpsys package com.gathin.tvhome | grep BLUETOOTH_ADMIN' | tee "$EV/s2-04-bt-perm.txt"
```

Expected: `Success`; Bound services contains `HomeKeyService`; `BLUETOOTH_ADMIN: granted=true`.

## 3. Owner checks (the owner holds the remote; take each screenshot when the owner says "done")

a. Owner: Home, find the **Google TV** tile among the apps (sorted by name, so near the "G" apps), put focus on it.

```sh
"$PY" tools/tv.py --screenshot "$EV/s3-01-tile.png"
```

b. Owner presses OK on it and waits 10 seconds **without touching the remote**.

```sh
tv 'logcat -c'; echo "owner: press OK on Google TV now"; sleep 15
"$PY" tools/tv.py --screenshot "$EV/s3-02-google-tv.png"
tv 'dumpsys activity activities | grep -m1 -E "mResumedActivity|topResumedActivity"' | tee "$EV/s3-03-resumed.txt"
tv 'logcat -d -v time | grep -E "HomeKeyService|redirect" | tail -n 30' > "$EV/s3-04-log.txt" 2>&1
```

Expected: Google TV's home screen stays up (`launcherx`), and the log has **no** `redirecting from` line after the press.

c. Owner: in Google TV, open any app (e.g. YouTube), wait 5 s, then press **Home** on the remote.

```sh
sleep 4; "$PY" tools/tv.py --screenshot "$EV/s3-05-home-after-app.png"
tv 'dumpsys activity activities | grep -m1 -E "mResumedActivity|topResumedActivity"' | tee "$EV/s3-06-resumed.txt"
tv 'logcat -d -v time | grep -E "HomeKeyService" | tail -n 30' > "$EV/s3-07-log.txt" 2>&1
```

Expected: back on **CleanYourTV** (`com.gathin.tvhome`), and the log shows `Google TV pass closed by ...`.

d. Owner: Home -> last row -> **Bluetooth** -> OK.

```sh
sleep 3; "$PY" tools/tv.py --screenshot "$EV/s3-08-bluetooth.png"
tv 'dumpsys activity activities | grep -m1 -E "mResumedActivity|topResumedActivity"' | tee "$EV/s3-09-bt.txt"
```

Expected: the accessories screen, as with your fix. Owner presses Back.

```sh
tv 'logcat -d -b crash | grep -c com.gathin.tvhome' | tee "$EV/s3-10-crash-count.txt"
```

Expected: `0`.

Write the owner's words for a to d in `"$EV/s3-11-owner-comments.txt"`.

## 4. Report

```sh
D="$X/02-from-deepseek/google-tv"; mkdir -p "$D"
cp "$EV"/*.txt "$EV"/*.png "$EV"/*.diff "$D/" 2>/dev/null
git -C "$X" add 02-from-deepseek/google-tv && git -C "$X" commit -qm "google-tv: result" && git -C "$X" push -q
```

Report: the sha line, the counts in `s0-bt-line-count.txt`, the `exit` lines of s1-01 and s1-03, the new APK sha,
the Bound services line, `s2-04-bt-perm.txt`, s3-03 / s3-06 / s3-09, the crash count, and the owner's comments.

## Rollback

- APK: `"$PY" tools/b64push.py "$EV/backup-app-release.apk" /data/local/tmp/tvhome.apk`, then the two `tv` lines of
  Step 2 (install + a11y).
- Source on the Mac: `git apply -R "$P"`, then put your manual line back from `"$EV/s0-manual-bt-line.diff"`
  (`git apply "$EV/s0-manual-bt-line.diff"`).
