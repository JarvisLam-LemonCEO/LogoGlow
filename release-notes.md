# LogoGlow v2.3.1 — Lid & Sleep Reliability

- Added a temporary hardware-off guard when normal lighting must remain dark during lid closure or sleep.
- Removed closed-lid brightening commands from cleanup and reset paths.
- Reassert the hardware Off state when awake if macOS changes it during a protected interval.
- Wait for a confirmed open lid and awake built-in display before resuming normal lighting; preserve the user's saved mode.
- Added lid and sleep-state diagnostics and regression tests for transient wake events and missing lid readings.
- Retained existing opt-in closed-lid lighting and Sleep Light safety limits, lighting modes, menu customization, manual updates and multilingual documentation.

Native macOS compilation and physical sleep/wake testing are required before publishing. No new keep-awake assertion is used for normal lighting. Hardware/firmware behavior during actual sleep cannot be guaranteed by this app.
