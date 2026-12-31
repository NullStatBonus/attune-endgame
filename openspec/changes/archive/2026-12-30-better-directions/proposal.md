# Better directions between zones and up to hidden doors

## Why
In the playtest of 0.31.0 the tracker went straight to what to do in the next zone, without saying to go there. The way up to The Shapers Terrace could not be found: the waypoint marked the door, not where the way up begins. A quest that the game hid looked like a mistake of the addon.

## What Changes
- Going to another zone is a step of its own, with the waypoint at the crossing.
- The Shapers Terrace has a measured way from the ramp to the door. Points above the way to an earlier one count in order only.
- The step for A Reliquary of Purity says what to do when it is not offered.
- "/aeg way" records points of a way while walking.

## Impact
- Affected specs: waypoint-navigation, tracker, slash-interface
- Affected code: Travel, Engine, Words, UI, Main, Settings, Data/Guide
- Issues: #152, #153, #155, #156
