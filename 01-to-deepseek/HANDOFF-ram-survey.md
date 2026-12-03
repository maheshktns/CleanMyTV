# Handoff: RAM survey (read only, no build, no install)

The owner sees about 790 MB free of the TV's 1.7 GB. We want to know **what is using the rest** and whether
something can be safely turned off. This step only **measures**. Nothing is disabled, stopped or installed here;
the owner decides afterwards from the report.

**Never** run: `am force-stop`, `am kill`, `pm disable`/`disable-user`/`uninstall`/`clear`, `build-and-install.sh`,
`theme.sh`, any power/sleep keyevent, `git apply`, gradle. If a command prints `Error`, write it down and carry on.

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }
export TV_HOST=<the TV's current IP, the one you found after the Wi-Fi change>
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/ram-$(date +%Y%m%d-%H%M); mkdir -p "$EV"
```

## 1. Idle snapshot (the normal state)

Owner: press Home, leave the TV on CleanYourTV's Home **without touching the remote for 2 minutes**. Then:

```sh
tv 'cat /proc/meminfo' > "$EV/r1-proc-meminfo.txt" 2>&1
tv 'dumpsys meminfo' > "$EV/r1-dumpsys-meminfo.txt" 2>&1
tv 'ps -A -o RSS,PID,USER,NAME | sort -rn | head -n 45' > "$EV/r1-ps-top.txt" 2>&1
tv 'dumpsys activity lru' > "$EV/r1-lru.txt" 2>&1
tv 'dumpsys activity services | grep -E "\* ServiceRecord" | sort | uniq -c | sort -rn' > "$EV/r1-services.txt" 2>&1
head -n 40 "$EV/r1-ps-top.txt"
grep -E "Total RAM|Free RAM|Used RAM|Lost RAM|ZRAM" "$EV/r1-dumpsys-meminfo.txt"
```

## 2. After the Memory tile

Owner: press the **Memory** tile once (a short press), wait 1 minute without touching the remote. Then:

```sh
tv 'dumpsys meminfo' > "$EV/r2-dumpsys-meminfo.txt" 2>&1
tv 'ps -A -o RSS,PID,USER,NAME | sort -rn | head -n 45' > "$EV/r2-ps-top.txt" 2>&1
grep -E "Total RAM|Free RAM|Used RAM|Lost RAM|ZRAM" "$EV/r2-dumpsys-meminfo.txt"
```

## 3. What is installed and turned on

```sh
tv 'pm list packages -e -3' | sort > "$EV/r3-user-apps-enabled.txt" 2>&1
tv 'pm list packages -e -s' | sort > "$EV/r3-system-apps-enabled.txt" 2>&1
tv 'pm list packages -d' | sort > "$EV/r3-disabled.txt" 2>&1
tv 'getprop ro.config.low_ram; getprop ro.product.model; getprop ro.build.version.release; getprop dalvik.vm.heapgrowthlimit; cat /proc/swaps' > "$EV/r3-props.txt" 2>&1
tv 'settings get secure enabled_accessibility_services; settings get secure enabled_notification_listeners' >> "$EV/r3-props.txt" 2>&1
tv 'dumpsys deviceidle whitelist' > "$EV/r3-battery-whitelist.txt" 2>&1
wc -l "$EV"/r3-*.txt
```

## 4. Owner's list

Ask the owner which apps and features he **actually uses** (for example: YouTube, Netflix, Prime Video, Hotstar,
HDMI inputs, Chromecast / casting, Google Assistant voice search, Play Store, Live TV, screen saver, Google TV
home via the new tile). Write his answer in `"$EV/r4-owner-uses.txt"`, one per line.

## 5. Report

```sh
D="$X/02-from-deepseek/ram-survey"; mkdir -p "$D"
cp "$EV"/*.txt "$D/" 2>/dev/null
git -C "$X" add 02-from-deepseek/ram-survey && git -C "$X" commit -qm "ram-survey: result" && git -C "$X" push -q
```

In the report give: the `Total RAM / Free RAM / Used RAM` lines from steps 1 and 2, the 15 largest processes in
`r1-ps-top.txt`, and the owner's list. Do not suggest or perform any change; the next handoff will.
