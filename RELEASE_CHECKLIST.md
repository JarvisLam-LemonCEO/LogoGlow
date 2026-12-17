# v2.3.0 acceptance checks (macOS required)

- [ ] Main brightness slider: verify no dotted tick marks in light and dark appearance, drag smoothly, and verify follow-screen and disabled states.
- [ ] Build the ordinary DMG on Apple Silicon and install in Applications; check left-click popover, right-click menu, all icon choices and menu scrolling.
- [ ] Verify all 25 pattern waveforms on the LED and Welcome/Lock/Countdown selectors; verify Notifications retains its original 14 choices.
- [ ] Verify night cap overnight and restoration, lock/unlock and lid-open welcome, countdown completion and pause/resume including sleep and explicit Off.
- [ ] Verify Music Core Audio grant, band meters, estimated BPM, band gains, delay and silence handling (minimum PWM is not fully off).
- [ ] Verify three languages, profile application, preference import/reset, first-launch tutorial, hotkey collisions and permissions remain separate.
- [ ] Verify existing closed-lid watchdog, login-item status, Follow Screen Brightness and prior modes.
- [ ] Optional native App Intents build: confirm metadata and both native Shortcuts actions after installation.
- [ ] Verify no network update requests at launch, while idle, or after importing old automatic-update preferences. Press Check now; confirm stable-only filtering, installed version without repository owner, in-app notice, Updates row and gear indicators, and exact release link. No update installation occurs.
- [ ] Measure energy usage on hardware; no measured optimization claim yet.

- [ ] Open the sliders button beside configurable modes, including all three Lighting options; verify no sliders icon for nonconfigurable modes; check page titles, editable settings, return navigation and no master toggle on subpages. Verify the Mode Guide has explanations only and app-wide settings are accessible via the gear.
- [ ] Countdown: select 00:00:01, 00:01:30 and 01:02:03; verify correct remaining time, zero draft disabled, settings locked while running, Stop, completion effect, and persistence after relaunch. Test maximum duration without waiting for completion. Navigate back and reopen while running.

Earlier acceptance checks follow.

# LogoGlow 2.0.0 RC — acceptance checklist

Portable tests passed on Linux. Every item below is **not yet verified** on a Mac. Record macOS build, Mac model, date, pass/fail, and diagnostics. A failed test blocks a stable release.

| Test | Acceptance criterion |
| --- | --- |
| Build and package | `bash build.sh` succeeds; `bash package.sh` creates/verifies DMG; signed app launches normally. |
| Unsupported hardware | No CoreBrightness writes when detection fails; app reports unsupported. |
| Independent Steady | Select 15%, 50%, 90%; visible difference. At 50%, change display brightness high/low under fixed ambient light; logo stays approximately constant. Verify mapping feedback, and screen level itself is unchanged by app. |
| Manual Off | Select Off; quit; reopen and reboot; logo remains off if macOS supports persistence. Select Steady to restore. |
| Automatic and recovery | Trigger native recovery on unsupported hardware and compare original mapping; switch several times, quit cleanly; normal screen/keyboard/True Tone behavior restored. Recover after force quit/restart. |
| Breathe and patterns | Five-second cycle, nonzero trough; all seven patterns reasonably match preview and respect brightness ceiling; verify minimum, peak and duration, play, presets and persisted controls. |
| CPU / power / focus | CPU follows real load; unplug/charge states accurate; focus timer completes and stops blinking; no sustained high CPU/energy consumption. |
| Music / Mic | First request, deny, grant, restart if required, reselect Music, toggle off/on repeatedly, verify no automatic repeated requests or forced Steady on permission failure; Retry after granting; check status and orange icon; audio route tested in several apps; audio-only permission, input meter responds, no screen capture; audio privacy indicators stop after mode change or lock; record synchronization limits. |
| Morse Code | Confirm a separate compact Morse Code section below Effects, with no mode toggle and with a dedicated settings button; type HELLO then SOS directly in the main menu and press Play; confirm Play becomes Stop and Repeat is highlighted when selected; verify live notation, Stop and invalid input does not replay stale text; confirm visible dot/dash ratio and letter/word gaps, near-dark trough, adjustable speed, repeat, one-shot return to Steady, replay, valid/invalid input, saved message and preset migration. Test at several brightness levels, lock/wake and lid override. |
| Agent removal | No Agents toggle or runtime polling. Old agent preference migrates to Steady. Optional cleanup removes only old hooks and retains unrelated config; no automatic agent config writes. |
| Presets / CLI | Apply/import/export and invalid JSON rejection; verify local control off ignores commands; expiry, meeting stop, progress and notification pulse limits. Test all eight notification styles, saved cycle/floor/peak/duration, local preview and Stop test without script permission, external signal expiration. |
| Removed modes | No Smart or Automatic menu, guide or CLI selections. Upgrade old preferences and saved presets to Steady; preserve explicit Off, recover legacy temporary darkness; native recovery on rejected hardware mapping. |
| Login / shortcut | Login launch after approval; no launch when disabled; global hotkey toggles; conflict reported. |
| Toggle menu | No percentage overlay in the logo preview; master Off persists; turning on an effect turns off the previous effect; turning it off restores Steady; no inline descriptions; Mode Guide explains every mode; App Settings and dedicated mode editors hold controls; no accidental capture after relaunch. Check light/dark layouts and scrolling. |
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
- [ ] Repeat with Breathe, Music and Pattern: effect peak follows brightness; Manual Off retains priority.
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


## Professional distribution and updates (2.0.0)

- [ ] Build from the real GitHub repository; verify the app Info.plist contains the intended `LogoGlowUpdateRepository` and the release link points to it. Build outside a clone without configuration; confirm the default publisher repository is embedded. Verify invalid explicit override stops the build.
- [ ] Compare older, equal and newer published stable versions. Test no stable release, offline, rate limit and invalid response; prereleases must never be offered. Compare out-of-order tags, newer releases lacking DMGs, and verify the exact release link. Confirm no background requests; check only on explicit user action. Confirm no updates are installed automatically.
- [ ] GitHub Actions build completes on macOS arm64 and produces downloadable test artifacts; CI does not publish a release.
- [ ] Run Developer ID signing/notarization with your credentials. Verify the stapled DMG and clean Gatekeeper-enabled installation, login approval, audio permissions, and the private lighting interface under hardened runtime.
- [ ] Verify SHA-256 after packaging and after notarization (`shasum -a 256 -c ...sha256`). Capture fresh screenshots without removed modes and replace the historical screenshots.
- [ ] Hardware tests above pass before declaring a stable release. No claim of measured CPU improvement, full localization or automatic update installation.

## v2.2.0 personalization and localization

- [ ] Reorder Music before Battery, hide Performance, quit and reopen; verify order and visibility. Activate a hidden modifier via profile or existing preference and verify its stop control is visible. Reset menu; confirm original groups.
- [ ] Export/import preferences with custom menu; old v2.1.5 JSON still imports.
- [ ] Test Traditional Chinese and Simplified Chinese across guide, every editor, tutorial, login prompts, Updates and right-click controls; inspect truncation and VoiceOver.
- [ ] Run Breathe, Pattern and Music; compare the animated main preview to physical LED. Verify simulations in Pattern/Notifications are labeled and don't drive hardware. Toggle preview off.
- [ ] Restart with Battery, Breathe, Pattern, Off and Music; verify saved mode. Restart Mic with and without permission; test retry. Focus and Countdown must not automatically start; single Morse must not replay.
- [ ] Manually check from an older build against a real stable release with DMG and notes. Verify correct release notes, no notes for current version, correct Update URL, no background requests, and no pre-releases.

## v2.2.1 compact layout, search and dragging

- [ ] Switch Full → Compact → Full with default and customized order; verify popover resizes, every visible control remains reachable, and previews and safety indicators work. Quit and reopen; verify density persisted.
- [ ] Drag Music above Battery, then below Countdown, then back. Test dropping in the upper and lower halves, first and last positions, cancellation, scrolling, and invalid external drops. Checkbox changes must not reorder or activate lights. Verify the new order persists and restore defaults works.
- [ ] Use VoiceOver move actions with no visible arrow buttons. Test small displays, both Chinese languages and long labels.
- [ ] Search guide by mode name, section, instruction keywords, mixed case, Chinese characters, and unmatched queries. Clear query; confirm original grouped guide and normal expansion behavior. Hidden functions remain documented.
- [ ] Import v2.2.0 preferences (Full default), and export/import Compact preferences. Verify manual Updates and release notes still work.

## v2.2.2 update reliability
- Publish a tested stable release with its matching DMG, checksum and LogoGlow-update.json; mark it latest.
- Test a v2.2.2 build against a genuinely newer manifest-bearing stable release.
- Verify release notes, exact release link, and fallback to REST for an older release with no manifest.
- Verify a simulated 403/429 respects retry headers and Open releases remains usable.
- Verify Updates never shows unrelated lighting descriptions.

## v2.2.3 main menu navigation
- [ ] Switch Full / Compact directly on the main page. Open App Settings, Updates, Customize Main Menu, guide and a lighting editor from Compact: all must use full-size layout and return to Compact.
- [ ] Click the icon, text and empty center of every settings row; navigation or expansion must work without clicking the chevron. Expanded controls must not collapse the section.
- [ ] Verify six-dot grips, individual rounded cards, trailing checkboxes, blue drop highlight and drag preview in both appearances and Chinese languages. Drag by name or grip; checkbox clicks must not drag.
- [ ] Verify persisted ordering, first/last position, cancellation, scrolling, VoiceOver actions, and stable-release manifest packaging.

## v2.2.4 independent compact menu
- [ ] Open both editors from App Settings. Reorder and hide functions independently. Confirm neither editor changes the selected main layout.
- [ ] Compact displays at most six selected functions. Uncheck one and select another; reorder; test zero selections, reset, restart and preference export/import.
- [ ] Activate a mode or lid control in Full, hide it in Compact, switch to Compact and verify the six-function cap and working Full shortcut to the active control.
- [ ] Confirm all new labels in both Chinese languages and verify drag interactions on macOS.

## v2.2.5 layout and live reorder

- [ ] Compare Full and Compact: header, preview, icons, row heights, dividers, brightness and footer use equal dimensions. Compact still displays at most six selected functions.
- [ ] Drag cards upward and downward in each editor. Verify other rows animate out of the way before release, the blue card and direction cue track the dragged item, and order persists after release or interruption.
- [ ] Drag past several rows and test scrolling, first/last positions, reversing direction, release outside the list and Escape; verify no duplicate rows or stale highlight.
- [ ] Toggle checkboxes and test independent layouts, six-slot cap, VoiceOver movement actions and macOS Reduce Motion.

## v2.2.6 direct mouse tracking (requires native macOS)
- [ ] In the real menu-bar popover, press and hold the six-dot grip and then move the pointer up/down in both editors. Repeat using the function label. The card must follow the pointer without a system drag badge.
- [ ] Move through several slots, reverse direction and release. Check that other rows animate and only the final order is saved. Test click without movement, release outside the card, and close the popover mid-drag; no stale highlight on reopen.
- [ ] Drag toward either visible edge and verify auto-scroll, including scrolling to first/last positions. Test trackpad/mouse and Reduce Motion.
- [ ] Toggle checkboxes without dragging; verify six-slot cap, separate saved arrangements, VoiceOver move actions, restart persistence and update manifest.

## v2.2.7 slider appearance (requires native macOS)

- Check main brightness in Full and Compact; no gray ticks under the track.
- Open Breathe, Music (including advanced), Morse Code, Pattern, Notifications, Night Mode, Welcome Light and Lock Light. Every slider must have a clean track and no tick marks.
- Verify minimum, maximum, original step increments, labels and saved values. Confirm disabled brightness while following the screen remains unchanged.

## v2.3.0 native acceptance checks
- Build on macOS and verify all twelve new waveforms in upgraded pattern pickers (Notifications unchanged).
- Play a known tone/song, check FFT and beat response; verify CPU load and permissions.
- Test Mic gate/gain/response, heartbeat BPM and three breathing phases.
- Test battery curve at known charge, charging/charged/paused power states.
- Test sleep preview and lid lighting on a ventilated desk; retain the 30-minute lease, minimum 20% battery, thermal cut-off and 45% Sleep Light ceiling.
- Test Pomodoro work/break transitions, cancellation, countdown pause/resume/restart, preset saving and switching modes.
- Test startup/unlock/lid patterns and unchanged local notification signals.
- Test Chinese editors, no tick marks, Full/Compact menu, drag reordering, preference export/import, stable manifest-based updates.

## v2.3.1 lid/sleep regression (real compatible Mac required)

- Quit any previous LogoGlow instance, install and launch the new build. Turn both Lit with Lid Closed and Sleep Light off. Select Steady with the master switch on. On a ventilated desk, close the lid and verify the logo stays off. Test repeated close/reopen, short and longer sleep, and AC/battery transitions. Do not leave the Mac in a bag while investigating.
- Test with Welcome Light, Lock Light, Follow Screen Brightness and an animated mode separately; none may resume lighting while the lid remains closed without eligible opt-in.
- Test with an external display connected and disconnected. No closed-lid light unless explicitly opted in and eligible.
- Test normal display sleep and reopen. Expect restoration only after confirmed lid open and built-in display awake for at least 0.5 seconds, plus the polling interval.
- Verify explicit master Off stays Off. Verify quit/relaunch after temporary darkness restores the saved mode only when safe.
- Test intentional Lit with Lid Closed and Sleep Light with the existing 30-minute/battery/thermal restrictions. Disable them and check hardware darkness and normal sleep restoration. No extension of leases.
- If unexpected illumination recurs, note AC/battery, external display, exact time and selected mode. Copy diagnostics after reopening; inspect macOS sleep/wake history if necessary. A firmware-only illumination while the process is asleep is not observable by the portable tests.
