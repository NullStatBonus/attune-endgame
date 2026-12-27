# The next stop is a shared notice, and the Appearance page has the shared tabs

## Why
Every addon drew its toasts in its own place, and they covered each other. Each addon also had its own page for colors, size and opacity.

## What Changes
- LibThatThat 1.0.21. **On this branch it is a test version (01be0838692e8d27fe622c0a43897ef17f8d40b1, SHA-256 9e402a7dba81107260c42a8bcbcf66d70d4414b23f7abd00940165a015289b3d). Replace it with the published release before any merge.**
- The toast for a new next stop goes to the shared notices. The old toast stays only for an older library.
- Settings > Appearance has the tabs Theme, Notices and Tracker. The switch for the notice moves from Home to Notices.
- The Theme tab sets the size and opacity of the windows. `tracker.scale`, `tracker.background-opacity` and `tracker.text-opacity` keep their values and now count for the tracker only.
- Each profile keeps the look it had: windows and notices take over the old size and opacity once. No old value is deleted.

## Impact
- Affected specs: tracker, settings-and-profiles
- Affected code: UI, Main, Settings, Intro, Libs/LibThatThat-1.0
- Issue: #106
