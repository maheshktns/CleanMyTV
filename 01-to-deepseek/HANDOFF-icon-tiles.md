> **SUPERSEDED - do not run.** The owner dropped icon tiles. Run `HANDOFF-system-row.md` instead (it reverts this patch if it was applied).

# Handoff: HD "Icon only" tiles (code change + 9 bundled images, one rebuild)

What changes for the owner: with Display -> **Icon only**, each app tile fills the whole card instead of a small
square icon on grey. Prime Video, YouTube, JioHotstar, ZEE5, Sony LIV, Netflix, VLC, Jellyfin and Wholphin use HD
16:9 tiles bundled in the patch (`res/drawable-nodpi/icontile_*.png`, made from their 512px store icons). Every other
app gets a full-card tile drawn from its own sharpest icon. "Logo and name" mode is unchanged.
You do not fetch, extract or make any images: they are inside the patch.
Base: the Mac must be at 6b74f7b **plus** `07-display-memory/display-memory.patch` (applied last time, not committed).
Do not revert it.

**Never** run: `am force-stop`, `pm disable`/`uninstall`, `build-and-install.sh`, `theme.sh`, any power/sleep keyevent.
If any command prints `Error`, or a STOP check fails: stop and report. Do not retry in a loop. Do not edit the code.

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }; export TV_HOST=192.168.1.6
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/icons-$(date +%Y%m%d); mkdir -p "$EV"
APK=launcher/app/build/outputs/apk/release/app-release.apk
shasum -a 256 "$APK" | tee "$EV/i0-apk-sha.txt"          # STOP unless it starts with 8bb4891f
cp "$APK" "$EV/backup-app-release.apk"                    # rollback APK (the one on the TV now)
git apply --check -R "$X/07-display-memory/display-memory.patch" && echo "display-memory present" | tee "$EV/i0-base.txt"   # STOP if this fails
P="$X/08-icon-tiles/icon-tiles.patch"
shasum -a 256 "$P" | tee "$EV/i0-patch-sha.txt"           # STOP unless 6c2de8304f13b7008dc5e57e031be4561683c543f362ef328a774a168f54e487
```

## 1. Apply the patch and build

```sh
git apply --check "$P" > "$EV/i1-01-apply-check.txt" 2>&1; echo "exit $?" | tee -a "$EV/i1-01-apply-check.txt"
```

STOP if that is not `exit 0` (send `i1-01-apply-check.txt`). Otherwise:

```sh
git apply "$P" && echo applied | tee "$EV/i1-02-apply.txt"
export JAVA_HOME="$(/usr/libexec/java_home -v 17 2>/dev/null)"
case "$("$JAVA_HOME/bin/java" -version 2>&1)" in *'version "17.'*) ;; *) export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ;; esac
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
cd launcher
./gradlew --no-daemon testReleaseUnitTest assembleRelease > "$EV/i1-03-build.txt" 2>&1; echo "exit $?" >> "$EV/i1-03-build.txt"
cd ..
tail -n 5 "$EV/i1-03-build.txt"
{ shasum -a 256 "$APK"; stat -f %z "$APK"; } | tee "$EV/i1-04-apk.txt"
```

Expected: `BUILD SUCCESSFUL`, `exit 0`, a new sha (not 8bb4891f). STOP on a failure (send the last 60 lines of
`i1-03-build.txt`).

## 2. Install and turn the Home-key helper back on

```sh
"$PY" tools/b64push.py "$APK" /data/local/tmp/tvhome.apk
tv 'pm install -r /data/local/tmp/tvhome.apk; rm -f /data/local/tmp/tvhome.apk' | tee "$EV/i2-01-install.txt"
tv 'am start -n com.gathin.tvhome/.MainActivity >/dev/null; sleep 4; s=$(settings get secure enabled_accessibility_services); case "$s" in *HomeKeyService*) n="$s" ;; null|"") n=com.gathin.tvhome/com.gathin.tvhome.HomeKeyService ;; *) n="$s:com.gathin.tvhome/com.gathin.tvhome.HomeKeyService" ;; esac; settings delete secure enabled_accessibility_services; sleep 2; settings put secure enabled_accessibility_services "$n"; settings put secure accessibility_enabled 1; echo "set $n"' | tee "$EV/i2-02-a11y.txt"
tv 'dumpsys accessibility | grep -E "Bound services|Crashed services"' | tee "$EV/i2-03-a11y.txt"
```

Expected: `Success`; Bound services contains `HomeKeyService`.

## 3. Owner switches to Icon only (the owner holds the remote)

Ask the owner: Home -> last row -> **Display** -> **Icon only** -> Back, then open **All apps**. When the owner says done:

```sh
sleep 3
"$PY" tools/tv.py --screenshot "$EV/i3-01-allapps-icons.png"
tv 'logcat -d -b crash | tail -n 20' | tee "$EV/i3-02-crash.txt"
```

Expected: no `com.gathin.tvhome` lines in `i3-02-crash.txt`.

## 4. Report

```sh
D="$X/02-from-deepseek/icon-tiles"; mkdir -p "$D"
cp "$EV"/*.txt "$EV"/*.png "$D/" 2>/dev/null
git -C "$X" add 02-from-deepseek/icon-tiles && git -C "$X" commit -qm "icon-tiles: result" && git -C "$X" push -q
```

Report: the sha lines, `exit` lines of i1-01 and i1-03, the new APK sha, Bound services line, the crash check, and
what the owner thinks of the All apps screen (which tiles look wrong, if any).
## Rollback

- Owner only: Display → **Logo and name** (no install needed).
- APK: `"$PY" tools/b64push.py "$EV/backup-app-release.apk" /data/local/tmp/tvhome.apk`, then the two `tv` lines of
  Step 2 (install + a11y).
- Source on the Mac: `git apply -R "$P"` (leaves display-memory in place).
