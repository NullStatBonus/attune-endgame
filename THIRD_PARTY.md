# Third-party notices

- **Attune** by CixiDelmont is required and installed separately. Attune Endgame reads its quest chains while the game runs. No Attune code or data is in this repository or the package.
- **LibThatThat-1.0** (MIT): `AttuneEndgame/Libs/LibThatThat-1.0/LICENSE`.
- **AceDB-3.0, CallbackHandler-1.0 and LibStub**: `AttuneEndgame/Libs/LICENSE-Ace3.txt`. Versions are in `AttuneEndgame/Libs/VERSIONS.txt`.
- **MetaForge** (https://metaforge.app): `AttuneEndgame/Data/Quests.lua` holds quest places, levels and factions built with `tools/build_quests.py` and `AttuneEndgame/Data/Gear.lua` holds where items come from, built with `tools/build_gear.py`, both from its free WoW Forever API, used with this credit. MetaForge marks some of its entries as coming from VMaNGOS.
- **Mapzeroth** by tr0tsky (MIT, https://github.com/tr0tsky0/Mapzeroth): `AttuneEndgame/Data/Walks.lua` holds the crossings between zones, distances along the roads and a map of the zones, built with `tools/build_walks.lua` from its WoW Forever data. License: `AttuneEndgame/Data/LICENSE-Mapzeroth.txt`.
- **InFlight** by TotalPackage, Deranjata and LudiusMaximus (MIT, https://github.com/LudiusMaximus/InFlight) and **NauticusClassic** (MIT, https://github.com/psynct/NauticusClassic): their published flight times and ship round trips were used to set and check the speeds in `AttuneEndgame/Travel.lua`, and InFlight showed how to recognize the perk Frequent Flier. No code or data table of theirs is in this repository or the package.
- The logo in `AttuneEndgame/Media`, the banner and the painted scene in `docs/images`, and the persona pictures in `AttuneEndgame/Images` were made for this addon with an image generator. They show original characters and hold no art from the game.
- Flight, boat and zone positions in `AttuneEndgame/Data/Travel.lua` are generated from the game client's own tables with `tools/build_travel.py`.
