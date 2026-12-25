# Tick only the planned flight, and name spare quests before the log is full

## Why
Another flight than the planned one was shown as a finished step. At 39 of 40 quests the addon did not name the quests that are not on the route.

## What Changes
- A flight that is not of the trip ticks nothing. The way on begins where it lands.
- The Route tab offers the spare quests from one free place on.

## Impact
- Affected specs: tracker, route-planning
- Affected code: Engine, UI
- Issues: #71, #42
