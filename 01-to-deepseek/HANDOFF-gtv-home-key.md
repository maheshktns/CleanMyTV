# Handoff: Home on Google TV returns to CleanYourTV

Found in launcher-mem step m4: after the **Google TV** tile, pressing **Home** kept Google TV up ("stuck on Google
TV"). The Google TV pass only ended when an app was opened. This small patch also ends it when the remote's **Home**
is pressed: Android announces that press (close-system-dialogs, reason `homekey`), HomeKeyService hears it, closes
the pass and opens CleanYourTV. Other reasons (recent apps, assistant) are ignored. Screen-off still ends the pass.

Base: the Mac exactly as now, i.e. 6b74f7b plus the `07`, `09`, `10`, `11` and `13-google-tv` (white banner) patches,
not committed. This patch goes **on top** of `13-google-tv`.

**Never** run: `am force-stop`, `am kill`, `pm disable`/`uninstall`/`clear`, `build-and-install.sh`, `theme.sh`, any
power/sleep keyevent. If any command prints `Error` or a STOP check fails: stop and report. Do not retry in a loop. Do
not edit the code.

`logcat -c` does not fully clear on this TV: use the time markers below (`T1`, `T2`) and read only lines after them.

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }
export TV_HOST=<the TV's current IP>
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/gtv-home-$(date +%Y%m%d-%H%M); mkdir -p "$EV"
APK=launcher/app/build/outputs/apk/release/app-release.apk
cp "$APK" "$EV/backup-app-release.apk"                    # rollback APK (the white-banner build on the TV now)
git apply --check -R "$X/13-google-tv/google-tv.patch" && echo "google-tv present" | tee "$EV/s0-base.txt"   # STOP if this fails
P="$X/14-gtv-home-key/gtv-home-key.patch"
shasum -a 256 "$P" | tee "$EV/s0-patch-sha.txt"           # STOP unless 8024b7be918bb77a38f7c3e2ac4d2f7d6aebdbdf3c612d8642f224532b95b884
```

## 1. Apply and build

```sh
git apply --check "$P" > "$EV/s1-01-apply-check.txt" 2>&1; echo "exit $?" | tee -a "$EV/s1-01-apply-check.txt"
```

STOP if that is not `exit 0` (send `s1-01-apply-check.txt` and `git status --short`). Otherwise:

```sh
git apply "$P" && echo applied | tee "$EV/s1-02-apply.txt"
grep -c homekey launcher/app/src/main/java/com/gathin/tvhome/StockPass.java | tee -a "$EV/s1-02-apply.txt"   # expect 1 or more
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

## 3. Owner checks (the owner holds the remote)

a. **The fix.** Owner: Home, then press OK on the **Google TV** tile, wait 10 s (Google TV must stay up), then press
**Home** once and wait 5 s.

```sh
T1=$(tv 'date "+%m-%d %H:%M:%S"' | tr -d '\r'); echo "$T1" > "$EV/s3-00-T1.txt"; echo "owner: Google TV tile, 10 s, then Home"; sleep 25
"$PY" tools/tv.py --screenshot "$EV/s3-01-after-home.png"
tv 'dumpsys activity activities | grep -m1 -E "mResumedActivity|topResumedActivity"' | tee "$EV/s3-02-resumed.txt"
tv 'logcat -d -v time | grep -E "HomeKeyService"' | awk -v t="$T1" '$1" "$2 >= t' > "$EV/s3-03-log.txt"; cat "$EV/s3-03-log.txt"
```

Expected: back on **CleanYourTV** (`com.gathin.tvhome`), and the log shows `Google TV pass closed by the Home key`.

b. **Still works: an app from Google TV.** Owner: Google TV tile, wait 10 s, open any app (e.g. YouTube) from Google
TV, wait 5 s, press **Home**.

```sh
T2=$(tv 'date "+%m-%d %H:%M:%S"' | tr -d '\r'); echo "$T2" > "$EV/s3-04-T2.txt"; echo "owner: Google TV tile, app, then Home"; sleep 40
"$PY" tools/tv.py --screenshot "$EV/s3-05-home-after-app.png"
tv 'dumpsys activity activities | grep -m1 -E "mResumedActivity|topResumedActivity"' | tee "$EV/s3-06-resumed.txt"
tv 'logcat -d -v time | grep -E "HomeKeyService"' | awk -v t="$T2" '$1" "$2 >= t' > "$EV/s3-07-log.txt"; cat "$EV/s3-07-log.txt"
```

Expected: the app opened normally from Google TV (it was not bounced away), then Home brought back **CleanYourTV**.

c. **Still works: Google TV stays up.** Owner: Google TV tile, then do nothing for 30 s.

```sh
sleep 35; tv 'dumpsys activity activities | grep -m1 -E "mResumedActivity|topResumedActivity"' | tee "$EV/s3-08-stays.txt"
```

Expected: `launcherx` (Google TV). Owner then presses Home (back to CleanYourTV).

d. Owner: Home -> last row -> **Bluetooth** -> OK, then Back. Then:

```sh
tv 'logcat -d -b crash | grep -c com.gathin.tvhome' | tee "$EV/s3-09-crash-count.txt"
```

Expected: the accessories screen opened; crash count `0`.

Write the owner's words for a to d in `"$EV/s3-10-owner-comments.txt"`.

## 4. Report

```sh
D="$X/02-from-deepseek/gtv-home-key"; mkdir -p "$D"
cp "$EV"/*.txt "$EV"/*.png "$D/" 2>/dev/null
git -C "$X" add 02-from-deepseek/gtv-home-key && git -C "$X" commit -qm "gtv-home-key: result" && git -C "$X" push -q
```

In `REPORT-gtv-home-key.md` give: the sha line, the `exit` lines of s1-01 and s1-03, the new APK sha, the Bound
services line, s3-02 / s3-03 / s3-06 / s3-08, the crash count, and the owner's comments.

## Rollback

- APK: `"$PY" tools/b64push.py "$EV/backup-app-release.apk" /data/local/tmp/tvhome.apk`, then the two `tv` lines of
  Step 2 (install + a11y).
- Source on the Mac: `git apply -R "$P"` (leaves `13-google-tv` in place).
