# LogoGlow 1.0.4 RC — acceptance checklist

Portable tests passed on Linux. Every item below is **not yet verified** on a Mac. Record macOS build, Mac model, date, pass/fail, and diagnostics. A failed test blocks a stable release.

| Test | Acceptance criterion |
| --- | --- |
| Build and package | `bash build.sh` succeeds; `bash package.sh` creates/verifies DMG; signed app launches normally. |
| Unsupported hardware | No CoreBrightness writes when detection fails; app reports unsupported. |
| Independent Steady | Select 15%, 50%, 90%; visible difference. At 50%, change display brightness high/low under fixed ambient light; logo stays approximately constant. Verify mapping feedback, and screen level itself is unchanged by app. |
| Manual Off | Select Off; quit; reopen and reboot; logo remains off if macOS supports persistence. Select Steady to restore. |
| Automatic and recovery | Select Automatic and compare original mapping; switch several times, quit cleanly; normal screen/keyboard/True Tone behavior restored. Recover after force quit/restart. |
| Breathe and patterns | Five-second cycle, nonzero trough; all four patterns reasonably match preview and respect brightness ceiling. |
| CPU / power / focus | CPU follows real load; unplug/charge states accurate; focus timer completes and stops blinking; no sustained high CPU/energy consumption. |
| Music / Mic | Permissions denied and granted; audio route tested in several apps; no video registered; audio privacy indicators stop after mode change or lock; record synchronization limits. |
| Agent hooks | Existing config preserved; review trusted hooks; exercise working, approval, completion, multi-session and disconnect; no prompt data persists. |
| Presets / CLI | Apply/import/export and invalid JSON rejection; verify local control off ignores commands; expiry, meeting stop, progress and notification pulse limits. |
| Smart | Test quiet/critical/low/agent/charging/app priorities, manual override, temporary Off recovery after quit, lock and wake. |
| Login / shortcut | Login launch after approval; no launch when disabled; global hotkey toggles; conflict reported. |
| Toggle menu | No percentage overlay in the logo preview; master Off persists; turning on an effect turns off the previous effect; turning it off restores Steady; all prior modes/settings accessible; no accidental capture after relaunch. Check light/dark layouts and scrolling. |
| Lit with Lid Closed / Sleep Light | Verify no Allow on Battery or Start session controls. On a desk, test first-upgrade opt-in, automatic preparation with lid open on AC and battery, wait for Ready, manually lock, close lid, confirm steady/breathe and dark keyboard. Reopen and confirm prior mode and automatic preparation for next closure. Test Off, both switches off, actual sleep, unplug/replug without loss of eligibility, battery-only start, normal external display operation on both sources where macOS allows, low/unknown battery, thermal cutoff, 30-minute expiry (no silent renewal), display hotplug, and no persistent override. |
| Watchdog / crash recovery | On a desk with AC, force-quit only LogoGlow and verify guard exits and normal lid sleep returns within seconds. In a separate test terminate only the guard and verify app fallback cleanup. Confirm no helper starts when lid switches are off, on first upgrade before fresh consent, or in simulation; no overlapping sessions; no endless retry after failure. Confirm persisted opt-in prepares on subsequent launches when eligible. Never test with a Mac in a bag. |
| Layout | Check light/dark appearance, fixed switch alignment, no preview percentage, small display height, collapsed sections, active-mode controls, keyboard navigation and Settings scrolling. |
| Regression / soak | Run modes over several hours, sleep/wake, display hotplug and quit. No hang, leaked audio capture, persistent override, or abnormal thermal behavior. |

Distribution gate: Developer ID signing and notarization for public release, or clearly label locally built ad-hoc signed source release. Record successful macOS build and hardware checks before calling stable.
