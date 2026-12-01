# REPORT — Style E (Manrope, big clock, weather, Apple TV rows)

Date: 2026-12-01
Implementer: opencode (agent). Owner: Mahesh. Reviewer: Copilot.

## Result of each step

- **Step 1 — PASS (preflight/backups).** Probe OK (Skyworth SW-22AE NF, Android 11/SDK 30). Installed APK sha
  `e47723f8…` matched; rollback APK `CleanYourTV-candidate/app-release-memory-home.apk` same sha. A11y list had
  `com.gathin.tvhome/com.gathin.tvhome.HomeKeyService`, `accessibility_enabled=1`, `GET_USAGE_STATS: allow`.
  No `config.json` existed yet and `files/wallpapers/` did not exist (noted, allowed).
- **Step 2 — PASS (patch + build).** First attempt (old CRLF patch) was a correct STOP; the reviewer reissued an
  LF patch. New sha `f29cc5519a539b01defcb6e272a937ada16325b3b3f24d3890ada4a68253a235` matched;
  `git apply --check` exit 0; patch applied.
  - Build environment: the Mac had no Java and the temp Android SDK was an empty stub. With owner approval I
    installed Temurin JDK 17.0.21.1 and Android SDK platform 34 + build-tools 34.0.0 (licenses accepted) into the
    temp toolchain.
  - `./gradlew --no-daemon testReleaseUnitTest assembleRelease` → 216 tests, 0 failures; `BUILD SUCCESSFUL`,
    exit 0.
- **Step 3 — PASS (config + wallpapers).** Merged config written before install, confirmed on the TV:
  `home_style=e`, `show_weather=true`, lat 18.67 / lon 73.71, place "Pimpri-Chinchwad", units c, `wallpaper=true`,
  `wallpaper_rotation_minutes=20`, `wallpaper_order=shuffle` (valid per `themes/README.md`), `wallpaper_captions=false`,
  `wallpaper_dim=10`.
  - The four requested theme sets (ambient-glass, nature-calm, aerial, stockholm) do **not exist** in this repo.
  - Owner approved the substitute: 14 `themes/scenes/wallpapers` pushed as `scenes-*.jpg`, plus 30 picsum extras
    downloaded to `CleanYourTV-baselines/wp-extra` (Mac only, not committed) and pushed as `picsum-*.jpg`.
    Result: 30 `OK`, **0 PUSH FAIL**. TV wallpapers folder 13 MB.
- **Step 4 — PASS (install + helper).** Re-run after the wallpaper step. `pm install -r` → `Success`.
  Installed sha `150857b5…` equals the build. `GET_USAGE_STATS: allow`. `Bound services` contains
  `label=Home button`; `Crashed services:{}`. Log shows `redirect-only stock=com.google.android.apps.tv.launcherx`.
- **Step 5 — PASS (visuals) / memory noted.** See screenshots `s5-01`…`s5-06`. Weather shown; landed, scrolled and
  system rows match the handoff. Memory detail below.
- **Step 6 — PASS (owner remote tests).** Owner answers below. Post-wake a11y still bound; Home still Style E.

## APK sha and size, before and after

| | sha256 | size |
|---|---|---|
| before (installed / rollback) | `e47723f8414a368916134ac3888c4cea8e984fb0ff1641af9b2e8326abcadea5` | 386,335 B |
| after (Style E) | `150857b57f47f09e084a9f5e21195fd9454e9fe03068ff8ecd564369932d7edd` | 412,820 B |

Under the 589,824-byte limit.

## Memory before and after

`TOTAL PSS` (kB):

| sample | TOTAL PSS | Graphics | delta vs s1-05 |
|---|---|---|---|
| before (s1-05) | 42,847 | 12,228 | — |
| after, active during screenshots (s5-08) | 100,584 | 34,408 | +57,737 kB (~56.4 MiB) |
| after, idle 2 min untouched on Home (s6-mem-idle) | 67,600 | 28,140 | +24,753 kB (~24.2 MiB) |

The handoff expected no more than about 30 MB above before. The active-screenshot sample was above that; once Home
is left untouched for 2 minutes it settles to about +24 MB, within the expected range. **Accepted by owner;
reviewer will optimise later.**

## Weather

Shown. Landing page: `28°`, `Overcast · Pimpri-Chinchwad`, `H 28° L 17°`. Scrolled page: small weather + clock
top-right. No `TvHome.Weather` error lines.

## Owner's answers to the six tests

1. Press Home from YouTube, then Hotstar, new Home appears? — **Yes**
2. Left/Right dock, Down to apps, Up to dock, any stuck focus? — **No stuck; works smoothly**
3. Bottom-row tiles (Inputs, Memory, Bluetooth, Settings; hold OK on Settings) — **Works**
4. Back from apps rows returns to landing page? — **Yes, comes back to landing page**
5. Home slower than before? — **Not at all**
6. Remote sleep + wake: Home comes back in Style E? — **Yes**

## Anything unexpected (quoted exactly where relevant)

- **Patch line endings (Step 2, first attempt).** The original `style-e.patch` content lines were CRLF while the
  source files are LF; every existing-file hunk failed. Reviewer reissued an LF patch; code unchanged. Handled via
  the reviewer's NOTE.
- **Missing build toolchain.** `/usr/libexec/java_home -v 17` failed, no Android Studio JBR, no `brew`, and the
  provisioned toolchain JDK/SDK were empty shells. Owner approved downloading Temurin JDK 17 and provisioning
  Android SDK 34. This is environment-only; no source code was edited by the implementer.
- **Missing wallpaper sets.** `themes/ambient-glass`, `themes/nature-calm`, `themes/aerial`, `themes/stockholm`
  do not exist in this repo. Owner approved using `themes/scenes` + 30 picsum extras.
- **`s3-05-extras.png` is a generated contact sheet, not a Finder screenshot.** Finder did not respond to
  AppleEvents (`AppleEvent timed out (-1712)`) and `open` produced no visible window; full-screen `screencapture`
  returned only the desktop. The contact sheet shows all 30 extras and their filenames.
- **Third-party crash on screen off (unrelated to our launcher).** In `s6-02-log.txt`, captured because the log
  filter includes `AndroidRuntime`:
  `FATAL EXCEPTION: main` / `Process: com.smartdevice.dailyshortcut, PID: 2009` /
  `java.lang.RuntimeException: Error receiving broadcast Intent { act=android.intent.action.SCREEN_OFF ... }` /
  `Caused by: kotlin.UninitializedPropertyAccessException: lateinit property mExoPlayer has not been initialized`
  (`ArtTimeVideoPlayManager`). This is the Art Time app on sleep, not `com.gathin.tvhome`; Home still returned in
  Style E after wake.
- **Redirect-only Home.** `resolve-activity` for HOME still resolves to
  `com.google.android.apps.tv.launcherx/.home.HomeActivity` (expected for the redirect-only design);
  `HomeKeyService` logs `redirecting from com.google.android.apps.tv.launcherx.home.HomeActivity`.

## Evidence files (this folder)

- Steps 1: `s1-01-probe.txt` … `s1-10-backup-sha.txt`, `s1-08-home-before.png`
- Step 2: `s2-01-patch-sha.txt`, `s2-02-apply-check.txt`, `s2-03-apply.txt`, `s2-04-java.txt`,
  `s2-05-build.txt`, `s2-06-apk.txt`, `s2-07-diagnosis.txt` (CRLF), `s2-08-sdk.txt`, `s2-09-toolchain.txt`
- Step 3: `s3-01-config-new.json.txt`, `s3-02-config-written.txt`, `s3-03-wallpapers.txt`,
  `s3-04-download.txt`, `s3-05-extras.png`
- Step 4: `s4-01-install.txt` … `s4-07-home.txt`
- Step 5: `s5-01-landing.png` … `s5-08-mem-after.txt`, `s5-09-mem-delta.txt`
- Step 6: `s6-01-a11y.txt`, `s6-02-log.txt`, `s6-03-after-wake.png`, `s6-mem-idle.txt`
