# Plan: the station hostel

Written 2026-12-05. A working plan, taken a chunk at a time; delete it when the last chunk is in and the README says what
was built. What is built (the station's front, hall and concourse) is in the README; this holds what is open.

## The line, start to finish

1. The tutorial and the letter, as now, to the Bank.
2. At the Bank: the first gun upgrade is fitted (the SMG), and the hero is given a letter back to the bankers.
3. Home on tram 11. The bankers read it.
4. The tent city is raised to a hostel.
5. The keeper walks to the station's door, opens it, and sets the hostel up inside.
6. From then on the other businesses can be upgraded. Each, on its upgrade, moves into the station with a new stall.

The farm and harbour towns stay in the game, off this line.

## Decisions to make (with what I'd do)

| # | Question | Suggestion |
|---|----------|-----------|
| A | A real room in the station, or a separate room reached by a door (like the Bank's lift)? | **Real room.** The town stays in one zone, so runners, bins and money work unchanged. A separate room would cut the stalls off from their supply. |
| B | Does "no upgrades before the hostel" hold in the story only, or in every town? | **Story only** for now: a rule of a town that has a hall waiting. Other tiles have no building for it yet. |
| C | The hostel's bill (320 scrap: one garbage bin is over five hours of play) | A **story-sized bill** (try 60 scrap), tuned by measuring how long it takes. 320 stays for ordinary tiles. |
| D | Thrift's cotton (only a farm grows it) | Story bill without cotton for the level; the coat waits for the farms. |
| E | Who opens the door? | The **tent keeper**, who already "makes tents and barrels". |
| F | What does the letter home say? | Draft: the Bank cannot send help before spring; "see that the gentlemen are housed". It leads into the hostel. |
| G | Farm and harbour on the map screen | Leave their marks; just stop sending the player there. |

## Chunks

Each ends playable, with tests passing.

### 1. Trim the line, earn the gun
- Delivery no longer opens the taxi or mentions the farms (today handing over the letter runs `open taxi` and its news line,
  `QuestBook`). The taxi code stays; tests and dev stages open it themselves.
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

### 3. The platforms
- The halls behind the concourse are the map's parts (rise 19, 190 m long); open the gates, draw tracks, platforms, the
  lattice roof, a train.
- Still to check when something moves in: runners pathing in and out with loads, the walk from the ring, frame time.
- **Done when:** screenshots from outside and inside, and a runner walks from the bins to the far corner and back.

### 4. Raise the hostel
- Quest: gather the bill (decision C) and pay level 2. Measure the time with a probe before fixing the number.
- The tent text and tutorial lines that promise levelling are brought up to date.
- **Done when:** a played-through story can reach the hostel in a sensible time (a number to agree, say 15 minutes).

### 5. The move indoors
- On reaching level 2 the keeper walks to the door and opens it (door swings, a line of news, lights come on).
- The hostel (its counter, board, beds) moves inside; the keeper's tent comes down. The other nine stay in the ring.
- Saved: whether the hall is open, and where the city now stands.
- **Done when:** people sleep indoors, the town still runs 100 days with no collapses, and a save keeps it.

### 6. Upgrades unlock, and moving a stall
- The rule from decision B: no level is ordered before the hall is open (`Levels`). The card says why.
- One pipeline for any stall: on its upgrade, a reserved place in the hall (`StationHall.shops()`, `ISLANDS`: 18 places), the
  owner walks over, the stall, tent and scrap pile go (pile stays outside by the door), the ring's dressing closes up the gap.
- Pilot with the **water to lemonade stand** and its new model.
- **Done when:** the lemonade stand trades indoors and its runner can supply it.

### 7. New stall models, a pair at a time
- 7a bakery, depot (sorting line). 7b camp, bench. 7c thrift (needs decision D).
- 7d medic, wasteman, runner: no level to hang a move on today. Decide then whether they get one or simply
  move in after their neighbours. The wasteman's area effect may want to stay outside.
- Each: model, indoor place, screenshot.

### 8. Tidy
- The ring's empty square: what stays out (fire, bins, fountain, scrap piles).
- A full-story soak (`tools/epoch.gd`), README updated, this file deleted.

## Order

1 and 2 are small and can go now. 4 to 8 follow in order. In the story, chunk 7's stall models take the place of the
higher-tier popup stalls talked of earlier; ordinary tiles keep the tier models (README, Open: tier to level).
