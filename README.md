<p align="center">
  <img src="docs/app-icon.png" width="120" alt="LogoGlow application icon">
</p>

<h1 align="center">LogoGlow</h1>
<p align="center"><strong>Bring your MacBook Pro's illuminated Apple logo to life.</strong></p>
<p align="center">A native macOS menu bar lighting controller with customizable effects, audio-reactive lighting and manual lighting control.</p>
<p align="center"><strong>English</strong> · <a href="README.zh-TW.md">繁體中文</a> · <a href="README.zh-CN.md">简体中文</a></p>
<p align="center">
  <a href="https://github.com/JarvisLam-LemonCEO/LogoGlow/releases/latest">Download</a> · <a href="#app-functions">Features</a> · <a href="#screenshots">Screenshots</a> · <a href="#personalize-your-menu">Personalization</a> · <a href="#checking-for-updates">Updates</a> · <a href="#music-permission-troubleshooting">Troubleshooting</a>
</p>
<p align="center"><strong>v2.3.1</strong> · macOS 14.2+ · Apple Silicon / compatible illuminated-logo hardware · Free, no subscription</p>

> **Release candidate:** LogoGlow uses undocumented CoreBrightness and lid-control interfaces. The screenshots show the actual v2.3.0 interface, not proof that every physical lighting mode works on every Mac. Music permissions, LED behavior, standalone closed-lid operation and DMG installation require hardware validation. LogoGlow is independent and is not affiliated with Apple or Backglow.

## What's new in LogoGlow v2.3.1

- Added a temporary hardware-off guard for normal closed-lid lighting and sleep. When both lid-lighting options are off, a background wake does not authorize lighting.
- Removed closed-lid brightening/reset commands during cleanup; the selected mode is retained and resumes after a confirmed open lid and awake built-in display.
- Added lid/sleep diagnostics and portable regression tests. No keep-awake assertion is added for normal lighting. Physical verification is still required.

## What's new in LogoGlow v2.3.0

### 12 additional lighting patterns
Aurora, Firefly, Comet, Ocean, Triple Beat, Zen, Staircase, Afterglow, Raindrop, Ember, Pendulum and Cascade. There are now 25 animated patterns, plus Steady where appropriate.

| Pattern | Effect |
| --- | --- |
| Aurora | Overlapping soft waves |
| Firefly | Small bursts of light |
| Comet | Bright pulse with a fading trail |
| Ocean | Rhythmic rising and falling waves |
| Triple Beat | Three pulses followed by a rest |
| Zen | Slow and gentle breathing |
| Staircase | Stepwise brightness increase |
| Afterglow | Quick illumination with a long fade |
| Raindrop | Repeated soft pulses |
| Ember | Subtle flickering glow |
| Pendulum | Balanced triangular cycle |
| Cascade | Successively weaker pulses |

### Upgraded lighting modes
- Music 5.0: 512-point FFT, 16-band live spectrum and spectral-flux-assisted beat detection; retains existing response styles and audio controls.
- Mic 2.0: adjustable noise gate, sensitivity and response time.
- Heartbeat 2.0: adjustable BPM, intensity and single/double/triple rhythm.
- Breathe 2.0: separate inhale, hold and exhale durations.
- Battery 2.0: adjustable 0%, 50% and 100% charge-to-brightness points with interpolation.
- Charging 2.0: separate charging and fully-charged effects; steady when charge is paused.
- Sleep Light 2.0: adjustable brightness and breathing cycle with existing lid safety limits.
- Focus 2.0: single timer or Pomodoro work, short break and long break sessions.
- Countdown 2.0: pause, resume, restart and named timer presets.
- Welcome Light 2.0: separate startup, unlock and lid-opening patterns with shared duration.

New controls are localized in English, Traditional Chinese and Simplified Chinese. Full/Compact customization, tick-free sliders, manual update checking and existing preferences are retained. All physical effects remain subject to hardware fade response and permissions. Test the native build before publishing a stable release.

Open each mode using its sliders icon. The new settings are included in the preference backup. Notifications retains its existing controls and original patterns.


## Installation

### Install the DMG

1. Open the [**Releases** page](https://github.com/JarvisLam-LemonCEO/LogoGlow/releases) and download `LogoGlow-2.3.1-arm64.dmg` if published.
2. Open the disk image and drag LogoGlow into **Applications**. Quit any previous version first.
3. Launch LogoGlow and click the filled lightbulb icon in the menu bar.
4. Enable the master switch and choose a lighting mode. Click **?** for the built-in Mode Guide.

The local build is ad-hoc signed, not Apple-notarized. Do not disable Gatekeeper or SIP. Only install software from a source you trust. If no DMG is attached to the release, use the [source build instructions](#build-and-install-on-your-mac).

## App functions

LogoGlow uses one master switch, an independent brightness slider and clean, mutually exclusive effect toggles. Turning an effect off returns to Steady. Click the sliders icon beside a configurable function for its dedicated editor. The master switch is shown only on the main page. Right-click the menu bar icon for power and pause actions.

| Group | Function | What it does |
| --- | --- | --- |
| Essentials | **Steady / Off** | Choose constant brightness or switch the logo off persistently. |
| Essentials | **Follow Screen Brightness** | Link the logo brightness to the built-in display, including the F1/F2 brightness keys; turn it off to restore manual control. |
| Essentials | **Battery** | Adjustable battery-to-brightness curve. |
| Essentials | **Charging** | Separate charging and fully-charged patterns; steady when paused, dim when unplugged. |
| Lid lighting | **Lit with Lid Closed** | Keeps the logo steady while the closed Mac remains awake, on AC or battery, subject to safety limits. Experimental. |
| Lid lighting | **Sleep Light** | Gentle breathing with the lid closed while the Mac remains awake. Experimental; not true sleep lighting. |
| Effects | **Breathe** | Adjust inhale, hold and exhale durations. |
| Effects | **Heartbeat** | Adjustable BPM, intensity and single/double/triple rhythm. |
| Effects | **Music** | Reacts to system audio, beats, buildup and drops; five response styles, frequency-band gains, estimated BPM, delay, silence handling and saved audio presets. |
| Effects | **Mic** | Ambient sound with noise gate, sensitivity and response settings; microphone permission required. |
| Effects | **Pattern** | Twenty-five animated waveforms, adjustable timing and brightness, named presets and JSON import/export. |
| Morse Code | **Morse Code player** | Enter a message, press Play/Stop and optionally repeat. Adjust timing with the Morse Code sliders button. |
| Lighting options | **Night Mode** | Scheduled brightness ceiling; preserves the current effect. |
| Lighting options | **Welcome Light** | Separate patterns for startup, unlock and lid opening. |
| Lighting options | **Lock Light** | Configurable effect while locked and awake, without preventing sleep. |
| Activity | **Countdown** | Hours, minutes and seconds, pause/resume/restart and saved presets. |
| Activity | **Performance** | Reflects CPU utilization. |
| Activity | **Focus** | Single timer or Pomodoro work and break sessions. |
| Activity | **Progress** | Reflects progress reported by a trusted local script or Shortcut. |
| Activity | **Meeting** | Glows when a local integration reports an active meeting. |
| Activity | **Notifications** | Custom light styles, duration and brightness for local notification signals; includes a Test light button. |

**Additional controls:** Launch at Login, customizable Option–Command shortcut, menu bar icons, system Light/Dark appearance, English / Traditional Chinese / Simplified Chinese, lighting profiles, preference import/export, temporary pause, searchable Mode Guide and hardware diagnostics. Audio analysis is local; the app does not record or transmit audio. Progress, Meeting and Notifications require explicit local signals rather than automatic monitoring of other apps or Notification Center.

## Screenshots

These 23 original, unique screenshots show LogoGlow **v2.3.0** in macOS Dark appearance. Click a thumbnail to open the original 844 × 1544 PNG. The Full menu is shown at three scroll positions. The Chinese README pages share these English-interface screenshots; localized captions are provided. The screenshots document the interface, not physical LED performance or hardware compatibility.

### Main menu — Full

| Brightness and lid lighting | Lighting options and effects | Morse Code and Activity |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/full-essentials.png"><img src="docs/screenshots/v2.3.0/full-essentials.png" width="230" alt="LogoGlow v2.3.0 — Brightness and lid lighting"></a> | <a href="docs/screenshots/v2.3.0/full-effects.png"><img src="docs/screenshots/v2.3.0/full-effects.png" width="230" alt="LogoGlow v2.3.0 — Lighting options and effects"></a> | <a href="docs/screenshots/v2.3.0/full-activity.png"><img src="docs/screenshots/v2.3.0/full-activity.png" width="230" alt="LogoGlow v2.3.0 — Morse Code and Activity"></a> |

### Compact menu and personalization

| Compact mode | Customize Compact Menu | App Settings |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/compact-menu.png"><img src="docs/screenshots/v2.3.0/compact-menu.png" width="230" alt="LogoGlow v2.3.0 — Compact mode"></a> | <a href="docs/screenshots/v2.3.0/customize-compact-menu.png"><img src="docs/screenshots/v2.3.0/customize-compact-menu.png" width="230" alt="LogoGlow v2.3.0 — Customize Compact Menu"></a> | <a href="docs/screenshots/v2.3.0/app-settings.png"><img src="docs/screenshots/v2.3.0/app-settings.png" width="230" alt="LogoGlow v2.3.0 — App Settings"></a> |

### Power and lid lighting

| Battery 2.0 — brightness curve | Charging 2.0 — separate effects | Sleep Light 2.0 |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/battery.png"><img src="docs/screenshots/v2.3.0/battery.png" width="230" alt="LogoGlow v2.3.0 — Battery 2.0 — brightness curve"></a> | <a href="docs/screenshots/v2.3.0/charging.png"><img src="docs/screenshots/v2.3.0/charging.png" width="230" alt="LogoGlow v2.3.0 — Charging 2.0 — separate effects"></a> | <a href="docs/screenshots/v2.3.0/sleep-light.png"><img src="docs/screenshots/v2.3.0/sleep-light.png" width="230" alt="LogoGlow v2.3.0 — Sleep Light 2.0"></a> |

### Scheduled and event lighting

| Night Mode | Welcome Light 2.0 | Lock Light |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/night-mode.png"><img src="docs/screenshots/v2.3.0/night-mode.png" width="230" alt="LogoGlow v2.3.0 — Night Mode"></a> | <a href="docs/screenshots/v2.3.0/welcome-light.png"><img src="docs/screenshots/v2.3.0/welcome-light.png" width="230" alt="LogoGlow v2.3.0 — Welcome Light 2.0"></a> | <a href="docs/screenshots/v2.3.0/lock-light.png"><img src="docs/screenshots/v2.3.0/lock-light.png" width="230" alt="LogoGlow v2.3.0 — Lock Light"></a> |

### Breathing and audio effects

| Breathe 2.0 | Heartbeat 2.0 | Music 5.0 — FFT spectrum |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/breathe.png"><img src="docs/screenshots/v2.3.0/breathe.png" width="230" alt="LogoGlow v2.3.0 — Breathe 2.0"></a> | <a href="docs/screenshots/v2.3.0/heartbeat.png"><img src="docs/screenshots/v2.3.0/heartbeat.png" width="230" alt="LogoGlow v2.3.0 — Heartbeat 2.0"></a> | <a href="docs/screenshots/v2.3.0/music.png"><img src="docs/screenshots/v2.3.0/music.png" width="230" alt="LogoGlow v2.3.0 — Music 5.0 — FFT spectrum"></a> |

### Microphone, patterns and Morse Code

| Mic 2.0 | Pattern — waveform editor | Morse Code |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/mic.png"><img src="docs/screenshots/v2.3.0/mic.png" width="230" alt="LogoGlow v2.3.0 — Mic 2.0"></a> | <a href="docs/screenshots/v2.3.0/pattern.png"><img src="docs/screenshots/v2.3.0/pattern.png" width="230" alt="LogoGlow v2.3.0 — Pattern — waveform editor"></a> | <a href="docs/screenshots/v2.3.0/morse-code.png"><img src="docs/screenshots/v2.3.0/morse-code.png" width="230" alt="LogoGlow v2.3.0 — Morse Code"></a> |

### Timers and notifications

| Focus 2.0 — Pomodoro option | Countdown 2.0 — timer presets | Notifications (unchanged) |
| :---: | :---: | :---: |
| <a href="docs/screenshots/v2.3.0/focus.png"><img src="docs/screenshots/v2.3.0/focus.png" width="230" alt="LogoGlow v2.3.0 — Focus 2.0 — Pomodoro option"></a> | <a href="docs/screenshots/v2.3.0/countdown.png"><img src="docs/screenshots/v2.3.0/countdown.png" width="230" alt="LogoGlow v2.3.0 — Countdown 2.0 — timer presets"></a> | <a href="docs/screenshots/v2.3.0/notifications.png"><img src="docs/screenshots/v2.3.0/notifications.png" width="230" alt="LogoGlow v2.3.0 — Notifications (unchanged)"></a> |

### Updates and Mode Guide

| Manual Updates | Searchable Mode Guide |
| :---: | :---: |
| <a href="docs/screenshots/v2.3.0/updates.png"><img src="docs/screenshots/v2.3.0/updates.png" width="230" alt="LogoGlow v2.3.0 — Manual Updates"></a> | <a href="docs/screenshots/v2.3.0/mode-guide.png"><img src="docs/screenshots/v2.3.0/mode-guide.png" width="230" alt="LogoGlow v2.3.0 — Searchable Mode Guide"></a> |

Previous screenshots remain in `docs/screenshots/` and [`docs/screenshots/v2.2.7/`](docs/screenshots/v2.2.7/) for historical reference. The v2.3.0 upload contains two identical Compact customization captures; only one is displayed. The Full menu customization editor is documented in the personalization section below, but no new dedicated screenshot of it was supplied.


## Personalize your menu

| Feature | How to use it |
| --- | --- |
| Full / Compact | Select directly below the main header. Both layouts use the same row heights, spacing, icons and logo preview. Compact displays up to six chosen lighting functions. |
| Full menu arrangement | Gear → Customize Main Menu. Drag a grip or function name to move a row, and use the checkbox to hide or show it. |
| Compact arrangement | Gear → Customize Compact Menu (or the button on the Compact main page). Select up to six functions; uncheck one before selecting another. Drag to change order. |
| Animated reordering | Press and hold a grip or name, then move vertically. The dragged card follows the pointer and surrounding rows animate; release to save. Reduce Motion is respected. |
| Live preview | Shows current logo feedback; Pattern and Notifications also have separate on-screen simulations. |
| Mode Guide | Click **?** and search by function name or instruction in English or the selected Chinese language. Click a row to expand instructions. |

Full and Compact arrangements are saved separately. Hiding a row does not disable the underlying lighting function. Use Full to reach active controls omitted from Compact. The master switch, brightness slider and app-wide controls do not count toward the six-function limit.

## Checking for updates

Open **Gear → Updates → Check now**. If a newer stable release is available, LogoGlow displays an update indicator, release notes and an Update button that opens the corresponding GitHub release in your browser. Download and install the DMG manually. No background checks, pre-releases, automatic installation or GitHub access token are required.

The checker prefers the small [release information file](https://github.com/JarvisLam-LemonCEO/LogoGlow/releases/latest/download/LogoGlow-update.json) and uses the GitHub REST API as a fallback. If GitHub temporarily limits API requests, use **Open releases** to visit the download page directly. Users of older API-only builds may need to install a newer release manually once.

### Publishing a release (maintainers)

Build and test on a compatible Mac, then run `bash package.sh && open dist`. Attach **all three** generated files to the same GitHub release:

- `LogoGlow-2.3.1-arm64.dmg` — Apple Silicon installer.
- `LogoGlow-2.3.1-arm64.dmg.sha256` — checksum.
- `LogoGlow-update.json` — version, installer information and in-app release notes. Keep this filename unchanged.

Edit `release-notes.md` before packaging. Use the matching tag `v2.3.1`, publish as a regular release only after testing, and select **Set as latest release**. The manifest describes the intended installer; it is not a cryptographic signature or independent proof of upload. The repository address is already configured for the default build. GitHub CLI is not needed.

## Detailed documentation

The sections below retain the detailed build instructions, feature behavior, privacy details, safety limitations and developer commands. Release-history entries describe the behavior at the time of each release; later versions supersede earlier behavior.

## What's new in 2.2.7 — Clean sliders

- Removed native tick marks from every adjustment slider, including Breathe, Music, Morse Code, Night Mode, Welcome Light, Lock Light, Pattern and Notifications. The main brightness slider remains continuous and tick-free.
- Existing adjustment ranges, increments, values and accessibility labels are preserved. Full and Compact share the same controls.

## What's new in 2.2.6 — Native drag tracking fix

- Both menu editors use direct AppKit mouse tracking instead of system drag-and-drop payloads. Press and hold the grip or name, then move vertically. The highlighted card follows the pointer; other rows animate into the preview positions.
- Release the mouse to save the new order. Selection checkboxes are separate, Compact remains limited to six, and opening another page discards an unfinished preview.
- Edge scrolling is attempted through the enclosing native scroll view; use the scroll wheel or trackpad if automatic scrolling is unavailable. Test the actual menu-bar popover on macOS before publishing.

## What's new in 2.2.5 — Consistent layout and animated reordering

- Compact uses the same full-size icons, rows, spacing, preview and panel height as Full. It still displays at most six selected lighting functions.
- In either customization page, drag a card over another to move it immediately into the target slot. Other cards animate into their new positions; the moving card has a blue outline and direction arrow. Release to finish. Each hover move is saved, including moves made before an interrupted drag. Checkboxes remain independent.
- Reduce Motion disables the transition animation while preserving reordering and direction cues.

## What's new in 2.2.4 — Independent compact menu

- Choose **App Settings → Customize Compact Menu**, or use the customization button on the Compact main page. Select zero to six lighting functions from the full catalog. Uncheck one before selecting a seventh.
- Drag the rounded cards to reorder; checked functions appear in that order. The compact editor's reset restores Follow Screen Brightness, Battery, Charging, Breathe, Music and Pattern.
- Full and Compact order/visibility are stored independently, including in preference backups. Existing Full settings are unchanged; older preferences get the six default compact functions.
- Compact never adds a seventh function, even if another mode is active. The Full selector and an explicit shortcut expose hidden active controls, including lid safety switches. Hiding a function does not disable it.
- The master switch, brightness slider, preview, layout selector and app-wide controls do not count as lighting function slots.

## What's new in 2.2.3 — Main menu navigation

- Full / Compact is now selected directly below the main header; settings and guide pages retain full-size layout regardless of the selection.
- Click anywhere on a settings or guide section header to expand or navigate. Interactive controls inside expanded sections remain independent.
- Reorder with rounded individual row cards, six-dot handles, trailing visibility checkboxes and blue drop highlighting. Drag the handle or label, not the checkbox.
- Existing menu order, visibility, density, translations and manifest-based update checking remain compatible.

## What's new in 2.2.2 — Update reliability

- Update checks prefer `releases/latest/download/LogoGlow-update.json`, a small public release asset that does not use the REST API quota. The manifest describes the publisher's installer and contains release notes. It is not a signature or an independent verification that the DMG was uploaded.
- `bash package.sh` creates the DMG, SHA-256 checksum and `dist/LogoGlow-update.json`. Upload all three to the same tested stable release, using the matching tag and **Set as latest release**. Keep the JSON filename unchanged. Edit `release-notes.md` before packaging to match the release description.
- Older releases without a valid manifest fall back to the REST API. HTTP 403/429 responses enforce a persisted API retry deadline using GitHub's headers. The release asset can still be checked manually during this cooldown.
- Open releases is always available, even if the update check fails. Updates remain manual; no tokens, background checks, pre-releases or automatic installation.
- The static path follows GitHub's designated latest release; the API fallback still compares up to 100 releases. Publish matching manifests only on stable releases with their DMG attached.

## What's new in 2.2.1 — Compact layout & navigation

- **Full / Compact:** Use the Full / Compact selector on the main page (moved in v2.2.3). At this release Compact used a shorter panel and preview, smaller icons and tighter spacing; v2.2.5 subsequently unified its sizing with Full. Full restores the grouped default or your custom order. Layout choice is saved separately from order and visibility; backups include it. Existing preferences default to Full. Active lighting and lid safety controls remain visible.
- **Drag and drop:** Drag the six-dot handle to the top half of a target row to insert before it or the bottom half to insert after it. The destination highlights during dragging. Checkboxes still control visibility. VoiceOver retains named move actions without on-screen arrows. Restore default menu resets order and visibility, not density.
- **Searchable Mode Guide:** Use the search box at the top of the question-mark page. Matches include titles, section names and instructions in English and the selected language. Results show instructions directly; clear the search to return to the grouped guide.
- New labels and instructions are localized in Traditional and Simplified Chinese. The manual stable-release update checker remains unchanged.

## What's new in 2.2.0 — Personalization & Release Notes

- **Customize Main Menu:** App Settings → Customize Main Menu. Drag the row handles to reorder all optional rows and checkboxes to hide inactive functions. The default layout retains its original groups; a customized layout uses a single ordered group. The active mode and active modifiers (including closed-lid controls) stay visible for safe control. Reset restores the default arrangement. Preferences persist and are included in JSON backups.
- **Live animated preview:** The main preview follows the LED feedback, with isolated preview updates and smoothing. Pattern and Notifications editors also have clearly labeled on-screen animated simulations that do not write to hardware. Disable previews in Customize Main Menu.
- **Restore previous mode:** Saved mode and Off state restore on startup. Focus and Countdown return idle (timers are not restarted). One-shot Morse does not replay; a repeating message may restart. Music resumes if a prior capture succeeded; otherwise use Retry audio. Mic resumes only with existing permission; otherwise toggle it explicitly. Hardware recovery remains possible.
- **Chinese localization:** Expanded Traditional and Simplified Chinese translations across the guide, editors, menus, dialogs, tooltips and known status messages; OS permissions and errors follow system language, release notes remain as published.
- **In-app release notes:** Manually check App Settings → Updates. If a newer stable release has an uploaded DMG, its notes are displayed below Update. Notes are untrusted plain text, capped at 12,000 characters, with no embedded remote media or executable content. Clicking Update opens the exact release. No automatic checks, pre-releases or automatic installation.

## What's new in 2.1.5 — Streamlined controls and manual updates

- A dedicated Updates page under App Settings has its own icon, installed version, last-check time, and in-app notification when a newer stable DMG is available. The publisher account name is not shown in the interface.
- Select Check now to query GitHub. No checks occur at launch or in the background; drafts and pre-releases are ignored. Update opens the exact release page for manual download. A dot appears beside Updates and on the settings gear, and the main footer offers a direct release link when an update is found.
- Only modes with adjustable parameters display a sliders button. Battery, Charging, Follow Screen Brightness, Heartbeat, Mic, Performance, Progress and Meeting no longer have redundant editors. Lit with Lid Closed retains its safety status indicator; Sleep Light retains its preview. The read-only Mode Guide remains available for every mode.
- The optional automatic installation build has been retired; ordinary Developer ID signing and notarization are unchanged. Old update preferences are ignored, including when importing older backups.

## What's new in 2.1.4 — Clean brightness slider

- The main brightness slider uses a continuous range without step tick marks. Screen following and the existing brightness limits are unchanged.

## What's new in 2.1.3 — Update checker reliability

- The publisher repository is embedded in Info.plist and is the default even outside a Git clone. Explicit build overrides remain supported.
- Checks up to 100 recent public releases and compares numeric versions, ignoring drafts and missing/empty DMGs. Only published stable releases are eligible in the current version.
- Displays the installed version, last check time, and HTTP/network errors. Update Available opens the specific release page; installation remains manual.
- Test with a genuinely newer release: a build tagged with its own installed version correctly reports no update. Publish a regular release with a nonempty DMG and a tag such as v2.1.5 only when that build actually exists.

## What's new in 2.1.2 — Navigation and Countdown

- The Mode Guide is now instructional only, including Night Mode, Welcome Light, Lock Light, Countdown, Music 4.0 and the additional patterns.
- Configurable main-menu effect rows have dedicated editors; modes with no adjustable parameters are explained in the Mode Guide. The separate lid-status button also opens the corresponding lid editor. Morse Code retains its inline player and gains a settings button beside its section title.
- App Settings (gear) contains language, icons, shortcut, profiles, preference import/export/reset, local integrations, updates and diagnostics. The master power toggle remains exclusive to the main menu.
- Countdown accepts 00:00:01 through 23:59:59; zero is an editable draft but cannot start. The editor shows a live HH:MM:SS timer, Start/Stop and the completion pattern. Changing pages does not stop the timer. Existing saved minute durations and JSON backups remain compatible.
- Default GitHub update repository: `JarvisLam-LemonCEO/LogoGlow`. Ordinary builds from an extracted ZIP require no repository override.

## Expanded lighting features (v2.1.x)

### Lighting options

- **Night Mode:** independent brightness ceiling during configured hours, including overnight schedules. Start and end at the same hour disables the schedule. Enable in the main menu and configure under the sliders button beside Night Mode.
- **Welcome Light:** configurable short pattern when the app starts, the screen unlocks, or the lid opens. Restores the selected effect afterward.
- **Lock Light:** selected pattern while locked and the system and display remain awake. Does not create a sleep-prevention assertion. Normal sleep, manual Off, screen darkness and safety limits take priority.
- **Countdown:** choose duration (1 second–23 hours 59 minutes 59 seconds, using hours/minutes/seconds) and completion pattern in its editor, then start. Dims as time passes, plays a 12-second completion animation, then returns to a dim idle level. No timer starts just by toggling the mode.
- No Network Activity, Thermal Light, Camera Light, Disk Activity, Smart, or Automatic user-facing modes were added. Existing CPU Performance and closed-lid thermal safeguards are retained.

### Music 5.0

In the Music editor: five response styles, full spectrum/bass/midrange/treble selection, sensitivity and separate band gains (0–2×), an estimated BPM display, beat synchronization switch, positive delay compensation (0–500 ms), three-band live meters and named audio presets. The three band meters are approximate envelopes; Music 5.0 also adds a 512-point FFT and 16-band live graph. Beat estimation is heuristic; delay can only add latency, not predict future audio. Silence behavior offers Steady, Dim and near-off (minimum supported PWM, not a hardware power-off so capture can continue). Audio stays local and is not recorded. Core Audio permission and LED responsiveness still require device testing.

### New pattern selector options

| Pattern | Effect |
| --- | --- |
| Lighthouse | One long, smooth sweep |
| Echo | Fading pulses |
| Candlelight | Gentle irregular-looking variations in a repeatable cycle |
| Ripple | Increasing waves |
| Slow Fade | Bright to dim, then starts a new cycle |
| Twin Wave | Two waves of different brightness |

These original patterns remain available in Pattern, Notifications, Welcome, Lock and Countdown. The twelve v2.3.0 additions are available in Pattern, Charging, Welcome, Lock and Countdown; Notifications retains its original choices (including Steady).

### Personalization

Open **App Settings → Personalization → Appearance & language**. Choose English, Traditional Chinese, Simplified Chinese or system language. App-controlled menu labels, mode editors, guide instructions, tutorial, accessibility labels, preference dialogs and known status messages are localized. System error details and published release notes retain their original language; native system dialogs follow macOS language settings. Select a filled bulb, LED, Apple, sun or moon menu bar symbol. Choose Option–Command plus L/G/B/P/K for the global toggle; registration can fail if already in use. Save named profiles for active mode, brightness, screen follow, pattern, Morse and music configuration. Profiles do not enable permission-sensitive integrations or change lid/lock/night safety policies.

Export/import a validated, versioned JSON preferences file. Import and reset ask for confirmation and quit; reopen LogoGlow to apply. Backup includes saved profiles and tuning; OS permissions and login registration are not automatically restored, and lid keep-awake/local-script control require fresh review. Reset keeps macOS permissions/login registration unchanged. First-launch tutorial is shown in the main menu until dismissed. Right-click/control-click the menu bar icon for power, 15/30-minute pause, resume and quit. The pause uses temporary hardware Off with recovery on resume; sleep remains allowed. Preview UI publishing is limited to roughly eight updates per second; the hardware tick remains unchanged. Energy savings are not measured.

### macOS Shortcuts

Enable **App Settings → Local integrations** before use. In the Shortcuts app create an Open URLs action with one of these URLs (no Python needed):

- `logoglow://toggle`
- `logoglow://brightness?value=50`
- `logoglow://mode?value=Pattern`
- `logoglow://pause?value=15`
- `logoglow://resume`

URL controls require explicit local integration opt-in, and do not select audio capture or Morse. Any local app can invoke them once opted in. The existing CLI remains available.

**Native App Intents (experimental alternate build):** with full Xcode and XcodeGen installed, `LOGOGLOW_NATIVE_SHORTCUTS=1 bash package.sh` generates an Xcode target, builds native Toggle and Brightness actions, checks for App Intents metadata and packages it. Verify the actions in Shortcuts on an installed copy. This alternate build has not been compiled in the Linux validation environment.

## Previous release: 2.0.0 — Professional release candidate

- Removed Smart and Automatic as selectable modes, their Advanced menu section, quiet-hour and foreground-app rules, and their CLI commands. Upgrades migrate old saved selections and presets to Steady without changing explicit Off. Internal native recovery remains available to the controller on failure, not as a mode choice.
- Retains the existing independent brightness slider, screen following, battery/charging, lid lighting, effects, compact Morse player, Activity modes and login controls.
- In **gear → App Settings → Updates**, press **Check now** to check the configured public GitHub repository for its 100 most recent published releases. No background checks, telemetry, authentication token, automatic download or installation. An in-app update notice and a footer link appear only if a newer stable release has a nonempty uploaded DMG. Clicking **Update** opens that exact release page in the browser.
- Suppresses unchanged preview brightness updates and allows a small timer tolerance to reduce unnecessary UI refreshes. Actual energy savings are not measured.
- Clean builds, deep signature verification, DMG SHA-256 checksums and a macOS GitHub Actions build/test workflow. The workflow uploads a test installer as an Actions artifact, not a public release.
- Optional Developer ID hardened-runtime signing and notarization scripts. Signing credentials are not included. Hardware validation and macOS build verification are still required before stable distribution.

### Configure updates and build

The default repository is `JarvisLam-LemonCEO/LogoGlow`, even for an extracted ZIP with no Git metadata. Run `bash package.sh` for the normal build. An explicit environment override or CI repository takes precedence. To override:

```bash
LOGOGLOW_GITHUB_REPOSITORY=YOUR_USERNAME/LogoGlow bash package.sh
```

The placeholder in the optional override must be replaced by a valid `owner/repository`. Invalid explicit repository addresses stop the build. GitHub Actions sets this automatically. The manifest follows the designated latest stable release; if unavailable, the API fallback compares the 100 most recent releases and selects the highest eligible numeric version with an uploaded DMG. Pre-releases and drafts are excluded; publish tags using `vMAJOR.MINOR.PATCH`. Attach the DMG, checksum and update manifest using the GitHub website before publishing; select Set as latest release when appropriate. Users follow the exact release link and install the DMG manually. No Git commands are required to build the default publisher configuration. Do not label untested builds stable simply to make the update checker see them.

### Developer ID distribution (optional)

Follow Apple's Developer ID and notarization instructions to obtain a Developer ID Application certificate, install it in Keychain, and configure a `notarytool` Keychain profile. Then run:

```bash
export LOGOGLOW_GITHUB_REPOSITORY=YOUR_USERNAME/LogoGlow
export LOGOGLOW_SIGN_IDENTITY='Developer ID Application: YOUR NAME (TEAMID)'
export LOGOGLOW_NOTARY_PROFILE='YOUR_KEYCHAIN_PROFILE'
bash notarize.sh
```

The script signs the helper, app and DMG, submits the DMG, staples and validates the ticket, checks Gatekeeper and regenerates the checksum. It does not embed secrets. Do not commit signing credentials. Test the signed build on your own Mac; hardened runtime may restrict the private framework. The regular `bash package.sh` remains available for local ad-hoc testing. The GitHub Actions workflow builds and uploads test artifacts only; release upload remains manual so hardware acceptance cannot be bypassed.

## What's new in 1.1.5

- Launch at Login is enabled by default: the first launch from Applications attempts registration once, subject to macOS approval.
- Existing registrations are left intact. Upgrades from earlier versions with no saved default-registration marker receive the same one-time default attempt, even if the old item was off. Turn it off to opt out; LogoGlow will not automatically register it again after that.
- A mounted DMG or build-folder launch does not consume the one-time attempt. If registration fails, the main menu displays the error and the user can retry manually. The toggle reflects actual macOS registration, not a simulated enabled state.

## What's new in 1.1.4

- Launch at Login now checks the installed application location, refreshes macOS registration status while the panel is visible and on activation, and distinguishes approval pending from a failed registration.
- Pending approvals and registration errors appear next to the login switch, with an Open Login Items button. A pending item is shown as switched on with an approval notice; it will not launch until macOS approves it.
- Install the DMG copy into `/Applications` or `~/Applications`, eject the DMG, quit older copies, and open the installed app before managing the switch. If macOS refuses registration, use System Settings > General > Login Items & Extensions > Open at Login to add the installed application manually if permitted. No automatic fallback or security bypass is installed.
- Ad-hoc signing remains unchanged; login registration for a downloaded copy is subject to macOS approval and must be tested on a Mac. The screenshots at that time showed v1.1.3; the current gallery shows v2.3.0.

## What's new in 1.1.3

- The master LogoGlow power switch is visible only on the main controls page. Music, Pattern, Notifications and the Mode Guide retain their title and back navigation without the master switch. Lighting state and mode-specific controls are unchanged.

## What's new in 1.1.2

- Solid filled LED bulb menu bar symbol, with a filled standard bulb fallback. macOS supplies the menu bar tint. The Finder/DMG icon and all lighting behavior are unchanged.

## What's new in 1.1.1

- New minimalist black MacBook icon with white backlight and a glowing Apple logo. The 1024 px PNG master and multi-resolution ICNS are included in `Resources/`; the build and DMG scripts install the ICNS automatically.
- Lighting behavior and preferences are unchanged from 1.1.0.

## What's new in 1.1.0

- Optional **Follow Screen Brightness** switch below the main brightness slider, replacing the old minimum-only switch. Off by default (old preference is not migrated). With it on, the built-in screen brightness is sampled every 0.25 seconds; brightness keys, Control Center and automatic display adjustment change the logo target in Steady and the ceiling for other effects. The slider shows the linked level and is disabled while linked; turning the switch off restores the saved independent slider. At 0.5% or below the logo temporarily switches off; at 2% or above it resumes. Missing samples retain the last valid reading, or the manual level before the first reading. Manual Off retains priority. Closed-lid lighting uses manual brightness and its existing safeguards. The screen level is read, not changed. Quitting releases temporary Off; manual Off remains persistent. Hardware restrictions and fade latency can limit actual output.


- Retained from 1.0.8: audio-only Core Audio taps replace the old screen-recording permission path. A live input meter and status distinguish device startup from usable audio. Requires macOS 14.2+ and a current macOS SDK.

- Use the sliders icon beside Pattern, Notifications or Music to open that mode directly. The question mark still opens the full Mode Guide. The main menu retains single-line toggles.
- Pattern: seven editable waveforms, cycle, minimum and peak brightness, saved pattern presets and a Play pattern button.
- Notifications: eight light styles, cycle, minimum, peak and alert duration (2–20 seconds); Test light previews locally without granting script access.
- Morse Code: dedicated main-menu section with inline text field, circular Play/Stop and Repeat buttons. New installations start with SOS and one-shot playback. Saved preferences are retained. The Morse Code editor retains notation and adjustable dot duration.
- Music: selected mode remains on while waiting for authorization or recovering from capture errors. A separate status and Retry audio button distinguish selection from active audio capture. The old v1.0.5 disclosure closure compiler fix is preserved.

## Build and install on your Mac

1. Quit previous LogoGlow and any other logo utility. Select Automatic first if the old app is holding a fade. Avoid running two controllers together.
2. Extract the ZIP, type `cd ` in Terminal, drag the extracted `LogoGlow-v2.3.1` folder onto Terminal, then press Return.
3. Install Apple command-line tools if not already installed: `xcode-select --install`.
4. Build and open:

```sh
bash build.sh && open build/LogoGlow.app
```

For a drag-and-drop DMG instead:

```sh
bash package.sh
open dist/LogoGlow-2.3.1-$(uname -m).dmg
```

Drag LogoGlow into Applications and replace an older copy after quitting it. The build is native to the Mac's architecture, with local ad-hoc signing (not Developer ID signed/notarized). No actual macOS binary or DMG is included in the ZIP. Do not disable Gatekeeper or SIP. The app declares macOS 14.2 as its minimum deployment version, but physical effects require compatible hardware and the relevant private API. If the compiler reports an error, preserve the complete Terminal output for debugging.

## Refined toggle-based menu (current behavior)

The header has a master LogoGlow switch and a **? Mode Guide** button. The main menu has single-line, mutually exclusive mode toggles, a compact Morse Code player, a percentage-free logo preview, a brightness slider, Launch at Login and Quit. Activity collapses by default. The former Advanced section has been removed. No descriptions or expanded mode controls appear after toggling. A compact clickable lid-status icon and essential error messages remain for troubleshooting and safety.

Click **?** for the read-only Mode Guide: every mode has an expandable description. Click the sliders button beside a configurable mode to open its dedicated editor; the gear opens App Settings for global preferences and updates. When opened, the guide expands the active mode. The back arrow returns to the main menu. The app follows system Light/Dark appearance. Turning an effect off returns to Steady. If hardware control is unavailable, a private recovery state restores native lighting rather than attempting an unsupported override. Manual Off and the previous lighting mode persist; Music resumes only if capture previously succeeded, and Mic resumes only with existing permission. Timers and one-shot Morse do not automatically restart. Legacy Agents, Smart and Automatic selections and presets migrate to Steady.

## Lighting modes

| Mode | Behavior |
| --- | --- |
| Steady | Adjustable logo brightness using an independent mapping and fade level; optionally follows the built-in display. |
| Off | Persistent manual off; stays off after quitting. |
| Breathe | Adjustable inhale/hold/exhale; nonzero trough. |
| Battery | Adjustable three-point brightness curve. |
| Mic | Noise-gated room sound envelope with adjustable sensitivity and response; microphone access required. |
| Music | System audio with Adaptive, Bass, Rhythm, Ambient and Drop response styles; adjustable strength and brightness ceiling. |
| Morse Code | Converts editable text into dots and dashes; adjustable dot length, repeating or one-shot playback. |
| Charging | Charging and fully-charged patterns; steady when paused, dim when unplugged. |
| Performance | Total CPU utilization from Mach counters; not GPU utilization. |
| Heartbeat | Custom BPM, intensity and rhythm. |
| Pattern | Twenty-five animated patterns including the twelve v2.3.0 additions. Set cycle duration, minimum of peak and peak of the main brightness ceiling. |
| Focus | 1–120 minute timer; dims over the session and softly pulses briefly on completion. |
| Progress | Explicit local integration reports progress 0–1; dim while waiting. |
| Meeting | Explicit local integration reports meeting state; dim while waiting. |
| Notifications | Twenty-five patterns plus Steady; 2–20 second alert duration; explicit local integration, no Notification Center monitoring. |
| Countdown | 1 second to 23 hours 59 minutes 59 seconds; dims during countdown and plays a selected completion effect. |

All animations are approximations using hardware fades. The live preview reflects the fade factor, not calibrated physical luminance; no percentage is displayed on the preview. Ambient safety limits, protected system states, zero screen brightness, or true sleep can override logo brightness. There is no RGB hardware control. Fast beat or pattern timing can lag due to hardware latency; no rapid strobe is included.

## Mode Guide and mode-specific options

- **Launch at login:** uses Apple's `SMAppService`. If approval is required, enable LogoGlow in System Settings > General > Login Items. Install the app in Applications first.
- **Steady / global keyboard shortcut:** opt-in Option-Command-L (or G/B/P/K) toggles between Off and the previous mode in the current session. Registration can fail if another app uses the shortcut. It does not monitor typing or request Accessibility.
- **Appearance:** follows the macOS system appearance automatically; the separate appearance picker is removed.
- **Pattern / Presets:** save up to 50 named pattern/brightness configurations; apply, delete, import or export JSON. Imported data is range-validated. Older valid presets, including Morse presets, can still be loaded. Presets do not include script permissions or login items. Music response style is a separate preference.
- **Lit with Lid Closed / Sleep Light:** separate opt-in toggles on the main menu; readiness status for lid lighting, a Sleep Light preview editor, and instructions in the guide; see limitations below.
- **Diagnostics:** copy hardware mapping, fade state, selected mode and status for troubleshooting.

## Independent brightness and recovery

The controller reads the original `LEPWMBrightnessNitsMapping`, saves it in app preferences, installs a flat mapping, and requests DisplayServices to rewrite the existing built-in display brightness unchanged so CoreBrightness refreshes its mapping. The desired LED level is set with a hardware fade factor. It does not deliberately change your screen brightness. Mapping feedback is checked (`PWMNitsPreRestriction`); if it cannot be installed or confirmed, the controller falls back to native macOS lighting internally instead of claiming independent control. The original mapping is restored when pausing, selecting Off or entering native recovery or quitting. If an unknown flat mapping is already installed and no backup exists, the app refuses to guess a factory calibration. Quit other LED controllers and reboot first.

If brightness still follows the screen, use App Settings > Copy diagnostics. Keep ambient light constant when testing. Physical LED output can be inspected with `ioreg -r -n bklb-backlight@0 -w0` (read only). If stuck after a crash or force quit, reopen LogoGlow, quit normally, and restart if necessary. Apple's documented manual commands are `sudo defaults delete com.apple.CoreBrightness LEBacklightMode` (restore default) and `sudo defaults write com.apple.CoreBrightness LEBacklightMode -int 0` (off). These affect all accounts; LogoGlow does not run them. Use them only if needed and with Apple's guidance.

## Lit with Lid Closed and Sleep Light

- **Lit with Lid Closed:** maintain selected steady brightness. Toggle on with the lid open; the app prepares itself on AC or battery. No additional power switch or Start session button.
- **Sleep Light:** adjustable breathing speed and brightness (maximum 45%); takes priority if both switches are on. It uses the same automatic power policy.
- **First upgrade:** previous lid preferences are reset to Off once, because earlier versions did not automatically override lid sleep. Enable the desired switch again. New preferences are saved and can prepare automatically on later launches if eligible.
- **External display:** no special helper is needed if macOS already keeps the Mac awake in closed-display mode. Both power sources are accepted; normal macOS display/sleep restrictions still apply.
- **Standalone (experimental):** select Steady or an effect, enable the lid switch, and wait for **Ready** with the lid open. Lock manually if needed, then close the lid on a desk. The helper automatically prepares for the next closure after reopening, if still enabled and eligible. Turning both lid switches off or switching to master Off ends the helper. Connecting or disconnecting the charger alone does not end it. It requires a known power source, at least 20% battery, and a safe thermal state. A session lasts up to 30 minutes from preparation, not closure. After timeout or failure while open, toggle lid lighting off and on to retry; there is no indefinite lease renewal. Battery use drains more power because the Mac remains awake.

The separate `LogoGlowLidGuard` executable uses two IOPM assertions and the undocumented root-domain clamshell sleep switch, following documented reverse-engineering of [LogoLight](https://github.com/Ark0N/LogoLight/blob/main/docs/corebrightnessd.md) and [Apple XNU](https://github.com/apple-oss-distributions/xnu/blob/main/iokit/Kernel/RootDomainUserClient.cpp). This is a temporary system-wide lid-sleep override, not true sleep lighting. It needs no sudo, persistent `pmset` changes, privileged helper or SIP changes. The guard requires a heartbeat from the app; it attempts cleanup on pipe EOF, missing heartbeat, time limit, unknown power source, low/unknown battery, serious thermal pressure, or display attachment. Normal app exit, actual sleep, master Off, and reopening the lid also end the temporary session. The app attempts emergency cleanup if the helper exits abnormally and blocks further preparation if cleanup fails. The guard avoids clearing the shared sleep bit if an external display is online, so ordinary clamshell mode can continue. Do not run competing lid-sleep utilities during a session. If both processes are forcibly killed, or cleanup fails, restart before transporting the Mac. Never close the Mac in a bag while lid lighting is enabled. Lock the screen manually if needed; overriding lid sleep can change normal lock behavior.

The controller preserves an already-applied brightness map through lid closure, re-applies the logo-specific clamshell override while eligible, and keeps the keyboard dark. Both modes remain dependent on the private CoreBrightness interface, power management, and LED hardware limits. True sleep turns off the LED. Actual Mac compilation and tests are pending; automatic preparation alone does not prove the previous physical LED failure is fixed. If the light fails, reopen the lid, disable both switches, copy diagnostics, then quit normally from the app. If sleep behavior is abnormal, restart the Mac. Preview the breathing effect for ten seconds in the Sleep Light editor with the lid open.

## Audio privacy and permissions

Mic mode uses AVAudioEngine and requires microphone permission. Music uses Core Audio process taps (macOS 14.2 or later) and needs System Audio Recording permission only; no screen capture is used. Audio stays in memory; no recordings or transmissions. Switching modes, locking the screen or entering normal sleep stops capture. Music response styles are heuristic: Bass follows low-frequency energy, Rhythm estimates recurring onsets, Ambient follows overall energy, Drop accents large onsets after buildup, Adaptive combines features. Protected media or inaccessible audio routes may not be captured. Synchronization is subject to hardware fades; a configurable positive delay is available; automatic latency calibration is not implemented. If denied, grant access in System Settings > Privacy & Security and reopen as needed.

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
2. Type a message (up to 80 normalized characters). Lowercase is converted to uppercase and whitespace normalized. Supported: A–Z, 0–9, spaces, `. , ? ! / - ( ) @ '`. The live notation preview in the Morse Code editor shows the text as dots and dashes.
3. Optionally click the sliders button beside Morse Code to adjust Dot length (0.60–1.50 seconds, default 0.75); a dash is three times as long. Intra-letter gaps are one unit, letter gaps three, word gaps seven, and the repeat pause seven.
4. Press **Play** (or Return) to validate, save and immediately play the current draft. Invalid text shows an error and does not replace the last valid playback. Stop ends playback and returns to Steady. Click the circular Repeat button (highlighted when enabled) to loop; otherwise playback returns to Steady after one transmission. New installations default to one-shot; previous repeat preferences are retained. Use the main brightness slider to set the peak.

The LED uses near-dark gaps (2% fade factor) instead of repeatedly changing the persistent power mode. The pattern is approximate on physical hardware: actual timing depends on the private fade interface. Lock/sleep interrupts normal effects; playback restarts from the beginning when eligible again. Closed-lid steady/breathing overrides take precedence. No audio, networking or message transmission beyond the physical light. Avoid flashing around photosensitive people.

## Remove previously installed agent hooks (optional migration)

Agents is no longer a mode, and the app no longer installs or polls agent hooks. No coding-agent configuration is modified automatically. If you previously connected either agent, stop agent sessions and run the matching cleanup command from the extracted source folder:

```sh
/usr/bin/python3 Migration/remove-legacy-agent-hooks.py claude
/usr/bin/python3 Migration/remove-legacy-agent-hooks.py codex
```

The migration removes only the old LogoGlow hook commands, preserves unrelated configuration and creates backups. Review the changes and restart the affected agents. After both are disconnected, you can manually remove the obsolete `~/Library/Application Support/LogoGlow/Agents` folder. New installations do not need these commands.

## Local CLI / macOS Shortcuts

Enable **Allow local scripts and Shortcuts** in App Settings > Local integrations. Run the app. Commands are local single-command mailbox messages and expire after 30 seconds; the app ignores old commands present when enabling control or launching. Wait between commands (at least 0.5 seconds) so the mailbox isn't overwritten before polling. No localhost server, network port, or authentication service. Any process under your user account can write these files, so leave this setting off unless needed.

From source directory:

```sh
/usr/bin/python3 Hooks/logoglowctl.py mode Steady
/usr/bin/python3 Hooks/logoglowctl.py mode "Morse Code"
/usr/bin/python3 Hooks/logoglowctl.py brightness 45
/usr/bin/python3 Hooks/logoglowctl.py toggle
/usr/bin/python3 Hooks/logoglowctl.py focus 25
```

For an installed app, use `/usr/bin/python3 /Applications/LogoGlow.app/Contents/Resources/logoglowctl.py` followed by the same arguments. In Apple's Shortcuts app create a Run Shell Script action using that full path (enable scripting in Shortcuts as needed). The default build has no native App Intents or AppleScript dictionary; see the experimental alternate build above.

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

Simulation uses separate preferences, does not load/write CoreBrightness or request audio capture, and disables CLI, login and hotkey configuration. It synthesizes levels and power state; it does not simulate a real closed lid. Portable tests cover audio onset/silence, bounded patterns, removed-mode migration, release-version comparison, signal expiration, preset encoding/validation, Python command validation, Morse encoding, timing, validation and legacy hook cleanup, and closed-lid power/display eligibility, standalone AC or battery eligibility, battery, thermal and timeout guards. The Objective-C helper, kernel calls, watchdog cleanup and real sleep transitions cannot be executed on Linux. Swift syntax parse is not macOS type checking. Run `bash build.sh` on macOS to test compilation and `bash package.sh` for the DMG. See `RELEASE_CHECKLIST.md` for hardware acceptance.

## Remaining release gates / scope exclusions

- macOS SDK type checking, physical PROLED hardware validation, audio latency measurements, permission behavior, login item and global shortcut verification, DMG verification on a Mac.
- Developer ID signing and notarization require your Apple Developer credentials. The update checker can notify but does not install updates automatically; publisher release notes and system error details retain their original language; update installation is intentionally manual. No GPU meter, no automatic meeting/notification/download detection, no true sleep LED, no native Shortcuts intents in the default build or AppleScript dictionary, no automatic audio delay calibration.
- Release candidate uses private CoreBrightness interfaces; future macOS compatibility cannot be guaranteed. Native recovery is automatic if hardware effects fail; quit normally to restore the saved mapping. Do not distribute as stable until acceptance checklist passes.

## References

- Apple Support logo control: https://support.apple.com/en-us/149248
- LogoLight (MIT) reverse-engineering notes: https://github.com/Ark0N/LogoLight/blob/main/docs/corebrightnessd.md
- Apple Core Audio taps: https://developer.apple.com/documentation/coreaudio/capturing-system-audio-with-core-audio-taps
- Apple SMAppService: https://developer.apple.com/documentation/servicemanagement/smappservice
- Backglow feature behavior for comparison: https://backglow.app/
