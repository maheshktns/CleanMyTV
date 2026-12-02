# Handoff: Bluetooth tile diagnostics (read only, no build, no install)

The Bluetooth tile still opens the main Settings (`02-from-deepseek/bt-dock-fix/`). Before another code change we
need to see **why** the launch fails and **which screen** is the owner's "Remotes & Accessories".
Nothing here changes code or installs anything. The Dock band stays on Glass.

**Never** run: `am force-stop`, `pm disable`/`uninstall`, `build-and-install.sh`, `theme.sh`, any power/sleep keyevent,
`git apply`, gradle. Do not edit the code. If a command prints `Error`, write it down and carry on with the next step.

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }; export TV_HOST=192.168.1.6
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/bt-diag-$(date +%Y%m%d-%H%M); mkdir -p "$EV"
```

## 1. What happens when the tile is pressed

Owner: go Home and put focus on the **Bluetooth** tile, but do not press yet. Then:

```sh
tv 'logcat -c'; echo "owner: press OK on Bluetooth now"
sleep 8
tv 'logcat -d -v time | grep -iE "ActivityTaskManager|ActivityManager|Permission Denial|SecurityException|accessor|CONNECT_INPUT|tvhome|tv.settings" | tail -n 80' > "$EV/d1-press-log.txt" 2>&1
tv 'dumpsys activity activities | grep -m1 -E "mResumedActivity|topResumedActivity"' | tee "$EV/d1-resumed.txt"
wc -l "$EV/d1-press-log.txt"
```

Owner presses Back to Home.

## 2. The accessories screen started directly (by adb, not the launcher)

```sh
tv 'am start -a com.google.android.intent.action.CONNECT_INPUT' 2>&1 | tee "$EV/d2-am-connect-input.txt"
sleep 4; "$PY" tools/tv.py --screenshot "$EV/d2-connect-input.png"
tv 'dumpsys activity activities | grep -m1 -E "mResumedActivity|topResumedActivity"' | tee -a "$EV/d2-am-connect-input.txt"
```

Owner says what is on screen, then presses Back until Home.

## 3. The screen the owner actually wants

Owner: open the TV's Settings the normal way and go to **Remotes & Accessories** (the page listing paired
remotes and devices). Leave it open. Then:

```sh
tv 'dumpsys activity activities | grep -m1 -E "mResumedActivity|topResumedActivity"' | tee "$EV/d3-wanted.txt"
tv 'dumpsys activity top | grep -iE "ACTIVITY |Fragment|fragment" | head -n 40' >> "$EV/d3-wanted.txt" 2>&1
"$PY" tools/tv.py --screenshot "$EV/d3-wanted.png"
```

Owner presses Back until Home.

## 4. Which activities and permissions the TV Settings app has

```sh
tv 'dumpsys package com.android.tv.settings | grep -iE "accessor|bluetooth|remote|connected|ConnectedDevices" | sort -u | head -n 60' > "$EV/d4-settings-pkg.txt" 2>&1
tv 'dumpsys package com.android.tv.settings | grep -iE "^ *(android\.|com\.).*permission" | sort -u | head -n 60' >> "$EV/d4-settings-pkg.txt" 2>&1
tv 'dumpsys package com.gathin.tvhome | grep -iE "permission" | sort -u | head -n 60' > "$EV/d4-launcher-perms.txt" 2>&1
wc -l "$EV"/d4-*.txt
```

Write the owner's words for steps 1 to 3 in `"$EV/d5-owner-comments.txt"`.

## 5. Report

```sh
D="$X/02-from-deepseek/bt-diag"; mkdir -p "$D"
cp "$EV"/*.txt "$EV"/*.png "$D/" 2>/dev/null
git -C "$X" add 02-from-deepseek/bt-diag && git -C "$X" commit -qm "bt-diag: result" && git -C "$X" push -q
```

Report: `d1-resumed.txt`, any `Permission Denial` / `SecurityException` lines in `d1-press-log.txt`,
`d2-am-connect-input.txt`, `d3-wanted.txt`, and the owner's comments.
