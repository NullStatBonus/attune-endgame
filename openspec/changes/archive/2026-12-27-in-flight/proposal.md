# Say where the player is flying, and stay out of the mountains

## Why
After a flight that was not the planned one, the tracker showed the first step after landing as the current one. It looked as if the addon had not noticed the flight.

From Stormwind the route rode straight over the mountains to Blackrock Depths.

## What Changes
- On such a flight the current step is "Flying to ...". The way on follows below it.
- The Burning Steppes are a region of their own, with one pass to Redridge.

## Impact
- Affected specs: tracker, travel-costs
- Affected code: UI, Engine, Travel
- Issues: #101, #102
