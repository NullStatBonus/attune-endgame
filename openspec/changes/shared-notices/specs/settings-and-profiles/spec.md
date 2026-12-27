## MODIFIED Requirements

### Requirement: Appearance covers every window
The player SHALL choose a theme, black by default, which colors the tracker and every window at once. The Theme tab SHALL set the size and opacity of the windows, and the tracker SHALL have its own. A profile from an older version SHALL keep the look of its windows and notices, and what the player resets SHALL stay reset. The theme of all compatible addons SHALL stay off until the player turns it on. With a library from before the Theme tab, the tracker's settings SHALL count for the windows too.

#### Scenario: Lower opacity
- **WHEN** the player sets the background opacity to 50 on the Theme tab
- **THEN** the open windows change together and the tracker does not

#### Scenario: Update
- **WHEN** a profile with size 120 and background opacity 30 is opened after the update
- **THEN** windows, notices and tracker look as before
