# The next stop is a shared notice, and the Appearance page has the shared tabs

## Why
Every addon drew its toasts in its own place, and they covered each other. Each addon also had its own page for colors, size and opacity.

## What Changes
- LibThatThat 1.0.21. **On this branch it is a test version (35ac53e9785644a4b0b9fb907d94973f942e2433, SHA-256 5b53dc1fb07a08d7f8873f7056ec1dc1150a26a2ca431ce7b19b43c8aa25437d). Replace it with the published release before any merge.**
- The toast for a new next stop goes to the shared notices. The old toast stays only for an older library.
- Settings > Appearance has the tabs Theme, Notices and Tracker. The switch for the notice moves from Home to Notices.
- The Theme tab sets the size and opacity of the windows. `tracker.scale`, `tracker.background-opacity` and `tracker.text-opacity` keep their values and now count for the tracker only.
- Each profile keeps the look it had: windows and notices take over the old size and opacity once. No old value is deleted.

## Impact
- Affected specs: tracker, settings-and-profiles
- Affected code: UI, Main, Settings, Intro, Libs/LibThatThat-1.0
- Issue: #106
