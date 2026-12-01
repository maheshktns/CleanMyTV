2026-12-01 13:00:15 | Step 1 | PASS | preflight ok; installed+rollback sha e47723f8; a11y HomeKeyService=1; usage allow; no existing config.json; no wallpapers
2026-12-01 13:01:24 | Step 2 | STOP | patch sha matches a57d850 but git apply --check fails: patch lines are CRLF, source files are LF
2026-12-01 13:09:27 | Step 2 | RESUMED after NOTE-style-e
2026-12-01 13:09:27 | Step 2 | STOP | patch sha f29cc551 ok, apply-check exit 0, applied; but no Java 17 (no java_home, no Android Studio JBR, no brew; toolchain JDK empty); build not attempted
2026-12-01 13:13:53 | Step 2 | STOP | Temurin JDK 17 downloaded+works; gradle build failed: Android SDK is empty stub (no android.jar/build-tools, empty licenses, no sdkmanager)
2026-12-01 13:17:27 | Step 2 | PASS | patch f29cc551 applied; JDK17+SDK34 provisioned; 216 tests 0 fail; BUILD SUCCESSFUL; APK sha 150857b5 size 412820
2026-12-01 13:18:42 | Step 3 | PASS | config written (home_style=e, rotation=20, order=shuffle/dim=10); 0 wallpapers: ambient-glass/nature-calm/aerial/stockholm all absent; scenes exists but was not requested
2026-12-01 13:20:58 | Step 3 | PASS | owner-approved scenes set pushed: 14 jpgs as scenes-*.jpg, all md5 MATCH; TV wallpapers dir now populated
2026-12-01 13:21:40 | Step 4 | PASS | install Success; sha 150857b5 matches; usage allow; Home button bound; redirect-only logged; no crash
2026-12-01 13:26:14 | Step 3 wallpapers: 30 pushed (0 theme-set photos: ambient-glass/nature-calm/aerial/stockholm absent; 30 extras, 0 PUSH FAIL)
2026-12-01 13:31:10 | Step 3 extras image: Finder GUI not renderable in this session (AppleEvents timed out; open produced no window; full-screen capture was desktop-only), so s3-05-extras.png is a generated contact sheet of all 30 extras
2026-12-01 13:32:09 | Step 4 (re-run after Step 3 wallpapers) | PASS | install Success; sha 150857b5 matches; usage allow; Home button bound; redirect-only logged; no crash
2026-12-01 13:34:24 | Step 5 | PASS visuals / DEVIATION | weather shown (28C Overcast Pimpri-Chinchwad); wallpaper, scrolled blur, system row, back-to-landing all match; memory +57737 kB (~56 MiB) vs ~30 MB expected
2026-12-01 13:48:53 | Step 6 | PASS | owner: 1 yes; 2 no stuck/smooth; 3 works; 4 yes returns to landing; 5 not slower; 6 yes Style E after wake; a11y bound; third-party ArtTime crash on SCREEN_OFF noted (not our app)
2026-12-01 13:48:53 | Step 6 mem idle | +24753 kB (~24.2 MiB) within ~30MB; active s5-08 was +56.4 MiB, accepted by owner; reviewer will optimise later
2026-12-01 13:48:53 | Report | REPORT-style-e.md written
