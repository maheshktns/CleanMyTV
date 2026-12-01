# Handoff: why "Allow USB debugging?" never appears (diagnostic only, ~15 min)

The owner pressed **Close all** (Memory list) and got "The TV did not accept the app's key…" but the TV never showed
the "Allow USB debugging?" prompt. Find out why. **Read-only**: no install, no config change, no code edits.

**Never** run: `am force-stop`, `pm disable`/`uninstall`, `build-and-install.sh`, `theme.sh`, power/sleep keyevents,
`adb kill-server`, `adb disconnect`, or anything that changes Developer options. If a command prints `Error`, note it
and carry on with the next step (this is only a diagnostic).

## 0. Setup

```sh
cd /Users/maheshkotnis/Documents/Projects/CleanYourTV
PY=tools/venv/bin/python; tv() { "$PY" tools/tv.py "$@"; }; export TV_HOST=192.168.1.6
X=~/Documents/Projects/CleanMyTV; git -C "$X" pull -q
EV=~/Documents/Projects/CleanYourTV-baselines/adbprompt-$(date +%Y%m%d-%H%M); mkdir -p "$EV"
```

First, write in the report where you are in `HANDOFF-display-memory.md` (which step finished last, and whether the
new APK is installed: `tv 'dumpsys package com.gathin.tvhome | grep -E "versionName|lastUpdateTime"'`).

## 1. TV facts

```sh
tv 'getprop ro.adb.secure; getprop service.adb.tcp.port; getprop persist.adb.tcp.port; settings get global adb_enabled; settings get global adb_wifi_enabled; getprop ro.build.version.release; getprop ro.build.fingerprint' | tee "$EV/a1-props.txt"
tv 'cmd package query-activities --brief -a android.hardware.usb.action.USB_DEBUGGING 2>/dev/null; pm dump com.android.systemui | grep -i -m5 UsbDebugging; pm dump com.android.tv.settings | grep -i -m5 UsbDebugging; cmd overlay list 2>/dev/null | grep -i adb' | tee "$EV/a2-dialog.txt"
```

## 2. The launcher's attempt, with the TV's log

```sh
tv 'logcat -c'
```

Ask the owner: Home → All apps → last row → open the **Memory** list (on the old APK a short **press** of OK opens
it; on the new APK **hold** OK) → press **Close all** → wait 40 seconds, watching
the screen. Meanwhile, about 10 seconds after they press it:

```sh
tv 'dumpsys window | grep -E "mCurrentFocus|mFocusedApp"' | tee "$EV/a3-focus.txt"
```

After the toast:

```sh
tv 'logcat -d | grep -iE "adbd|AdbDebugging|UsbDebugging|TvHome.Adb|adb_auth" | tail -n 60' | tee "$EV/a4-log.txt"
```

Ask the owner: did anything flash on screen? What was the exact toast?

## 3. Same thing from the Mac with a brand-new key (does the TV prompt at all?)

This uses a throwaway key, so the TV should show "Allow USB debugging?" with a new fingerprint. The owner should
press **Cancel** (not Allow): we only need to see whether it appears. Uses a separate venv; nothing on the TV changes.

```sh
python3 -m venv /tmp/adbt && /tmp/adbt/bin/pip -q install adb-shell rsa cryptography
tv 'logcat -c'
/tmp/adbt/bin/python - <<'PYEOF' 2>&1 | tee "$EV/a5-mac-newkey.txt"
import os, tempfile, time
from adb_shell.adb_device import AdbDeviceTcp
from adb_shell.auth.keygen import keygen
from adb_shell.auth.sign_pythonrsa import PythonRSASigner
d = tempfile.mkdtemp(); k = os.path.join(d, "k"); keygen(k)
signer = PythonRSASigner(open(k + ".pub").read(), open(k).read())
dev = AdbDeviceTcp("192.168.1.6", 5555, default_transport_timeout_s=10)
t = time.time()
try:
    dev.connect(rsa_keys=[signer], auth_timeout_s=40)
    print("CONNECTED (the owner pressed Allow?)", round(time.time() - t, 1), "s")
except Exception as e:
    print("RESULT:", type(e).__name__, e, round(time.time() - t, 1), "s")
PYEOF
tv 'logcat -d | grep -iE "adbd|AdbDebugging|UsbDebugging|adb_auth" | tail -n 40' | tee "$EV/a6-log.txt"
```

Before running the Python block tell the owner: "a prompt may appear on the TV in a few seconds; press **Cancel**".
Ask: did the prompt appear?

## 4. Report

```sh
mkdir -p "$X/02-from-deepseek/adb-prompt"; cp "$EV"/*.txt "$X/02-from-deepseek/adb-prompt/"
git -C "$X" add 02-from-deepseek/adb-prompt && git -C "$X" commit -qm "adb-prompt: diagnostic" && git -C "$X" push -q
```

Report: where you were in the display-memory handoff, and the owner's two answers (step 2: anything on screen, the
toast; step 3: did the prompt appear). Then stop and wait; do not try fixes.
