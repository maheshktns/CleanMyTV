# Handoff: Memory tile closes apps + Display page (code change, one rebuild)

What changes for the owner (Style E, last row of All apps):
- **Memory** tile: a press now really closes the other apps and says "Closed. About N MB freed". Holding OK opens
  the old list. It uses the TV's own adb (`memory_adb`), so the very first press shows "Allow USB debugging?".
- New **Display** tile (between Bluetooth and Settings): apps per row 4/5/6, change photo every 5/10/20/30/60 min,
  Next photo, All apps background Light/Medium/Dark/Darker, app tiles Logo and name / Icon only.

**Never** run: `am force-stop`, `pm disable`/`uninstall`, `build-and-install.sh`, `theme.sh`, any power/sleep keyevent.
If any command prints `Error`, or a STOP check fails: stop and report. Do not retry in a loop. Do not edit the code.

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }; export TV_HOST=192.168.1.6
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/display-$(date +%Y%m%d); mkdir -p "$EV"
APK=launcher/app/build/outputs/apk/release/app-release.apk
shasum -a 256 "$APK" | tee "$EV/d0-apk-sha.txt"          # STOP unless it starts with 150857b5
cp "$APK" "$EV/backup-app-release.apk"                    # rollback APK (the one on the TV now)
P="$X/07-display-memory/display-memory.patch"
shasum -a 256 "$P" | tee "$EV/d0-patch-sha.txt"           # STOP unless b4456a8abf4b731b59f5079d65410e952bfd5db3be6462898a8d03272227d01f
```

## 1. Apply the patch and build

```sh
git apply --check "$P" > "$EV/d1-01-apply-check.txt" 2>&1; echo "exit $?" | tee -a "$EV/d1-01-apply-check.txt"
```

STOP if that is not `exit 0` (send `d1-01-apply-check.txt`). Otherwise:

```sh
git apply "$P" && echo applied | tee "$EV/d1-02-apply.txt"
git diff --stat | tail -n 3 >> "$EV/d1-02-apply.txt"
export JAVA_HOME="$(/usr/libexec/java_home -v 17 2>/dev/null)"
case "$("$JAVA_HOME/bin/java" -version 2>&1)" in *'version "17.'*) ;; *) export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ;; esac
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
cd launcher
./gradlew --no-daemon testReleaseUnitTest assembleRelease > "$EV/d1-03-build.txt" 2>&1; echo "exit $?" >> "$EV/d1-03-build.txt"
cd ..
tail -n 5 "$EV/d1-03-build.txt"
{ shasum -a 256 "$APK"; stat -f %z "$APK"; } | tee "$EV/d1-04-apk.txt"
```

Expected: `BUILD SUCCESSFUL`, `exit 0`, a new sha (not 150857b5). STOP on a build or test failure (send the last 60
lines of `d1-03-build.txt`).

## 2. Look before closing anything (read only)

The tile force-stops every app that has a TV launcher icon, except Home, `memory_protect`, a playing app,
accessibility services, the keyboard and the screensaver. Record what that list is on this TV:

```sh
tv 'cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.LEANBACK_LAUNCHER | grep / | cut -d/ -f1 | sort -u' | tee "$EV/d2-01-launchable.txt"
tv 'settings get secure enabled_accessibility_services; settings get secure default_input_method; settings get secure screensaver_components' | tee "$EV/d2-02-kept-by-role.txt"
tv 'getprop service.adb.tcp.port; getprop persist.adb.tcp.port; settings get global adb_enabled' | tee "$EV/d2-03-adb.txt"
```

Nothing to decide here; it goes into the report so the owner can check the list.

## 3. Config: memory_adb on, protect the TV input service (keep everything else)

```sh
tv 'content read --uri content://com.gathin.tvhome.theme/config.json' > "$EV/d3-config-before.json"
"$PY" - "$EV/d3-config-before.json" "$EV/d3-config-after.json" <<'PYEOF'
import json,sys
c=json.load(open(sys.argv[1]))
c["memory_adb"]=True
keep=list(c.get("memory_protect") or [])
for p in ["com.mediatek.wwtv.tvcenter"]:
    if p not in keep: keep.append(p)
c["memory_protect"]=keep
json.dump(c,open(sys.argv[2],"w"),indent=2); print(json.dumps(c,indent=2))
PYEOF
"$PY" tools/b64push.py "$EV/d3-config-after.json" /data/local/tmp/cyt-config.json
tv 'content write --uri content://com.gathin.tvhome.theme/config.json < /data/local/tmp/cyt-config.json; rm -f /data/local/tmp/cyt-config.json; content read --uri content://com.gathin.tvhome.theme/config.json | grep -E "memory_adb|tvcenter|home_style|ambient_glow"' | tee "$EV/d3-config-check.txt"
```

Expected: `"memory_adb": true`, `com.mediatek.wwtv.tvcenter`, `"home_style": "e"`, `"ambient_glow": false`.
If the first read was empty or not JSON, STOP (do not write).

## 4. Install and turn the Home-key helper back on

```sh
"$PY" tools/b64push.py "$APK" /data/local/tmp/tvhome.apk
tv 'pm install -r /data/local/tmp/tvhome.apk; rm -f /data/local/tmp/tvhome.apk' | tee "$EV/d4-01-install.txt"
tv 'am start -n com.gathin.tvhome/.MainActivity >/dev/null; sleep 4; s=$(settings get secure enabled_accessibility_services); case "$s" in *HomeKeyService*) n="$s" ;; null|"") n=com.gathin.tvhome/com.gathin.tvhome.HomeKeyService ;; *) n="$s:com.gathin.tvhome/com.gathin.tvhome.HomeKeyService" ;; esac; settings delete secure enabled_accessibility_services; sleep 2; settings put secure enabled_accessibility_services "$n"; settings put secure accessibility_enabled 1; echo "set $n"' | tee "$EV/d4-02-a11y.txt"
tv 'dumpsys accessibility | grep -E "Bound services|Crashed services"' | tee "$EV/d4-03-a11y.txt"
```

Expected: `Success`; Bound services contains `HomeKeyService`.

## 5. Owner tests (the owner holds the remote; you only watch and log)

Start the log, then ask the owner to do each test and tell you what they saw:

```sh
tv 'logcat -c'
tv 'dumpsys meminfo | grep -E "Free RAM|Used RAM"' | tee "$EV/d5-01-mem-before.txt"
```

Ask the owner to open 3-4 apps (YouTube, Prime, JioHotstar...), then press Home, go Down to the last row and:

1. **Memory, press OK.** The first time the TV shows **"Allow USB debugging?"** → tick **"Always allow from this
   computer"** → **OK** (within 30 seconds). A toast says "Closed. About N MB freed" and the tile's free RAM rises.
   What was N?
2. **Memory, press OK again.** It should say "Nothing more to free…" (or a small N) and show **no** prompt.
3. **Memory, hold OK.** The old Memory list opens. Back.
4. **Display** (new tile between Bluetooth and Settings), press OK. A page opens with 5 rows of choices.
   - Choose **6** under Apps per row → Back → All apps now has 6 per row. Then open Display again and choose **5**.
   - **Icon only** → Back → tiles show just the app icons. Open Display again → **Logo and name**.
   - **Darker** → Back → the All apps background is darker. (The owner picks whatever they like best.)
   - **Change photo every**: the owner picks (default 20 min).
   - **Next photo** → Home shows a different photo.
5. YouTube still opens and plays after the Memory press (it reopens from scratch, which is expected).

While the owner is on the Display page, take one screenshot; and after test 2:

```sh
"$PY" tools/tv.py --screenshot "$EV/d5-02-display-page.png"    # when the owner says the Display page is open
"$PY" tools/tv.py --screenshot "$EV/d5-02b-system-row.png"     # when focus is on the Memory tile (last row): Memory's text must not overlap its icon
tv 'dumpsys meminfo | grep -E "Free RAM|Used RAM"' | tee "$EV/d5-03-mem-after.txt"
tv 'logcat -d -s TvHome.Trim TvHome.Adb | tail -n 20' | tee "$EV/d5-04-log.txt"
tv 'input keyevent KEYCODE_HOME'; sleep 3; "$PY" tools/tv.py --screenshot "$EV/d5-05-landing.png"
```

If the prompt never appears and the toast says USB debugging is off or it failed: note the exact toast text,
do not change any TV settings, and report.

## 6. Report

```sh
mkdir -p "$X/02-from-deepseek/display-memory"
cp "$EV"/*.txt "$EV"/*.png "$X/02-from-deepseek/display-memory/" 2>/dev/null
git -C "$X" add 02-from-deepseek/display-memory && git -C "$X" commit -qm "display-memory: result" && git -C "$X" push -q
```

Report: the two sha lines, `exit` lines of d1-01 and d1-03, the new APK sha, d3 check, Bound services line, the
log lines (d5-04), and the owner's answers to tests 1-5 (the N values, and anything that looked wrong).

## Rollback

- APK: `"$PY" tools/b64push.py "$EV/backup-app-release.apk" /data/local/tmp/tvhome.apk`, then the two `tv` lines of
  Step 4 (install + a11y) with that file.
- Config: repeat Step 3 with `c["memory_adb"]=False`.
- Source on the Mac: `git apply -R "$P"`.
