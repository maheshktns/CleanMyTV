# Handoff: HD wallpapers + colour-wash off (config and files only)

No code changes, no rebuild. The installed APK (sha 150857b5…) stays. One restart at the end.

**Never** run: `am force-stop`, `pm disable`/`uninstall`, `build-and-install.sh`, `theme.sh`, any power/sleep keyevent.
If any command prints `Error`, or a STOP check fails: stop and report. Do not retry in a loop.

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }; export TV_HOST=192.168.1.6
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/hd-wp-$(date +%Y%m%d); mkdir -p "$EV"
APK=launcher/app/build/outputs/apk/release/app-release.apk
shasum -a 256 "$APK" | tee "$EV/h0-apk-sha.txt"      # STOP unless it starts with 150857b5
wc -l "$X/01-to-deepseek/hd-wallpapers.tsv"           # expect 40
```

## 1. Download 40 HD photos to the Mac (1920x1080, maximum JPEG quality)

These are Google TV / Chromecast ambient photos, for this TV only. They stay on the Mac and the TV and are
**never** committed to any repo. Do NOT re-save or recompress them (no `sips`).

```sh
HD=~/Documents/Projects/CleanYourTV-baselines/wp-hd; mkdir -p "$HD"
while IFS=$'\t' read -r name url; do
  [ -n "$name" ] || continue; out="$HD/$name"; [ -s "$out" ] && continue
  curl -sSL --max-time 60 -o "$out" "$url" || { echo "FAIL $name"; rm -f "$out"; continue; }
  file "$out" | grep -q JPEG || { echo "NOT JPEG $name"; rm -f "$out"; }
done < "$X/01-to-deepseek/hd-wallpapers.tsv" 2>&1 | tee "$EV/h1-download.txt"
ls "$HD"/*.jpg | wc -l | tee -a "$EV/h1-download.txt"
du -sh "$HD" | tee -a "$EV/h1-download.txt"
sips -g pixelWidth -g pixelHeight "$HD/gtv-003.jpg" | tee -a "$EV/h1-download.txt"
```

Expected: 40 files (STOP if fewer than 30), about 35-45 MB, 1920 x 1080. The old step's 400 KB files were
the blur; these are about 1 MB each.

## 2. Config: colour wash off (keep everything else)

```sh
tv 'content read --uri content://com.gathin.tvhome.theme/config.json' > "$EV/h2-config-before.json"
"$PY" - "$EV/h2-config-before.json" "$EV/h2-config-after.json" <<'PYEOF'
import json,sys
c=json.load(open(sys.argv[1])); c["ambient_glow"]=False; c["app_glow"]=False
json.dump(c,open(sys.argv[2],"w"),indent=2); print(json.dumps(c,indent=2))
PYEOF
"$PY" tools/b64push.py "$EV/h2-config-after.json" /data/local/tmp/cyt-config.json
tv 'content write --uri content://com.gathin.tvhome.theme/config.json < /data/local/tmp/cyt-config.json; rm -f /data/local/tmp/cyt-config.json; content read --uri content://com.gathin.tvhome.theme/config.json | grep -E "ambient_glow|app_glow|home_style"' | tee "$EV/h2-config-check.txt"
```

Expected: `"ambient_glow": false`, `"app_glow": false`, `"home_style": "e"`. If the config read in the first line
was empty or not JSON, STOP (do not write).

## 3. Replace the wallpapers on the TV

Only after Step 1 gave at least 30 files. This clears the old soft photos (scenes-*, picsum-*) and pushes the new ones.

```sh
tv 'content delete --uri content://com.gathin.tvhome.theme/wallpapers; ls /sdcard/Android/data/com.gathin.tvhome/files/wallpapers/ | wc -l' | tee "$EV/h3-01-cleared.txt"
: > "$EV/h3-02-push.txt"
for f in "$HD"/*.jpg; do n=$(basename "$f")
  "$PY" tools/b64push.py "$f" /data/local/tmp/cyt-wp.jpg >> "$EV/h3-02-push.txt" 2>&1 || { echo "PUSH FAIL $n" >> "$EV/h3-02-push.txt"; continue; }
  tv "content write --uri content://com.gathin.tvhome.theme/wallpapers/$n < /data/local/tmp/cyt-wp.jpg; rm -f /data/local/tmp/cyt-wp.jpg; echo OK $n" >> "$EV/h3-02-push.txt" 2>&1
done
grep -c '^OK ' "$EV/h3-02-push.txt"
tv 'ls /sdcard/Android/data/com.gathin.tvhome/files/wallpapers/ | head -50; du -sh /sdcard/Android/data/com.gathin.tvhome/files/wallpapers/' | tee "$EV/h3-03-list.txt"
```

Expected: `h3-01` shows 0 (or only captions.txt), then 40 `OK` lines, only `gtv-*.jpg` names, about 40 MB.

## 4. Restart the launcher (same APK) and turn the Home-key helper back on

```sh
"$PY" tools/b64push.py "$APK" /data/local/tmp/tvhome.apk
tv 'pm install -r /data/local/tmp/tvhome.apk; rm -f /data/local/tmp/tvhome.apk' | tee "$EV/h4-01-install.txt"
tv 'am start -n com.gathin.tvhome/.MainActivity >/dev/null; sleep 4; s=$(settings get secure enabled_accessibility_services); case "$s" in *HomeKeyService*) n="$s" ;; null|"") n=com.gathin.tvhome/com.gathin.tvhome.HomeKeyService ;; *) n="$s:com.gathin.tvhome/com.gathin.tvhome.HomeKeyService" ;; esac; settings delete secure enabled_accessibility_services; sleep 2; settings put secure enabled_accessibility_services "$n"; settings put secure accessibility_enabled 1; echo "set $n"' | tee "$EV/h4-02-a11y.txt"
tv 'dumpsys accessibility | grep -E "Bound services|Crashed services"' | tee "$EV/h4-03-a11y.txt"
```

Expected: `Success`; Bound services contains `HomeKeyService`.

## 5. Check with the owner, then report

Ask the owner to press Home and move Prime → YouTube → JioHotstar on the dock:
1. The photo colours stay the same on every tile (no red/blue wash).
2. The photo looks sharp (a gtv-* landscape).

Take one screenshot (no photo files are committed, only this screen capture and text):

```sh
tv 'input keyevent KEYCODE_HOME'; sleep 3
"$PY" tools/tv.py --screenshot "$EV/h5-landing.png"
mkdir -p "$X/02-from-deepseek/hd-wallpapers"; cp "$EV"/*.txt "$EV/h5-landing.png" "$X/02-from-deepseek/hd-wallpapers/" 2>/dev/null
git -C "$X" add 02-from-deepseek/hd-wallpapers && git -C "$X" commit -qm "hd-wallpapers: result" && git -C "$X" push -q
```

Report: the sha line, the h1 count/size, the h2 check, the OK count, the Bound services line, and the owner's 2 answers.

## Rollback

- Colour wash back: repeat Step 2 with `True`, then Step 4.
- Old photos: they are still on the Mac in `CleanYourTV-baselines/wp-extra` (push them as in the Style E handoff).
