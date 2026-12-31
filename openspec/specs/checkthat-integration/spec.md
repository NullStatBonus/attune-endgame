# checkthat-integration Specification

## Purpose
Support in-game test runs with CheckThat 1.8.0 or newer without needing it.

## Requirements

### Requirement: Optional and guarded
The addon SHALL work the same without CheckThat. Every call to it SHALL be guarded, in one file.

#### Scenario: Missing
- **WHEN** CheckThat is not installed
- **THEN** no error is raised and nothing changes for the player

### Requirement: Runs do not touch the tester's settings
A run SHALL use a separate profile with default settings, and SHALL give the tester's own profile back when it ends or when its run is gone at the next login.

#### Scenario: Run ends
- **WHEN** a run ends
- **THEN** the earlier profile is active and the test profile is deleted

### Requirement: Tests use the newest stable CheckThat
CI and release SHALL pin the newest commit on CheckThat `main` whose CI passed, released or not, by full commit, and SHALL run the tests and the plan on both clients.

#### Scenario: Raise the pin
- **WHEN** CheckThat `main` has a newer commit whose CI passed
- **THEN** the pin changes only after the tests and the plan pass with it
