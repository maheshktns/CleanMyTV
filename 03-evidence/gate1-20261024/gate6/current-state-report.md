# Gate 6 — Current State Report (Read-Only)

- Assessment time: 2026-10-24 13:29 IST (+0530)
- Device: `192.168.1.6:5555` (ADB over TCP)
- Method: `/Users/maheshkotnis/Documents/Projects/CleanYourTV/tools/venv/bin/python tools/tv.py` using `adb_shell`, plus read-only shell queries on the TV.
- Raw output: `/Users/maheshkotnis/Documents/Projects/CleanYourTV-baselines/gate1-20261024/gate6/current-readonly-2.txt`
- Safety: no mutating ADB commands were run. No HOME key was pressed, no accessibility setting was changed, no package was enabled/disabled/uninstalled/cleared, and setupwraith was not disabled.
- Limitation: **`adb devices -l` could not be run** because no `adb` binary is installed on this host (not on `PATH`, and not under `~/Library/Android/sdk/platform-tools`, `/opt/homebrew`, `/usr/local`, or `/Applications/Android Studio.app`). Connection identity was verified directly over TCP with `tv.py --probe`.

## 1. Connection / identity

| Field | Value |
|---|---|
| Endpoint | `192.168.1.6:5555` (connection succeeded) |
| `adb devices -l` | Not available — no `adb` binary on host |
| `ro.product.model` | `SW-22AE NF` |
| `ro.product.device` | `SW6H` |
| `ro.product.name` | `SW6H_TG_NF` |
| `ro.product.manufacturer` | `skyworth` |
| Android release / SDK | `11` / `30` |
| Build fingerprint | `SW/SW6H_TG_NF/SW6H:11/RTT2.220103.001/20250208:user/release-keys` |
| Build id / display id | `RTT2.220103.001` / `RTT2.220103.001` |
| `ro.adb.secure` | `1` |
| `service.adb.tcp.port` | `5555` |
| `persist.adb.tcp.port` | empty |
| Uptime | `53819.53 49081.68` s (`/proc/uptime`) ≈ 14 h 56 m 59 s |
| `sys.boot_completed` | `1` |
| `dev.bootcomplete` | `1` |
| `system_server` PID | `3718` |
| wlan0 IPv4 | `192.168.1.6/24` |
| Current Android user | `mCurrentUserId:0` |

`ps -A` confirms `system 3718 ... S system_server`.

## 2. Current HOME facts

There is a **contradiction between the configured/preferred HOME and the running HOME**. Both are reported below exactly; do not treat either as the single definitive HOME.

### 2.1 `resolve-activity` (User 0)

```text
priority=2 preferredOrder=0 match=0x108000 specificIndex=-1 isDefault=true
com.google.android.apps.tv.launcherx/.home.HomeActivity
```

The same result is returned with `--user 0`.

### 2.2 `query-activities` for `MAIN` + `HOME`

Exactly 4 activities were returned:

```text
Activity #0:
  priority=2 preferredOrder=0 match=0x108000 specificIndex=-1 isDefault=true
  name=com.google.android.apps.tv.launcherx.home.HomeActivity
  packageName=com.google.android.apps.tv.launcherx
  enabled=true

Activity #1:
  priority=1 preferredOrder=0 match=0x108000 specificIndex=-1 isDefault=true
  name=com.google.android.tungsten.setupwraith.RecoveryActivity
  packageName=com.google.android.tungsten.setupwraith
  enabled=false

Activity #2:
  priority=0 preferredOrder=0 match=0x108000 specificIndex=-1 isDefault=true
  name=com.gathin.tvhome.MainActivity
  packageName=com.gathin.tvhome
  enabled=true

Activity #3:
  priority=-1000 preferredOrder=0 match=0x108000 specificIndex=-1 isDefault=true
  name=com.android.tv.settings.system.FallbackHome
  packageName=com.android.tv.settings
  enabled=true
```

`cmd package query-activities --brief` returns the same four components and priorities.

### 2.3 `dumpsys package preferred-activities` — User 0

The only preferred-activity entry for `MAIN`/`HOME` is:

```text
Preferred Activities User 0:
  Non-Data Actions:
      android.intent.action.MAIN:
        4743fac com.gathin.tvhome/.MainActivity
         mMatch=0x100000 mAlways=true
          Selected from:
            com.google.android.apps.tv.launcherx/.home.HomeActivity
            com.google.android.tungsten.setupwraith/.RecoveryActivity
            com.gathin.tvhome/.MainActivity
            com.android.tv.settings/.system.FallbackHome
          Action: "android.intent.action.MAIN"
          Category: "android.intent.category.HOME"
          Category: "android.intent.category.DEFAULT"
```

### 2.4 RoleManager HOME

```text
name=android.app.role.HOME
holders=com.gathin.tvhome
```

### 2.5 Running activity / home process

```text
mResumedActivity: ActivityRecord{5a589d5 u0 com.github.damontecres.wholphin/.MainActivity t11846}
mFocusedApp=ActivityRecord{5a589d5 u0 com.github.damontecres.wholphin/.MainActivity t11846}
mCurrentFocus=Window{618efa2 u0 com.github.damontecres.wholphin/com.github.damontecres.wholphin.MainActivity}
```

The live home stack is launcherx:

```text
Stack #1: type=home mode=fullscreen
Task{6bc0124 #3 visible=true type=home ... A=10045:com.google.android.apps.tv.launcherx ...}
  intent={act=android.intent.action.MAIN cat=[android.intent.category.HOME] ... cmp=com.google.android.apps.tv.launcherx/.home.HomeActivity}
mHomeProcess: ProcessRecord{703642 4432:com.google.android.apps.tv.launcherx/u0a45}
```

`com.gathin.tvhome/.MainActivity` is running separately as a `LEANBACK_LAUNCHER` task in the background; it is not the running home task.

### 2.6 Component overrides relevant to HOME

- launcherx: `HomeActivity` is in `enabledComponents`; `home.VanillaModeHomeActivity` is in `disabledComponents`.
- tungsten: `MainActivity` is in `disabledComponents`; `DeferredActivity` and `RecoveryActivity` are in `enabledComponents`. `query-activities` nevertheless prints `RecoveryActivity` as `enabled=false`; the dump is internally inconsistent on this point.
- gathin: no per-package `enabledComponents` / `disabledComponents` overrides.
- `com.android.tv.settings/.system.FallbackHome`: enabled.

### 2.7 HOME conclusion

- **Configured/preferred:** role holder = `com.gathin.tvhome`; PFD = `com.gathin.tvhome/.MainActivity` with `mAlways=true`.
- **Resolved by `cmd package resolve-activity` and actually running:** `com.google.android.apps.tv.launcherx/.home.HomeActivity` (home stack and `mHomeProcess`).
- The device is therefore in a **mixed HOME configuration**. The result of the next HOME keypress is **unverified**, because pressing HOME would change TV state and was not performed.

## 3. Package states

Packages assessed: `com.google.android.apps.tv.launcherx`, `com.google.android.tungsten.setupwraith`, `com.smartdevice.setupwraith`, `com.gathin.tvhome`.

| Package | In `pm list packages -e` | In `pm list packages -d` | `pm path` (active) | User 0 state line | Version | HOME component(s) |
|---|---|---|---|---|---|---|
| `com.google.android.apps.tv.launcherx` | yes | no | `/data/app/~~5Hu4rg7tDtX4dpMQfYjp4w==/com.google.android.apps.tv.launcherx-LOxe6E-tGsNSZFrfwsTo8A==/base.apk` | `User 0: ceDataInode=560873 installed=true hidden=false suspended=false distractionFlags=0 stopped=false notLaunched=false enabled=1 instant=false virtual=false` | `1.0.1002449598` (`835645`) | `.home.HomeActivity` (priority 2, enabled); `.home.VanillaModeHomeActivity` (priority 2, disabled component) |
| `com.google.android.tungsten.setupwraith` | yes | no | `/data/app/~~xhoTX8ygCBzpUAQs9WSfgw==/com.google.android.tungsten.setupwraith-npslLpzQEDQ0XcOxopHB7A==/base.apk` | `User 0: ceDataInode=560906 installed=true hidden=false suspended=false distractionFlags=0 stopped=false notLaunched=false enabled=0 instant=false virtual=false` | `1.0.993403918` (`2018124228`) | `.MainActivity` (priority 4, disabled component); `.RecoveryActivity` (priority 1, query prints `enabled=false`) |
| `com.smartdevice.setupwraith` | yes | no | `/system_ext/app/SkySetupWraith/SkySetupWraith.apk` | `User 0: ceDataInode=561173 installed=true hidden=false suspended=false distractionFlags=0 stopped=false notLaunched=false enabled=0 instant=false virtual=false` | `11` (`30`) | none — `PrivacyMainActivity` has `MAIN` but no `HOME` category |
| `com.gathin.tvhome` | yes | no | `/data/app/~~T9W3J476NY9dpW9JDl2nng==/com.gathin.tvhome-ikUIl_9wKlwVHq4AbiwWYQ==/base.apk` | `User 0: ceDataInode=8714 installed=true hidden=false suspended=false distractionFlags=0 stopped=false notLaunched=false enabled=0 instant=false virtual=false` | `2.6` (`7`) | `.MainActivity` (`MAIN`+`HOME`+`DEFAULT` filter, priority 0; also `LEANBACK_LAUNCHER`); HOME role holder and PFD preferred |

Additional exact facts:

- `pm list packages -d | grep -E 'launcherx|setupwraith|tvhome'` returned **nothing**.
- `pm list packages -e | grep -E 'launcherx|setupwraith|tvhome'` returned all four packages.
- launcherx also has a hidden prebuilt system copy at `/product/priv-app/TVLauncherXPrebuilt` (`1.0.626171837` / `457529`), User 0 `enabled=0`.
- tungsten also has a hidden prebuilt system copy at `/product/priv-app/SetupWraithXPrebuilt` (`1.0.626156925` / `2018112890`), User 0 `enabled=0`.
- User 10 (secondary user, not current) is not the target of this assessment; e.g. tungsten and smartdevice are `installed=false` there, gathin is `stopped=true notLaunched=true`.

### `enabled=0` vs `enabled=1` vs disabled-user

Android package enabled states are:

- `enabled=0` — `COMPONENT_ENABLED_STATE_DEFAULT`. **This is not a disable.** Effective state comes from the manifest and any component overrides. All of `tungsten`, `smartdevice`, and `gathin` are `enabled=0`, and all three are still in `pm list packages -e`.
- `enabled=1` — explicitly enabled. Only launcherx has this for User 0.
- `enabled=2` — explicitly disabled (would appear in `pm list packages -d`).
- `enabled=3` — `DISABLED_USER`, i.e. disabled for this user (also appears as disabled via `pm list packages -d`/user-scoped listing).
- `enabled=4` — `DISABLED_UNTIL_USED`.

There is **no disabled-user package** among the four, and none is disabled at all. The only disabled *components* found were launcherx `VanillaModeHomeActivity` and tungsten `MainActivity` (plus their work-manager receivers).

## 4. Accessibility state (unchanged)

```text
settings get secure accessibility_enabled
0

settings get secure enabled_accessibility_services
null

settings get secure accessibility_button_targets
null
```

`dumpsys accessibility`:

```text
Bound services:{}
Enabled services:{}
Binding services:{}
Crashed services:{}
attributes:{... touchExplorationEnabled=false ... installedServiceCount=4}
```

`HomeKeyService` and `InputKeyService` are **not enabled and not bound**. No accessibility service is bound. Nothing was changed.

## 5. Wi-Fi / ADB recovery risk

### 5.1 Wi-Fi saved-network ownership (creator fields only; no SSIDs extracted)

`dumpsys wifi` was filtered on the device to creator fields only. It returned **4** saved-network creator records, all identical in ownership:

```text
cuid=1000 cname=android.uid.system:1000 luid=1000 lname=android.uid.system:1000 lcuid=1000 allowAutojoin=true noInternetAccessExpected=false mostRecentlyConnected=true
cuid=1000 cname=android.uid.system:1000 luid=1000 lname=android.uid.system:1000 lcuid=1000 allowAutojoin=true noInternetAccessExpected=false mostRecentlyConnected=true
cuid=1000 cname=android.uid.system:1000 luid=1000 lname=android.uid.system:1000 lcuid=1000 allowAutojoin=true noInternetAccessExpected=false mostRecentlyConnected=true
cuid=1000 cname=android.uid.system:1000 luid=1000 lname=android.uid.system:1000 lcuid=1000 allowAutojoin=true noInternetAccessExpected=false mostRecentlyConnected=true
```

Conclusion: the observed saved network(s) belong to **`android.uid.system` (UID 1000)**, not to `com.google.android.tungsten.setupwraith`. All four records print `mostRecentlyConnected=true`, so that flag does not identify which one is current; the current SSID was deliberately not read, so a 1:1 mapping of the live SSID to a creator record was not made. No setupwraith-owned network record was observed.

### 5.2 ADB / USB settings

```text
settings get global adb_enabled                  = 1
settings get global development_settings_enabled = 1
settings get global adb_wifi_enabled             = 0

getprop sys.usb.config           = adb
getprop persist.sys.usb.config   = adb
getprop sys.usb.state            = adb
getprop persist.sys.usb.123456789.func = adb
getprop init.svc.adbd            = running
```

### 5.3 USB bus state

```text
dumpsys usb:
  current_functions_applied=true
  connected=false
  configured=false
  host_connected=false
  kernel_state=DISCONNECTED
  mode=0
  port_manager={ is_simulation_active=false }
```

`host_manager` lists an internal MediaTek `Wireless_Device` (vendor `3725`, product `30307`, Bluetooth interfaces) on the TV's USB host bus. That is an internal Bluetooth device, **not** a USB host/ADB link.

`dumpsys battery`:

```text
AC powered: true
USB powered: true
Wireless powered: false
status: 2
```

So USB power/a USB port is present, but no USB data/ADB host connection is present.

## 6. USB / independent recovery

- **USB ADB status: UNVERIFIED — not confirmed usable.**
  - Configured for ADB: `sys.usb.config=adb`, `persist.sys.usb.config=adb`, `sys.usb.state=adb`, `init.svc.adbd=running`.
  - But `dumpsys usb` reports `connected=false`, `configured=false`, `host_connected=false`, `kernel_state=DISCONNECTED`, `mode=0`.
  - No `adb` binary is installed on this host, and `ro.adb.secure=1` means any new USB host must be authorized by an on-TV RSA prompt.
- **A USB port existing is not the same as a working recovery path.** The TV receives USB power and is configured for ADB, but there is no evidence of a working USB ADB session.
- **Physical recovery menu / factory reset: UNVERIFIED.** No owner confirmation was provided and nothing was tested.
- **There is no verified second path.** If network ADB disappears, recovery is not currently proven.

## 7. Risk summary

**What would make network ADB vanish**

- Wi-Fi disconnect, IP address change, DHCP/AP change, router isolation, or network reset. The saved-network creator is `android.uid.system`, not setupwraith, so setupwraith is not the evident owner of Wi-Fi — but this does not protect against network changes or resets.
- `adb_enabled` being set to `0`, developer options being turned off, or adbd being stopped. `adb_enabled=1` is set now.
- **Reboot risk:** `service.adb.tcp.port=5555` is present, but `persist.adb.tcp.port` is **empty**. The TCP listener is therefore not obviously persistent across a reboot. A reboot may bring back USB adbd (`persist.sys.usb.config=adb`) without bringing back TCP port 5555, unless vendor boot logic re-sets it.
- TV sleep/power behavior could drop Wi-Fi or adbd; this was not tested.

**What independent recovery exists**

- None verified. USB ADB is configured/present but unverified; physical recovery/factory reset is unverified.
- The host has no `adb` binary, and `ro.adb.secure=1` means a USB host whose key is not already trusted would require an on-TV RSA authorization prompt.

**What remains unknown**

- The effective result of the next HOME keypress: role/PFD point to `com.gathin.tvhome`, while the resolver and the running home stack point to `com.google.android.apps.tv.launcherx`.
- Whether TCP ADB on 5555 survives a reboot (persistent TCP port property is empty).
- Whether USB ADB actually works with a cable and an authorized host.
- Whether a physical recovery menu/factory reset is available and usable without owner confirmation.
- The exact creator of the currently connected SSID (only that all four observed saved-network creator records are `android.uid.system`).
- Whether disabling setupwraith would affect Wi-Fi (creator evidence suggests not, but this was not proven; setupwraith was not disabled).
