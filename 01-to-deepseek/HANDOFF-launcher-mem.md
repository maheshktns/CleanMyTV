# Handoff: why does CleanYourTV use more memory? (read only, no build, no install)

In the RAM survey CleanYourTV (`com.gathin.tvhome`) used **101 MB PSS** at idle and **113 MB** after the Memory
tile. Earlier measurements were 43 MB (fresh start), 68 MB (idle) and 100 MB (after the Style E tests). We need the
**per-category breakdown** (Java heap, native heap, graphics, views, activities) to see what grows and when.
This step only **measures**.

**Never** run: `am force-stop`, `am kill`, `am send-trim-memory`, `pm disable`/`disable-user`/`uninstall`/`clear`,
`build-and-install.sh`, `theme.sh`, any power/sleep keyevent, `git apply`, gradle. If a command prints `Error`,
write it down and carry on.

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }
export TV_HOST=<the TV's current IP>
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/lmem-$(date +%Y%m%d-%H%M); mkdir -p "$EV"
snap() {   # snap <name>
  tv 'dumpsys meminfo com.gathin.tvhome' > "$EV/$1-meminfo.txt" 2>&1
  tv 'dumpsys gfxinfo com.gathin.tvhome' > "$EV/$1-gfxinfo.txt" 2>&1
  grep -E "TOTAL PSS|Java Heap|Native Heap|Graphics|Code:|Stack|Private Other|System:|Views:|Activities:|ViewRootImpl|AppContexts" "$EV/$1-meminfo.txt"
}
```

Which screensaver is set (for the next RAM handoff):

```sh
tv 'settings get secure screensaver_components; settings get secure screensaver_enabled; settings get system screen_off_timeout' > "$EV/m0-screensaver.txt" 2>&1
cat "$EV/m0-screensaver.txt"
```

## 1. m1 — idle Home, now

Owner: press Home and leave the remote alone for **2 minutes**. Then `snap m1`.

## 2. m2 — after the Memory tile

Owner: press the **Memory** tile once (short press), leave the remote alone for **1 minute**. Then `snap m2`.

## 3. m3 — after an app

Owner: open **YouTube**, play any video for about 1 minute, press **Home**, leave the remote alone for
**2 minutes**. Then `snap m3`.

## 4. m4 — after Google TV

Owner: press the **Google TV** tile, wait 20 seconds, press **Home** (it must come back to CleanYourTV), leave the
remote alone for **2 minutes**. Then `snap m4`.

## 5. m5 — after scrolling

Owner: scroll down through all the tiles to the end and back up to the top, open and close the **Display** page
once, then leave the remote alone for **2 minutes**. Then `snap m5`.

## 6. Report

```sh
D="$X/02-from-deepseek/launcher-mem"; mkdir -p "$D"
cp "$EV"/*.txt "$D/"
for f in "$EV"/m*-meminfo.txt; do echo "== $(basename "$f")"; grep -E "TOTAL PSS|Java Heap|Native Heap|Graphics|Views:|Activities:" "$f"; done > "$D/summary.txt"
cat "$D/summary.txt"
git -C "$X" add 02-from-deepseek/launcher-mem && git -C "$X" commit -qm "launcher-mem: result" && git -C "$X" push -q
```

In `REPORT-launcher-mem.md` (same folder) give a table with rows m1–m5 and columns TOTAL PSS, Java Heap, Native
Heap, Graphics, Views, Activities. Do not suggest or perform any change.
