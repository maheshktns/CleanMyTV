# SW6H HOME-handover evidence: Skyworth SW-22SA and Thomson SPPL 4K

Read-only research report. Date: 2026-10-24. Repo: `/Users/maheshkotnis/Documents/Projects/CleanYourTV`, commit `6a34f023e996760a92de2f25ac6e044aadd082b9` (`6a34f02`, 2026-10-23). No command was executed against the TV and no CleanYourTV file was changed.

Sources read:

- `examples/skyworth-sw-22sa/debloat.txt`
- `examples/thomson-sppl-4k-sw6h/debloat.txt`
- `examples/thomson-sppl-4k-sw6h/config.json`
- `launcher/build-and-install.sh`
- `tools/disable.sh`
- `tools/restore.sh`
- `tools/recovery.py` (to explain what `restore.sh` actually replays)
- `docs/TROUBLESHOOTING.md`
- Current-state evidence already captured in this baseline directory: `baseline.txt`, `gate5-43-package-state.txt`, `gate6-01-current-readonly.txt`, `gate6-02-preferred-home.txt`
- One additional device note is cited only because it contains the `default (0)` statement the task refers to: `docs/devices/tcl-75c63b.md`

All line numbers below refer to the file named immediately before the quote.

---

## 1. Exact package lists: HOME handover vs debloat-only

### 1.1 Skyworth SW-22SA

Header, lines 1-2:

```text
1: # Skyworth SW-22SA (device SW6H, MediaTek, ~1.9 GB RAM), Android TV 14 (API 34), build UTT1.250517.001
2: # Google TV home: com.google.android.apps.tv.launcherx (owns HOME; setupwraith RecoveryActivity also claims it).
```

The only HOME-handover packages are on lines 73-74. Lines 69-72 are the handover record:

```text
69: # Handover (applied 2026-10-21: build-and-install.sh disabled launcherx as Home was handed over;
70: # setupwraith applied in a FORCE_SETUPWRAITH=1 pass after the connected network had been
71: # forgotten + re-joined — dumpsys events show <ssid> re-added under android.uid.system;
72: # the stale setupwraith networks (<ssid>masters etc.) went with it, harmlessly).
73: com.google.android.apps.tv.launcherx         # stock Google TV home; com.gathin.tvhome is Home now
74: com.google.android.tungsten.setupwraith      # its RecoveryActivity otherwise steals Home and crash-loops system_server
```

The real SSID in lines 71-72 is redacted here as `<ssid>`; this report does not reproduce network identifiers.

| Line | Package | Exact trailing comment | Classification |
|---:|---|---|---|
| 73 | `com.google.android.apps.tv.launcherx` | `stock Google TV home; com.gathin.tvhome is Home now` | **HOME handover**: stock Home being removed after gathin is Home |
| 74 | `com.google.android.tungsten.setupwraith` | `its RecoveryActivity otherwise steals Home and crash-loops system_server` | **HOME handover / takeover guard**: Google setup wizard, not the vendor wizard |

Everything else in the Skyworth file is debloat-only. It does not transfer HOME ownership, although two entries affect what the stock home screen showed:

| Line | Package | Exact trailing comment (where present) | Classification |
|---:|---|---|---|
| 32 | `com.smartdevice.recommendation` | `Coocaa recommendation rows; bundles Sensors Data analytics` | debloat-only |
| 33 | `com.smartdevice.leanbacklauncher.customizer` | `partner config that injects rows into the home screen` | debloat-only (home content, not HOME ownership) |
| 34 | `com.smartdevice.epopplayer` | `ePop shop demo player (USB-triggered)` | debloat-only |
| 35 | `fusion.android.tv.demo` | `shop demo player (Skyworth ePop)` | debloat-only |
| 36 | `com.coocaa.demonow.lightining` | `"Demo Now" retail mode, auto-starts from home` | debloat-only |
| 37 | `com.Smartdevice.emanual` | `on-screen manual` | debloat-only |
| 38 | `com.mstar.android.tv.disclaimercustomization` | `retail legal-disclaimer dialogs` | debloat-only |
| 39 | `com.smartdevice.setupwraith` | `Skyworth first-run/privacy wizard; setup is finished` | debloat-only, **vendor** package; NOT `com.google.android.tungsten.setupwraith` |
| 42 | `com.smartdevice.aftersale` | `boot + network receivers, can install APKs` | debloat-only |
| 43 | `com.smartdevice.dailymanage` | `"Daily Manage" boot service, no documented purpose (like 24NA)` | debloat-only |
| 44 | `com.google.android.feedback` | none | debloat-only |
| 45 | `com.android.tv.feedbackconsent` | none | debloat-only |
| 48 | `com.android.adservices.api` | none | debloat-only |
| 49 | `com.android.ondevicepersonalization.services` | none | debloat-only |
| 50 | `com.android.federatedcompute.services` | none | debloat-only |
| 53 | `com.android.healthconnect.controller` | none | debloat-only |
| 54 | `com.android.health.connect.backuprestore` | none | debloat-only |
| 55 | `com.security.SwaiotTV` | `Tuya smart-home preload, unrelated to TV operation` | debloat-only |
| 56 | `org.liskovsoft.androidtv.rukeyboard` | `Russian soft keyboard, not used` | debloat-only |
| 59 | `com.smartdevice.dtv.icast` | `Miracast + DLNA` | debloat-only |
| 62 | `com.wbd.stream` | `HBO Max` | debloat-only |
| 63 | `com.disneyplus.ph` | `Disney+` | debloat-only |
| 64 | `com.iqiyi.i18n.tv` | `iQIYI` | debloat-only |
| 65 | `com.amazon.amazonvideo.livingroom` | `Prime Video` | debloat-only |
| 66 | `com.google.android.videos` | `Play Movies` | debloat-only |
| 67 | `com.hisense.odinbrowser` | `sideloaded Hisense browser` | debloat-only |

Also relevant, Skyworth lines 9-10:

```text
9: # Disabled from the factory, so not listed (restore.sh would turn them ON):
10: # com.smartdevice.myapp.
```

That package is **not** part of the applied list. Do not add it to a disable run without a separate decision.

### 1.2 Thomson SPPL 4K SW6H

Header, lines 1-3 and 9-12:

```text
1: # Thomson SPPL 4K Google TV (ro.product.model "SPPL 4K GSmartTV FF", product SW6H_Thomson, device SW6H,
2: # Skyworth-built, MediaTek, 32-bit ARM), Android TV 14 (API 34), build UTT1.250517.001, ~1.9 GB RAM.
3: # Same board and build as skyworth-sw-22sa. 4K panel drawn at 1920x1080 (wm size override from the factory).
```

```text
9: # Stock Home: com.google.android.apps.tv.launcherx; setupwraith's RecoveryActivity also claims HOME, and the
10: # first build-and-install.sh run rolled back because RecoveryActivity took Home. The saved Wi-Fi network
11: # belonged to setupwraith: forgotten + re-joined in Settings (then cname=android.uid.system), setupwraith
12: # disabled, build-and-install.sh run again: mFocusedApp = com.gathin.tvhome/.MainActivity.
```

The only HOME-handover packages are on lines 70-71, under lines 69:

```text
69: # Handover, only once launcher/ owns Home (build-and-install.sh does launcherx itself)
70: com.google.android.apps.tv.launcherx         # stock Google TV home
71: com.google.android.tungsten.setupwraith      # RecoveryActivity otherwise steals Home
```

| Line | Package | Exact trailing comment | Classification |
|---:|---|---|---|
| 70 | `com.google.android.apps.tv.launcherx` | `stock Google TV home` | **HOME handover**: stock Home removed after gathin owns Home; the comment says `build-and-install.sh does launcherx itself` (line 69) |
| 71 | `com.google.android.tungsten.setupwraith` | `RecoveryActivity otherwise steals Home` | **HOME handover / takeover guard** |

Everything else in the Thomson list is debloat-only:

| Line | Package | Exact trailing comment (where present) | Classification |
|---:|---|---|---|
| 37 | `com.google.android.feedback` | none | debloat-only |
| 38 | `com.android.tv.feedbackconsent` | none | debloat-only |
| 39 | `com.smartdevice.aftersale` | `boot + network receivers, can install APKs` | debloat-only |
| 40 | `com.smartdevice.dailymanage` | `"Daily Manage" boot service, no documented purpose` | debloat-only |
| 43 | `com.android.adservices.api` | none | debloat-only |
| 44 | `com.android.ondevicepersonalization.services` | none | debloat-only |
| 45 | `com.android.federatedcompute.services` | none | debloat-only |
| 48 | `com.smartdevice.recommendation` | `Coocaa recommendation rows; bundles Sensors Data analytics` | debloat-only |
| 49 | `com.smartdevice.leanbacklauncher.customizer` | `partner config that injects rows into the home screen` | debloat-only (home content, not HOME ownership) |
| 50 | `android.autoinstalls.config.google.gtvpai` | `Play auto-installs of partner apps` | debloat-only |
| 51 | `com.smartdevice.epopplayer` | `ePop shop demo player` | debloat-only |
| 52 | `fusion.android.tv.demo` | `shop demo player` | debloat-only |
| 53 | `com.coocaa.demonow.lightining` | `"Demo Now" retail mode` | debloat-only |
| 54 | `com.Smartdevice.emanual` | `on-screen manual` | debloat-only |
| 55 | `com.mstar.android.tv.disclaimercustomization` | `retail legal-disclaimer dialogs` | debloat-only |
| 56 | `com.smartdevice.myapp` | `Skyworth "My App" shortcut page` | debloat-only |
| 57 | `com.smartdevice.setupwraith` | `Skyworth first-run/privacy wizard; setup is finished` | debloat-only, **vendor** package; NOT `com.google.android.tungsten.setupwraith` |
| 60 | `com.android.healthconnect.controller` | none | debloat-only |
| 61 | `com.android.health.connect.backuprestore` | none | debloat-only |
| 62 | `com.google.android.syncadapters.calendar` | none | debloat-only |
| 66 | `com.google.android.videos` | `Google TV (Play Movies)` | debloat-only |
| 67 | `com.google.android.play.games` | none | debloat-only |

Other list notes:

- Thomson line 23: `# Disabled from the factory, so not listed (restore.sh would turn them ON): com.netflix.ninja.` It is not applied.
- Thomson line 63: `# org.liskovsoft.androidtv.rukeyboard        # Russian soft keyboard: keyboards stay on (see header)` It is commented out and not applied.
- `config.json` lines 1-5 are launcher configuration, not debloat packages:

```json
1: {
2:   "hidden_apps": ["com.smartdevice.livetv"],
3:   "live_tv_package": "com.smartdevice.livetv",
4:   "settings_key_keycodes": [83]
5: }
```

`settings_key_keycodes: [83]` is the Settings/dashboard remote key (header lines 14-17), not a HOME-handover command.

**Key distinction:** each example disables exactly two GOOGLE packages for HOME: `com.google.android.apps.tv.launcherx` and `com.google.android.tungsten.setupwraith`. The similarly named `com.smartdevice.setupwraith` in both lists is the Skyworth vendor wizard and is debloat-only. Do not merge those two names.

---

## 2. Exact commands, who did the handover, order, recovery

### 2.1 Commands stated in the two example files

Skyworth lines 5-7:

```text
5: # Apply:   TV_HOST=<tv ip> tools/disable.sh examples/skyworth-sw-22sa/debloat.txt
6: # Undo:    TV_HOST=<tv ip> tools/restore.sh examples/skyworth-sw-22sa/debloat.txt
7: # Everything is DISABLED, not uninstalled. Comment out any line you want to keep.
```

Thomson lines 5-7:

```text
5: # Apply:   TV_HOST=<tv ip> tools/disable.sh examples/thomson-sppl-4k-sw6h/debloat.txt
6: # Undo:    TV_HOST=<tv ip> tools/restore.sh examples/thomson-sppl-4k-sw6h/debloat.txt
7: # Everything is DISABLED, not uninstalled. Comment out any line you want to keep.
```

Those are the documented list-level apply/undo commands. The examples do **not** contain a literal standalone `FORCE_SETUPWRAITH=1` command line. The only exact form documented in the tooling is the environment variable in `tools/disable.sh:63`:

```text
63: # android.uid.system). FORCE_SETUPWRAITH=1 disables it anyway, e.g. on Ethernet.
```

Therefore a literal composed command for the Skyworth FORCE pass would be, and should be treated as a composition rather than a verbatim example line:

```sh
FORCE_SETUPWRAITH=1 TV_HOST=<tv ip> tools/disable.sh examples/skyworth-sw-22sa/debloat.txt
```

### 2.2 `launcher/build-and-install.sh`: it, not `disable.sh`, performed the HOME handover

The script installs and starts gathin first, then in one batch disables the stock launcher and sets HOME. Exact commands:

```text
91: "$PY" -I ../tools/b64push.py "$APK" /data/local/tmp/tvhome.apk
94: OUT=$("$PY" -I ../tools/tv.py 'pm install -r /data/local/tmp/tvhome.apk; rm -f /data/local/tmp/tvhome.apk')
110: START_OUT=$("$PY" -I ../tools/tv.py 'am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n com.gathin.tvhome/.MainActivity')
```

The handover batch, lines 120-126:

```text
120: printf '%s\n' \
121:   "pm grant com.gathin.tvhome android.permission.ACCESS_FINE_LOCATION 2>/dev/null; echo location-granted" \
122:   "cmd package compile -m speed -f com.gathin.tvhome" \
123:   "appops set com.gathin.tvhome APP_AUTO_START allow 2>/dev/null || appops set com.gathin.tvhome AUTO_START allow 2>/dev/null; true" \
124:   "$DISABLE_STOCK" \
125:   "cmd package set-home-activity --user 0 com.gathin.tvhome/.MainActivity" \
126:   | "$PY" -I ../tools/tv.py --batch
```

`$DISABLE_STOCK` is built at lines 88-89:

```text
88: if [ "$STOCK_LAUNCHER" = none ]; then DISABLE_STOCK="echo stock launcher left alone"
89: else DISABLE_STOCK="pm disable-user --user 0 $STOCK_LAUNCHER"; fi
```

`$STOCK_LAUNCHER` is dynamically resolved from the TV at lines 50-57. On these SW6H Google TV examples the resolved value is `com.google.android.apps.tv.launcherx` (known-launcher list at line 50; Skyworth line 2 and Thomson line 9 name it as the stock Home). Thus the effective literal handover command for launcherx is:

```sh
pm disable-user --user 0 com.google.android.apps.tv.launcherx
```

followed by:

```sh
cmd package set-home-activity --user 0 com.gathin.tvhome/.MainActivity
```

`build-and-install.sh` does **not** touch `com.google.android.tungsten.setupwraith`. The only setupwraith reference in the script is the warning at lines 162-166:

```text
162: # Order matters: the new launcher is started before the stock one is disabled, and the home
163: # preference is set after. Android drops the preference whenever the set of HOME apps changes, and
164: # on Google TV 14 the next candidate is the setup wizard's RecoveryActivity, which crash-loops
165: # system_server (see examples/xiaomi-tv-a-pro-2026). So check where Home ended up, and put the
166: # stock launcher back if it is not ours.
```

And the diagnostic at lines 177-179:

```text
177:     if [ -n "$HOME_NOW" ]; then
178:       echo "On Google TV this usually means com.google.android.tungsten.setupwraith also claims Home: add it to" >&2
179:       echo "your debloat list (see README, Troubleshooting), apply the list, then run this script again." >&2
```

The script's own order is: install (`94`) → start gathin (`110`) → disable stock launcher (`124`) → set HOME (`125`) → verify `resolve-activity` (`167-182`). Its rollback re-enables the stock launcher and sets its Home (`142-144`).

### 2.3 `tools/disable.sh`: it only disables listed packages; it never sets HOME

The complete action is generated at lines 198-201:

```text
198: {
199:   [ -n "$PKGS" ] && printf '%s\n' "$PKGS" | sed 's/^/pm disable-user --user 0 /'
200:   echo "pm list packages -d"
201: } | "$PY" -I tools/tv.py --batch
```

So the exact package command is always:

```sh
pm disable-user --user 0 <package>
```

There is no `set-home-activity` anywhere in `disable.sh`. It cannot perform a HOME handover. On the contrary, its Home guard skips the current Home owner unless another launcher is present (lines 87-132), and its setupwraith guard skips setupwraith while it owns Wi-Fi (lines 60-80). That is why the examples' handover had to come from `build-and-install.sh` plus a deliberate setupwraith pass, not from applying the list alone.

### 2.4 Observed order in each example

**Skyworth** (lines 69-72, redacted SSID): `build-and-install.sh` disabled launcherx and handed Home over **first**; the Google setupwraith was then applied in a `FORCE_SETUPWRAITH=1` pass **after** the connected network was forgotten and re-joined. This is the **riskier order** the documentation warns against: launcherx was disabled while setupwraith could still claim HOME.

**Thomson** (lines 9-12): the first `build-and-install.sh` run **rolled back** because `RecoveryActivity` took Home. Then: saved Wi-Fi forgotten and re-joined → setupwraith disabled → `build-and-install.sh` run again → `mFocusedApp = com.gathin.tvhome/.MainActivity`. This is the **safer order**: setupwraith first, launcherx/HOME second.

That contrast is the strongest evidence in the two examples. Thomson is the one to follow; Skyworth is a successful run whose documented order conflicts with the safety note.

### 2.5 Recovery commands stated by the tooling

Documented undo:

```sh
TV_HOST=<tv ip> tools/restore.sh examples/skyworth-sw-22sa/debloat.txt
TV_HOST=<tv ip> tools/restore.sh examples/thomson-sppl-4k-sw6h/debloat.txt
```

`tools/restore.sh` lines 2-6 and 15:

```text
2: # Put the TV back the way it was before tools/disable.sh, using the state recorded at that time:
3: # packages that were already disabled stay disabled, Home goes back to the component that owned it,
4: # and the animation scales go back to their recorded values. Pass the same list you ran disable with.
5: #
6: # Usage: TV_HOST=192.168.1.50 tools/restore.sh examples/xiaomi-mi-tv-4a/debloat.txt [stock.launcher.package]
```

```text
15: STOCK="${2:-com.google.android.tvlauncher}"
```

The actual call is line 23:

```text
23: "$PY" -I tools/recovery.py --commands "$LIST" "$STOCK" | "$PY" -I tools/tv.py --batch
```

For these Google TV examples, the optional stock-launcher argument should be supplied explicitly because the default is `com.google.android.tvlauncher`, not launcherx:

```sh
TV_HOST=<tv ip> tools/restore.sh examples/skyworth-sw-22sa/debloat.txt com.google.android.apps.tv.launcherx
TV_HOST=<tv ip> tools/restore.sh examples/thomson-sppl-4k-sw6h/debloat.txt com.google.android.apps.tv.launcherx
```

With a valid record, `recovery.py` re-enables only packages recorded as `enabled` and leaves `disabled`/`absent` alone (`tools/recovery.py:248-253`), enables the fallback stock launcher (`257-259`), restores the recorded HOME component (`261-263`) or resolves the stock launcher (`268-270`), and restores the recorded animation scales (`271-278`).

Without any record, `recovery.py` warns and falls back to enabling **every** package in the list, plus the stock launcher, and resets Home and scales:

```text
229:     if not path.exists():
230:         sys.stderr.write(
231:             f"no recovery record for this TV and list ({path}).\n"
232:             "Enabling every listed package and resetting Home and the animation scales to their\n"
233:             "defaults. Packages that were already disabled before cleanup will be enabled too:\n"
234:             "check the list before running this.\n")
235:         for name in packages:
236:             commands.append(f"pm enable {name}")
237:         if stock:
238:             commands.append(f"pm enable {stock}")
...
242:         commands.extend(f"settings put global {key} 1.0" for key in SETTINGS)
```

That fallback is exactly the "blindly enable everything" behavior to avoid.

Other exact recovery commands:

`build-and-install.sh` rollback (lines 142-144):

```text
142:   "$PY" -I ../tools/tv.py "pm enable --user 0 $STOCK_LAUNCHER" >/dev/null 2>&1 || true
143:   # set-home-activity needs pkg/activity on Android 9, so resolve the component on the TV first.
144:   "$PY" -I ../tools/tv.py "cmd package set-home-activity --user 0 \$(cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME $STOCK_LAUNCHER | tail -n 1)" >/dev/null 2>&1 || true
```

The rollback file written when that is not enough (lines 151-154):

```text
151:     echo "# cleanyourtv: the launcher handover on $TV_HOST did not finish. From the repo root:"
152:     echo "TV_HOST=$TV_HOST tools/tv.py 'pm enable --user 0 $STOCK_LAUNCHER'"
153:     echo "TV_HOST=$TV_HOST tools/tv.py 'cmd package set-home-activity --user 0 \$(cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME $STOCK_LAUNCHER | tail -n 1)'"
154:     echo "# then check: TV_HOST=$TV_HOST tools/tv.py '$HOME_QUERY'"
```

`docs/TROUBLESHOOTING.md:408-409`, if already in the RecoveryActivity crash loop:

```text
408:   already in the loop:
409:   `tools/tv.py 'pm enable --user 0 com.google.android.apps.tv.launcherx'`.
```

---

## 3. setupwraith / Wi-Fi warning and RecoveryActivity behavior

### 3.1 RecoveryActivity takeover

`docs/TROUBLESHOOTING.md:254-270`:

```text
254: - **The new launcher still doesn't own Home** after the stock one is disabled, seen on Google TV
255:   (Xiaomi MiTV-MOOR2). Another system app answers HOME: `com.google.android.tungsten.setupwraith`,
256:   with `.MainActivity` at intent-filter priority 4 and `.RecoveryActivity` at priority 1. You
257:   cannot outrank it, and the obvious workarounds don't help: Android ignores `android:priority` on
258:   HOME filters for apps that aren't on the system image, `cmd package set-home-activity` prints
259:   `Success` without changing anything (not even after a reboot), and `pm disable-user` on one of
260:   setupwraith's components is refused with a SecurityException. Disabling the whole
261:   `com.google.android.tungsten.setupwraith` package is what frees the slot. It is the first-run
262:   setup wizard, so everyday use is unaffected, but re-enable it before a factory reset - list it in
263:   your `debloat.txt` and `tools/restore.sh` does that for you. Measured again on a Google TV
264:   Streamer (`kirkwood`, `UTTK.260317.003`): a launcher built with `android:priority="3"` on its HOME
265:   filter (`aapt2 dump xmltree` finds it in the installed APK) still has no `mPriority` line in
266:   `dumpsys package`, and `cmd role get-role-holders android.app.role.HOME` names the new launcher
267:   while the HOME key lands on `setupwraith/.RecoveryActivity` anyway. `cmd package resolve-activity`
268:   and `query-activities` answer with the resolver table's winner, which is not necessarily the
269:   activity that takes focus: `dumpsys activity activities | grep mFocusedApp` is the ground truth,
270:   and it is what to check before saying the takeover worked.
```

Both examples say the same thing:

- Skyworth line 2: `setupwraith RecoveryActivity also claims it`.
- Skyworth line 74: `its RecoveryActivity otherwise steals Home and crash-loops system_server`.
- Thomson lines 9-10: `setupwraith's RecoveryActivity also claims HOME, and the first build-and-install.sh run rolled back because RecoveryActivity took Home`.
- Thomson line 71: `RecoveryActivity otherwise steals Home`.

Our own current TV has exactly the same four HOME candidates and priorities (`gate6-01-current-readonly.txt:1-17`):

```text
1: HOME_RESOLVE
2: priority=2 preferredOrder=0 match=0x108000 specificIndex=-1 isDefault=true
3: com.google.android.apps.tv.launcherx/.home.HomeActivity
4: HOME_QUERY
5: 4 activities found:
6:   Activity #0:
7:     priority=2 preferredOrder=0 match=0x108000 specificIndex=-1 isDefault=true
8:     com.google.android.apps.tv.launcherx/.home.HomeActivity
9:   Activity #1:
10:     priority=1 preferredOrder=0 match=0x108000 specificIndex=-1 isDefault=true
11:     com.google.android.tungsten.setupwraith/.RecoveryActivity
12:   Activity #2:
13:     priority=0 preferredOrder=0 match=0x108000 specificIndex=-1 isDefault=true
14:     com.gathin.tvhome/.MainActivity
15:   Activity #3:
16:     priority=-1000 preferredOrder=0 match=0x108000 specificIndex=-1 isDefault=true
17:     com.android.tv.settings/.system.FallbackHome
```

And the current preferred activity already names gathin even though HOME still resolves to launcherx (`gate6-02-preferred-home.txt:31-45`):

```text
31: Preferred Activities User 0:
32:   Non-Data Actions:
33:       android.intent.action.MAIN:
34:         4743fac com.gathin.tvhome/.MainActivity
35:          mMatch=0x100000 mAlways=true
36:           Selected from:
37:             com.google.android.apps.tv.launcherx/.home.HomeActivity
38:             com.google.android.tungsten.setupwraith/.RecoveryActivity
39:             com.gathin.tvhome/.MainActivity
40:             com.android.tv.settings/.system.FallbackHome
```

This is direct evidence that "preferred" is not the handover. Launcherx still wins at priority 2; the stock launcher must be disabled, and setupwraith must not be free to take the slot.

### 3.2 Saved-Wi-Fi ownership, forget/rejoin, and FORCE_SETUPWRAITH

`docs/TROUBLESHOOTING.md:271-281`:

```text
271: - **The TV drops off Wi-Fi for good the moment setupwraith is disabled**, seen on Google TV 14 (Sony
272:   BRAVIA 9 II, Philips R8G, Skyworth SWTV-24NA-4K NF, Xiaomi TV Box S 3rd gen MiTV-AFMU0) and on a TCL
273:   G07 on Google TV 11 (build AR17; on AR20 the network belonged to `android.uid.system`). A Wi-Fi
274:   network saved during the first-run wizard belongs to setupwraith, and Android deletes an app's saved
275:   networks when the app is disabled. The TV is fine but offline, so ADB and the phone remote stop
276:   working, and a restart doesn't bring the network back. Check before disabling it: `tools/tv.py "dumpsys wifi" | grep -o 'cname=[^ ]*'`.
277:   If it names setupwraith, forget the network and join it again in Settings > Network & Internet (it
278:   then belongs to `android.uid.system`), or use Ethernet. `tools/disable.sh` skips setupwraith while it
279:   owns the network (`FORCE_SETUPWRAITH=1` overrides). Already offline? Rejoin from the TV with its own
280:   remote or a USB keyboard, then turn Wireless debugging back on if it was in use. Reconnecting is not
281:   enough; forget the network first (Xiaomi MiTV-MOSR4, where this also switched USB debugging off).
```

`tools/disable.sh:60-80` implements that guard:

```text
60: # A Wi-Fi network saved during the first-run wizard belongs to setupwraith, and Android deletes it the
61: # moment setupwraith is disabled: the TV drops off Wi-Fi, and ADB and the phone remote go with it.
62: # Skip it until the network has been forgotten and re-joined in Settings (it then belongs to
63: # android.uid.system). FORCE_SETUPWRAITH=1 disables it anyway, e.g. on Ethernet.
64: SETUP=com.google.android.tungsten.setupwraith
65: if printf '%s\n' "$PKGS" | grep -x "$SETUP" >/dev/null && [ -z "${FORCE_SETUPWRAITH:-}" ]; then
66:   # Be safe: if we cannot read the owners (tv.py failed, timed out, or showed no network at all),
67:   # do not disable setupwraith, so the TV cannot lose the network it is on.
68:   WIFI="$("$PY" -I tools/tv.py "dumpsys wifi")" || WIFI=""
69:   OWNERS="$(printf '%s\n' "$WIFI" | grep -o 'cname=[^ ]*' || true)"
70:   if [ -z "$OWNERS" ]; then
71:     echo "Skipping $SETUP: could not check which app owns the saved Wi-Fi networks (dumpsys wifi failed" >&2
72:     echo "or showed none). Try again, or set FORCE_SETUPWRAITH=1 if the TV uses Ethernet." >&2
73:     PKGS="$(printf '%s\n' "$PKGS" | grep -vx "$SETUP" || true)"
74:   # no grep -q here: with pipefail its early exit would SIGPIPE the grep before it and fail open
75:   elif printf '%s\n' "$OWNERS" | grep setupwraith >/dev/null; then
76:     echo "Skipping $SETUP: the saved Wi-Fi network belongs to it, and disabling it would delete that" >&2
77:     echo "network and take the TV off Wi-Fi. On the TV, forget the network and join it again in" >&2
78:     echo "Settings > Network & Internet, then run this again (or set FORCE_SETUPWRAITH=1 on Ethernet)." >&2
79:     PKGS="$(printf '%s\n' "$PKGS" | grep -vx "$SETUP" || true)"
80:   fi
81: fi
```

The exact preflight command is:

```sh
tools/tv.py "dumpsys wifi" | grep -o 'cname=[^ ]*'
```

Interpretation:

- `cname=<...>setupwraith` → do **not** disable setupwraith yet. Forget the saved network and rejoin in Settings so it belongs to `android.uid.system`, or use Ethernet.
- No `cname=` at all / command failed → `disable.sh` skips setupwraith (lines 70-73); do not force blindly.
- `FORCE_SETUPWRAITH=1` bypasses the guard. It is documented for Ethernet. On Wi-Fi it can take the TV off Wi-Fi and ADB with it.

Skyworth lines 69-72 and Thomson lines 10-11 confirm the examples did this: the network was forgotten and re-joined before setupwraith was disabled, and the examples note the post-rejoin owner was `android.uid.system`.

### 3.3 Is a reboot on RecoveryActivity dangerous?

`docs/TROUBLESHOOTING.md:282-284`:

```text
282: - **A reboot on setupwraith's recovery screen factory-reset the TV** (Xiaomi MiTV-MOSR4). Disable
283:   setupwraith before launcherx. If `mFocusedApp` shows `.RecoveryActivity`, re-enable launcherx
284:   first and do not reboot. [Notes](devices/xiaomi-mitv-mosr4.md).
```

Answer: **Yes, treat it as dangerous.** The repo documents a factory reset after rebooting while focused on setupwraith's recovery screen on Xiaomi MiTV-MOSR4. The safe action is: `pm enable --user 0 com.google.android.apps.tv.launcherx`, set Home back to launcherx, verify `mFocusedApp`, and do not reboot.

Scope caveat: this factory-reset report is for a Xiaomi Google TV, not an SW6H. The SW6H examples document the RecoveryActivity **takeover and crash loop**, not a factory reset. So on our TV the reboot danger is **analogous, not directly proven**. The documented crash loop alone (`TROUBLESHOOTING.md:396-409`) is enough reason not to reboot while RecoveryActivity owns the screen.

`docs/TROUBLESHOOTING.md:396-409`:

```text
396: - **The TV drops off Wi-Fi every minute right after the install**, seen on Google TV 14 (Xiaomi
397:   MiTV-MZTU0): the same setupwraith `.RecoveryActivity` took Home and system_server crash-looped
398:   on it. The install script now starts the new launcher before disabling the stock one, sets the
399:   home preference last (Android drops it whenever the set of HOME apps changes), then checks where
400:   Home resolves and re-enables the stock launcher if it is not the new one. Disable setupwraith as
401:   above. To confirm it is this bug: `logcat -b crash` shows `FATAL EXCEPTION IN SYSTEM PROCESS:
402:   android.display`, and the main log shows `setupwraith/.RecoveryActivity` being started every
403:   200 ms or so. ...
407:   47 s, each cycle taking setupwraith and SystemUI down with `DeadSystemException` too. If you're
408:   already in the loop:
409:   `tools/tv.py 'pm enable --user 0 com.google.android.apps.tv.launcherx'`.
```

---

## 4. Firmware difference: examples vs our TV

| Item | The two examples | Our TV (baseline evidence) |
|---|---|---|
| Device | `SW6H`, MediaTek, Skyworth-built | Same `SW6H` device string, `SW6H_TG_NF` product |
| Model | Skyworth SW-22SA; Thomson `SPPL 4K GSmartTV FF` | `SW-22AE NF` |
| Android | Android TV 14 / API 34 | Android 11 / API 30 |
| Build | `UTT1.250517.001` | `RTT2.220103.001` |
| Evidence | Skyworth `debloat.txt:1`; Thomson `debloat.txt:1-3` | `baseline.txt:5-10` |
| Stock Home | `com.google.android.apps.tv.launcherx` | `com.google.android.apps.tv.launcherx` |
| HOME claimants | launcherx priority 2; setupwraith RecoveryActivity priority 1; gathin priority 0; FallbackHome -1000 | Same four, same priorities (`gate6-01-current-readonly.txt:1-17`) |

Baseline quote (`baseline.txt:5-10`):

```text
5: $ getprop ro.build.fingerprint
6: SW/SW6H_TG_NF/SW6H:11/RTT2.220103.001/20250208:user/release-keys
7: $ getprop ro.product.model
8: SW-22AE NF
9: $ getprop ro.build.version.sdk
10: 30
```

### Directly applicable to our TV

- The **device family and platform**: SW6H, Skyworth/MediaTek. The examples' board identification applies.
- The **HOME-candidate set and priority order**, because our own `gate6-01` shows the same launcherx priority 2 and setupwraith RecoveryActivity priority 1.
- The **general handover mechanics**: install/start gathin, disable setupwraith, disable launcherx, set gathin Home, verify with `resolve-activity` and `mFocusedApp`.
- The **setupwraith Wi-Fi ownership hazard**, the `dumpsys wifi | grep -o 'cname=[^ ]*'` preflight, and the `FORCE_SETUPWRAITH=1` semantics. The code path is generic and not API-34-specific.
- The **disable-never-uninstall** safety model and `pm disable-user --user 0` commands.
- The **RecoveryActivity danger**: the exact same candidate exists on our TV, so the warning is directly relevant even if the factory-reset outcome was only reported on Xiaomi.

### Only analogous, not proof for our TV

- **Android 14 behavior.** The examples are API 34. Our TV is API 30. Any statement tied to "Google TV 14", launcher priorities, role behavior, package state output, or a specific build's SetupWizard is not guaranteed identical on Android 11.
- **The exact debloat lists.** Different model (`SW-22AE NF` vs SW-22SA / SPPL 4K) and different build can have different preloads. The full package lists are not directly copyable. `com.smartdevice.setupwraith`, `com.smartdevice.aftersale`, `com.smartdevice.dailymanage`, and the Skyworth content stack must be verified on our TV before disabling.
- **The crash-loop severity.** The examples document RecoveryActivity taking Home and crash-looping `system_server` on Google TV 14. Our Android 11 TV has the same claimant, but the exact crash-loop/factory-reset behavior is not proven for this build.
- **The Skyworth example's order.** Its order (launcherx first, setupwraith second) is not safe to copy; Thomson's order (setupwraith first) matches the documentation.
- **Remote/Settings key and launcher config.** Thomson `config.json` (`settings_key_keycodes: [83]`) is specific to that remote and firmware. It is not a handover requirement.
- **Wi-Fi behavior.** The Wi-Fi-owner hazard is generic, but the actual current owner on our TV has not been captured in this baseline. It must be read on the TV before any setupwraith change.

---

## 5. "Original state default (0)" vs launcherx's current `enabled=1`

### 5.1 The `default (0)` statement is not in the two example files

The two SW6H examples do **not** contain the phrase "enablement state default (0)" and do not say the handover packages were originally `default (0)`. Their recovery instruction is only the generic `tools/restore.sh` undo line.

The exact statement the task refers to is in a different device note, `docs/devices/tcl-75c63b.md:81-86`:

```text
81: Restoration was also exercised: both packages originally had enablement state
82: `default` (0), so `pm default-state --user 0 PACKAGE` restored their exact
83: package states; setting HOME to launcherx and explicitly starting it returned
84: `Status: ok`. The custom launcher was then made HOME again. Nothing was
85: uninstalled or cleared. Record your own original states rather than assuming
86: these defaults apply to another TV.
```

That is an Android 11 / SDK 30 TCL note, and it explicitly says not to assume those defaults apply to another TV. So it is **analogous evidence**, not evidence about the SW6H examples.

### 5.2 What our TV actually shows now

`gate5-43-package-state.txt:1-13`:

```text
1: Preferred Activities User 0:
2:     versionCode=7 minSdk=26 targetSdk=34
3:     versionName=2.6
...
6:     User 0: ceDataInode=8714 installed=true hidden=false suspended=false distractionFlags=0 stopped=false notLaunched=false enabled=0 instant=false virtual=false
7: LAUNCHERX
8:     User 0: ceDataInode=560873 installed=true hidden=false suspended=false distractionFlags=0 stopped=false notLaunched=false enabled=1 instant=false virtual=false
9: TUNGSTEN
10:     User 0: ceDataInode=560906 installed=true hidden=false suspended=false distractionFlags=0 stopped=false notLaunched=false enabled=0 instant=false virtual=false
11: Failed to write while dumping service package: Broken pipe
12: SMARTDEVICE
13:     User 0: ceDataInode=561173 installed=true hidden=false suspended=false distractionFlags=0 stopped=false notLaunched=false enabled=0 instant=false virtual=false
```

`gate6-01-current-readonly.txt` confirms the same user-0 states:

- line 64: launcherx `enabled=1`
- line 75: `com.google.android.tungsten.setupwraith` `enabled=0`
- line 87: `com.gathin.tvhome` `enabled=0`
- `gate5-43` line 13: vendor `com.smartdevice.setupwraith` `enabled=0`

Interpretation on Android's package-state scale:

- `0` = `COMPONENT_ENABLED_STATE_DEFAULT` (default/enabled unless the package's manifest or another rule says otherwise)
- `1` = `COMPONENT_ENABLED_STATE_ENABLED` (explicitly enabled)
- `2`/`3` = disabled variants; `pm disable-user --user 0` produces the user-disabled state

Therefore:

- **launcherx currently is NOT `default (0)`.** It is explicitly `enabled=1`.
- **setupwraith currently IS `default (0)`.**
- **gathin currently IS `default (0)`.**

`pm list packages -d` only says which packages are disabled. It does **not** distinguish `default (0)` from explicitly `enabled (1)`. That distinction requires `dumpsys package <name>` and the `User 0: ... enabled=` field.

### 5.3 Why recovery must restore exact original states, not blindly enable everything

`tools/recovery.py:248-253` only has three recorded states (`absent`, `disabled`, `enabled`; validation at lines 90-96). It replays:

```text
248:     re_enable = [name for name, state in states.items() if state == "enabled"]
249:     for name in re_enable:
250:         commands.append(f"pm enable {name}")
251:     untouched = [(name, state) for name, state in states.items() if state != "enabled"]
252:     for name, state in untouched:
253:         sys.stderr.write(f"  leaving {name} alone ({state} when the record was taken)\n")
```

Consequences for our TV:

1. **Launcherx** is recorded as `enabled` (because `enabled=1` is not "disabled"). `restore.sh` will run `pm enable com.google.android.apps.tv.launcherx`, which restores state `1`. That matches our current original state.
2. **setupwraith** is also recorded as `enabled` (because `enabled=0` is not "disabled"). `restore.sh` will run `pm enable`, which sets state `1`, **not** the original `0`. That is not exact-state recovery. The exact command for its original state is `pm default-state --user 0 com.google.android.tungsten.setupwraith`, as the TCL note demonstrates.
3. `pm enable` also changes `default (0)` to explicit `enabled (1)` for any other package that started at 0. That is a silent state drift even though the package remains usable.
4. Blindly enabling every listed package (the no-record fallback, `recovery.py:229-244`) is worse: it turns on factory-disabled packages (`com.smartdevice.myapp` on Skyworth, `com.netflix.ninja` on Thomson) and packages the owner intentionally disabled.

So the correct recovery target is, per package: `default-state` (0), `enable` (1), `disable-user` (disabled), or leave absent. The current `recovery.py` record schema cannot preserve the 0-vs-1 distinction; for this proposal, capture `dumpsys package` state before changes and use the matching `pm` command on recovery. Do not use `pm enable` as a universal undo.

---

## 6. Safe minimum command block for the final proposal

Assumptions for this block:

- The TV is our `SW-22AE NF`, Android 11 / API 30, `RTT2.220103.001`.
- `com.gathin.tvhome/.MainActivity` is installed and startable.
- Current original states are the ones in `gate6-01`: launcherx `enabled=1`, Google setupwraith `enabled=0`, gathin `enabled=0`.
- `TV_HOST` is exported for `tools/tv.py`.
- **No reboot while RecoveryActivity is focused.**

### 6.1 Preflight (read-only; do not skip)

```sh
export TV_HOST=<tv ip>

# Wi-Fi ownership: if this names setupwraith, stop and forget/rejoin Wi-Fi first.
tools/tv.py "dumpsys wifi" | grep -o 'cname=[^ ]*'

# Capture exact package states (0 = default, 1 = explicitly enabled).
tools/tv.py 'dumpsys package com.google.android.apps.tv.launcherx | grep "User 0:"'
tools/tv.py 'dumpsys package com.google.android.tungsten.setupwraith | grep "User 0:"'
tools/tv.py 'dumpsys package com.gathin.tvhome | grep "User 0:"'
```

If the Wi-Fi check names setupwraith, perform the documented forget + re-join in Settings > Network & Internet and re-run the check. Do not use `FORCE_SETUPWRAITH=1` on Wi-Fi. `FORCE_SETUPWRAITH=1` is only for the Ethernet case described by `disable.sh:63`/`TROUBLESHOOTING.md:278-279`.

### 6.2 Handover, safer order

```sh
# 1. Prove gathin actually starts before touching Home.
tools/tv.py 'am start -W -a android.intent.action.MAIN -c android.intent.category.HOME -n com.gathin.tvhome/.MainActivity'

# 2. Disable the Google setup wizard FIRST (removes RecoveryActivity as a HOME claimant).
tools/tv.py 'pm disable-user --user 0 com.google.android.tungsten.setupwraith'

# 3. Disable the stock launcher only after step 2.
tools/tv.py 'pm disable-user --user 0 com.google.android.apps.tv.launcherx'

# 4. Set HOME to gathin LAST; Android drops the preference when the HOME app set changes.
tools/tv.py 'cmd package set-home-activity --user 0 com.gathin.tvhome/.MainActivity'

# 5. Resolve HOME and check the real focused activity.
tools/tv.py 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'
tools/tv.py 'dumpsys activity activities | grep mFocusedApp'
```

`build-and-install.sh` is not required for the handover if gathin is already installed and confirmed. If it is used instead, **disable setupwraith first** (step 2), then let `build-and-install.sh` perform its install/start → disable launcherx → set HOME sequence. Do not run step 3 and then a second `build-and-install.sh` that disables launcherx again; idempotent, but unnecessary.

### 6.3 Recovery, exact states for this TV

```sh
# If Home landed on setupwraith or the system is looping: enable launcherx first, do NOT reboot.
tools/tv.py 'pm enable --user 0 com.google.android.apps.tv.launcherx'

# Put HOME back to the current original owner (launcherx HomeActivity).
tools/tv.py 'cmd package set-home-activity --user 0 com.google.android.apps.tv.launcherx/.home.HomeActivity'

# Restore setupwraith's original default(0), not explicit enabled(1).
tools/tv.py 'pm default-state --user 0 com.google.android.tungsten.setupwraith'

# Verify.
tools/tv.py 'cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME'
tools/tv.py 'dumpsys activity activities | grep mFocusedApp'
```

Why this order in recovery: re-enabling launcherx first and setting it Home before re-enabling setupwraith avoids a window where RecoveryActivity is the available HOME claimant. The forward order is setupwraith off → launcherx off → set Home; the recovery order is launcherx on → set Home → setupwraith on.

Alternative document-level undo, with an explicit stock launcher and a valid record:

```sh
TV_HOST=<tv ip> tools/restore.sh examples/skyworth-sw-22sa/debloat.txt com.google.android.apps.tv.launcherx
```

But note the state limitation from section 5: with a record, `recovery.py` uses `pm enable` for both launcherx and setupwraith. That is exact for launcherx (`1`) but not for setupwraith (`0`). Finish with the `pm default-state` line above. Without a record, do **not** run `restore.sh`: it enables every listed package (`recovery.py:229-244`).

### 6.4 Disputed order, and the safer order

The disputed point is whether launcherx may be disabled before setupwraith:

- `build-and-install.sh:124-125` disables the stock launcher and then sets Home in the same batch. The script's own comments acknowledge the risk (`162-166`), and `TROUBLESHOOTING.md:282-283` says: `Disable setupwraith before launcherx.`
- The Skyworth example followed the script order and then dealt with setupwraith in a later FORCE pass (`debloat.txt:69-72`). It worked there, but it is not the documented-safe order.
- The Thomson example followed the safer order: setupwraith was disabled first, then `build-and-install.sh` handed Home over (`debloat.txt:9-12`).

**Safer order:** gathin start proof → setupwraith disable → launcherx disable → set HOME → resolve/`mFocusedApp`. This is the order in 6.2. If Home must be set before disabling launcherx, repeat `set-home-activity` after the disable; the last set wins and must be verified.

Also disputed/unsafe: rebooting to "make Home stick". Do not reboot while `mFocusedApp` shows `com.google.android.tungsten.setupwraith/.RecoveryActivity` (`TROUBLESHOOTING.md:282-284`). Re-enable launcherx and set its Home first.

---

## Do not copy blindly

- **Do not copy either full debloat list to our TV.** The examples are Android TV 14 / API 34 / `UTT1.250517.001`; ours is Android 11 / API 30 / `RTT2.220103.001`. Same SW6H board, different build and model (`SW-22AE NF`). Verify every package with `dumpsys package` first.
- **Do not treat `com.smartdevice.setupwraith` as the Google setupwraith.** The handover package is `com.google.android.tungsten.setupwraith`. The vendor package is debloat-only and appears at Skyworth line 39 and Thomson line 57.
- **Do not run `tools/disable.sh` on the full examples list and expect a handover.** It never calls `set-home-activity` (`disable.sh:198-201`) and its Home guard skips the current Home owner (`87-132`). On our TV HOME still resolves to launcherx (`gate6-01:1-3`), so the list alone cannot hand over Home.
- **Do not disable launcherx before setupwraith.** Follow Thomson (`debloat.txt:9-12`), not the Skyworth order (`69-72`), and follow `TROUBLESHOOTING.md:282-283`.
- **Do not disable setupwraith before checking Wi-Fi ownership.** Run `tools/tv.py "dumpsys wifi" | grep -o 'cname=[^ ]*'`. If it names setupwraith, forget and re-join Wi-Fi first, or use Ethernet. `FORCE_SETUPWRAITH=1` bypasses the guard and is documented for Ethernet, not Wi-Fi.
- **Do not reboot while `.RecoveryActivity` is focused.** Enable launcherx, set its Home, verify `mFocusedApp`. A reboot on that screen factory-reset a Xiaomi MiTV-MOSR4 (`TROUBLESHOOTING.md:282-284`); the SW6H crash-loop evidence is at `396-409`.
- **Do not assume `cmd package set-home-activity` succeeding means the handover worked.** `TROUBLESHOOTING.md:258-260` says it can print `Success` and change nothing; `269-270` says `mFocusedApp` is the ground truth. Our `gate6-02` shows gathin as preferred while `gate6-01` still resolves to launcherx.
- **Do not run `tools/restore.sh` without its record.** It falls back to enabling every package in the list, including factory-disabled ones (`recovery.py:229-244`), which is explicitly wrong.
- **Do not use `pm enable` as the universal undo.** Our launcherx is `enabled=1`, but setupwraith and gathin are `enabled=0`. `pm enable` turns a `default (0)` package into `enabled (1)`. Use `pm default-state --user 0` for packages that started at 0, `pm enable` for packages that started at 1, and leave absent/disabled packages alone.
- **Do not uninstall or clear data.** Every documented path here is `pm disable-user --user 0` and its matching enable/default-state.
- **Do not copy Thomson's `config.json` blindly.** `settings_key_keycodes: [83]` is specific to its remote; it is launcher config, not HOME handover.
- **Do not add `com.smartdevice.myapp` or `com.netflix.ninja`.** Both are documented as factory-disabled and intentionally not listed (Skyworth `debloat.txt:9-10`; Thomson `debloat.txt:23`).
