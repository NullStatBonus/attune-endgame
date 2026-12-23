# client-support Specification

## Purpose
Work on WoW Forever first and stay ready for Classic Era.

## Requirements

### Requirement: Both clients from one source
Both TOC files SHALL list the same files in the same order. Game functions SHALL be chosen by whether they exist, never by the client's name.

#### Scenario: Missing function
- **WHEN** a client lacks a function
- **THEN** the related feature is left out and no error is raised

### Requirement: WoW Forever is released first
WoW Forever SHALL be the first released client. Classic Era SHALL pass the simulated tests and SHALL be released after a test in the live game.

#### Scenario: Automated tests
- **WHEN** CI runs
- **THEN** the tests run for both clients

### Requirement: Player text can be translated
Every sentence shown to the player SHALL go through the locale table as a whole sentence.

#### Scenario: Missing translation
- **WHEN** a sentence has no translation
- **THEN** the English sentence is shown
