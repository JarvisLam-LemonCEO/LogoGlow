<p align="center">
  <img src="docs/app-icon.png" width="120" alt="LogoGlow application icon">
</p>

<h1 align="center">LogoGlow</h1>
<p align="center"><strong>Bring your MacBook Pro's illuminated Apple logo to life.</strong></p>
<p align="center">A native macOS menu bar lighting controller with customizable effects, audio-reactive lighting and smart automation.</p>
<p align="center">
  <a href="#installation">Installation</a> · <a href="#app-functions">Features</a> · <a href="#screenshots">Screenshots</a> · <a href="#music-permission-troubleshooting">Troubleshooting</a>
</p>
<p align="center"><strong>v1.1.5</strong> · macOS 14.2+ · Apple Silicon / compatible illuminated-logo hardware · Free, no subscription</p>

> **Release candidate:** LogoGlow uses undocumented CoreBrightness and lid-control interfaces. The screenshots show the actual v1.1.3 interface, not proof that every physical lighting mode works on every Mac. Music permissions, LED behavior, standalone closed-lid operation and DMG installation require hardware validation. LogoGlow is independent and is not affiliated with Apple or Backglow.

## Installation

### Install the DMG

1. Open the repository's **Releases** page and download `LogoGlow-1.1.5-arm64.dmg` if published.
2. Open the disk image and drag LogoGlow into **Applications**. Quit any previous version first.
3. Launch LogoGlow and click the filled lightbulb icon in the menu bar.
4. Enable the master switch and choose a lighting mode. Click **?** for the built-in Mode Guide.

The local build is ad-hoc signed, not Apple-notarized. Do not disable Gatekeeper or SIP. Only install software from a source you trust. If no DMG is attached to the release, use the [source build instructions](#build-and-install-on-your-mac).

## App functions

LogoGlow uses one master switch, an independent brightness slider and clean, mutually exclusive effect toggles. Turning an effect off returns to Steady. Click the sliders icon beside Music, Pattern or Notifications for mode-specific customization. The master switch is shown only on the main page.

| Group | Function | What it does |
| --- | --- | --- |
| Essentials | **Steady / Off** | Choose constant brightness or switch the logo off persistently. |
| Essentials | **Follow Screen Brightness** | Link the logo brightness to the built-in display, including the F1/F2 brightness keys; turn it off to restore manual control. |
| Essentials | **Battery** | Dims the logo as battery charge falls. |
| Essentials | **Charging** | Breathes while charging, stays steady on AC when not charging and dims when unplugged. |
| Lid lighting | **Lit with Lid Closed** | Keeps the logo steady while the closed Mac remains awake, on AC or battery, subject to safety limits. Experimental. |
| Lid lighting | **Sleep Light** | Gentle breathing with the lid closed while the Mac remains awake. Experimental; not true sleep lighting. |
| Effects | **Breathe** | Smooth five-second fade cycle by default. |
| Effects | **Heartbeat** | Soft double-pulse animation. |
| Effects | **Music** | Reacts to system audio, beats, buildup and drops; five response styles and adjustable intensity. |
| Effects | **Mic** | Reacts to ambient sound with microphone permission. |
| Effects | **Pattern** | Seven editable waveforms, adjustable timing and brightness, named presets and JSON import/export. |
| Morse Code | **Morse Code player** | Enter a message, press Play/Stop and optionally repeat. Adjust timing in the Mode Guide. |
| Activity | **Performance** | Reflects CPU utilization. |
| Activity | **Focus** | Dims during a focus timer and pulses on completion. |
| Activity | **Progress** | Reflects progress reported by a trusted local script or Shortcut. |
| Activity | **Meeting** | Glows when a local integration reports an active meeting. |
| Activity | **Notifications** | Custom light styles, duration and brightness for local notification signals; includes a Test light button. |
| Advanced | **Smart** | Applies prioritized battery, charging, quiet-hour and app-specific rules. |
| Advanced | **Automatic** | Restores native macOS logo lighting behavior. |

**Additional controls:** Launch at Login, optional Option–Command–L shortcut, Light/Dark appearance, built-in Mode Guide and hardware diagnostics. Audio analysis is local; the app does not record or transmit audio. Progress, Meeting and Notifications require explicit local signals rather than automatic monitoring of other apps or Notification Center.

## Screenshots

All nine screenshots below are from LogoGlow v1.1.3 in macOS Dark appearance. Click any image to open the full-size screenshot.

### Main controls

Adjust brightness, choose effects, play Morse Code and manage activity modes.

| Brightness & lid lighting | Effects & Morse Code | Activity & advanced |
| :---: | :---: | :---: |
| <a href="docs/screenshots/main-controls.webp"><img src="docs/screenshots/main-controls.webp" width="230" alt="LogoGlow - Brightness & lid lighting"></a> | <a href="docs/screenshots/effects-morse.webp"><img src="docs/screenshots/effects-morse.webp" width="230" alt="LogoGlow - Effects & Morse Code"></a> | <a href="docs/screenshots/activity-advanced.webp"><img src="docs/screenshots/activity-advanced.webp" width="230" alt="LogoGlow - Activity & advanced"></a> |

### Customization

Use the sliders icons to open dedicated mode editors. Music has five response styles; Pattern and Notifications offer waveform and timing controls.

| Music | Pattern Studio | Notifications |
| :---: | :---: | :---: |
| <a href="docs/screenshots/music.webp"><img src="docs/screenshots/music.webp" width="230" alt="LogoGlow - Music"></a> | <a href="docs/screenshots/pattern.webp"><img src="docs/screenshots/pattern.webp" width="230" alt="LogoGlow - Pattern Studio"></a> | <a href="docs/screenshots/notifications.webp"><img src="docs/screenshots/notifications.webp" width="230" alt="LogoGlow - Notifications"></a> |

### Built-in Mode Guide

Open the question mark to browse expandable instructions, mode-specific options and diagnostics.

| Essentials & lid lighting | Effects & activity | Advanced & diagnostics |
| :---: | :---: | :---: |
| <a href="docs/screenshots/guide-essentials.webp"><img src="docs/screenshots/guide-essentials.webp" width="230" alt="LogoGlow - Essentials & lid lighting"></a> | <a href="docs/screenshots/guide-effects-activity.webp"><img src="docs/screenshots/guide-effects-activity.webp" width="230" alt="LogoGlow - Effects & activity"></a> | <a href="docs/screenshots/guide-advanced.webp"><img src="docs/screenshots/guide-advanced.webp" width="230" alt="LogoGlow - Advanced & diagnostics"></a> |

## Detailed documentation

The sections below retain the complete build instructions, feature behavior, customization options, privacy details, safety limitations and developer commands.

## What's new in 1.1.5

- Launch at Login is enabled by default: the first launch from Applications attempts registration once, subject to macOS approval.
- Existing registrations are left intact. Upgrades from earlier versions with no saved default-registration marker receive the same one-time default attempt, even if the old item was off. Turn it off to opt out; LogoGlow will not automatically register it again after that.
- A mounted DMG or build-folder launch does not consume the one-time attempt. If registration fails, the main menu displays the error and the user can retry manually. The toggle reflects actual macOS registration, not a simulated enabled state.

## What's new in 1.1.4

- Launch at Login now checks the installed application location, refreshes macOS registration status while the panel is visible and on activation, and distinguishes approval pending from a failed registration.
- Pending approvals and registration errors appear next to the login switch, with an Open Login Items button. A pending item is shown as switched on with an approval notice; it will not launch until macOS approves it.
- Install the DMG copy into `/Applications` or `~/Applications`, eject the DMG, quit older copies, and open the installed app before managing the switch. If macOS refuses registration, use System Settings > General > Login Items & Extensions > Open at Login to add the installed application manually if permitted. No automatic fallback or security bypass is installed.
- Ad-hoc signing remains unchanged; login registration for a downloaded copy is subject to macOS approval and must be tested on a Mac. The screenshots below still show v1.1.3.

## What's new in 1.1.3

- The master LogoGlow power switch is visible only on the main controls page. Music, Pattern, Notifications and the Mode Guide retain their title and back navigation without the master switch. Lighting state and mode-specific controls are unchanged.

## What's new in 1.1.2

- Solid filled LED bulb menu bar symbol, with a filled standard bulb fallback. macOS supplies the menu bar tint. The Finder/DMG icon and all lighting behavior are unchanged.

## What's new in 1.1.1

- New minimalist black MacBook icon with white backlight and a glowing Apple logo. The 1024 px PNG master and multi-resolution ICNS are included in `Resources/`; the build and DMG scripts install the ICNS automatically.
- Lighting behavior and preferences are unchanged from 1.1.0.

## What's new in 1.1.0

- Optional **Follow Screen Brightness** switch below the main brightness slider, replacing the old minimum-only switch. Off by default (old preference is not migrated). With it on, the built-in screen brightness is sampled every 0.25 seconds; brightness keys, Control Center and automatic display adjustment change the logo target in Steady and the ceiling for other effects. The slider shows the linked level and is disabled while linked; turning the switch off restores the saved independent slider. At 0.5% or below the logo temporarily switches off; at 2% or above it resumes. Missing samples retain the last valid reading, or the manual level before the first reading. Manual Off, Smart darkness and native Automatic mode retain priority. Closed-lid lighting uses manual brightness and its existing safeguards. The screen level is read, not changed. Quitting releases temporary Off; manual Off remains persistent. Hardware restrictions and fade latency can limit actual output.


- Retained from 1.0.8: audio-only Core Audio taps replace the old screen-recording permission path. A live input meter and status distinguish device startup from usable audio. Requires macOS 14.2+ and a current macOS SDK.

- Use the sliders icon beside Pattern, Notifications or Music to open that mode directly. The question mark still opens the full Mode Guide. The main menu retains single-line toggles.
- Pattern: seven editable waveforms, cycle, minimum and peak brightness, saved pattern presets and a Play pattern button.
- Notifications: eight light styles, cycle, minimum, peak and alert duration (2–20 seconds); Test light previews locally without granting script access.
- Morse Code: dedicated main-menu section with inline text field, circular Play/Stop and Repeat buttons. New installations start with SOS and one-shot playback. Saved preferences are retained. The Mode Guide retains notation and adjustable dot duration.
- Music: selected mode remains on while waiting for authorization or recovering from capture errors. A separate status and Retry audio button distinguish selection from active audio capture. The old v1.0.5 disclosure closure compiler fix is preserved.

## Build and install on your Mac

1. Quit previous LogoGlow and any other logo utility. Select Automatic first if the old app is holding a fade. Avoid running two controllers together.
2. Extract the ZIP, type `cd ` in Terminal, drag the extracted `LogoGlow-v1.1.5` folder onto Terminal, then press Return.
3. Install Apple command-line tools if not already installed: `xcode-select --install`.
4. Build and open:

```sh
bash build.sh && open build/LogoGlow.app
```

For a drag-and-drop DMG instead:

```sh
bash package.sh
open dist/LogoGlow-1.1.5-$(uname -m).dmg
```

Drag LogoGlow into Applications and replace an older copy after quitting it. The build is native to the Mac's architecture, with local ad-hoc signing (not Developer ID signed/notarized). No actual macOS binary or DMG is included in the ZIP. Do not disable Gatekeeper or SIP. The app declares macOS 14.2 as its minimum deployment version, but physical effects require compatible hardware and the relevant private API. If the compiler reports an error, preserve the complete Terminal output for debugging.

## Refined toggle-based menu (1.1.0)

The header has a master LogoGlow switch and a **? Mode Guide** button. The main menu has single-line, mutually exclusive mode toggles, a compact Morse Code player, a percentage-free logo preview, a brightness slider, Launch at Login and Quit. Activity and Advanced collapse by default. No descriptions or expanded mode controls appear after toggling. A compact clickable lid-status icon and essential error messages remain for troubleshooting and safety.

The old Settings page is removed. Click **?** for the Mode Guide: every mode has an expandable description and, where applicable, its own controls. When opened, the guide expands the active mode. The back arrow returns to the main menu. The app follows system Light/Dark appearance. Turning an effect off returns to Steady (Automatic if advanced hardware is unavailable). Manual Off persists, and audio capture does not resume on relaunch. Agents is replaced by Morse Code, retaining 17 modes in total. Legacy agent selection and saved agent presets migrate to Steady.

## Lighting modes

| Mode | Behavior |
| --- | --- |
| Steady | Adjustable logo brightness using an independent mapping and fade level; optionally follows the built-in display. |
| Off | Persistent manual off; stays off after quitting. |
| Breathe | Default 5-second cycle; adjustable 3–10 seconds; nonzero trough. |
| Battery | Brightness follows remaining battery charge. |
| Mic | Room sound envelope; requires microphone access. |
| Music | System audio with Adaptive, Bass, Rhythm, Ambient and Drop response styles; adjustable strength and brightness ceiling. |
| Morse Code | Converts editable text into dots and dashes; adjustable dot length, repeating or one-shot playback. |
| Charging | Breathes while charging, steady on AC when not charging, dim when unplugged. |
| Performance | Total CPU utilization from Mach counters; not GPU utilization. |
| Heartbeat | Soft double-pulse curve. |
| Pattern | Seven patterns: Breathe, Heartbeat, Wave, Double pulse, Single pulse, Slow rise, Beacon. Set cycle duration, minimum of peak and peak of the main brightness ceiling. |
| Focus | 1–120 minute timer; dims over the session and softly pulses briefly on completion. |
| Progress | Explicit local integration reports progress 0–1; dim while waiting. |
| Meeting | Explicit local integration reports meeting state; dim while waiting. |
| Notifications | Eight customizable light styles; 2–20 second alert duration; explicit local integration, no Notification Center monitoring. |
| Smart | Priority rules (below). |
| Automatic | Restore Apple's normal lighting behavior. |

All animations are approximations using hardware fades. The live preview reflects the fade factor, not calibrated physical luminance; no percentage is displayed on the preview. Ambient safety limits, protected system states, zero screen brightness, or true sleep can override logo brightness. There is no RGB hardware control. Fast beat or pattern timing can lag due to hardware latency; no rapid strobe is included.

## Mode Guide and mode-specific options

- **Launch at login:** uses Apple's `SMAppService`. If approval is required, enable LogoGlow in System Settings > General > Login Items. Install the app in Applications first.
- **Steady / global keyboard shortcut:** opt-in Option-Command-L toggles between Off and the previous mode in the current session. Registration can fail if another app uses the shortcut. It does not monitor typing or request Accessibility.
- **Appearance:** follows the macOS system appearance automatically; the separate appearance picker is removed.
- **Pattern / Presets:** save up to 50 named pattern/brightness configurations; apply, delete, import or export JSON. Imported data is range-validated. Older valid presets, including Morse presets, can still be loaded. Presets do not include script permissions or login items. Music response style is a separate preference.
- **Smart:** opt-in by choosing Smart mode. Priority: critical battery (<=5%, unplugged) turns the logo off; quiet hours (23:00–07:00, configurable on/off) turn it off; low battery (<20%, unplugged) dims; charging (if enabled); otherwise foreground-app brightness or Steady. Manually choosing another mode exits Smart. Smart's temporary dark state is restored to normal lighting when quitting cleanly; manual Off remains off. No microphone or system-audio capture starts automatically from Smart. The rules do not watch music playback or infer meeting activity.
- **Smart / foreground app rules:** enter a bundle identifier, e.g. `com.apple.Safari`, choose brightness, Add. Applies only as a Smart fallback after higher-priority rules. No foreground-app history is stored. To find an app bundle ID, use `osascript -e 'id of app "Safari"'` (replace Safari as needed).
- **Lit with Lid Closed / Sleep Light:** separate opt-in toggles on the main menu; status and instructions in the guide; see limitations below.
- **Diagnostics:** copy hardware mapping, fade state, selected mode and status for troubleshooting.

## Independent brightness and recovery

The controller reads the original `LEPWMBrightnessNitsMapping`, saves it in app preferences, installs a flat mapping, and requests DisplayServices to rewrite the existing built-in display brightness unchanged so CoreBrightness refreshes its mapping. The desired LED level is set with a hardware fade factor. It does not deliberately change your screen brightness. Mapping feedback is checked (`PWMNitsPreRestriction`); if it cannot be installed or confirmed, the controller falls back to Automatic instead of claiming independent control. The original mapping is restored when pausing, selecting Off/Automatic or quitting. If an unknown flat mapping is already installed and no backup exists, the app refuses to guess a factory calibration. Quit other LED controllers and reboot first.

If brightness still follows the screen, use Mode Guide > Copy diagnostics. Keep ambient light constant when testing. Physical LED output can be inspected with `ioreg -r -n bklb-backlight@0 -w0` (read only). If stuck after a crash or force quit, reopen LogoGlow, choose Automatic, quit normally, and restart if necessary. Apple's documented manual commands are `sudo defaults delete com.apple.CoreBrightness LEBacklightMode` (restore default) and `sudo defaults write com.apple.CoreBrightness LEBacklightMode -int 0` (off). These affect all accounts; LogoGlow does not run them. Use them only if needed and with Apple's guidance.

## Lit with Lid Closed and Sleep Light

- **Lit with Lid Closed:** maintain selected steady brightness. Toggle on with the lid open; the app prepares itself on AC or battery. No additional power switch or Start session button.
- **Sleep Light:** gentle five-second breathing; takes priority if both switches are on. It uses the same automatic power policy.
- **First upgrade:** previous lid preferences are reset to Off once, because earlier versions did not automatically override lid sleep. Enable the desired switch again. New preferences are saved and can prepare automatically on later launches if eligible.
- **External display:** no special helper is needed if macOS already keeps the Mac awake in closed-display mode. Both power sources are accepted; normal macOS display/sleep restrictions still apply.
- **Standalone (experimental):** select Steady or an effect, enable the lid switch, and wait for **Ready** with the lid open. Lock manually if needed, then close the lid on a desk. The helper automatically prepares for the next closure after reopening, if still enabled and eligible. Turning both lid switches off or switching to master Off or Automatic ends the helper. Connecting or disconnecting the charger alone does not end it. It requires a known power source, at least 20% battery, and a safe thermal state. A session lasts up to 30 minutes from preparation, not closure. After timeout or failure while open, toggle lid lighting off and on to retry; there is no indefinite lease renewal. Battery use drains more power because the Mac remains awake.

The separate `LogoGlowLidGuard` executable uses two IOPM assertions and the undocumented root-domain clamshell sleep switch, following documented reverse-engineering of [LogoLight](https://github.com/Ark0N/LogoLight/blob/main/docs/corebrightnessd.md) and [Apple XNU](https://github.com/apple-oss-distributions/xnu/blob/main/iokit/Kernel/RootDomainUserClient.cpp). This is a temporary system-wide lid-sleep override, not true sleep lighting. It needs no sudo, persistent `pmset` changes, privileged helper or SIP changes. The guard requires a heartbeat from the app; it attempts cleanup on pipe EOF, missing heartbeat, time limit, unknown power source, low/unknown battery, serious thermal pressure, or display attachment. Normal app exit, actual sleep, master Off, and reopening the lid also end the temporary session. The app attempts emergency cleanup if the helper exits abnormally and blocks further preparation if cleanup fails. The guard avoids clearing the shared sleep bit if an external display is online, so ordinary clamshell mode can continue. Do not run competing lid-sleep utilities during a session. If both processes are forcibly killed, or cleanup fails, restart before transporting the Mac. Never close the Mac in a bag while lid lighting is enabled. Lock the screen manually if needed; overriding lid sleep can change normal lock behavior.

The controller preserves an already-applied brightness map through lid closure, re-applies the logo-specific clamshell override while eligible, and keeps the keyboard dark. Both modes remain dependent on the private CoreBrightness interface, power management, and LED hardware limits. True sleep turns off the LED. Actual Mac compilation and tests are pending; automatic preparation alone does not prove the previous physical LED failure is fixed. If the light fails, reopen the lid, disable both switches, choose Automatic and copy diagnostics from the Mode Guide. If sleep behavior is abnormal, restart the Mac. Preview the breathing effect for ten seconds in Mode Guide > Lid lighting with the lid open.

## Audio privacy and permissions

Mic mode uses AVAudioEngine and requires microphone permission. Music uses Core Audio process taps (macOS 14.2 or later) and needs System Audio Recording permission only; no screen capture is used. Audio stays in memory; no recordings or transmissions. Switching modes, locking the screen or entering normal sleep stops capture. Music response styles are heuristic: Bass follows low-frequency energy, Rhythm estimates recurring onsets, Ambient follows overall energy, Drop accents large onsets after buildup, Adaptive combines features. Protected media or inaccessible audio routes may not be captured. Synchronization is subject to hardware fades; explicit delay calibration is not implemented. If denied, grant access in System Settings > Privacy & Security and reopen as needed.

## Music permission troubleshooting

1. Quit all previous copies of LogoGlow. Install the new app in /Applications and launch that copy consistently.
2. Enable Music and allow System Audio Recording when macOS asks. Core Audio requests permission itself, without screen capture preflight calls.
3. Play a song and open the Music editor. The input level and status distinguish no callbacks, silence and receiving audio. Silence alone cannot establish whether permission was denied.
4. Check System Settings > Privacy & Security > Screen & System Audio Recording, including the system-audio-only section if shown. Quit and reopen if macOS asks, select Music again, or click Retry audio. Do not disable system security or grant unrelated microphone access.
5. If music is audible but the input meter stays empty, copy diagnostics and note the output device and macOS version. If the meter responds but the logo does not, check Steady mode and the independent mapping status. Ad-hoc builds may need new permission when replaced.

Apple reference: https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps

## Pattern and Notifications editors

Open the sliders icon next to Pattern or Notifications (expand Activity for Notifications). Select a waveform from the menu. Adjust cycle duration (2–15 s), minimum as a percentage of the peak, and peak as a percentage of the main slider. Hardware fades have an approximately 2% lower bound; brightness is not calibrated physical luminance. The graph shows one normalized cycle; the logo preview shows the live fade factor. Click Play pattern to activate the configured pattern; changes apply live when selected. Use Presets to save and load patterns.

Notifications has a separate independent configuration, an additional Steady style and an alert duration of 2–20 seconds. Test light selects Notifications and starts a local preview; Stop test stops that preview. After the alert ends the logo returns to its dim waiting state. A real incoming signal uses its own expiry and the selected alert duration, whichever ends first. The configuration is saved automatically; testing does not enable local scripts or read other apps. Enable the local integration explicitly for actual signals.

## Morse Code

1. Find the dedicated Morse Code section in the main menu, directly below Effects. No separate toggle or editor is required.
2. Type a message (up to 80 normalized characters). Lowercase is converted to uppercase and whitespace normalized. Supported: A–Z, 0–9, spaces, `. , ? ! / - ( ) @ '`. The live notation preview in the Mode Guide shows the text as dots and dashes.
3. Optionally open ? → Morse Code to adjust Dot length (0.60–1.50 seconds, default 0.75); a dash is three times as long. Intra-letter gaps are one unit, letter gaps three, word gaps seven, and the repeat pause seven.
4. Press **Play** (or Return) to validate, save and immediately play the current draft. Invalid text shows an error and does not replace the last valid playback. Stop ends playback and returns to Steady. Click the circular Repeat button (highlighted when enabled) to loop; otherwise playback returns to Steady after one transmission. New installations default to one-shot; previous repeat preferences are retained. Use the main brightness slider to set the peak.

The LED uses near-dark gaps (2% fade factor) instead of repeatedly changing the persistent power mode. The pattern is approximate on physical hardware: actual timing depends on the private fade interface. Lock/sleep interrupts normal effects; playback restarts from the beginning when eligible again. Closed-lid steady/breathing overrides take precedence. No audio, networking or message transmission beyond the physical light. Avoid flashing around photosensitive people.

## Remove previously installed agent hooks (optional migration)

Agents is no longer a mode, Smart no longer reads agent activity, and the app no longer installs or polls agent hooks. No coding-agent configuration is modified automatically. If you previously connected either agent, stop agent sessions and run the matching cleanup command from the extracted source folder:

```sh
/usr/bin/python3 Migration/remove-legacy-agent-hooks.py claude
/usr/bin/python3 Migration/remove-legacy-agent-hooks.py codex
```

The migration removes only the old LogoGlow hook commands, preserves unrelated configuration and creates backups. Review the changes and restart the affected agents. After both are disconnected, you can manually remove the obsolete `~/Library/Application Support/LogoGlow/Agents` folder. New installations do not need these commands.

## Local CLI / macOS Shortcuts

Enable **Allow local scripts and Shortcuts** in Mode Guide > Local integrations. Run the app. Commands are local single-command mailbox messages and expire after 30 seconds; the app ignores old commands present when enabling control or launching. Wait between commands (at least 0.5 seconds) so the mailbox isn't overwritten before polling. No localhost server, network port, or authentication service. Any process under your user account can write these files, so leave this setting off unless needed.

From source directory:

```sh
/usr/bin/python3 Hooks/logoglowctl.py mode Steady
/usr/bin/python3 Hooks/logoglowctl.py mode "Morse Code"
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

Progress updates should be sent periodically; meeting active must be refreshed before TTL expires. Notification effects last for the configured 2–20 seconds, or less if the signal expires sooner (the example uses a 12-second TTL). There is no automatic detection of Zoom, FaceTime, Teams, Notification Center, downloads or exports; the above are explicit integration points. Signal values 0–1, TTL 1–3600 seconds. Local JSON lives in `~/Library/Application Support/LogoGlow/Control`. Disable script control to ignore all incoming signals.

## Simulation and portable tests

```sh
bash test.sh
# After building on macOS, quit the regular app before using simulation:
LOGOGLOW_SIMULATE=1 ./build/LogoGlow.app/Contents/MacOS/LogoGlow
```

Simulation uses separate preferences, does not load/write CoreBrightness or request audio capture, and disables CLI, login and hotkey configuration. It synthesizes levels and power state; it does not simulate a real closed lid. Portable tests cover audio onset/silence, bounded patterns, Smart priority, signal expiration, preset encoding/validation, Python command validation, Morse encoding, timing, validation and legacy hook cleanup, and closed-lid power/display eligibility, standalone AC or battery eligibility, battery, thermal and timeout guards. The Objective-C helper, kernel calls, watchdog cleanup and real sleep transitions cannot be executed on Linux. Swift syntax parse is not macOS type checking. Run `bash build.sh` on macOS to test compilation and `bash package.sh` for the DMG. See `RELEASE_CHECKLIST.md` for hardware acceptance.

## Remaining release gates / scope exclusions

- macOS SDK type checking, physical PROLED hardware validation, audio latency measurements, permission behavior, login item and global shortcut verification, DMG verification on a Mac.
- Developer ID signing and notarization require your Apple Developer credentials. No automated update checker (no release server or signed update feed exists), no GPU meter, no automatic meeting/notification/download detection, no true sleep LED, no native Shortcuts intents or AppleScript dictionary, no audio delay calibration.
- Release candidate uses private CoreBrightness interfaces; future macOS compatibility cannot be guaranteed. Restore Automatic if hardware effects fail. Do not distribute as stable until acceptance checklist passes.

## References

- Apple Support logo control: https://support.apple.com/en-us/149248
- LogoLight (MIT) reverse-engineering notes: https://github.com/Ark0N/LogoLight/blob/main/docs/corebrightnessd.md
- Apple Core Audio taps: https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps
- Apple SMAppService: https://developer.apple.com/documentation/servicemanagement/smappservice
- Backglow feature behavior for comparison: https://backglow.app/
