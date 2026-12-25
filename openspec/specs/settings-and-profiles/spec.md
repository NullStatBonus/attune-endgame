# settings-and-profiles Specification

## Purpose
Change how the addon behaves and save it per profile and per character.

## Requirements

### Requirement: One settings window
Settings SHALL use the shared native window with the pages Home, Navigation, Appearance, Advanced, Profiles and About. Its header SHALL name the active profile. Changes SHALL apply at once.

#### Scenario: Open a page
- **WHEN** the player types "/aeg settings appearance"
- **THEN** the Appearance page opens

### Requirement: Profiles
Settings and goals SHALL be saved in a profile that can be created, switched, copied, reset and deleted. Flight points, travel speed and stops set aside SHALL be saved for the character.

#### Scenario: Switch
- **WHEN** the player switches profile
- **THEN** goals, tracker and minimap button follow the new profile

### Requirement: Appearance covers every window
The player SHALL choose a theme, black by default, which colors the tracker and every window at once. Background opacity and size SHALL apply to the tracker, the route window, the settings window and the toast. The settings window SHALL change its size only when it opens.

#### Scenario: Lower opacity
- **WHEN** the player sets the background opacity to 50
- **THEN** the tracker and the open windows change together

### Requirement: Windows keep their place
The route and settings windows SHALL open where the player left them, with the same size, also after a reload. A window SHALL never open outside the screen, and SHALL never be larger than it.

#### Scenario: Reload
- **WHEN** the player moves the route window and reloads
- **THEN** it opens at the same place

### Requirement: Visual style
Surfaces SHALL default to black with quiet ruled headings, and SHALL be drawn with LibThatThat. Nothing decorative SHALL be drawn at zero opacity.

#### Scenario: Zero opacity
- **WHEN** the tracker background is set to 0
- **THEN** only text and icons remain
