# The next stop is a shared notice, and the Appearance page has the shared tabs

## Why
Every addon drew its toasts in its own place, and they covered each other. Each addon also had its own page for colors, size and opacity.

## What Changes
- LibThatThat 1.0.21, the published release (2868f3500c24a45bf3325809611cee1a9c581f17, SHA-256 dfe099cb028ce00de70d0a030cbb705d3908d2154b1603730e9826d5950b33a7).
- The toast for a new next stop goes to the shared notices. The old toast stays only for an older library.
- Settings > Appearance has the tabs Theme, Notices and Tracker. The check box for the notice stays on Home, under Notices.
- The Theme tab sets the size and opacity of the windows. `tracker.scale`, `tracker.background-opacity` and `tracker.text-opacity` keep their values and now count for the tracker only.
- Close and settings are the shared glyphs of LibThatThat, in the same places in every window and on the tracker. An older library keeps the old buttons.
- The size of the tracker and of the windows goes from 25% to 250%. A window that would not fit gets a smaller frame, and its own size comes back later. Only a size that the player gave is saved.
- Each profile keeps the look it had: the windows take over the old size and opacity once. The notices join the stack of all addons, and their old place and look come back with "Show in its own group". No old value is deleted. The settings of the notices are copied, reset and deleted with the profile.
- The settings pages follow the settings standard of LibThatThat: default window size, sidebar headings Setup, Display and Addon, a line of help on every page, and the standard names and buttons for the look of the tracker. The tracker gets its own background color and icon opacity.
- A new player, a new profile and a reset start with the Classic theme and 100% for size and opacity. Older profiles get the old start values (Black, 80% tracker background) written once, also when nothing was saved.
- Other addons can ask whether the route still needs an item ("keep-item", over the messages of LibThatThat). An item of an open quest is needed until the quest is handed in. Goals that are off, and keys of finished chains, get no answer.
- The chat commands follow the commands standard of LibThatThat: a shorter list with topic help, the same words, replies, debug report and clear question as the other addons. No command goes away. `/aeg status` is a few lines now; `/aeg get` lists every setting and goal.

## Impact
- Affected specs: tracker, settings-and-profiles, shopping-list, slash-interface, diagnostics
- Affected code: UI, Main, Settings, ProfileActions, Intro, Chains, Keep, Libs/LibThatThat-1.0
- Issue: #106
