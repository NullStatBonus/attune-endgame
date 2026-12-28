## ADDED Requirements

### Requirement: The question before clearing
"/aeg log clear" and the button on the Advanced page SHALL ask "Clear the recording?" with the buttons "Clear recording" and "Cancel", also when the recording is empty. Only the recording SHALL be removed.

#### Scenario: Cancel
- **WHEN** the player presses Cancel
- **THEN** the recording stays and chat says nothing

#### Scenario: Clear
- **WHEN** the player presses Clear recording
- **THEN** chat says "Recording cleared." and the settings stay
