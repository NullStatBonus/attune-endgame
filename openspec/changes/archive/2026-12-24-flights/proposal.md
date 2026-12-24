# Follow the flight the player takes

## Why
The addon took every flight for the planned one and ticked it only some time after landing. After choosing another flight, the directions stayed wrong until then.

## What Changes
- The destination is read when the player chooses it.
- The planned flight is ticked at takeoff.
- Another flight leads to new directions at once, from where it lands.
- Landing is noticed by event instead of a check every few seconds.

## Impact
- Affected specs: tracker
- Affected code: Adapter, Engine
- Issue: #54
