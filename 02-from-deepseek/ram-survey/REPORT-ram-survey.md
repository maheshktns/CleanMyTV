# Report — RAM survey (read only)

Date: 2026-12-03
TV: Skyworth SW-22AE NF, Android 11 (SDK 30). Measurement only: nothing was disabled, stopped or installed.

## 1. Idle snapshot (CleanYourTV Home, 2 min untouched)

From `r1-dumpsys-meminfo.txt`:

    Total RAM: 1,807,464K (status normal)
     Free RAM:   748,222K (  227,742K cached pss +   459,976K cached kernel +    60,504K free)
     Used RAM: 1,216,402K (  886,346K used pss +   330,056K kernel)
     Lost RAM:    40,727K
         ZRAM:    45,872K physical used for   248,868K in swap (  511,996K total swap)

15 largest processes by RSS (KB), `r1-ps-top.txt`:

     225,868  com.google.android.youtube.tv
     189,840  com.gathin.tvhome
     182,632  com.google.android.apps.tv.launcherx
     172,772  com.google.android.gms
     155,296  system_server
     124,884  com.google.android.youtube.tv.recommendations
     120,984  com.android.tv.settings
     108,988  com.google.android.gms.unstable
      83,416  com.smartdevice.dailyshortcut
      80,480  com.google.android.katniss:interactor
      76,180  com.smartdevice.livetv
      69,588  com.google.android.apps.tv.launcherx:coreservices
      64,004  com.android.systemui
      57,720  com.android.bluetooth
      56,980  com.google.android.inputmethod.latin

## 2. After the Memory tile (short press, 1 min untouched)

From `r2-dumpsys-meminfo.txt`:

    Total RAM: 1,807,464K (status normal)
     Free RAM:   681,751K (   37,155K cached pss +   571,144K cached kernel +    73,452K free)
     Used RAM: 1,256,409K (  942,549K used pss +   313,860K kernel)
     Lost RAM:    50,143K
         ZRAM:    41,316K physical used for   228,396K in swap (  511,996K total swap)

Note (measurement only, no conclusion drawn): Free RAM went from 748,222K to 681,751K and Used RAM from
1,216,402K to 1,256,409K after the Memory-tile press. `com.gathin.tvhome` moved from 189,840K to 195,536K and
`com.google.android.youtube.tv` dropped out of the top 12 (was 225,868K in step 1).

## 3. Installed / enabled

- Third-party apps enabled: 11 (`r3-user-apps-enabled.txt`).
- System apps enabled: 104 (`r3-system-apps-enabled.txt`).
- Disabled packages: 27 (`r3-disabled.txt`).
- Props (`r3-props.txt`): `ro.config.low_ram` empty; model `SW-22AE NF`; Android `11`;
  `dalvik.vm.heapgrowthlimit` `192m`; `cat /proc/swaps` → `Permission denied` (recorded, carried on).
- Accessibility: `com.gathin.tvhome/com.gathin.tvhome.HomeKeyService`; notification listeners: none.
- Device-idle whitelist: `r3-battery-whitelist.txt`.

## 4. Owner's list

Daily: Wholphin (Jellyfin only rarely), YouTube, JioHotstar, Prime Video, Apple TV, Screensaver.
Occasionally: SonyLIV, Zee (Z5), Lionsgate, Tata Play, HDMI inputs, Google Assistant voice search, Play Store,
Google TV home via the new tile, Casting/Chromecast (wants to use it, but has not been able to so far).

Follow-ups from the owner: ProtonVPN is used occasionally; VLC is used rarely; the stock Live TV app is
**never** used. Full text in `r4-owner-uses.txt`.

## Notes

- No change was suggested or made; this is a measurement for the next handoff.
- `dumpsys activity lru` and the service tally are in `r1-lru.txt` and `r1-services.txt`.
- No IP addresses are included here.
