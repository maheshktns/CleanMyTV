# CONTEXT — read this first (new session)

## Who is who
- **Owner**: Mahesh. Holds the TV remote, approves risky steps and is new to macOS. Explain simply.
- **Reviewer**: Copilot. Analyses reports and writes the HANDOFF files in this repo. It cannot reach the TV or the Mac.
- **You (implementer)**: run the commands from the HANDOFF on the Mac, collect evidence and write the report.

## Project
- Source repo on the Mac: `~/Documents/Projects/CleanYourTV`.
  It contains the launcher app `com.gathin.tvhome` (in `launcher/`) and the TV tools (in `tools/`).
- Exchange repo (this one): `~/Documents/Projects/CleanMyTV`.
  It holds the instructions you receive and the reports you push back.
- Older evidence: `~/Documents/Projects/CleanYourTV-baselines/gate1-20261024/` (also copied in `03-evidence/`).
- Tested APK: `~/Documents/Projects/CleanYourTV-candidate/app-release-memory-home.apk`
  (sha256 is in `04-builds/SHA256SUMS`).

## The TV
- Skyworth SW-22AE NF (device SW6H), Google TV, Android 11 (SDK 30), MediaTek chip.
- Reached over Wi-Fi ADB at `192.168.1.6:5555`. There is **no `adb` binary**.
  Use `TV_HOST=192.168.1.6 tools/venv/bin/python tools/tv.py '<shell command>'` from the CleanYourTV folder.
  `tools/tv.py --probe` checks the connection.
- The ADB key was regenerated on 30 Nov 2026 because the old one leaked.
  Never upload or commit `tools/adbkey/`.

## Goal
Make the CleanYourTV launcher the screen the family sees when they press **Home** and when the TV **starts up**,
instead of the stock Google TV launcher (`com.google.android.apps.tv.launcherx`).

## What has been learned (do not repeat these experiments)
- Setting the preferred Home (`set-home-activity`, picker, role) reports success, but Google TV ignores it.
- Disabling launcherx makes the setup wizard's RecoveryActivity
  (`com.google.android.tungsten.setupwraith`) take over Home.
  Disabling the wizard as well risks Wi-Fi, Cast and a factory reset. **Package disabling is banned.**
- **What works (Gate 4):** the app's accessibility service `HomeKeyService` in "redirect-only" mode.
  Google TV stays installed and enabled. When its Home screen appears, the service opens CleanYourTV within 0.25 s.
- A system crash on 24 Oct came right after a wake **sent over ADB** (`svc power stayon`), not from the remote.
  Rule: **power actions only with the physical remote**.

## Where we are
- On 24 Oct everything was rolled back, so the TV runs plain Google TV now.
- Your task is **Gate 7**, in `01-to-deepseek/HANDOFF-gate7.md`:
  - turn the redirect back on
  - test it, including remote sleep/wake and a cold start
  - report back

## How to work
- Follow the HANDOFF exactly. Do not add steps, do not edit source code, do not rebuild, and do not re-analyse old gates.
- If something is unclear or unexpected: stop, roll back (HANDOFF section 8), and write the question in the report.
  The reviewer answers in the next HANDOFF.
- Keep messages to the owner short and clear. Tell him exactly which remote button to press.
