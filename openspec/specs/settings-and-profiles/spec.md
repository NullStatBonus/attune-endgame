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
The player SHALL choose a theme, Classic by default, which colors the tracker and every window at once. The Theme tab SHALL set the size and opacity of the windows, and the tracker SHALL have its own. The theme of all compatible addons SHALL stay off until the player turns it on. With a library from before the Theme tab, the tracker's settings SHALL count for the windows too.

#### Scenario: Lower opacity
- **WHEN** the player sets the background opacity to 50 on the Theme tab
- **THEN** the open windows change together and the tracker does not

#### Scenario: New profile
- **WHEN** a new player starts, or a profile is new or reset
- **THEN** the theme is Classic, and size and every opacity are 100%

### Requirement: Windows keep their place
The route and settings windows SHALL open where the player left them, with the same size, also after a reload. A window SHALL never open outside the screen, and SHALL never be larger than it.

#### Scenario: Reload
- **WHEN** the player moves the route window and reloads
- **THEN** it opens at the same place

### Requirement: Visual style
Surfaces SHALL follow the chosen theme with quiet ruled headings, and SHALL be drawn with LibThatThat, with its shared close and settings buttons. Nothing decorative SHALL be drawn at zero opacity. The settings pages SHALL follow the settings standard of LibThatThat.

#### Scenario: Zero opacity
- **WHEN** the tracker background is set to 0
- **THEN** only text and icons remain

### Requirement: Sizes fit the screen
The size of the tracker and of the windows SHALL go from 25% to 250%. A window that does not fit the screen SHALL be made smaller until it fits, and only a size that the player gave SHALL be saved.

#### Scenario: Too large for the screen
- **WHEN** the player sets the size of the windows to 250% and then back to 100%
- **THEN** the windows fit the screen at 250%, and have their old size at 100%

### Requirement: An update keeps the look
A profile from an older version SHALL keep the look of its tracker and windows, and what the player resets SHALL stay reset. Its notices SHALL join the stack of all addons, and take their old look back when they are shown in their own group.

#### Scenario: Update
- **WHEN** a profile with size 120 and background opacity 30 is opened after the update
- **THEN** windows and tracker look as before

#### Scenario: Update without a saved look
- **WHEN** a player who never changed the look updates from a version that started with Black and a tracker background of 80%
- **THEN** the theme stays Black and the background stays at 80%
