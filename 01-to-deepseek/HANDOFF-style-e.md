# HANDOFF — Style E: new Home look (Manrope, big clock, weather, Apple TV rows)

From: reviewer (Copilot). To: the agent working in `/Users/maheshkotnis/Documents/Projects/CleanYourTV`.
Read this whole file before running anything. Follow the steps in order. Stop at every **STOP** line.

## 0. What this is

- The reviewer wrote and compiled the code. `06-style-e/style-e.patch` changes only `launcher/`.
  It was checked with 216 unit tests and `assembleRelease`, and it applies cleanly to the source you uploaded in `05-source/`.
- Your job is to apply the patch, build on this Mac, install over the current app, switch Style E on with
  `config.json`, test it with the owner, and report.
- What Style E looks like: `06-style-e/mockups/*.png`. What it does and its keys: `06-style-e/STYLE-E.md`.
- Style E only appears with `"home_style": "e"`. Without it the app looks and works as now, apart from the
  Manrope font. If Style E fails to start, the app logs `TvHome.StyleE` and shows the classic Home.

## 1. Rules (same as Gate 7, plus build rules)

- **Never** run any power action over ADB: `svc power`, `cmd power`, `reboot`, `tools/tv.py --reboot`,
  `settings put global stay_on_while_plugged_in`, or `input keyevent POWER|SLEEP|WAKEUP|26|223|224`.
  The owner uses the physical remote.
- **Never** run `pm disable*`, `pm uninstall`, or any Gate 6 script.
- **Never** run `launcher/build-and-install.sh` or `tools/theme.sh`:
  - `build-and-install.sh` disables the stock launcher on this TV, which is forbidden.
  - `theme.sh` force-stops the app and replaces the whole `config.json` and the wallpapers.
- **Never** run `am force-stop com.gathin.tvhome`, except in rollback section 9. A force-stop switches the Home-button helper off.
- **Never** `pm uninstall`, and never install with `-d` or over a signature error. If the install says
  `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, **STOP**.
- Do not edit any code yourself. If the build fails, **STOP** and report the error; the reviewer fixes it.
- Do not commit to the CleanYourTV repo. Never commit `tools/adbkey`, keystores, `local.properties`, APKs or
  e-mail addresses.
- Allowed key injection, only while the TV is awake: `KEYCODE_HOME`, `KEYCODE_BACK`, `KEYCODE_DPAD_*`,
  `KEYCODE_DPAD_CENTER`.

## 2. Conventions and live progress

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
export TV_HOST=192.168.1.6
PY=tools/venv/bin/python
tv() { "$PY" tools/tv.py "$@"; }
X=~/Documents/Projects/CleanMyTV
EV=/Users/maheshkotnis/Documents/Projects/CleanYourTV-baselines/style-e-$(date +%Y%m%d)
mkdir -p "$EV"
git -C "$X" pull -q
```

Push progress after **every** step, and right away on any STOP or rollback:

```sh
G=$X/02-from-deepseek/style-e
mkdir -p "$G"; cp "$EV"/*.txt "$EV"/*.png "$G"/ 2>/dev/null
echo "$(date '+%F %T') | Step N | PASS | few words" >> "$G/PROGRESS.md"
grep -rlE '[A-Za-z0-9._%+-]+@gmail\.com' "$G" && echo "REDACT E-MAILS FIRST"
cd "$X" && git add 02-from-deepseek/style-e && git commit -qm "style-e: step N <PASS|FAIL|STOP>" && git pull -q --rebase && git push -q; cd - >/dev/null
```

- Status words: PASS, FAIL, STOP or WAITING-OWNER.
- At the start of each step run `git -C "$X" pull -q`.
  - If `01-to-deepseek/STOP` exists: stop, roll back (section 9), tell the owner.
  - If `01-to-deepseek/NOTE-style-e.md` exists: read it first; it holds reviewer corrections.
- Before an **OWNER** step, ask the owner in chat and wait.

## 3. Step 1 — Preflight and backups (read-only on the TV)

```sh
tv --probe                                                                > "$EV/s1-01-probe.txt"
tv 'p=$(pm path com.gathin.tvhome | head -n1 | cut -d: -f2); sha256sum "$p"' > "$EV/s1-02-apk-sha.txt"
tv 'settings get secure enabled_accessibility_services; settings get secure accessibility_enabled' > "$EV/s1-03-a11y.txt"
tv 'appops get com.gathin.tvhome GET_USAGE_STATS'                         > "$EV/s1-04-usage.txt"
tv 'dumpsys meminfo com.gathin.tvhome | grep -E "TOTAL|Graphics"'         > "$EV/s1-05-mem-before.txt"
tv 'content read --uri content://com.gathin.tvhome.theme/config.json 2>&1' > "$EV/s1-06-config-before.json.txt"
tv 'ls -la /sdcard/Android/data/com.gathin.tvhome/files/ /sdcard/Android/data/com.gathin.tvhome/files/wallpapers/ 2>&1' > "$EV/s1-07-files.txt"
"$PY" tools/tv.py --screenshot "$EV/s1-08-home-before.png"
# Source and APK backups
git status --short                      > "$EV/s1-09-git-status.txt"
git diff > "$EV/pre-style-e-source.patch.bak"   # current local changes (Gate 4); do NOT push this file
cp launcher/app/build/outputs/apk/release/app-release.apk "$EV/backup-app-release.apk" 2>/dev/null
shasum -a 256 "$EV/backup-app-release.apk" /Users/maheshkotnis/Documents/Projects/CleanYourTV-candidate/app-release-memory-home.apk > "$EV/s1-10-backup-sha.txt"
```

Only `*.txt` and `*.png` are pushed, so the `.bak` and `.apk` backups stay on the Mac.

Expected:
- The installed sha256 is `e47723f8414a368916134ac3888c4cea8e984fb0ff1641af9b2e8326abcadea5`.
- `CleanYourTV-candidate/app-release-memory-home.apk` has the same sha. It is the rollback APK.
- The a11y list contains `com.gathin.tvhome/com.gathin.tvhome.HomeKeyService` and `accessibility_enabled` is 1.
- `GET_USAGE_STATS: allow`.

If `s1-06` printed an error or nothing, there is no `config.json` yet. That is fine; note it.
If the rollback APK sha differs from `e47723f8…`, **STOP**.

## 4. Step 2 — Apply the patch and build

```sh
P="$X/06-style-e/style-e.patch"
shasum -a 256 "$P"   > "$EV/s2-01-patch-sha.txt"   # must be f29cc5519a539b01defcb6e272a937ada16325b3b3f24d3890ada4a68253a235
git apply --check "$P" > "$EV/s2-02-apply-check.txt" 2>&1; echo "exit $?" >> "$EV/s2-02-apply-check.txt"
git apply "$P"       && echo applied > "$EV/s2-03-apply.txt"
git diff --stat | tail -n 3 >> "$EV/s2-03-apply.txt"

# JDK 17: the system one, else Android Studio's.
export JAVA_HOME="$(/usr/libexec/java_home -v 17 2>/dev/null)"
case "$("$JAVA_HOME/bin/java" -version 2>&1)" in *'version "17.'*) ;; *) export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ;; esac
"$JAVA_HOME/bin/java" -version > "$EV/s2-04-java.txt" 2>&1
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
cd launcher
[ -f local.properties ] || echo "sdk.dir=$ANDROID_HOME" > local.properties
./gradlew --no-daemon testReleaseUnitTest assembleRelease > "$EV/s2-05-build.txt" 2>&1; echo "exit $?" >> "$EV/s2-05-build.txt"
cd ..
APK=launcher/app/build/outputs/apk/release/app-release.apk
{ shasum -a 256 "$APK"; stat -f %z "$APK"; } > "$EV/s2-06-apk.txt"
```

Expected:
- The patch sha matches.
- `apply-check` shows `exit 0`.
- The build ends `BUILD SUCCESSFUL` with `exit 0`.
- The APK is about 410,000 bytes, and under 589,824.

If the patch does not apply, **STOP**. Do not try `--3way` or edit files.
If the build fails, **STOP**. Push `s2-05-build.txt`; the reviewer fixes it.
If Java 17 is missing in both places, **STOP** and ask the owner to install Android Studio or `brew install openjdk@17`.

## 5. Step 3 — Write config.json (before installing, so the reinstall picks it up)

Merge the Style E keys into the TV's existing `config.json`. Keep every other key the owner already has.

```sh
"$PY" - "$EV/s1-06-config-before.json.txt" "$EV/config-style-e.json" <<'PYEOF'
import json, sys
src, dst = sys.argv[1], sys.argv[2]
try:
    cfg = json.load(open(src))
    if not isinstance(cfg, dict): cfg = {}
except Exception:
    cfg = {}
cfg.update({
    "home_style": "e",
    "show_weather": True,
    "weather_latitude": 18.67,
    "weather_longitude": 73.71,
    "weather_place": "Pimpri-Chinchwad",
    "weather_units": "c",
    "wallpaper": True,
    "wallpaper_rotation_minutes": 20,
    "wallpaper_order": "shuffle",
    "wallpaper_captions": False,
    "wallpaper_dim": 10,
})
json.dump(cfg, open(dst, "w"), indent=2)
print(json.dumps(cfg, indent=2))
PYEOF
cp "$EV/config-style-e.json" "$EV/s3-01-config-new.json.txt"
"$PY" tools/b64push.py "$EV/config-style-e.json" /data/local/tmp/cyt-config.json
tv 'content write --uri content://com.gathin.tvhome.theme/config.json < /data/local/tmp/cyt-config.json; rm -f /data/local/tmp/cyt-config.json; content read --uri content://com.gathin.tvhome.theme/config.json | head -c 400' > "$EV/s3-02-config-written.txt" 2>&1
```

If `s1-07` showed no pictures in `files/wallpapers/` and no `files/wallpaper.jpg`, push the repo theme
sets and 30 extra photos. The extras are downloaded to the Mac only (never into the repos, never committed).

```sh
WX=~/Documents/Projects/CleanYourTV-baselines/wp-extra
mkdir -p "$WX"
for id in 10 15 16 28 29 37 47 49 54 57 58 74 84 103 110 118 124 129 134 141 142 143 152 167 184 189 197 200 214 217; do
  out="$WX/picsum-$id.jpg"
  [ -s "$out" ] && continue
  curl -sSL --max-time 60 -o "$out" "https://picsum.photos/id/$id/1920/1080" || { echo "FAIL $id"; rm -f "$out"; continue; }
  file "$out" | grep -q JPEG || { echo "NOT JPEG $id"; rm -f "$out"; continue; }
  sips -s formatOptions 80 "$out" >/dev/null
done 2>&1 | tee "$EV/s3-04-download.txt"
ls -l "$WX" >> "$EV/s3-04-download.txt"; du -sh "$WX" >> "$EV/s3-04-download.txt"
```

Push the repo theme sets plus the extras through the launcher's provider (filenames prefixed by set to avoid
clashes):

```sh
: > "$EV/s3-03-wallpapers.txt"
push_wp() { f="$1"; n="$2"
  "$PY" tools/b64push.py "$f" /data/local/tmp/cyt-wp.jpg >> "$EV/s3-03-wallpapers.txt" 2>&1 || { echo "PUSH FAIL $n" >> "$EV/s3-03-wallpapers.txt"; return; }
  tv "content write --uri content://com.gathin.tvhome.theme/wallpapers/$n < /data/local/tmp/cyt-wp.jpg; rm -f /data/local/tmp/cyt-wp.jpg; echo OK $n" >> "$EV/s3-03-wallpapers.txt" 2>&1; }
for s in ambient-glass nature-calm aerial stockholm; do
  [ -d "themes/$s/wallpapers" ] || { echo "SKIP missing set $s" >> "$EV/s3-03-wallpapers.txt"; continue; }
  for f in themes/$s/wallpapers/*.jpg; do [ -f "$f" ] && push_wp "$f" "$s-$(basename "$f")"; done
done
for f in "$WX"/*.jpg; do [ -f "$f" ] && push_wp "$f" "$(basename "$f")"; done
tv 'ls -la /sdcard/Android/data/com.gathin.tvhome/files/wallpapers/ 2>&1; du -sh /sdcard/Android/data/com.gathin.tvhome/files/wallpapers/ 2>&1' >> "$EV/s3-03-wallpapers.txt"
grep -c '^OK ' "$EV/s3-03-wallpapers.txt"
```

Expected: about 68 `OK` lines (38 theme photos + up to 30 extras), and a folder size around 15-25 MB.
If any `PUSH FAIL` appears or the `OK` count is under 30, **STOP** and report; do not retry in a loop.
If a theme set is missing, skip it and note it; the extras still apply. Style E still works over the plain background.

Expected: `s3-02` shows the start of the JSON with `"home_style": "e"`.
The running app does not change yet, because config is read at app start.
If `content write` prints `Error` or `Unsupported`, **STOP**.

## 6. Step 4 — Install and turn the Home-button helper back on

```sh
"$PY" tools/b64push.py "$APK" /data/local/tmp/tvhome.apk
tv 'pm install -r /data/local/tmp/tvhome.apk; rm -f /data/local/tmp/tvhome.apk' > "$EV/s4-01-install.txt"
tv 'p=$(pm path com.gathin.tvhome | head -n1 | cut -d: -f2); sha256sum "$p"' > "$EV/s4-02-apk-sha.txt"
tv 'appops get com.gathin.tvhome GET_USAGE_STATS'                         > "$EV/s4-03-usage.txt"
# A reinstall unbinds the helper; clear the list and write it back so Android binds it again (Gate 7 method).
tv 'am start -n com.gathin.tvhome/.MainActivity >/dev/null; sleep 4; s=$(settings get secure enabled_accessibility_services); case "$s" in *HomeKeyService*) n="$s" ;; null|"") n=com.gathin.tvhome/com.gathin.tvhome.HomeKeyService ;; *) n="$s:com.gathin.tvhome/com.gathin.tvhome.HomeKeyService" ;; esac; settings delete secure enabled_accessibility_services; sleep 2; settings put secure enabled_accessibility_services "$n"; settings put secure accessibility_enabled 1; echo "set $n"' > "$EV/s4-04-a11y-enable.txt"
sleep 5
tv 'dumpsys accessibility | grep -E "Bound services|Enabled services|Crashed services"' > "$EV/s4-05-a11y.txt"
tv 'logcat -d -s HomeKeyService TvHome.StyleE TvHome.Weather AndroidRuntime | tail -n 40' > "$EV/s4-06-log.txt"
tv 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME' > "$EV/s4-07-home.txt"
```

Expected:
- `Success`.
- A new sha, the same as `s2-06`.
- `GET_USAGE_STATS: allow` is still set.
- `Bound services` contains `label=Home button`, and nothing is under `Crashed services`.
- The log has `redirect-only stock=...`.
- No `FATAL EXCEPTION` and no `Style E setup failed`.

If the install fails or the app crashes, go to rollback section 9.

## 7. Step 5 — Screenshots (TV awake, Home on screen)

```sh
tv 'input keyevent KEYCODE_HOME'; sleep 3
"$PY" tools/tv.py --screenshot "$EV/s5-01-landing.png"
"$PY" tools/tv.py --screenshot "$EV/s5-02-landing-right.png" DPAD_RIGHT
"$PY" tools/tv.py --screenshot "$EV/s5-03-scrolled.png" DPAD_DOWN
"$PY" tools/tv.py --screenshot "$EV/s5-04-scrolled-row2.png" DPAD_DOWN
for i in 1 2 3 4 5 6; do tv 'input keyevent KEYCODE_DPAD_DOWN'; sleep 0.4; done
"$PY" tools/tv.py --screenshot "$EV/s5-05-system-row.png"
"$PY" tools/tv.py --screenshot "$EV/s5-06-back-to-landing.png" BACK
tv 'logcat -d -s TvHome.StyleE TvHome.Weather AndroidRuntime | tail -n 20' > "$EV/s5-07-log.txt"
tv 'dumpsys meminfo com.gathin.tvhome | grep -E "TOTAL|Graphics"'           > "$EV/s5-08-mem-after.txt"
```

Expected:
- `s5-01`: wallpaper, big thin clock bottom-left, weather on the right (it may take up to 10 s on first start), the dock of up to 5 apps on a glass band, and "All apps" under it. No pill row at the top.
- `s5-03`: the dock moved to the top, the background blurred and darker, and a small clock and weather top-right.
- `s5-05`: the last row has Inputs, Memory (with GB free), Bluetooth and Settings, and the focused tile has a white ring.
- `s5-06`: back on the landing page.
- `TOTAL` memory in `s5-08` is no more than about 30 MB above `s1-05`.

Push the screenshots, then post a short summary in chat. If the weather is missing after 1 minute, note it, and include the `TvHome.Weather` log lines. Do not fix anything.

## 8. Step 6 — OWNER tests with the real remote

Ask the owner to do these and tell you the result of each. Write one line per item in `PROGRESS.md`:

1. Press Home from YouTube, then from Hotstar: does the new Home appear?
2. On the landing page: Left/Right along the dock, Down to the apps, Up back to the dock. Any stuck focus?
3. On the bottom row, open each tile: Inputs (the input list), Memory (the Memory screen), Bluetooth (Bluetooth settings), Settings (the launcher's settings menu). Also hold OK on Settings.
4. Back from the apps rows: does it return to the landing page?
5. Does Home feel slower than before? (yes / no / a little)
6. One remote sleep and wake (power button, wait 1 minute, power on): does Home come back in Style E?

After item 6, capture:
```sh
tv 'settings get secure enabled_accessibility_services; dumpsys accessibility | grep -E "Bound services|Crashed services"' > "$EV/s6-01-a11y.txt"
tv 'logcat -d -s HomeKeyService TvHome.StyleE TvHome.Weather AndroidRuntime | tail -n 40' > "$EV/s6-02-log.txt"
"$PY" tools/tv.py --screenshot "$EV/s6-03-after-wake.png"
```

## 9. Rollback (use only when needed)

A. **Style E looks wrong but the app works.** Switch to classic without reinstalling:
```sh
"$PY" - "$EV/config-style-e.json" "$EV/config-classic.json" <<'PYEOF'
import json, sys; c = json.load(open(sys.argv[1])); c["home_style"] = "classic"; json.dump(c, open(sys.argv[2], "w"), indent=2)
PYEOF
"$PY" tools/b64push.py "$EV/config-classic.json" /data/local/tmp/cyt-config.json
tv 'content write --uri content://com.gathin.tvhome.theme/config.json < /data/local/tmp/cyt-config.json; rm -f /data/local/tmp/cyt-config.json; am force-stop com.gathin.tvhome; am start -n com.gathin.tvhome/.MainActivity' > "$EV/s9-A.txt"
```
Then turn the helper back on with the command from Step 4, line `s4-04`.

B. **The app crashes or Home is broken.** Reinstall the tested APK:
```sh
R=/Users/maheshkotnis/Documents/Projects/CleanYourTV-candidate/app-release-memory-home.apk
"$PY" tools/b64push.py "$R" /data/local/tmp/tvhome.apk
tv 'pm install -r /data/local/tmp/tvhome.apk; rm -f /data/local/tmp/tvhome.apk' > "$EV/s9-B-install.txt"
```
Then turn the helper back on with the `s4-04` command, and check `s4-05`. The old APK ignores the new config keys.

C. **Last resort, done by the owner on the TV:** Settings → Accessibility → Home button → Off. The stock Google TV Home then works as before.

Source rollback on the Mac: `git apply -R "$X/06-style-e/style-e.patch"` (it restores the Gate 4 state).

## 10. Report

Write `02-from-deepseek/style-e/REPORT-style-e.md` with these sections:
- The result of each step.
- The APK sha and size, before and after.
- Memory before and after.
- The weather: shown or not.
- The owner's answers to the six tests.
- Anything unexpected, quoted exactly from the logs.

Push it, then tell the owner it is done.
