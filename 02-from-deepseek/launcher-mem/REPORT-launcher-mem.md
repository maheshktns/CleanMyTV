# Report — launcher memory breakdown (read only)

Date: 2026-12-03
TV: Skyworth SW-22AE NF, Android 11 (SDK 30). Measurement only: nothing was disabled, stopped or installed.
Target process: `com.gathin.tvhome` (CleanYourTV). Build on TV: `3ce737f3…` (white-background Google TV patch).

Screensaver (`m0-screensaver.txt`): `com.google.android.apps.tv.dreamx/.service.Backdrop`, enabled `1`,
`screen_off_timeout` `600000`.

## Per-category breakdown

All values in KB, from `dumpsys meminfo com.gathin.tvhome`.

| Step | State | TOTAL PSS | Java Heap | Native Heap | Graphics | Views | Activities |
|------|-------|----------:|----------:|------------:|---------:|------:|-----------:|
| m1 | idle Home, 2 min | 104,999 | 8,984 | 38,484 | 22,752 | 458 | 2 |
| m2 | after Memory tile, 1 min | 81,190 | 5,768 | 29,776 | 27,428 | 476 | 2 |
| m3 | after YouTube → Home, 2 min | 75,431 | 4,636 | 21,184 | 18,188 | 452 | 2 |
| m4 | after Google TV (see note) | 79,146 | 4,192 | 16,832 | 26,928 | 476 | 2 |
| m5 | after scroll + Display, 2 min | 82,268 | 5,368 | 18,180 | 26,784 | 529 | 3 |

Raw `dumpsys meminfo` / `dumpsys gfxinfo` are in `m1..m5-meminfo.txt` / `m1..m5-gfxinfo.txt`; the compact
per-row extract is in `summary.txt`.

## m4 anomaly (important)

At step 4 the handoff expects Home to return to CleanYourTV. It did **not**: pressing Home while the Google TV
tile-opened pass is active keeps Google TV up. Owner: "doesnt return to Home.. Stuck on Google TV". Home presses
at `10:32:39`–`10:33:42` all STARTed `launcherx/.home.HomeActivity` (from uid 0), and no new HomeKeyService redirect
was logged; `mResumedActivity` was `launcherx/.home.HomeActivity`. Details in `m4-home-not-returned.txt`.

Because of that, m4 was snapshotted with **Google TV in the foreground and CleanYourTV in the background** (not on
Home). Recovery used the documented release: open an app from Google TV, then Home → back on CleanYourTV.

## Observations (no change made or suggested)

- Total PSS ranged 75,431 KB (m3) to 104,999 KB (m1); m1 (idle Home after a fresh start of the session) was the
  highest, and it had by far the largest Native Heap (38,484 KB) and Java Heap (8,984 KB).
- m2 (Memory tile) and m3 (after YouTube→Home) reduced PSS and both heaps versus m1.
- m5 raised Views 458→529, ViewRootImpl 2→3, Activities 2→3 and AppContexts 9→11 versus m1/m2/m3, after opening and
  closing the Display page.
- These are measurements only; no diagnosis or change is included here per the handoff.

## Notes

- `dumpsys gfxinfo` output was captured for every step but the handoff table is based on `dumpsys meminfo`.
- No IP addresses are included here.
