# Gate 6 — USB ADB recovery checklist

Purpose: turn the unverified USB fallback into a tested recovery path **before**
any package or HOME change. This checklist changes nothing on the TV.

## Current facts

- Host macOS: no `adb` binary on `PATH`.
- TV endpoint: `192.168.1.6:5555` over network ADB.
- `ro.adb.secure=1`, so a new USB host must be authorized on the TV.
- `sys.usb.config=adb` and `persist.sys.usb.config=adb`, but `dumpsys usb`
  reports `connected=false`, `host_connected=false`,
  `kernel_state=DISCONNECTED`.
- `service.adb.tcp.port=5555`; `persist.adb.tcp.port` is empty. Do not reboot.
- USB ADB is **UNVERIFIED** until every success criterion below passes.

## Safety

- Do not connect a USB-A-to-USB-A cable unless the TV manual explicitly says
  that port is a data/service port. Ordinary TV USB-A ports are usually host
  ports, not device ports.
- Do not change packages, HOME, accessibility, USB debugging, or developer
  options during this test.
- Do not revoke USB debugging authorizations; that can also affect the existing
  network ADB trust.
- Do not reboot, run `adb tcpip`, or install anything on the TV.
- Keep the TV awake and do not let it sleep during the test.

## 1. Identify a real data port

Check the TV manual/port labels for a USB service or data port. If there is no
documented data port, stop: USB ADB remains unavailable. Do not guess with an
A-to-A cable.

## 2. Install Android platform-tools on the Mac

Use Google’s official package:
<https://developer.android.com/tools/releases/platform-tools>

```sh
unzip platform-tools-latest-darwin.zip
export PATH="$PWD/platform-tools:$PATH"
adb version
```

If Homebrew is already installed, `brew install --cask android-platform-tools`
is equivalent. Do not use an unofficial `adb` build.

## 3. Connect and authorize

1. Connect the cable to the documented TV data/service port.
2. Keep the TV on and awake.
3. Run:

```sh
adb kill-server
adb devices -l
```

4. Accept the **Allow USB debugging?** prompt on the TV. If no prompt appears,
   check the port/cable; do not revoke keys yet.
5. Confirm the state is `device`, not `unauthorized` or `offline`.

## 4. Verify identity and shell

Replace `<serial>` with the serial printed by `adb devices -l`.

```sh
adb -s <serial> shell getprop ro.product.model
adb -s <serial> shell getprop ro.build.display.id
adb -s <serial> shell echo gate6-usb-ok
```

Required results:

- model: `SW-22AE NF`
- build: `RTT2.220103.001`
- shell output: `gate6-usb-ok`

## 5. Read-only recovery smoke test

```sh
adb -s <serial> shell 'settings get secure accessibility_enabled'
adb -s <serial> shell 'settings get secure enabled_accessibility_services'
adb -s <serial> shell 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'
adb -s <serial> shell 'pm list packages -e com.google.android.apps.tv.launcherx'
```

Expected current values: accessibility `0`, services `null`, HOME resolves to
launcherx, launcherx is listed as enabled.

## Success criteria

USB recovery is usable only if all of these are true:

- `adb devices -l` shows `device`.
- Model and build match.
- `adb shell echo gate6-usb-ok` returns exactly `gate6-usb-ok`.
- Read-only package/HOME queries work over USB.

If all pass, keep the cable connected during Phase A and Phase B. If any fail,
record “USB ADB unavailable”; do not treat USB as a fallback.

## After a failure or handover

If network ADB is gone but USB works:

```sh
TV_HOST=192.168.1.6 STATE_FILE=<phase-a-state.env> bash gate6-recover-home.sh
```

The recovery script still connects through `tools/tv.py` over TCP, so the USB
form is the manual `adb shell` sequence printed by the scripts. Keep the TV
awake and do not reboot.
