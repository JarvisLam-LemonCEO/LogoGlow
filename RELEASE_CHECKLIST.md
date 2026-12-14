# LogoGlow 1.1.5 RC — acceptance checklist

Portable tests passed on Linux. Every item below is **not yet verified** on a Mac. Record macOS build, Mac model, date, pass/fail, and diagnostics. A failed test blocks a stable release.

| Test | Acceptance criterion |
| --- | --- |
| Build and package | `bash build.sh` succeeds; `bash package.sh` creates/verifies DMG; signed app launches normally. |
| Unsupported hardware | No CoreBrightness writes when detection fails; app reports unsupported. |
| Independent Steady | Select 15%, 50%, 90%; visible difference. At 50%, change display brightness high/low under fixed ambient light; logo stays approximately constant. Verify mapping feedback, and screen level itself is unchanged by app. |
| Manual Off | Select Off; quit; reopen and reboot; logo remains off if macOS supports persistence. Select Steady to restore. |
| Automatic and recovery | Select Automatic and compare original mapping; switch several times, quit cleanly; normal screen/keyboard/True Tone behavior restored. Recover after force quit/restart. |
| Breathe and patterns | Five-second cycle, nonzero trough; all seven patterns reasonably match preview and respect brightness ceiling; verify minimum, peak and duration, play, presets and persisted controls. |
| CPU / power / focus | CPU follows real load; unplug/charge states accurate; focus timer completes and stops blinking; no sustained high CPU/energy consumption. |
| Music / Mic | First request, deny, grant, restart if required, reselect Music, toggle off/on repeatedly, verify no automatic repeated requests or forced Steady on permission failure; Retry after granting; check status and orange icon; audio route tested in several apps; audio-only permission, input meter responds, no screen capture; audio privacy indicators stop after mode change or lock; record synchronization limits. |
| Morse Code | Confirm a separate compact Morse Code section below Effects, with no mode toggle or editor icon; type HELLO then SOS directly in the main menu and press Play; confirm Play becomes Stop and Repeat is highlighted when selected; verify live notation, Stop and invalid input does not replay stale text; confirm visible dot/dash ratio and letter/word gaps, near-dark trough, adjustable speed, repeat, one-shot return to Steady, replay, valid/invalid input, saved message and preset migration. Test at several brightness levels, lock/wake and lid override. |
| Agent removal | No Agents toggle, Smart agent priority, or runtime polling. Old agent preference migrates to Steady. Optional cleanup removes only old hooks and retains unrelated config; no automatic agent config writes. |
| Presets / CLI | Apply/import/export and invalid JSON rejection; verify local control off ignores commands; expiry, meeting stop, progress and notification pulse limits. Test all eight notification styles, saved cycle/floor/peak/duration, local preview and Stop test without script permission, external signal expiration. |
| Smart | Test quiet/critical/low/charging/app priorities, manual override, temporary Off recovery after quit, lock and wake. |
| Login / shortcut | Login launch after approval; no launch when disabled; global hotkey toggles; conflict reported. |
| Toggle menu | No percentage overlay in the logo preview; master Off persists; turning on an effect turns off the previous effect; turning it off restores Steady; no inline descriptions; Mode Guide replaces Settings and explains every mode; no accidental capture after relaunch. Check light/dark layouts and scrolling. |
| Lit with Lid Closed / Sleep Light | Verify no Allow on Battery or Start session controls. On a desk, test existing consent and first-upgrade opt-in if migrating from pre-1.0.4, automatic preparation with lid open on AC and battery, wait for Ready, manually lock, close lid, confirm steady/breathe and dark keyboard. Reopen and confirm prior mode and automatic preparation for next closure. Test Off, both switches off, actual sleep, unplug/replug without loss of eligibility, battery-only start, normal external display operation on both sources where macOS allows, low/unknown battery, thermal cutoff, 30-minute expiry (no silent renewal), display hotplug, and no persistent override. |
| Watchdog / crash recovery | On a desk with AC, force-quit only LogoGlow and verify guard exits and normal lid sleep returns within seconds. In a separate test terminate only the guard and verify app fallback cleanup. Confirm no helper starts when lid switches are off, on pre-1.0.4 upgrade before fresh consent, or in simulation; no overlapping sessions; no endless retry after failure. Confirm persisted opt-in prepares on subsequent launches when eligible. Never test with a Mac in a bag. |
| Layout | Check light/dark appearance, fixed switch alignment, no preview percentage, small display height, collapsed sections, guide disclosure controls, keyboard navigation and guide scrolling. |
| Regression / soak | Run modes over several hours, sleep/wake, display hotplug and quit. No hang, leaked audio capture, persistent override, or abnormal thermal behavior. |

Distribution gate: Developer ID signing and notarization for public release, or clearly label locally built ad-hoc signed source release. Record successful macOS build and hardware checks before calling stable.

## Follow Screen Brightness (new in 1.1.0)
- [ ] Steady at 50%, switch disabled: brightness keys leave logo approximately unchanged.
- [ ] Enable Follow Screen Brightness: step through low, medium and high brightness using the keyboard and Control Center; logo brightens/dims and slider shows the linked value.
- [ ] At minimum, logo turns off; raising brightness resumes the linked level, not the old manual level.
- [ ] Disable the switch: slider restores the original saved 50% and becomes editable again.
- [ ] Repeat with Breathe, Music and Pattern: effect peak follows brightness; Manual Off, Automatic and Smart darkness retain priority.
- [ ] Closed-lid lighting uses the manual brightness, with no change to existing safety limits.
- [ ] Relaunch and check preference persistence, zero-brightness recovery and missing display readings.

## App icon (1.1.1)

- [ ] Confirm Finder and the installed Applications bundle show the new dark backlit laptop icon.
- [ ] Confirm the DMG contains the same icon in LogoGlow.app.
- [ ] Check the icon at small Finder sizes and on light/dark backgrounds.

## Menu bar icon (1.1.2)

- [ ] Confirm the menu bar bulb is solid and legible with light and dark menu bar appearances; clicking opens the same control panel.

## Main-page master switch (1.1.3)
- [ ] Master switch appears on main controls; open Music, Pattern, Notifications and Mode Guide and confirm it is absent. Back navigation restores the switch and reflects the current power state. Opening and closing pages does not change the lighting mode. Mode-specific controls remain accessible.


## DMG login registration (1.1.4)

- On a Mac, install a downloaded DMG into Applications, eject the image and quit all older copies. Open the installed app and enable Launch at Login.
- Verify approval-pending notice, Open Login Items button, and automatic status refresh after approval or revocation in System Settings.
- Log out and in to verify the menu bar icon appears without opening the application manually. Disable the switch, log out/in again, and verify it no longer launches.
- Verify a build-folder or mounted-DMG copy cannot change registration and shows installation guidance. Verify failures appear near the toggle and in copied diagnostics. Test a fresh macOS user and an upgrade from an older copy.
- These macOS checks are pending; portable tests cannot exercise ServiceManagement.

## Default login registration (1.1.5)

- [ ] Fresh macOS account: launch from the mounted DMG first, then install to Applications and launch. Confirm the installed copy attempts registration without touching the switch.
- [ ] Approve if required, log out and in, and verify the menu bar icon appears.
- [ ] Turn Launch at Login off, quit/reopen and log out/in. Verify it remains off and is not registered again automatically.
- [ ] Verify an already registered item is not registered again; an older unregistered installation receives one default attempt on upgrade.
- [ ] If macOS rejects the first attempt, verify the error is visible and manual retry is available, without repeated automatic attempts.
