# Handoff: clear the stuck USB-debugging prompt with a cold start, then finish the Memory/Display tests

Finding from `02-from-deepseek/adb-prompt/a6-log.txt`: adbd says **"adbd_auth: prompt currently pending, skipping"**
(prompt id 449). An earlier "Allow USB debugging?" request is stuck as pending and never drawn, so every new one is
skipped. The Mac's key was accepted through this same prompt before, so the TV can show it. A cold start clears the
pending state. The new APK (8bb4891f…) and config (`memory_adb` true) are already on the TV; nothing to build.

**Never** run: `am force-stop`, `pm disable`/`uninstall`, `build-and-install.sh`, `theme.sh`, any ADB power command
(reboot, svc power, power/sleep keyevents). The **owner** does the power cycle by unplugging. Do not connect to the TV
with any new adb key (no `adb-shell` / `/tmp/adbt` test this time).

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }; export TV_HOST=192.168.1.6
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/adbcold-$(date +%Y%m%d-%H%M); mkdir -p "$EV"
tv 'dumpsys package com.gathin.tvhome | grep -E "versionName|lastUpdateTime"' | tee "$EV/c0-version.txt"
```

## 1. Cold start (owner)

Ask the owner: **unplug the TV from the wall, wait 30 seconds, plug it back in**, turn it on with the remote and wait
until Home (the photo with the clock) is on screen. Then:

```sh
sleep 20; tv 'getprop sys.boot_completed; dumpsys window | grep mCurrentFocus; dumpsys accessibility | grep -E "Bound services"' | tee "$EV/c1-boot.txt"
tv 'logcat -c'
```

Expected: `1`, focus on `com.gathin.tvhome`, Bound services contains `HomeKeyService`. If the helper is not bound,
re-enable it with the a11y line from `HANDOFF-display-memory.md` Step 4.

## 2. The prompt (owner)

Tell the owner: "Home → Down to the last row → **press OK on Memory** (short press). If **Allow USB debugging?**
appears: tick **Always allow from this computer**, then **OK**, within 30 seconds."

After the toast:

```sh
tv 'logcat -d | grep -iE "prompt|adb client authorized|TvHome.Adb|TvHome.Trim" | tail -n 30' | tee "$EV/c2-log.txt"
```

Ask the owner: did the prompt appear? What did the toast say (for example "Closed. About N MB freed")?

- **Prompt appeared and was accepted** → go on to `HANDOFF-display-memory.md` **Step 5** (owner tests 1-5, screenshots)
  and then its Step 6 report. Test 1's prompt has already been answered, so it should go straight to the toast.
- **Still no prompt** and `c2-log.txt` shows `prompt currently pending, skipping` again → STOP, push and report.
  (There is a second fix that needs no prompt; the reviewer will send it.)

## 3. Report

```sh
mkdir -p "$X/02-from-deepseek/adb-cold"; cp "$EV"/*.txt "$X/02-from-deepseek/adb-cold/"
git -C "$X" add 02-from-deepseek/adb-cold && git -C "$X" commit -qm "adb-cold: result" && git -C "$X" push -q
```
