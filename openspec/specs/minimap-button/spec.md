# minimap-button Specification

## Purpose
Give the player one-click access to the tracker and the settings from the minimap.

## Requirements

### Requirement: The button shows the tracker
The addon SHALL show a minimap button by default. A click SHALL show or hide the tracker, a right-click SHALL open settings, and hovering SHALL show the next stop.

#### Scenario: Click
- **WHEN** the player clicks the button
- **THEN** the tracker appears, or disappears when it was shown

### Requirement: The button can be moved and hidden
The player SHALL be able to drag the button around the minimap and to hide it in settings or with a command. Both SHALL be saved in the profile.

#### Scenario: Hide
- **WHEN** the player turns the button off
- **THEN** it disappears at once and stays hidden after a reload
