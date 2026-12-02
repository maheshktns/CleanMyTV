# Handoff: system row fixes from the owner's comments (one rebuild)

What changes for the owner (Style E Home), from `02-from-deepseek/system-row/s3-07-owner-comments.txt`:

1. **Icons centred**: the system-row icons (and Memory's ring) sit in the middle of the tile, not high up.
2. **Bluetooth** tile is solid Bluetooth blue, and a press opens the TV's **Remotes & Accessories / add accessory**
   screen instead of the main Settings.
3. The **Settings app tile is removed from All apps** (the Settings tile in the last row already opens it).
4. **Hold OK on Display** opens a small menu: Reorder, Edit dock. **Hold OK on Settings** does the same as a press
   (TV Settings). Module cards are switched off (no app on this TV uses them).
5. **Display page cleaned up** (mockups: `10-system-row-fixes/mockups/`): Change photo every is now
   5/10/20 min, 1 hour, **Always**; new **Pin a photo** screen (thumbnails + "Keep this photo always" tick) replaces
   the Wallpaper file-name list; **Dock band** Solid/Glass/Clear moved here; Logo/Icon choice removed; a **More**
   section (Animations, Advanced effects, Switch Home app, Reset to defaults) replaces the Launcher settings page.

Base: the Mac must be at 6b74f7b **plus** `07-display-memory/display-memory.patch` **plus**
`09-system-row/system-row.patch` (both applied earlier, not committed). Do not revert either.

**Never** run: `am force-stop`, `pm disable`/`uninstall`, `build-and-install.sh`, `theme.sh`, any power/sleep keyevent.
If any command prints `Error`, or a STOP check fails: stop and report. Do not retry in a loop. Do not edit the code.

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }; export TV_HOST=192.168.1.6
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/sysrow-fixes-$(date +%Y%m%d); mkdir -p "$EV"
APK=launcher/app/build/outputs/apk/release/app-release.apk
shasum -a 256 "$APK" | tee "$EV/s0-apk-sha.txt"          # record only (expect 411b0d40...)
cp "$APK" "$EV/backup-app-release.apk"                    # rollback APK (the one on the TV now)
git apply --check -R "$X/09-system-row/system-row.patch" && echo "system-row present" | tee "$EV/s0-base.txt"   # STOP if this fails
P="$X/10-system-row-fixes/system-row-fixes.patch"
shasum -a 256 "$P" | tee "$EV/s0-patch-sha.txt"           # STOP unless 8881c9b275353f08d9ddab8ac0e361a8c5e0b560a5e38550b16104b98fa6daa0
```

## 1. Diagnostics (read only, nothing changes on the TV)

These tell us which settings screens this TV has, in case the Bluetooth tile needs a different target later.

```sh
tv 'cmd package resolve-activity -a android.settings.SETTINGS | grep -E "packageName|name="' > "$EV/s1-01-settings-pkg.txt" 2>&1
tv 'cmd package query-activities -a com.google.android.intent.action.CONNECT_INPUT | grep -E "packageName|name="' > "$EV/s1-02-connect-input.txt" 2>&1
tv 'cmd package query-activities -a android.settings.BLUETOOTH_SETTINGS | grep -E "packageName|name="' > "$EV/s1-03-bt-settings.txt" 2>&1
tv 'for p in com.android.tv.settings com.google.android.tv.settings; do dumpsys package $p | grep -iE "accessor|bluetooth|remote" | grep -i activity; done | sort -u' > "$EV/s1-04-accessory-activities.txt" 2>&1
tv 'cmd package query-activities -a android.intent.action.MAIN -c android.intent.category.LEANBACK_LAUNCHER | grep -E "packageName=.*settings"' > "$EV/s1-05-leanback-settings.txt" 2>&1
wc -l "$EV"/s1-0*.txt
```

Nothing here is a STOP; just keep the files.

## 2. Apply the patch and build

```sh
git apply --check "$P" > "$EV/s2-01-apply-check.txt" 2>&1; echo "exit $?" | tee -a "$EV/s2-01-apply-check.txt"
```

STOP if that is not `exit 0` (send `s2-01-apply-check.txt` and `git status --short`). Otherwise:

```sh
git apply "$P" && echo applied | tee "$EV/s2-02-apply.txt"
export JAVA_HOME="$(/usr/libexec/java_home -v 17 2>/dev/null)"
case "$("$JAVA_HOME/bin/java" -version 2>&1)" in *'version "17.'*) ;; *) export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ;; esac
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
cd launcher
./gradlew --no-daemon testReleaseUnitTest assembleRelease > "$EV/s2-03-build.txt" 2>&1; echo "exit $?" >> "$EV/s2-03-build.txt"
cd ..
tail -n 5 "$EV/s2-03-build.txt"
{ shasum -a 256 "$APK"; stat -f %z "$APK"; } | tee "$EV/s2-04-apk.txt"
```

Expected: `BUILD SUCCESSFUL`, `exit 0`, a new APK sha. STOP on a failure (send the last 60 lines of `s2-03-build.txt`).

## 3. Install and turn the Home-key helper back on

```sh
"$PY" tools/b64push.py "$APK" /data/local/tmp/tvhome.apk
tv 'pm install -r /data/local/tmp/tvhome.apk; rm -f /data/local/tmp/tvhome.apk' | tee "$EV/s3-01-install.txt"
tv 'am start -n com.gathin.tvhome/.MainActivity >/dev/null; sleep 4; s=$(settings get secure enabled_accessibility_services); case "$s" in *HomeKeyService*) n="$s" ;; null|"") n=com.gathin.tvhome/com.gathin.tvhome.HomeKeyService ;; *) n="$s:com.gathin.tvhome/com.gathin.tvhome.HomeKeyService" ;; esac; settings delete secure enabled_accessibility_services; sleep 2; settings put secure enabled_accessibility_services "$n"; settings put secure accessibility_enabled 1; echo "set $n"' | tee "$EV/s3-02-a11y.txt"
tv 'dumpsys accessibility | grep -E "Bound services|Crashed services"' | tee "$EV/s3-03-a11y.txt"
```

Expected: `Success`; Bound services contains `HomeKeyService`.

## 4. Owner checks (the owner holds the remote; take each screenshot when the owner says "done")

a. Owner: Home -> Down until the **Memory** tile (last row) is focused.

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s4-01-last-row.png"
```

Expected: every icon is in the middle of its tile; the Memory ring has space above it; Bluetooth is a solid blue tile.

b. Owner: Right to **Bluetooth**, press OK.

```sh
sleep 3; "$PY" tools/tv.py --screenshot "$EV/s4-02-bluetooth.png"
tv 'dumpsys activity activities | grep -m1 -E "mResumedActivity|topResumedActivity"' | tee "$EV/s4-03-bt-activity.txt"
```

Expected: a Remotes & Accessories / "Searching for accessories" screen, not the main Settings. Owner says what
opened, then presses Back (Home again).

c. Owner: Right to **Display**, hold OK.

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s4-04-display-menu.png"
```

Expected: a menu with **Reorder** (and Edit dock if the dock is on), fully on screen. Owner presses Back.

d. Owner: Right to **Settings**, hold OK.

```sh
sleep 3; "$PY" tools/tv.py --screenshot "$EV/s4-05-settings-hold.png"
```

Expected: the TV's own Settings opens (same as a press, no menu). Owner presses Back.

e. Owner: Up through All apps, looking at every row.

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s4-06-all-apps.png"
tv 'logcat -d -b crash | tail -n 20' | tee "$EV/s4-07-crash.txt"
```

Expected: no gear "Settings" app tile in All apps; no `com.gathin.tvhome` lines in `s4-07-crash.txt`.

f. Owner: Down to **Display**, press OK (the Display page opens).

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s4-09-display-top.png"
```

Expected: Tiles per row; Change photo every **5 min, 10 min, 20 min, 1 hour, Always**; Next photo; Pin a photo;
All apps background; Dock band **Solid / Glass / Clear**. No "App tiles" Logo/Icon choice. Owner scrolls down to the end.

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s4-10-display-more.png"
```

Expected: a **More** section: Animations, Advanced effects, Switch Home app, Reset to defaults (no "Launcher settings").

g. Owner: up to **Pin a photo**, press OK.

```sh
sleep 3; "$PY" tools/tv.py --screenshot "$EV/s4-11-pin-photo.png"
```

Expected: a grid of photo thumbnails ("Photo 1", "Photo 2", ...) and a "Keep this photo always" tick. Owner ticks it,
picks a photo (Home shows it), then opens Display again.

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s4-12-always.png"
```

Expected: Change photo every shows **Always** selected. Owner picks **20 min** (Pin a photo should say Off), tries
Dock band Glass then Clear (Back to Home after each to see the dock), and sets it back to the one they like.
Owner presses OK on **Switch Home app** and **Reset to defaults** only to see the explanation, then **Cancel**.

```sh
tv 'logcat -d -b crash | tail -n 20' | tee "$EV/s4-13-crash.txt"
```

Expected: no `com.gathin.tvhome` lines.

Write the owner's words for a to g in `"$EV/s4-08-owner-comments.txt"`.

## 5. Report

```sh
D="$X/02-from-deepseek/system-row-fixes"; mkdir -p "$D"
cp "$EV"/*.txt "$EV"/*.png "$D/" 2>/dev/null
git -C "$X" add 02-from-deepseek/system-row-fixes && git -C "$X" commit -qm "system-row-fixes: result" && git -C "$X" push -q
```

Report: the sha lines, `exit` lines of s2-01 and s2-03, the new APK sha, the Bound services line, `s4-03-bt-activity.txt`,
both crash checks, and the owner's comments (a to g).

## Rollback

- APK: `"$PY" tools/b64push.py "$EV/backup-app-release.apk" /data/local/tmp/tvhome.apk`, then the two `tv` lines of
  Step 3 (install + a11y).
- Source on the Mac: `git apply -R "$P"` (leaves display-memory and system-row in place).
