# Plan: the station hostel

Written 2026-12-05. A working plan, taken a chunk at a time; delete it when the last chunk is in and the README says what
was built.

## The line, start to finish

1. The tutorial and the letter, as now, to the Bank.
2. At the Bank: the first gun upgrade is fitted (the SMG), and the hero is given a letter back to the bankers.
3. Home on tram 11. The bankers read it.
4. The tent city is raised to a hostel.
5. The keeper walks to the station's door, opens it, and sets the hostel up inside.
6. From then on the other businesses can be upgraded. Each, on its upgrade, moves into the station with a new stall.

The farm and harbour towns stay in the game, off this line.

## What the code says today

- **The farms and the harbour** are pointed at by one thing: handing over the letter runs `open taxi` and its news line
  (`QuestBook`, the receptionist's delivery rule). The tutorial itself does not name them.
- **The SMG** is earned at $200 given away (`GunTree`) and fitted at a bench; the Bank's is upstairs, by the lift.
  Nothing in the quests makes sure it has been earned by then.
- **The hostel** is the tent city's level 2: $50 and **320 scrap**. A garbage bin gives 1 scrap a minute, so one bin is
  over five hours of play. Metal scrap and the town's other bins shorten it; not measured.
- **Level 2 elsewhere:** water 30 scrap, bakery 40, camp 20, bench 60, depot 50 (the sorting line). **Thrift needs 4
  cotton**, which only a farm grows. The bakery's and lemonade's new products need grain and fruit (a farm or a victory
  garden), though the level itself does not. Medic, doom wizard, wasteman and runner have no business level of this kind
  (the runner has rigs).
- **The Hauptbahnhof** is one building, 298 x 315 m, 377 corners, drawn from 14 mapped parts (the arched halls). The
  shop-door system (`openings`) makes a whole building hollow and stops drawing its parts, so it cannot be used as it is.
- A station door can sit by the south passenger gate, about 22 m from the ring's middle.

## Decisions to make (with what I'd do)

| # | Question | Suggestion |
|---|----------|-----------|
| A | A real room in the station, or a separate room reached by a door (like the Bank's lift)? | **Real room.** The town stays in one zone, so runners, bins and money work unchanged. A separate room would cut the stalls off from their supply. |
| B | Does "no upgrades before the hostel" hold in the story only, or in every town? | **Story only** for now: a rule of a town that has a hall waiting. Other tiles have no building for it yet. |
| C | The hostel's bill | A **story-sized bill** (try 60 scrap), tuned by measuring how long it takes. 320 stays for ordinary tiles. |
| D | Thrift's cotton | Story bill without cotton for the level; the coat waits for the farms. |
| E | Who opens the door? | The **tent keeper**, who already "makes tents and barrels". |
| F | What does the letter home say? | Draft: the Bank cannot send help before spring; "see that the gentlemen are housed". It leads into the hostel. |
| G | Farm and harbour on the map screen | Leave their marks; just stop sending the player there. |

## Chunks

Each ends playable, with tests passing.

### 1. Trim the line, earn the gun
- Delivery no longer opens the taxi or mentions the farms. The taxi code stays; tests and dev stages open it themselves.
- An objective before the lift: give until the SMG is earned (shows `$given / $200`). Then "lay it in the cradle", done when
  the SMG is owned. The technician's lines match.
- Touches: `story/quests/quest_book.gd`, a quest condition for "gun to fit / gun owned" (`quests.gd`, `quest_shelf.gd`),
  `dev_stage_controller.gd`, `test_taxi_route`, `s26_taxi`.
- **Done when:** a fresh story reaches an SMG in hand with nothing pointing east of the Bank.

### 2. The letter home
- A new quest after the fitting: receptionist gives a letter, tram west (already waiting there), give it to a banker.
- Chapter checkpoint "home"; dev stages `fitted` and `home`.
- Check first: is the walk and ride back safe from cold at that hour?
- **Done when:** the bankers have read it and the next quest is offered.

### 3. The entrance and the hall behind it
- **3a, the front: built** (`StationFrontView`, `tools/capture_station.gd`). The map draws only a building's parts, so the
  front was empty ground: nothing drawn had to be cut. The doors are shut.
- **3b, the hall: built** (`StationHall`, `StationHallView`): 24 x 28 m, doors open, warm, walkable; the shopfronts are
  dressing.
- **3c, the concourse: built** (24 m x 29 m past the hall, 40 m wide: the map leaves exactly that gap before the platform
  halls, parts rise 19 from o = -57). Eight shops in the hall, eight in the concourse and two kiosks: 18 places stalls can
  move to (`StationHall.shops()`, `ISLANDS`). Gates to platforms 11-16 are glass, shut.
- **3d, the platforms: next.** The halls behind are the map's parts (rise 19, 190 m long); open the gates, draw tracks,
  platforms, the lattice roof, a train.
- Still to check when something moves in: runners pathing in and out with loads, the walk from the ring, frame time.
- **Done when:** screenshots from outside and inside, and a runner walks from the bins to the far corner and back.
- **If it fails:** fall back to a hall built against the facade, outside the footprint. Same later chunks.

### 4. Raise the hostel
- Quest: gather the bill (decision C) and pay level 2. Measure the time with a probe before fixing the number.
- The tent text and tutorial lines that promise levelling are brought up to date.
- **Done when:** a played-through story can reach the hostel in a sensible time (a number to agree, say 15 minutes).

### 5. The move indoors
- On reaching level 2 the keeper walks to the door and opens it (door swings, a line of news, lights come on).
- The hostel (its counter, board, beds) moves inside; the keeper's tent comes down. The other nine stay in the ring.
- Saved: whether the hall is open, and where the city now stands. Old saves with a hostel already: open the hall on load.
- **Done when:** people sleep indoors, the town still runs 100 days with no collapses, and a save keeps it.

### 6. Upgrades unlock, and moving a stall
- The rule from decision B: no level is ordered before the hall is open (`Levels`, beside the education rule). The card
  says why.
- One pipeline for any stall: on its upgrade, a reserved place in the hall, the owner walks over, the stall, tent and scrap
  pile go (pile stays outside by the door), the ring's dressing closes up the gap.
- Pilot with the **water to lemonade stand** and its new model.
- **Done when:** the lemonade stand trades indoors and its runner can supply it.

### 7. New stall models, a pair at a time
- 7a bakery, depot (sorting line). 7b camp, bench. 7c thrift (needs decision D).
- 7d medic, doom wizard, wasteman, runner: no level to hang a move on today. Decide then whether they get one or simply
  move in after their neighbours. The wasteman's area effect may want to stay outside.
- Each: model, indoor place, screenshot.

### 8. Tidy
- The ring's empty square: what stays out (fire, bins, fountain, scrap piles).
- A full-story soak (`tools/epoch.gd`), README updated, this file deleted.

## Order

1 and 2 are small and can go now. 3 is the one real risk and depends on nothing, so it is worth doing early. 4 to 8 follow
in order. Popup stalls for higher tiers (talked of earlier) are overtaken by chunk 7 in the story; ordinary tiles can still
have them later.
