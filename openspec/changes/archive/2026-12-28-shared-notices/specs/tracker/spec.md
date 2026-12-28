## MODIFIED Requirements

### Requirement: A toast tells when the next stop changes
When enabled, a short notice SHALL name the new next stop. It SHALL go to the shared notices of LibThatThat, and to a toast of the addon's own only when the library is too old for them. A muted notice SHALL NOT show in another way. It SHALL NOT appear in combat.

#### Scenario: In combat
- **WHEN** the next stop changes during combat
- **THEN** no notice appears

#### Scenario: Muted
- **WHEN** the player muted this addon in Shared notices and the next stop changes
- **THEN** nothing shows
