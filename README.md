# LogoGlow 1.0.4 — Release candidate

Native SwiftUI menu-bar app for compatible MacBook Pro models with the illuminated Apple logo / PROLED XDR. Source release, not affiliated with Apple or Backglow. No subscriptions, network service, privileged helpers, or SIP changes. **Not yet a verified stable hardware release:** portable tests and Swift syntax checks passed on Linux; macOS SDK compilation, physical LED behavior, app permissions and DMG installation still need verification on a Mac. Version 1.0.4 removes the separate battery preference and session buttons: enabling either lid effect automatically prepares a bounded keep-awake session on AC or battery. Do not distribute as a tested stable release until the acceptance checklist passes.

## Build and install on your Mac

1. Quit previous LogoGlow and any other logo utility. Select Automatic first if the old app is holding a fade. Avoid running two controllers together.
2. Extract the ZIP, type `cd ` in Terminal, drag the extracted `LogoGlow-v1.0.4` folder onto Terminal, then press Return.
3. Install Apple command-line tools if not already installed: `xcode-select --install`.
4. Build and open:

```sh
bash build.sh
open build/LogoGlow.app
```

For a drag-and-drop DMG instead:

```sh
bash package.sh
open dist/LogoGlow-1.0.4-$(uname -m).dmg
```

Drag LogoGlow into Applications and replace an older copy after quitting it. The build is native to the Mac's architecture, with local ad-hoc signing (not Developer ID signed/notarized). No actual macOS binary or DMG is included in the ZIP. Do not disable Gatekeeper or SIP. The UI targets macOS 14+, but physical effects require compatible hardware and the relevant private API. If the compiler reports an error, preserve the complete Terminal output for debugging.

## Refined toggle-based menu (1.0.4)

The header has a master LogoGlow switch and Settings button. The live preview no longer overlays a percentage. The brightness slider uses small and large sun icons. Battery, Charging, Lid Lighting, Effects, Activity and Advanced use matching icon tiles, row spacing, switch widths and section labels. The preview fills the panel width, and Activity and Advanced collapse by default. The panel adapts its height to the visible screen, with a fixed header and footer. Effects are mutually exclusive: enabling a different mode turns off the previous one; turning the active mode off returns to Steady (Automatic if advanced hardware control is unavailable). Steady is the default when no effect is selected. The master switch turns the logo off persistently and restores the previous supported mode when turned on. Audio capture is not restored automatically after relaunch. Settings for the active mode appear directly beneath its toggle. Launch at Login and Quit remain accessible at the bottom. All 17 existing modes are retained; the master switch represents Off and Steady is the baseline.

## Lighting modes

| Mode | Behavior |
| --- | --- |
| Steady | Adjustable logo brightness using an independent mapping and fade level. |
| Off | Persistent manual off; stays off after quitting. |
| Breathe | Default 5-second cycle; adjustable 3–10 seconds; nonzero trough. |
| Battery | Brightness follows remaining battery charge. |
| Mic | Room sound envelope; requires microphone access. |
| Music | System audio with Adaptive, Bass, Rhythm, Ambient and Drop response styles; adjustable strength and brightness ceiling. |
| Agents | Claude Code/Codex local hook state; dim idle, gentle pulse during work, double blink for attention. |
| Charging | Breathes while charging, steady on AC when not charging, dim when unplugged. |
| Performance | Total CPU utilization from Mach counters; not GPU utilization. |
| Heartbeat | Soft double-pulse curve. |
| Pattern | Breathe, Heartbeat, Wave or Double pulse; set cycle duration and minimum as a fraction of the selected brightness ceiling. |
| Focus | 1–120 minute timer; dims over the session and softly pulses briefly on completion. |
| Progress | Explicit local integration reports progress 0–1; dim while waiting. |
| Meeting | Explicit local integration reports meeting state; dim while waiting. |
| Notifications | Explicit local integration triggers up to 12 seconds of soft pulses; does not monitor Notification Center. |
| Smart | Priority rules (below). |
| Automatic | Restore Apple's normal lighting behavior. |

All animations are approximations using hardware fades. The live preview reflects the fade factor, not calibrated physical luminance; no percentage is displayed on the preview. Ambient safety limits, protected system states, zero screen brightness, or true sleep can override logo brightness. There is no RGB hardware control. Fast beat or pattern timing can lag due to hardware latency; no rapid strobe is included.

## Settings and profiles

- **Launch at login:** uses Apple's `SMAppService`. If approval is required, enable LogoGlow in System Settings > General > Login Items. Install the app in Applications first.
- **Global keyboard shortcut:** opt-in Option-Command-L toggles between Off and the previous mode in the current session. Registration can fail if another app uses the shortcut. It does not monitor typing or request Accessibility.
- **Appearance:** System, Light or Dark. No custom Liquid Glass UI.
- **Presets:** save up to 50 named mode/brightness/pattern configurations; apply, delete, import or export JSON. Imported data is range-validated. Presets do not include script permissions, login items or agent hook changes. Music response style is a separate preference.
- **Smart:** opt-in by choosing Smart mode. Priority: critical battery (<=5%, unplugged) turns the logo off; quiet hours (23:00–07:00, configurable on/off) turn it off; low battery (<20%, unplugged) dims; active agents take precedence over charging; otherwise foreground-app brightness or Steady. Manually choosing another mode exits Smart. Smart's temporary dark state is restored to normal lighting when quitting cleanly; manual Off remains off. No microphone or system-audio capture starts automatically from Smart. The rules do not watch music playback or infer meeting activity.
- **Foreground app rules:** enter a bundle identifier, e.g. `com.apple.Safari`, choose brightness, Add. Applies only as a Smart fallback after higher-priority rules. No foreground-app history is stored. To find an app bundle ID, use `osascript -e 'id of app "Safari"'` (replace Safari as needed).
- **Lit with Lid Closed / Sleep Light:** separate opt-in toggles on the main menu and in Settings; see limitations below.
- **Diagnostics:** copy hardware mapping, fade state, selected mode and status for troubleshooting.

## Independent brightness and recovery

The controller reads the original `LEPWMBrightnessNitsMapping`, saves it in app preferences, installs a flat mapping, and requests DisplayServices to rewrite the existing built-in display brightness unchanged so CoreBrightness refreshes its mapping. The desired LED level is set with a hardware fade factor. It does not deliberately change your screen brightness. Mapping feedback is checked (`PWMNitsPreRestriction`); if it cannot be installed or confirmed, the controller falls back to Automatic instead of claiming independent control. The original mapping is restored when pausing, selecting Off/Automatic or quitting. If an unknown flat mapping is already installed and no backup exists, the app refuses to guess a factory calibration. Quit other LED controllers and reboot first.

If brightness still follows the screen, use Settings > Copy diagnostics. Keep ambient light constant when testing. Physical LED output can be inspected with `ioreg -r -n bklb-backlight@0 -w0` (read only). If stuck after a crash or force quit, reopen LogoGlow, choose Automatic, quit normally, and restart if necessary. Apple's documented manual commands are `sudo defaults delete com.apple.CoreBrightness LEBacklightMode` (restore default) and `sudo defaults write com.apple.CoreBrightness LEBacklightMode -int 0` (off). These affect all accounts; LogoGlow does not run them. Use them only if needed and with Apple's guidance.

## Lit with Lid Closed and Sleep Light

- **Lit with Lid Closed:** maintain selected steady brightness. Toggle on with the lid open; the app prepares itself on AC or battery. No additional power switch or Start session button.
- **Sleep Light:** gentle five-second breathing; takes priority if both switches are on. It uses the same automatic power policy.
- **First upgrade:** previous lid preferences are reset to Off once, because earlier versions did not automatically override lid sleep. Enable the desired switch again. New preferences are saved and can prepare automatically on later launches if eligible.
- **External display:** no special helper is needed if macOS already keeps the Mac awake in closed-display mode. Both power sources are accepted; normal macOS display/sleep restrictions still apply.
- **Standalone (experimental):** select Steady or an effect, enable the lid switch, and wait for **Ready** with the lid open. Lock manually if needed, then close the lid on a desk. The helper automatically prepares for the next closure after reopening, if still enabled and eligible. Turning both lid switches off or switching to master Off or Automatic ends the helper. Connecting or disconnecting the charger alone does not end it. It requires a known power source, at least 20% battery, and a safe thermal state. A session lasts up to 30 minutes from preparation, not closure. After timeout or failure while open, toggle lid lighting off and on to retry; there is no indefinite lease renewal. Battery use drains more power because the Mac remains awake.

The separate `LogoGlowLidGuard` executable uses two IOPM assertions and the undocumented root-domain clamshell sleep switch, following documented reverse-engineering of [LogoLight](https://github.com/Ark0N/LogoLight/blob/main/docs/corebrightnessd.md) and [Apple XNU](https://github.com/apple-oss-distributions/xnu/blob/main/iokit/Kernel/RootDomainUserClient.cpp). This is a temporary system-wide lid-sleep override, not true sleep lighting. It needs no sudo, persistent `pmset` changes, privileged helper or SIP changes. The guard requires a heartbeat from the app; it attempts cleanup on pipe EOF, missing heartbeat, time limit, unknown power source, low/unknown battery, serious thermal pressure, or display attachment. Normal app exit, actual sleep, master Off, and reopening the lid also end the temporary session. The app attempts emergency cleanup if the helper exits abnormally and blocks further preparation if cleanup fails. The guard avoids clearing the shared sleep bit if an external display is online, so ordinary clamshell mode can continue. Do not run competing lid-sleep utilities during a session. If both processes are forcibly killed, or cleanup fails, restart before transporting the Mac. Never close the Mac in a bag while lid lighting is enabled. Lock the screen manually if needed; overriding lid sleep can change normal lock behavior.

The controller preserves an already-applied brightness map through lid closure, re-applies the logo-specific clamshell override while eligible, and keeps the keyboard dark. Both modes remain dependent on the private CoreBrightness interface, power management, and LED hardware limits. True sleep turns off the LED. Actual Mac compilation and tests are pending; automatic preparation alone does not prove the previous physical LED failure is fixed. If the light fails, reopen the lid, disable both switches, choose Automatic and copy diagnostics from Settings. If sleep behavior is abnormal, restart the Mac. Preview the breathing effect for ten seconds in Settings with the lid open.

## Audio privacy and permissions

Mic mode uses AVAudioEngine and requires microphone permission. Music uses ScreenCaptureKit system audio, requires the macOS Screen & System Audio Recording permission, and registers no video frame output. Audio stays in memory; no recordings or transmissions. Switching modes, locking the screen or entering normal sleep stops capture. Music response styles are heuristic: Bass follows low-frequency energy, Rhythm estimates recurring onsets, Ambient follows overall energy, Drop accents large onsets after buildup, Adaptive combines features. Protected media or inaccessible audio routes may not be captured. Synchronization is subject to hardware fades; explicit delay calibration is not implemented. If denied, grant access in System Settings > Privacy & Security and reopen as needed.

## Agent setup

Stop agent sessions first. In LogoGlow Settings use Connect / Disconnect beside Claude Code or Codex. Or from source:

```sh
/usr/bin/python3 Hooks/agents.py connect claude
/usr/bin/python3 Hooks/agents.py connect codex
```

This opt-in operation edits local `~/.claude/settings.json` or `~/.codex/hooks.json`, respecting CLAUDE_CONFIG_DIR and CODEX_HOME for Terminal invocations. Existing unrelated hook handlers are retained; timestamped backups are created. Review changes, restart agents, and trust Codex hooks via `/hooks` or its hook review UI. No automatic approval of commands. Hooks persist only hashed session ID in filename, state, agent name and timestamp; prompts/code/transcripts are not saved. Attention expires after 15 minutes, other states after 30 minutes, and multiple sessions are supported. Agent events depend on version and trusted local hooks; some permission/question states may not emit events. Additional agents (Cursor, Gemini CLI, Copilot, OpenCode) are not implemented. To uninstall hooks:

```sh
/usr/bin/python3 Hooks/agents.py disconnect claude
/usr/bin/python3 Hooks/agents.py disconnect codex
```

The helper remains in Application Support for other connected agents. After disconnecting both, it can be deleted manually. No agent configuration is touched merely by installing the app.

## Local CLI / macOS Shortcuts

Enable **Allow local scripts and Shortcuts** in Settings. Run the app. Commands are local single-command mailbox messages and expire after 30 seconds; the app ignores old commands present when enabling control or launching. Wait between commands (at least 0.5 seconds) so the mailbox isn't overwritten before polling. No localhost server, network port, or authentication service. Any process under your user account can write these files, so leave this setting off unless needed.

From source directory:

```sh
/usr/bin/python3 Hooks/logoglowctl.py mode Steady
/usr/bin/python3 Hooks/logoglowctl.py brightness 45
/usr/bin/python3 Hooks/logoglowctl.py toggle
/usr/bin/python3 Hooks/logoglowctl.py focus 25
```

For an installed app, use `/usr/bin/python3 /Applications/LogoGlow.app/Contents/Resources/logoglowctl.py` followed by the same arguments. In Apple's Shortcuts app create a Run Shell Script action using that full path (enable scripting in Shortcuts as needed). No native App Intents or AppleScript dictionary.

To drive progress, meeting and notification modes, select the corresponding mode, then signal from your own trusted script or Shortcut:

```sh
/usr/bin/python3 Hooks/logoglowctl.py signal progress 0.42 --ttl 60
/usr/bin/python3 Hooks/logoglowctl.py signal meeting 1 --ttl 300
/usr/bin/python3 Hooks/logoglowctl.py signal meeting 0 --ttl 1
/usr/bin/python3 Hooks/logoglowctl.py signal notification 1 --ttl 12
```

Progress updates should be sent periodically; meeting active must be refreshed before TTL expires. Notification pulses last at most 12 seconds. There is no automatic detection of Zoom, FaceTime, Teams, Notification Center, downloads or exports; the above are explicit integration points. Signal values 0–1, TTL 1–3600 seconds. Local JSON lives in `~/Library/Application Support/LogoGlow/Control`. Disable script control to ignore all incoming signals.

## Simulation and portable tests

```sh
bash test.sh
# After building on macOS, quit the regular app before using simulation:
LOGOGLOW_SIMULATE=1 ./build/LogoGlow.app/Contents/MacOS/LogoGlow
```

Simulation uses separate preferences, does not load/write CoreBrightness or request audio capture, and disables CLI, login, hotkey and agent configuration. It synthesizes levels and power state; it does not simulate a real closed lid. Portable tests cover audio onset/silence, bounded patterns, Smart priority, signal expiration, preset encoding/validation, Python command validation, agent-hook idempotence/backup/privacy, and closed-lid power/display eligibility, standalone AC eligibility, battery, thermal and timeout guards. The Objective-C helper, kernel calls, watchdog cleanup and real sleep transitions cannot be executed on Linux. Swift syntax parse is not macOS type checking. Run `bash build.sh` on macOS to test compilation and `bash package.sh` for the DMG. See `RELEASE_CHECKLIST.md` for hardware acceptance.

## Remaining release gates / scope exclusions

- macOS SDK type checking, physical PROLED hardware validation, audio latency measurements, permission behavior, login item and global shortcut verification, DMG verification on a Mac.
- Developer ID signing and notarization require your Apple Developer credentials. No automated update checker (no release server or signed update feed exists), no GPU meter, no unsupported extra agent hooks, no automatic meeting/notification/download detection, no true sleep LED, no native Shortcuts intents or AppleScript dictionary, no audio delay calibration.
- Release candidate uses private CoreBrightness interfaces; future macOS compatibility cannot be guaranteed. Restore Automatic if hardware effects fail. Do not distribute as stable until acceptance checklist passes.

## References

- Apple Support logo control: https://support.apple.com/en-us/149248
- LogoLight (MIT) reverse-engineering notes: https://github.com/Ark0N/LogoLight/blob/main/docs/corebrightnessd.md
- Apple ScreenCaptureKit: https://developer.apple.com/documentation/screencapturekit
- Apple SMAppService: https://developer.apple.com/documentation/servicemanagement/smappservice
- Claude Code hooks: https://code.claude.com/docs/en/hooks
- Codex hooks: https://learn.chatgpt.com/docs/hooks
- Backglow feature behavior for comparison: https://backglow.app/
