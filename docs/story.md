# The story: places, quests and the scripted cast

The quest and animatronic space: what is scripted rather than simulated. The engine's rules are in `docs/ENGINE.md`.

## The design note: the gun is a curse

The undertone of the whole game: **the money gun is not a gift, it is a curse the hero carries** (think of Ashitaka's arm in
*Princess Mononoke*). It is never said outright. The game shows it, and every feature should lean the same way:
- The hero **cannot put it down or give it up**: no unequip, no drop, no sale.
- **Nobody asks for the gun.** They ask for the bills.
- When the hero collapses, the **money is stolen but the gun is not**.
- **The ECB** is where a player expects the gun to be taken at the gate. It is not, and that is the point. Nobody at the bank
  looks at it, asks about it or touches it, and no one names the curse.
- **The end is inflation.** However well the hero plays, printing scales until inflation overtakes everything. That is the end
  of the game, not a failure state.
- **Where the money goes decides how it ends.** Print for learning (the *trivium and quadrivium*) and the welfare of many, and the
  hero escapes the gravity well. Print for vice, and the hero ends on the skull throne in the sand kingdom.

## The map

The district runs from the Hauptbahnhof east along Battonnstraße to the European Central Bank on Sonnemannstraße, and on over
the Main to the allotments and glasshouses of Im Bärengarten (farm land, `OsmFarms`: each with its signpost, worked once a farmer is chosen for the farm town).
East of the bank it takes in the harbour round Franziusstraße as far as the recycling firms and compost works (about 5 km from
the station), and north to Hanauer Landstraße:
- 6,964 buildings (102 mapped in parts, the station's halls among them), from OpenStreetMap through `tools/story_map.gd` and
  `tools/story_tiles.gd` into 90 tiles (`data/story_tiles/`); the Römerberg's houses and fountain styled by hand
  (`LandmarkStyles`);
- the origin is pinned, so growing the map never moves anything already in it;
- streets carry their pavement width (`pave`) and bike lanes.

Landmarks are drawn with character (`engine/view/world/landmarks.gd`):
- the ECB tower and the Grossmarkthalle;
- the Paulskirche;
- the Kaiserdom;
- the Einheitsdenkmal;
- the Hauptbahnhof's reception building and train halls.

## The landing: the station forecourt (`story/town/scenario.gd`)

The game opens at 6:47 on Emilie-und-Oskar-Schindler-Platz, before the Hauptbahnhof's arched train halls: a helicopter of bankers
crashes on the square, and the money gun drops at the hero's feet (`IntroController`; what the crash leaves, three bankers and
their cash, is `Crash`'s, and a new game started without the intro has it too). The first market is an atom (ENGINE.md §8.1)
along the square with its backs to the station (`Scenario.market_site` lays the site out, and `StoryGround` paves the square,
since the map has neither), as any tile's is found: its tent city and keeper, its bins and fountain, and a barrel fire. The town comes as the hero puts up tents,
choosing who comes to each (ENGINE.md §3.5), every stand wrecked and every keeper broke: nothing runs until the hero funds it. On top, the story's own:
- the medical tent and its ambulance, where the hero is brought when they collapse;
- the station's passersby (`Passersby`, ENGINE.md §6.4): from its doors (`Scenario.STATION_GATES`) to the tram's two stops
  and back;
- the bike shop and the skate shop;
- tram line 11, both ways along its own tracks, coloured between the rails (`StoryTransit.add_trams`; the magenta is the story's
  choice): a car waits at the Hauptbahnhof for Fechenheim, past the Paulskirche and Börneplatz to the bank's end of town, and
  another at Ostbahnhof/Sonnemannstraße for Höchst. The eastbound one is the letter quest's until it has taken the hero to the
  bank (`Scenario.held`); the other is anyone's from the start.
The story knows its people by role, whoever has come so far (`Scenario.cast`). There are no street fires at the station: the
hero has the market's one fire (see Cold); the only street fires are on the way to the farms.

## The tutorial (`QuestBook.tutorial`)

The tutorial follows the town as it grows: meet the tent keeper, put up tents until it has a runner, drink and food (its line
suggests whom to choose), and fund each stand as its keeper comes (a step opens only when there is something to fund:
`ready`); then get people fed, buy into the bakery, feed the bankers. Steps with nothing in the way are open together; the
first is shown with the others as "Also open", and the beacon points at the nearest. A quest of the story's takes the line
while it is on. People who need the hero's help glow gold (`story/quests/attention.gd`).

## The shops (`story/town/scenario.gd`, `user/bike`, `user/skating`)

- **The bike shop** is OSM building 174326357, with a door cut into it. Its rich owner sells one bicycle for $3,000, and the
  business is worth $2 million, so investing in it gets nowhere. Press F next to the bike to ride: about 2.4× walking speed.
- **The skate shop** is next door (`MapSites.neighbour`), selling complete boards at $120.

## Mr. Nobody (`story/sage/`)

On Battonnstraße lives **Mr. Nobody**, a vague, whimsical sage in a suit with a small red pin. He is a "Stranger" until he says
who he is, and the one thing that marks him out is that he never bends down for loose money.
- He notices the gun within 12 m and asks the hero into his house.
- He tells stories of the money of all ages from a menu that grows with the hero's level (`stories.gd` is data). The stories are
  about scarcity, trust and promises, never about what kind of people handle money; a test keeps it that way.
- Later: his upgrades are earned by bringing him insects and building materials.

## Quests (`story/quests/quest_book.gd`, `user/quests/`)

Everything the hero is asked to do is a quest: an entry with its objectives and, as it needs them, when it is offered, who
says what and what hearing them does, its rides, what it watches for, what follows it, and its checkpoints. Conditions and
effects are short strings ("done rode_on", "give letter"); how an entry is written, and every word, is at the top of
`QuestShelf`. Each world has its own shelf: a tile's holds its town's quest (`TownQuest`), the story's holds `QuestBook`'s,
which adds the words of its own ("cast R", "sage met"). A **guide** (the tutorial, a town's quest) is on from the start and
may have several objectives open at once. `Quests` (the rules), `QuestController` (talking, riding) and `StoryVerbs` (the Q
prompts) read the shelf and name no quest. A new quest is a new entry; a new kind of condition or effect is one case in
`Quests.holds` or `run`. A new speaker is a row in `QuestBook.SPEAKERS` and a member of the cast. `test_quests` checks the
shelf is sound, and runs a quest made of data alone.

1. **The letter for the bank.** Once every stand runs and each banker has eaten, the bankers ask (Q at any of them) for a letter
   to be taken to the ECB, and it goes in the bag.
2. **Tram 11.** E at its door by the Hauptbahnhof stop: it runs 1.8 km along its own tracks, past the Paulskirche, and breaks
   down at Börneplatz, smoking, a few steps from Mr. Nobody's house. It is mended when the hero says farewell to him, and
   carries on to Ostbahnhof/Sonnemannstraße. The sim never stops during the ride. Money fired aboard stays in the tram's frame
   and is gathered when the hero gets off. From then on both trams are anyone's, a stop at a time, round the line.
3. **The gate** (`story/ecb/`), across the road from that stop. The story takes the map's hedges, walls and trees out of its
   frontage and the cart's way (`StoryGround.cleared`). The doorman reads the letter and lifts the barrier. The
   **shuttle**, a golf cart, drives the hero about 300 m over the lawns to the tower's door, where the **receptionist** takes the
   letter.
4. **Instrument maintenance.** A lift beside the desk goes to a room of its own (zone `ecb_lift`). There the technician's bench
   will be the gun's tech tree; for now he only talks.

## The towns further out (`Scenario._add_towns`)

Three more tent cities, each found with only its keeper, its bins and a fire: **who lives there is the hero's to choose**. Each is a
tile of its own, and the tile is its zone, asleep until the hero gets there, so one town's people never trek to another.
- **The bank town** (`Scenario.ECB_ZONE`), in the grounds just east of the shuttle's pad: 34 m from where the cart waits, 70 m from the
  tram's stop. A camp keeper chosen for it sets up right beside the pad (`StoryPlaces.BANK_CAMP`). The golf cart runs its own line
  from there to the bank's door and back.
- **The farm town** (`Scenario.FARM_ZONE`), by the road through the allotments and glasshouses of Im Bärengarten, over the Main by the
  Osthafen's bridge: about 1.4 km from the bank's gate, with farms within a farmer's walk, grain and cotton.
- **The harbour town** (`Scenario.HARBOUR_ZONE`), on Lindleystraße by the city's recycling centre, among the recycling firms and steel
  traders: about 1.6 km east of the bank's gate, and a walk of some 450 m down from tram 11's stop at **Riederhöfe**, the
  line's last on this map, along Hanauer Landstraße. Its tent city holds 12 tents (`HARBOUR_ROOM`), for the works to come.
- **The ways there** have barrel fires beside the road (`StoryTransit.add_route_fires`, one at most every
  `ROUTE_FIRE_GAP`, 300 m):
  a walk in an old coat by day, or a ride on a camp bike without one. At night it is further than the cold allows.
- No town further out has a medic until one is chosen: the station's ambulance drives out for the hero (`Rescue`).
- Haulers work inside one town: what a town grows or makes stays there, for now.
- **Farmers teach** (`story/control/farmer_talk.gd`): Q at a farmer tells what is happening to their wheat or cotton now, a
  fact about it, and what it is waiting for (`docs/crops.md`).
- **The taxi** (`StoryTransit.add_taxi`, ENGINE.md §6.5) opens when the letter is delivered (the quest effect `open taxi`): stands
  by the bank's gate, where it waits, on the road at the farm town (about 1.3 km, over the Osthafen's bridge) and on Hanauer
  Landstraße a short walk above the harbour town.

## The scripted cast (animatronics)

Characters that do not follow the town's rules:
- Mr. Nobody;
- the ECB doorman, receptionist and technician;
- the bankers, who arrive by helicopter and need feeding.

All but the bankers are needless and aloof agents, placed by the scenario and held by role in the story's `Cast`
(`story/town/cast.gd`), which the world carries as `World.cast` without looking inside. The bankers are people with needs, known
by their look (`Quests.GUESTS`). The story gives its people their voices (`Chatter.voices`) and Mr. Nobody his pin
(`StoryViews`).

## Jumping ahead (developer)

In a debug build the quest log (J) has "Dev: jump forward to", or start with `godot --path . -- --skip-intro --stage=<id>`. The ids
are offer, breakdown, repaired, gate, inside, desk, lift and room (`DevStageController`). `tools/check_stages.gd` runs them all.

## Designed, not built

- **The planner's quests** (2026-11-27). After the lift room, the person inside the bank becomes an economic planner, steward of
  the tech tree, with three more quests unlocking the primary, secondary and tertiary planes of the economy. The first: a taxi,
  ordered to the bank's front, takes the hero (no bike, no warm clothes) to Im Bärengarten to invest in a farm and meet the next
  tier of food's inputs. The map reaches it, and the farm town and the taxi are in; the quest is to come.
- **The seven sins and seven virtues.** Who the hero prints at decides what world rises.
- **The block tier.** Neighbouring blocks join into districts.
- **Parked** (built once, in `~/proto/ff3d-parked/`): banks and rent, zombies, tech trees, sins and virtues.
