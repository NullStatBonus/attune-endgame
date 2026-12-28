# The next stop is a shared notice, and the Appearance page has the shared tabs

## Why
Every addon drew its toasts in its own place, and they covered each other. Each addon also had its own page for colors, size and opacity.

## What Changes
- LibThatThat 1.0.21. **On this branch it is a test version (102093382f1b1a2659e2a3e22c52f2cfc0545cc4, SHA-256 c2ce04e08ba256851faba83913bd32465927b7714e69a598289d7577d4c6f764). Replace it with the published release before any merge.**
- The toast for a new next stop goes to the shared notices. The old toast stays only for an older library.
- Settings > Appearance has the tabs Theme, Notices and Tracker. The switch for the notice moves from Home to Notices.
- The Theme tab sets the size and opacity of the windows. `tracker.scale`, `tracker.background-opacity` and `tracker.text-opacity` keep their values and now count for the tracker only.
- Each profile keeps the look it had: windows and notices take over the old size and opacity once. No old value is deleted. The settings of the notices are copied, reset and deleted with the profile.
- The settings pages follow the settings standard of LibThatThat: default window size, sidebar headings Setup, Display and Addon, a line of help on every page, and the standard names and buttons for the look of the tracker. The tracker gets its own background color and icon opacity.
- A new player, a new profile and a reset start with the Classic theme and 100% for size and opacity. Older profiles get the old start values (Black, 80% tracker background) written once, also when nothing was saved.

## Impact
- Affected specs: tracker, settings-and-profiles
- Affected code: UI, Main, Settings, ProfileActions, Intro, Libs/LibThatThat-1.0
- Issue: #106
