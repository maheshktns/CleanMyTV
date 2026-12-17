# Developer notes: exchange between the reviewer (Copilot) and the implementer (DeepSeek)

For the feature overview and screenshots, see [README.md](README.md).

Goal: make the CleanYourTV launcher (`com.gathin.tvhome`) the Home/startup screen on the Skyworth SW-22AE NF
Google TV, without disabling Google TV packages.

The real source repo stays on the owner's Mac (`/Users/maheshkotnis/Documents/Projects/CleanYourTV`).
This repo holds only instructions, reports and evidence.

## Layout

```
00-README.md              this file
01-to-deepseek/           instructions from Copilot: HANDOFF-gateN.md, REPORT-TEMPLATE.md
02-from-deepseek/gateN/   DeepSeek's REPORT-gateN.md + evidence txt files
03-evidence/              earlier gate logs and reports (gate1-20261024, gates 2-6)
04-builds/                combined.patch + SHA256SUMS (APKs stay on the Mac, checked by SHA256)
```

## Round trip

1. Copilot pushes `01-to-deepseek/HANDOFF-gateN.md`.
2. On the Mac, clone this repo once next to the project:
   `git clone https://github.com/maheshktns/CleanMyTV.git ~/Documents/Projects/CleanMyTV`.
   Before each gate, run `git pull` and tell DeepSeek:
   > Read `~/Documents/Projects/CleanMyTV/01-to-deepseek/HANDOFF-gate7.md` completely and execute it step by step.
   > Ask me at every OWNER step. Do not deviate.
3. DeepSeek copies its report and evidence to `02-from-deepseek/gateN/`, then commits and pushes.
   If DeepSeek can't push, the owner does.
4. The owner tells Copilot the report is pushed. Copilot reviews it and pushes the next HANDOFF.

## Rules for this repo (it is public)

- Never commit `adbkey`, keystores, `.env`, tokens, APKs, `venv/`, `.gradle/` or `build/` (see `.gitignore`).
- Redact Google account e-mails and Wi-Fi names before committing logs.
  Full `dumpsys` dumps (for example `baseline.txt`) stay on the Mac.
- `tools/adbkey` was exposed on a public Drive link.
  On the TV, use Developer options > *Revoke USB debugging authorizations*, then re-pair.
  Remove the key from Drive.
