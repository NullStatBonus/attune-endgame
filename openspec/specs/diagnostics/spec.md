# diagnostics Specification

## Purpose
Help the player describe a problem with a local recording and a report to copy.

## Requirements

### Requirement: A bounded local recording
Recording SHALL be off by default, keep at most 1000 entries, and never hold a character name. The player SHALL be asked before it is cleared.

#### Scenario: Full
- **WHEN** entry 1001 is written
- **THEN** the oldest entry is dropped

### Requirement: A report to copy
"/aeg log" SHALL open a copyable report with the versions, client, state of Attune, route summary, waypoint, flight point count, every setting and the recording.

#### Scenario: Recording off
- **WHEN** recording is off
- **THEN** the report says how to turn it on
