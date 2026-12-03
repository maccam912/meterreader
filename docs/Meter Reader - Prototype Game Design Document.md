# Meter Reader — Prototype Game Design Document

Dec 2, 2026 · @Matthew Koski

The [full-game design](Meter%20Reader%20-%20Game%20Design%20Document.md) continues this five-day prototype into a complete game.

## Prototype goal and keep/skip criteria

The prototype has to answer two questions. Is reading a route of meters fun on its own? And do the spaces between houses pull you off the route without being told to? It covers one route over 5 in-game days, about 90 minutes of play.

| # | Hypothesis | What to watch | Keep if | Skip if |
| --- | --- | --- | --- | --- |
| 1 | Reading a meter is satisfying 150+ times | Seconds per read, misreads, how stop 60 feels | Fluent reads take under 8 s and you still lean in to read | Reading feels like a captcha by Day 2 |
| 2 | Learning the route without GPS feels good | Route finish time Day 2 vs Day 5, map opens | Finish time drops 35%+ and the map stays closed | Day 5 still needs the map at most corners |
| 3 | Obstacles are small decisions, not chores | Estimates, time spent at gates and dogs | You plan around dogs and gates by Day 3 | You estimate everything to skip them |
| 4 | The gaps pull you off the route | Time off the route corridor before any story nudge | You wander into the alley or ravine before Day 3 | You only leave the route when told |
| 5 | The mystery brings you back | Return visits to 1117 Oak, wanting a Day 6 | You need to know what is under the trap | You'd rather just read meters, or neither holds you |

**Decision rule:** keep if 1 and 2 pass and either 4 or 5 passes. Skip if 1 fails, because no story fixes a dull core verb. If 1–3 pass but 4–5 fail, a cozy version with no mystery may still be worth a second look.

## Pitch, pillars and tone

You're the new meter reader for Central Wisconsin Gas & Light in November 1991. You walk a route, read every meter, get done by noon, and notice what's wrong between the houses.

**Pillars**

- **The read is the toy.** Finding the meter, getting to it and reading four clock dials right must feel good on its own. Everything else is seasoning.
- **Learn it, don't follow it.** No GPS, waypoints or minimap. You get a handheld, the last reader's hand-drawn map, and your memory.
- **Done by noon.** The book pays a fixed day. Skill turns into free afternoons, not bigger numbers.
- **The route is safe; the gaps aren't.** Nothing on the route punishes you. The strange things live in alleys, back lots and the ravine, and only if you go look.

**Tone**

- Cozy routine: residents who wave, dogs that learn you, coffee at the depot, porch lights at dusk.
- Wrongness builds a notch a day and never spikes. No jump scares, no chases, no death.
- Not overtly supernatural, never fully explained. No old tragedy driving it, and nobody gets saved at the end.
- The town stays kind even when the gaps don't.

**Setting:** "Ashby" (working name), a small central Wisconsin town. Two blocks of older houses, a gravel alley, and a dead end that runs into a wooded ravine and an unused rail spur. Grey late fall, with the first snow arriving mid-demo.

## Core loop

Three loops nest inside each other: a stop that takes 20–40 seconds, a day that takes 10–18 minutes, and a 5-day arc where speed buys free time and free time feeds the mystery.

### One stop

Once you know the route, a stop is 6–10 seconds of walking and 3–6 seconds of reading. Every blocker has a way around it, and skipping one costs a little pay or accuracy, never progress.

&#91;embedded content: one stop · 2 decisions, 1 loop\]

Nothing here ends the day. A blocked meter becomes a scope read, a card or an estimate, and a bad number loops back for a second look.

### One day

1. **Depot, 7:30 AM.** Pick up the handheld, hear two or three lines of gossip, buy supplies, read yesterday's billing notes.
2. **Route start, 8:00 AM.** The drive is a fade. You start at the parked car.
3. **Walk the book.** Go in book order or your own order. The handheld lets you skip ahead.
4. **Free afternoon.** After the last stop the clock keeps running until sunset at 4:40 PM. Wander, revisit, poke at oddities. None of it is scored.
5. **Dock.** Walk back to the car and the day ends with a dot-matrix printout: reads, estimates, finish time, pay, bonuses.

### Across days

- Route time drops as you learn gate tricks, dog moods and alley shortcuts, so afternoons get longer.
- Tools arrive that open access: a fence scope, a key ring, a headlamp, biscuits.
- Dog trust carries over, so DV ROF dogs slowly become greeters.
- The 1117 Oak thread moves one notch a day, and only shows itself off the route.

## Prototype scope

The demo is one route, five days, one mystery thread and about 90 minutes of play, on PC with mouse and keyboard. Anything that doesn't help answer the five questions above is cut.

**In**

- **Depot hub:** one room with the supervisor, two coworkers, a supply shelf, the handheld dock and a bid board.
- **Route 14:** 36 stops and about 40 meters (electric and gas), plus the alley, the ravine footpath and the edge of the rail spur.
- **Five days:** Day 1 is "parts" (12 scattered stops as a tutorial). Days 2–5 are the full book.
- **Meters:** 4- and 5-dial electric clock meters, 4-dial gas meters, and odometer-style electric meters on newer houses.
- **Access:** 4 gate types, 6 dogs, 3 trap doors, 2 basement knocks, 1 locked meter room, shrubs and snow to clear.
- **Tools:** handheld, route map, fence scope (Day 2), key ring (Day 3), biscuits, headlamp, gloves, boots.
- **Story:** the 1117 Oak thread (5 beats), 4 ambient oddities, and daily depot gossip.
- **Finds:** two meter-tampering finds that pay a bonus.
- **Weather:** overcast Days 1–3, overnight snow before Day 4, a cold snap on Day 5.

**Out**

- Driving. The car is a parked hub and travel is a fade.
- Other books and real seniority bidding (the bid board is only a teaser).
- Water meter pits and the drive-by radio receiver.
- Save slots, controller polish and mobile.
- Voice acting, and any music beyond the car radio.
- Any ending past Day 5's last beat.

## Controls, camera and movement

You play in first person, on foot, with no jump and no stamina meter. The handheld is the only HUD.

| Action | Input | Notes |
| --- | --- | --- |
| Move / look | WASD / mouse | Walk 1.4 m/s |
| Jog | Shift | 3.2 m/s. Dogs react to jogging in their yard. Deep snow cuts speed 15% |
| Interact | E | Gates, knocks, brushing shrubs, wiping snow, reading a meter |
| Hold to act | Hold E | Lift a trap door (1.5 s, keep holding to keep it open), hold a weighted gate |
| Handheld | Tab | Raise or lower it. Digits 0–9, Backspace, Enter, arrow keys to skip stops |
| Scope | Hold right mouse | 4x zoom when the scope is owned and the handheld is lowered |
| Biscuit | Q | Toss toward where you're looking |
| Headlamp | F | Owned item |
| Route map | M | Held paper. Walking drops to half speed while it's up |
| Watch | T | Raise your wrist to see the time |
| Crouch | Ctrl | Needed for low meters and trap doors |

**Camera**

- FOV 75°, with a light head bob (2 cm) synced to footstep sounds.
- Pressing E on a meter eases the camera over 0.3 s to a fixed close-up 35 cm from the meter face. The mouse can drift the view ±3°, and pressing E again or moving backs you out.
- On Day 5 without gloves, cold hands add a slow sway to the close-up.

**Movement**

- You collide with fences and can step over curbs and anything under 40 cm. No climbing.
- Gates and fence gaps are the only way into yards, so learning which gates connect through the alley is a real skill.

## Core mechanics

The verb is find, reach, read and check. Each step has one skill to learn and one way to cheat it at a small cost.

### The handheld

The handheld is a chunky 3D prop with a 4-line, 18-character green LCD. It shows one stop at a time:

```
14/36 1207 ELM   BK
E 48213-07 4 DIAL
LAST 04712  DV ROF
RD _____
```

- **Line 1:** stop number, address, and which side of the house the meter is on (F, L, R, BK as seen from the street) or BSMT, TRAP, ROOM, POLE.
- **Line 2:** meter type and number. The last two digits are stamped on the meter itself, so you can confirm you're at the right one.
- **Line 3:** last reading and the first comment code. Arrow keys scroll more codes.
- **Line 4:** your entry.
- **Keys:** up and down skip stops. CODE adds a comment or a can't-get reason (LOCKED, DOG, NO ACCESS, OBSTRUCTED, VACANT). EST estimates the stop and moves on.

The last reader's comment codes come pre-filled. You can add your own from the same list.

| Code | Meaning |
| --- | --- |
| DOG | Dog in the yard, probably fine |
| DOG WATCH | You can go in, but keep an eye on it |
| DV ROF | Vicious dog, read over the fence |
| FOOTBALL | Small dog that nips |
| CARD | Don't knock. Leave a card on the door |
| NG / SG | Use the north or south gate |
| KEY nn | Locked: needs key nn from the key ring |
| BSMT KNOCK | Basement meter, knock and ask |

### Finding the meter

- Exterior meters show a glint of glass from about 15 m away. There's no outline or highlight.
- Shrubs can hide a meter (E to push them aside, 1 s), and so can snow from Day 4 (E to wipe it, 1 s).
- The location code tells you the side. Learning which side each house uses is most of the speedup.

### Reading the dials

Clock-dial meters are the heart of the game. The rules are real, and they read the same way they did for real readers:

1. Read left to right.
2. If a hand sits between two numbers, take the lower one.
3. If a hand looks right on a number, check the dial to its right. If that dial hasn't passed 0 yet, take the number below.
4. Neighboring dials turn in opposite directions.

The game generates this honestly from a true reading, so the ambiguity in rule 3 happens on its own (see the technical plan for the math). Each meter also gets a fixed ±2° of mechanical slop per hand, so you sometimes have to check the next dial. About 30% of meters are odometer-style and read at a glance, which keeps the pace up.

Electric meters also have a spinning aluminum disc with a black stripe. Its speed shows how much power the house is drawing right now. It never affects your read, but it's how you notice a dark, "vacant" house that's drawing hard.

### Hi-lo check

- The handheld expects a reading of last + daily usage × days × a seasonal factor.
- If your number implies usage below 0.5× or above 1.6× that expectation, it triple-beeps: HI/LO CHK — RE-READ.
- You can enter a new number, or enter the same number again to CONFIRM it. A confirmed out-of-range read is logged as an anomaly.
- A misread that stays inside the range is caught the next morning instead: billing sends a note, you lose $2, and someone at the depot teases you.

### Access obstacles

| Obstacle | How it works | Ways around it |
| --- | --- | --- |
| Latch gate | E, 0.5 s | Always opens |
| Reach-through latch | E, 1.5 s with your hand through a hole in the fence | A hostile dog on the other side can grab your sleeve |
| Weighted gate | Hold E. It swings shut behind you | Neighbor's gate through the alley |
| Padlocked gate | Needs KEY nn (key ring arrives Day 3) | Scope over the fence, or the alley |
| Trap door | Crouch, hold E 1.5 s to lift, then read while holding it open | Headlamp makes it faster. Without one the read is dim |
| Basement | Knock. A resident answers in 2–5 s, or isn't home that day | Card or estimate |
| Meter room | Church back door, KEY 14 | Estimate |

### Skipping a stop

There are no fail states. The costs are time, a daily estimate count, and comments the next morning.

- **ROF:** read over the fence with the scope. Only works when the meter faces the fence.
- **CARD:** leave a card on the door. The resident's number comes back the next day, right 60% of the time.
- **EST:** estimate it. Pay doesn't change, but the printout counts it, and the supervisor says something after 3 in one day.

## Dogs

The route has six dogs. Each has a name you learn, a temperament, and trust that carries over between days. They're both the main access obstacle and the coziest progression in the demo.

**Trust (0–100)**

- A biscuit gives +25 (one per visit).
- A calm visit, with no jogging in the yard, gives +5.
- Jogging in the dog's yard costs −10.
- Below 30, a DV dog blocks its yard. From 30 to 60 it tolerates you. At 60 and up it greets you at the fence and walks the fence line with you.

**Behavior states:** asleep or idle, then alert (you're within 12 m or open its gate), then barking (holds position) or charging (DV dogs only, up to the gate). A biscuit makes it satisfied. At 60+ trust it escorts you instead.

**Bites:** a bite does no damage. The dog grabs your pant leg and walks you back out the gate, the stop becomes a DOG can't-get, and the printout notes it. There's no health and no fail.

| Dog | Where | Code | Start trust | Notes |
| --- | --- | --- | --- | --- |
| Biscuit | 1207 Elm | DV ROF | 0 | Shepherd mix. If you feed him daily, he's your best friend by Day 5 |
| Pepper | 1109 Oak | FOOTBALL | 30 | Dachshund. Nips at your boots, which is funny. Trust rises fast |
| Duke | 1214 Elm | DOG WATCH | 40 | Lab on a chain that reaches exactly to the meter |
| Rosie | 1123 Oak | DOG | 70 | Old retriever, usually asleep, wakes up slowly |
| Gus | 1100 Oak | DOG | 50 | Barks through the front window. Harmless |
| Two-Tone | Dead end, loose | none | 20 | Belongs to nobody. Sits at the alley end facing the 1117 gap. Follows you to its edge and never goes in |

## The demo map: Route 14

Route 14 is two short blocks of 1920s–1960s houses on Elm and Oak, split by a gravel alley, with Oak dead-ending at a wooded ravine. It has 36 stops and about 40 meters, roughly 450 m end to end. A novice walking in book order should use the whole day, and a fluent player should finish in 8–9 real minutes.

&#91;embedded content: Route 14 · schematic, not to scale\]

From Oak Street the house numbers just skip. From the alley you can see the missing lot, the drop wire running into it, and Two-Tone watching it.

**Stops that matter**

- **Church (Elm north):** the meter room behind the back door needs KEY 14.
- **Closed corner store (Elm & 11th):** a commercial meter with a bypass cable around it. A tampering find worth a bonus.
- **Duplex (Elm south, east block):** two meters, and one is mounted upside down so it runs backwards. The second tampering find.
- **Lindqvist (Oak north, east block):** a basement knock. She's retired, offers coffee, and remembers the last reader.
- **1117 Oak:** the book lists it as VACANT, EST, with the last reader's comment COUNT FROM ALLEY. From the street the numbers jump from 1115 to 1119.

**Between the houses**

| Space | What's there | Why you'd go |
| --- | --- | --- |
| The alley | Gravel, garages, burn barrels, fence gaps, a pole line with service drops | It's a shortcut between Oak and Elm backyards once you know the gates. It's also the only place you can see the 1117 gap |
| The 1117 gap | Sumac and buckthorn between 1115 and 1119. A drop wire from the alley pole disappears into it | The mystery |
| Ravine footpath | Runs from the Oak dead end north to behind the closed store, past a culvert and a frozen creek | Saves about 40 s. Two-Tone hangs out there. On Day 4 the footprints use it |
| Rail spur | Unused track beyond the ravine, and a signal cabinet with its own meter that isn't in any book | An ambient oddity: the cabinet's seal is fresh every morning, though no crew ever comes |

**Ambient oddities** (no payoff in the demo; the playtest checks whether anyone noticed)

- 1213 Elm is dark every day, but its disc spins fast.
- The same laundry hangs on a line behind 1105 Oak all week. By Day 5 it's frozen stiff.
- Two-Tone always faces the gap.
- The fresh seal on the rail cabinet.

## The 1117 Oak thread

There's one thread with five beats, one per day. Every beat sits off the route and can be ignored. It asks what is drawing power on a lot with no house, and it ends on a question, not an answer.

**Rules for the thread**

- It's never needed for pay or progress. You can estimate 1117 every day and finish the demo.
- The handheld only reflects the thread after you've found something physically, except for Day 1's book entry.
- It escalates one notch per day.
- Each beat has a mundane reading and a wrong one, and neither ever wins.

| Day | On the route (anyone sees it) | Off the route (only if you look) | Depot gossip |
| --- | --- | --- | --- |
| 1 | Book: 1117 OAK, BK, VACANT, EST, COUNT FROM ALLEY. The street numbers skip from 1115 to 1119 | Count back fences in the alley and there's one gap of overgrown brush. A drop wire from the pole runs into it | Dale: "Fourteen was Arne's. He asked to go to drive-by." |
| 2 | Lindqvist, over coffee: there's never been a house on that lot since she moved in, in 1958 | Push into the brush: an old meter on a post, glass fogged, disc turning steadily. Reading it triple-beeps (no last reading). Confirm it and the handheld adds stop 37, 1117 OAK POLE | Trish: billing has no account for 1117. "Just leave it estimated." |
| 3 | Stop 37 is now in the book, with your number as its last reading | Today's read is exactly what a family of four would use. A trampled path leads deeper into the brush to a trap door set flat in the ground, padlocked. None of your keys fit | Ray, the new hire, says stop 37 showed up on his parts sheet too, on a different street |
| 4 | Snow overnight. A line of footprints in company-issue boot tread walks your route ahead of you, stopping at each meter in book order | The prints go into the 1117 gap and don't come out. Stop 37 already has a read entered at 5:12 AM under your reader ID. The padlock hangs open | Trish: "You came in early? Your handheld uploaded at five." |
| 5 | Cold snap. Stop 37 reads lower than yesterday, so the meter has run backwards. Triple beep | Lift the trap: a dry crawlspace, floor joists overhead, under a house that isn't there. Another meter, and another trap door. Lift it: a third. The demo ends on that third lift as the handheld scrolls to stop 38 of 36 | Ending card |

**Why it's ambiguous:** every reader wears the same boots, and handhelds get mixed up on the dock. A meter on a post can be an old construction service. But the crawlspace has no house over it, and that's the one thing the demo never explains.

## Progression in the demo

The demo tests three rewards: free afternoons from speed, tools that open access, and dogs that learn you. Money stays small and mostly buys conveniences.

**Pay** (placeholder numbers, not researched)

- The book pays a flat 6 hours at $9.40, so $56.40 a day however fast you finish.
- A tampering find pays a $50 bonus. There are two in the demo.
- A misread caught by billing costs $2. More than 3 estimates in a day earns a supervisor note but no deduction.

**Supply shelf at the depot**

| Item | Price | Effect |
| --- | --- | --- |
| Biscuits (box of 6) | $2 | +25 trust per biscuit, one per dog per visit |
| Headlamp | $12 | Lights trap doors and basements, so those reads are faster |
| Gloves | $8 | Removes the Day 5 cold sway on close-ups |
| Winter boots | $20 | Takes back the 15% snow slowdown |
| Fence scope | Issued Day 2 | Read over the fence |
| Key ring | Issued Day 3 | Opens KEY nn gates and the church meter room |

**Free time:** after the last stop, the clock runs until sunset. Anything you do in the afternoon is unpaid and unscored. The printout's biggest line is "DONE 11:52".

**Records on the printout:** finish time, personal best, accuracy streak, and estimate count.

**Seniority teaser:** the bid board lists Book 9, "Rural co-op, 41 stops, opens at 30 days", and Book 3, "Old town, trap book". Neither is playable. They test whether the player wants more books.

## Day structure, time and weather

A day runs from 8:00 AM to sunset at 4:40 PM on a 1:30 clock, about 18 real minutes. The clock stops at the depot and in menus.

- **Time scale:** 1 real second = 30 game seconds outdoors. Debug range 1:10 to 1:120.
- **Depot:** a fixed 7:30 scene with no clock. Pick up the handheld, hear gossip, shop, check the bid board, read billing notes.
- **Dusk:** lighting starts to ramp at 4:10, porch lights come on, and the sodium streetlights warm up.
- **Sunset at 4:40:** the handheld locks with NO READS AFTER DARK. Unread stops become estimates, and you walk back to the car in the dark.
- **End of day:** press E on the car door, fade out, depot printout.

| Day | Weather | Effect |
| --- | --- | --- |
| 1 | Overcast, wet leaves, 39°F | Parts day: 12 scattered stops, tutorial prompts |
| 2 | Drizzle, 43°F | Puddles in the alley. Fence scope issued |
| 3 | Overcast and windy, 34°F | Leaves blowing. Key ring issued |
| 4 | 3 in. of snow overnight, 27°F | Footprints show (yours and others'). Meters need wiping. Off-path walking is 15% slower |
| 5 | Clear cold snap, 7°F | Visible breath. Close-ups sway without gloves. Biscuit stays inside until you knock |

## UI and UX

The world and the handheld are the interface. There's no minimap, no markers and no quest log.

- **Prompts:** short text at bottom center, only when you're looking at something usable within 2 m ("Read meter", "Open gate", "Lift trap", "Knock").
- **Route map:** the last reader's hand-drawn sheet, with streets, alley, stop numbers in pencil, and a few of his notes in the margins. There's no you-are-here dot. The one margin note by Oak says "count".
- **Watch:** raise your wrist to see the time. There's no clock on screen.
- **Printout:** a dot-matrix sheet at the depot with reads, estimates, yesterday's billing catches, finish time, pay, bonuses and records.
- **Dialogue:** subtitles with a name, one to three lines per character per day, no choices in the demo.
- **Accessibility:** every sound cue also has a visual one (the hi-lo beep flashes the LCD, barking shows in the dog's animation). Subtitles are on by default. Settings cover mouse sensitivity, invert Y, FOV and volume.
- **Saving:** autosave each morning at the depot. The pause menu has Resume, Settings and Quit.

## Art and audio direction

The look is late-PS1/early-PS2 low poly rendered at 480×270, in a November palette. The one exception is the meter close-up, which renders at full resolution so dials are always readable.

**Art**

- **Render:** a 480×270 internal buffer upscaled with nearest filtering, light vertex snapping, affine warping off, fog from 60 to 120 m, and dithered gradients.
- **Readability rule:** when you press E on a meter, the close-up switches to a native-resolution camera. Never make the player squint at dials.
- **Palette:** wet brown, grey aluminum siding, faded green trim, warm yellow windows, sodium orange at dusk, blue-white snow on Day 4.
- **Meter kit:** 4-dial and 5-dial electric clock meters, an odometer-style electric meter, and a 4-dial gas meter, each with a glass dome, a seal tag and a disc.
- **House kit:** about 8 house shells, plus porches, fences, gate types and garages. Variety comes from paint, trim and yard props: bikes, leftover Halloween decorations, tarps, woodpiles.
- **Life:** each house's windows follow a who's-home schedule, and residents sometimes wave from porches.

**Audio**

- Footsteps by surface: gravel, leaves, wet grass, snow, wooden porch.
- Room tone: distant traffic, a far-off train horn once a day, wind in the ravine, screen doors.
- Handheld: one beep when a read is saved, three for hi-lo.
- Meters: a hum and the disc's tick when you're close.
- No music on the route. The car radio plays an original local-AM station (talk, weather, polka) during the morning fade.

## Technical plan

Build it in Godot 4 with GDScript, two scenes (depot and Route 14), and route and story data in JSON, so it's free software end to end. Target is PC (Linux and Windows) at 60 fps on a mid-range laptop iGPU. Android comes later, and only if the demo passes.

**Scenes**

- `Main` with autoloads: GameState, Clock, RouteBook, Story, Telemetry.
- `Depot.tscn`: the hub room, NPCs, shelf, dock, bid board, printout.
- `Route14.tscn`: terrain, houses, alley, ravine, rail spur, a `Stop` node per address, and tagged `Area3D` volumes for the off-route spaces.
- `Player.tscn`: CharacterBody3D, camera, and a hand rig for the handheld, scope, biscuit and map.
- Prefabs: `Meter.tscn` (with a MeterFace), `Gate.tscn` (4 variants), `TrapDoor.tscn`, `Dog.tscn`, `Resident.tscn`, `Handheld.tscn` (3D model plus a SubViewport for the LCD).

| System | Job | Notes |
| --- | --- | --- |
| GameState | Day, money, tools, dog trust, stop results, story flags | Saves JSON each morning |
| Clock | Time scale, dusk ramp, sunset lock | Emits signals for lighting and the handheld |
| RouteBook | Loads `route14.json`, stop order, codes, estimates, hi-lo | Story can add stops (37, 38) |
| MeterFace | Draws dial hands from a true value, with fixed slop per meter ID | Hand angles and the correct answer come from the same function |
| Interaction | 2 m raycast, prompts, hold-to-act | One component on every usable thing |
| DogAI | State machine plus trust, NavigationAgent3D inside yard bounds | The chain length is a hard leash |
| Story | Per-day beats keyed on flags. Spawns and hides props, edits the book | Data-driven, so beats can be retuned without code |
| Snow and footprints | Player footprint decals every 0.7 m on snow (cap 400, oldest fade). Day 4 trail is decals along a `Path3D` that follows book order | The trail is authored, not simulated |
| Low-res render | SubViewportContainer with stretch shrink 4 and nearest filtering | Shrink drops to 1 during a meter close-up |
| Telemetry | Event log to `user://telemetry/day_N.csv` | Feeds the playtest metrics |

**Dial math.** The hand positions and the correct answer come from one value, so the "take the lower number" ambiguity happens on its own:

```gdscript
# Hand angle in degrees for dial i of n (0 = leftmost).
# Counterclockwise dials also print their numbers counterclockwise.
func dial_angle(value: float, i: int, n: int, slop_deg: float) -> float:
	var place := pow(10.0, n - 1 - i)
	var pos := fmod(value / place, 10.0)   # 0.0 to 10.0, continuous
	var clockwise := (n - 1 - i) % 2 == 0  # rightmost dial turns clockwise
	var angle := pos * 36.0 + slop_deg
	return angle if clockwise else -angle

# The correct reading is the integer part, zero-padded.
func true_reading(value: float, n: int) -> String:
	var whole := int(floor(value)) % int(pow(10.0, n))
	return str(whole).pad_zeros(n)

func hilo_ok(entered: int, last: int, kwh_per_day: float, days: int, season: float) -> bool:
	var expected := kwh_per_day * days * season
	var used := entered - last
	return used >= 0.5 * expected and used <= 1.6 * expected
```

**Route data.** One entry per stop:

```json
{
  "route": "14",
  "book": "6",
  "parts_day1": [3, 6, 9, 12, 14, 17, 20, 23, 26, 28, 31, 34],
  "stops": [
    {
      "id": 14, "address": "1207 ELM", "side": "BK",
      "meters": [{"type": "elec_clock_4", "id": "48213-07", "start": 4712.6, "kwh_per_day": 18.5}],
      "codes": ["DV ROF"], "gate": "reach_through", "dog": "biscuit"
    },
    {
      "id": 28, "address": "1117 OAK", "side": "BK",
      "meters": [],
      "codes": ["VACANT", "EST", "COUNT FROM ALLEY"], "story": "gap"
    }
  ]
}
```

**Telemetry events:** `stop_start`, `meter_read` (entered, true value, seconds), `hilo` (re-read or confirm), `estimate`, `card`, `dog_event`, `area_enter` and `area_exit` (alley, gap, ravine, rail), `map_open`, `day_end` (finish time).

## Build plan

Build in seven steps, each with an exit test. Step 1 is a deliberate early kill point: don't build a town until the dials pass.

1. **Dial toy.** A grey room with 20 random meters (4- and 5-dial clock, gas, odometer), the handheld, entry and hi-lo. *Exit:* is meter 20 still pleasant? Hypothesis 1 gets its first check here. If it fails, stop.
2. **Greybox route.** Route 14 blocked out with all 36 stops, gates, trap doors, codes, CARD and EST, the clock, the sunset lock, and the printout. *Exit:* your second run of the route is clearly faster than your first.
3. **Dogs and residents.** Six dogs with trust and biscuits, basement knocks, and Lindqvist. *Exit:* Biscuit moves from obstacle to friend across three test days.
4. **Depot and days.** The depot scene, gossip, shop, billing catches, morning autosave, the 5-day sequence, weather presets and snow. *Exit:* a full 5-day run works end to end with no story.
5. **Story pass.** The 1117 beats, the Day 4 trail, the trap chain, the four oddities, area volumes and the end card. *Exit:* every beat fires and can be skipped.
6. **Art and audio.** The low-res pipeline, house kit, meter models, footsteps and ambience. *Exit:* screenshots look like a place, and the close-up dials read cleanly.
7. **Polish and telemetry.** Tuning, prompts, settings, CSV telemetry, and one full clean playthrough. *Exit:* ready for the playtest.

## Playtest plan

Play all five days in one or two sittings without notes, then check the telemetry against the targets below and make the call using the decision rule at the top.

**Who:** you first, for hypotheses 1–3. You'll already know the mystery, so get two or three people who haven't read this doc for hypotheses 4 and 5. Watch them without hinting.

| Metric | Source | Keep signal |
| --- | --- | --- |
| Median seconds per read, Day 2 vs Day 5 | `meter_read` | Falls 40% or more |
| Route finish time, Day 2 vs Day 5 | `day_end` | Falls 35% or more |
| Map opens per day | `map_open` | Near zero by Day 5 |
| Estimates per day | `estimate` | 3 or fewer from Day 3 on |
| Misread rate after Day 2 | `meter_read` | Under 5% |
| First visit to the 1117 gap | `area_enter` | Before Day 3, with no hint |
| Share of free afternoon spent off the route | `area_enter` / `area_exit` | Over half |

**Questions afterward**

1. Which dog do you remember, and why?
2. What do you think is at 1117 Oak?
3. Did you want a Day 6? What for?
4. When did reading start to feel like work, if ever?
5. Did anything feel unfair or fiddly?
6. If there were no mystery, what would you do with a free afternoon?
7. Did you notice the laundry, the dark house, the rail cabinet or Two-Tone?

## Open questions and risks

The biggest risk is dial fatigue. The demo asks for about 150 reads, so that's the first thing to watch.

- [ ] **Dial fatigue.** If hypothesis 1 wobbles: cut the route to 24 stops, raise the odometer share to 50%, or move the walk-by radio receiver into the demo as an unlock.
- [ ] **Walking only.** Is 450 m of walking pleasant five days running, or does it need a car hop between the two blocks?
- [ ] **Era.** Start with the 1991 handheld, or with a paper book and make the handheld the first unlock?
- [ ] **Tone.** Does the cozy town survive the Day 4–5 beats, or do they tip it into horror?
- [ ] **Shared lore.** Is this the same entity as 24 HR Towing and the sailing sim, or its own thing?
- [ ] **Locksmith fallback.** If the meters fail hypothesis 1 but the gaps pass hypothesis 4, a locksmith's lock puzzles could carry the same town and the same gaps.
- [ ] **Numbers.** Wage, prices and temperatures are placeholders.

## Sources

- [Another story for Drew](https://diaryofamadhomeowner.com/2015/09/another-story-for-drew), a former Public Service Company of Colorado meter reader's account (1989–1995): handhelds, comment codes, trap meters, read-over-fence scopes, tampering bonuses, and finishing by noon.
