# Handoff: system row redesign, Inputs list fully visible, clock fades on scroll (one rebuild)

What changes for the owner (Style E Home):

1. **Last row** (Inputs, Memory, Bluetooth, Display, Settings): frosted tiles with one large colour icon each, no
   text inside; the tile's name appears under it when focused. **Memory** shows its chip inside a ring coloured by
   RAM in use (green < 60 %, amber 60-85 %, red > 85 %) with "N MB free" under it. See `09-system-row/expected-look.png`.
2. **Inputs list** (and Settings' hold menu) opens **above** the tile when it does not fit below, so every input
   is visible. A list too tall for the screen scrolls.
3. **Small clock and weather** in the top corner fade out once you scroll below the first rows, and come back
   when you scroll up.
4. The "Icon only" HD tiles from `08-icon-tiles` are **dropped** (the owner keeps Logo + name). If that patch was
   applied on the Mac, Step 0 takes it out first.

You do not make or fetch any images: they are inside the patch.
Base: the Mac must be at 6b74f7b **plus** `07-display-memory/display-memory.patch` (applied earlier, not committed).
Do not revert display-memory.

**Never** run: `am force-stop`, `pm disable`/`uninstall`, `build-and-install.sh`, `theme.sh`, any power/sleep keyevent.
If any command prints `Error`, or a STOP check fails: stop and report. Do not retry in a loop. Do not edit the code.

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }; export TV_HOST=192.168.1.6
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/sysrow-$(date +%Y%m%d); mkdir -p "$EV"
APK=launcher/app/build/outputs/apk/release/app-release.apk
shasum -a 256 "$APK" | tee "$EV/s0-apk-sha.txt"          # record only (8bb4891f... unless icon-tiles was built)
cp "$APK" "$EV/backup-app-release.apk"                    # rollback APK (the one on the TV now)
git apply --check -R "$X/07-display-memory/display-memory.patch" && echo "display-memory present" | tee "$EV/s0-base.txt"   # STOP if this fails
```

Take out the icon-tiles patch **only if it is applied** (the first command says which):

```sh
IT="$X/08-icon-tiles/icon-tiles.patch"
if git apply --check -R "$IT" 2>/dev/null; then git apply -R "$IT" && echo "icon-tiles reverted"; else echo "icon-tiles not applied"; fi | tee "$EV/s0-icontiles.txt"
ls launcher/app/src/main/java/com/gathin/tvhome/TilePoster.java 2>&1 | tee -a "$EV/s0-icontiles.txt"   # expect "No such file"
P="$X/09-system-row/system-row.patch"
shasum -a 256 "$P" | tee "$EV/s0-patch-sha.txt"           # STOP unless b80a27da912f23b0d97100f1ea56e5df2fb1fcd3821535cada8e2092f39ea4cf
```

STOP if `TilePoster.java` still exists.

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

a. Owner: Home -> press Down until the **Memory** tile (last row) is focused.

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s3-01-last-row.png"
```

Expected: five icons; the Memory ring with "... MB free"; "Memory" under the focused tile; the small clock and
weather in the top corner are **gone**.

b. Owner: Left to **Inputs**, press OK (the list opens). Do not pick anything yet.

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s3-02-inputs-open.png"
```

Expected: the list sits **above** the Inputs tile and every row (all HDMI ports, AV, Live TV) is on screen.
Owner then presses Back.

c. Owner: Right to **Settings**, hold OK (the hold menu opens).

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s3-03-settings-menu.png"
```

Expected: the menu is fully on screen (above the tile). Owner presses Back, then Up until the first row under the
dock is focused.

```sh
sleep 2; "$PY" tools/tv.py --screenshot "$EV/s3-04-first-row.png"
tv 'logcat -d -b crash | tail -n 20' | tee "$EV/s3-05-crash.txt"
```

Expected: the small clock and weather are back in the top corner; no `com.gathin.tvhome` lines in `s3-05-crash.txt`.

## 4. Report

```sh
D="$X/02-from-deepseek/system-row"; mkdir -p "$D"
cp "$EV"/*.txt "$EV"/*.png "$D/" 2>/dev/null
git -C "$X" add 02-from-deepseek/system-row && git -C "$X" commit -qm "system-row: result" && git -C "$X" push -q
```

Report: `s0-icontiles.txt`, the sha lines, `exit` lines of s1-01 and s1-03, the new APK sha, the Bound services
line, the crash check, and the owner's comments on each screenshot (a to c).

## Rollback

- APK: `"$PY" tools/b64push.py "$EV/backup-app-release.apk" /data/local/tmp/tvhome.apk`, then the two `tv` lines of
  Step 2 (install + a11y).
- Source on the Mac: `git apply -R "$P"` (leaves display-memory in place).
