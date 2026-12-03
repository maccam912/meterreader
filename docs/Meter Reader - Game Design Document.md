# Meter Reader

## Full-game design

Ashby, Wisconsin, November 1991. On your first morning with Central Wisconsin Gas & Light, 1203 Elm is the house with the boy in the kitchen window. By your third visit he has a pencil. He holds his pad against the glass so you can check his number against yours. By then you probably know which gate to take to the next meter, too.

This is a first-person walking game about getting good at a particular job in a particular town. Allow about **four hours** for a first playthrough that earns a regular book and finds out what draws power at a vacant address. Those are two separate accomplishments. You can earn the book with Arne’s card still folded in your pocket. You can solve his problem while you’re still the relief reader. Tomorrow there will be houses to read either way.

### What we have to build on

The playable prototype covers November 18–22. Its five ten-call sheets visit Oak Ward, Mill Flats, Spur End, Mill Flats and Oak Ward. All three neighborhoods connect on foot. Thirty paid addresses already have meter faces, serials and service notes. Repeated visits advance the readings. The player can file, estimate, learn Biscuit’s gate, wipe glass, follow a paper map, keep field notes, and resume partway through a shift. The thing to keep is the moment a doubtful dial resolves when you look at its neighbor.

This document designs the game *beyond* that build. Friday’s third hatch becomes an investigation the player can complete on any shift. Career bids, a supply counter, new calls and a resolved case are full-game features. The original prototype brief records the dial rules, art direction and early playtest questions. [Prototype design document](Meter%20Reader%20-%20Prototype%20Game%20Design%20Document.md)

## A working day

**7:30, depot.** Pick up a ten-call sheet and yesterday’s returns. The forecast is a line on the dispatch board. Dale generally has one thing to tell you, such as “Birch is clear if you take the cinder side.” A new tool is on the counter with someplace to try it. Coffee, conversation and the drawer for disputed accounts can wait. One tap takes you out to the wagon.

**8:00, in the field.** Find the number on the porch, use the side code on the handheld, check the last two digits of the serial and get eyes on the face. Read the clock dials left to right, taking the number each hand just passed. At a boundary, the dial to the right tells you whether the larger one has rolled over. Enter the full width, including leading zeros. Odometers give the eyes a rest. On the 9-to-0 interval, record 9 until the hand passes 0. A single beep files the read. Three beeps give you a second look. A cold house with electric heat can genuinely be high. Confirming a number you have checked is good work.

Walk the sheet in any order. A beginner can follow the printed sequence. Someone who knows Oak can take Elm’s back gates on the outward leg and do every street-facing meter on the way home. For an inaccessible account, choose a return visit, a resident card where permitted, or an estimate. Leaving a card closes that call as CARD for today. The returned slip tells you who supplied the number. You can make a physical check on the next sheet. Field notes can carry a short pencil annotation such as “loose catch on alley side.”

**Done by noon.** Noon is the practiced reader’s target. A first ten-minute circuit gets you back to the last meter around one. The last paid entry stamps the finish time, even if you spend the afternoon in another district. Dock immediately, go see if Lindqvist has her thermos back, try a shortcut, or pick up an investigation. A fast reader earns a longer afternoon. At 4:40 the instrument lets you finish the read in hand, estimates the remaining paid work and directs you back to the wagon. An unfinished inquiry keeps its evidence and its place.

**At the wagon.** The dot-matrix slip leads with the time you finished. Under it are physical reads, resident cards, estimates, billing returns and pay. A comparable previous time is shown when you’ve worked the same sheet. The flat book pays $56.40. A wrong number returned by billing costs $2 on the next payslip. An honest estimate earns the day rate. Supplements never enter those totals. No grades for a walk after lunch.

### What changes from one sheet to the next

Keep Route 14 compact. Add two paid accounts to each existing district, bringing the town to **36 regular accounts**. The master book contains all 36. A dispatch sheet selects ten. Most November returns are explicitly marked comparison reads while the company checks its new handhelds against its existing service records. The monthly billing read is marked separately. The customer gets one bill for the period.

| District | New accounts | What route knowledge buys |
| --- | --- | --- |
| Oak Ward · Elm and Oak | The church at 1217 Elm and the side unit at 1121 Oak | A key opens the church meter room from the alley. At the duplex the two meters are side by side. A reader who checks the serial can avoid a perfectly plausible wrong read. |
| Mill Flats · Mill and Birch | The pump office at 220 Mill and a washhouse at 315 Birch | The pump stack gets you home in low cloud. The washhouse can be reached from the cinder lane without knocking near the day sleepers. |
| Spur End · Pine and Depot | The lunch counter at 420 Pine and the freight office at 515 Depot | The kitchen is busy at noon. Reading it on the outward leg leaves the covered loading walk for the way back. The freight office’s regular account and the equipment in its waiting room are separate reads. |

On a usual sheet, seven or eight calls should run exactly as the player remembers. Give each morning one recognizable incident. Up to two other calls can have a small access change. Combine changes at the same house where possible. Someone who likes the sound of ten clean entries should get whole stretches with just that sound.

The table gives the fifteen authored sheets in their default dispatch order. After the first five, you can swap the order of the outstanding assignments. Each goes off the board when docked. Ray’s handover sheet stays last. Later account trades apply to the ordinary calls on a sheet so the house with that morning’s incident is always available. These are ordinary reasons to remember a day. All fifteen work with the Oak inquiry unopened.

| Sheet | District | What makes this morning different |
| --- | --- | --- |
| 1 | Oak | The child at 1203 counts with you. An easy odometer precedes the first alternating dials. Biscuit’s yard has a second entrance for anyone who spots it. |
| 2 | Mill | A father at 206 mouths “baby asleep.” Lift the tin rain shield and he gives you a thumbs-up. A first returned number is worked through at the depot if there is one. |
| 3 | Spur | At 513 Depot, check the serial on a five-dial face. A spare register beside it has an easier number and the wrong plate. The rail hand lends you a pencil. |
| 4 | Mill | The peony bed at 317 has disappeared under the first snow. The sticks its owner set out mark the path around it. The cinder lane has already been shoveled. |
| 5 | Oak | The clothes at 1105 have frozen on the line. Biscuit recognizes a familiar reader. The child at 1203 has written down the time he expects you. |
| 6 | Spur | Two coffee cups are cooling at 517. Bring the rail hand’s pencil back on the loop and he shows you the platform steps he uses. |
| 7 | Oak | The church custodian is setting out folding chairs. You can leave them to it and use the alley service door with your ring. |
| 8 | Mill | One meter has been exchanged. Its low reading is fine. Compare the physical serial with the exchange slip and file a new baseline instead of confirming a bad low. |
| 9 | Spur | Lunch-counter deliveries fill the front walk. The owner props the side door with a sack of onions until lunch. You can work your route in either direction. |
| 10 | Oak | The duplex tenant has painted both meter boxes the same green. The stamped plates settle which bill belongs upstairs. Your margin note will be there next visit. |
| 11 | Mill | Sheets are up on the washhouse lines. Duck under the empty end or read from the lane with the scope. From the dry side you can hear the cloth snapping. |
| 12 | Spur | A high reading at 414 Pine looks like a keying error. The house has electric heat. Check the face once, confirm the number and see billing accept it. |
| 13 | Oak | Lindqvist leaves the service cupboard hooked open. The boy at 1203 can now read the odometer to you. Give him a second to finish if you like. |
| 14 | Mill | The father at 206 finally opens the window. The baby is awake. He asks which side of the tin to clear once the next snow comes. Your answer becomes his access note. |
| 15 | Spur | Ray rides out to learn your round. At one awkward stop he uses the note you left, or asks which entrance to take if the margin is blank. You hand him a book another person can work. |

After these fifteen, dispatch draws from the same accounts. It rotates the least recently visited homes back in, keeps neighbors together, and gives the next district a turn. One-use events stay spent. Familiar households get small ongoing states such as shutters up, wash day, the dog at the window, or the cleared gate. Repeating a favorite sheet remains a choice at the board.

### Weather you can use

Keep the opening week’s overcast, drizzle, low cloud, first snow and clear cold. Later forecasts follow short runs of plausible conditions. A thaw leaves puddles, a freeze leaves an icy shortcut, and a plowed path stays clear until more snow falls. Dispatch writes the forecast before you select a sheet. The weather, route and resident states survive a pause or quit.

| Morning | Difference underfoot or at the glass | What the player can do with it |
| --- | --- | --- |
| Still and grey | Good contrast on brass numbers. Sound carries down the alley. | Learn a new sheet or try a longer sightline with the scope. Some mornings can simply be easy. |
| Drizzle | One exposed face needs a wipe. Covered walks stay dry. | Read the sheltered side in one pass. A little awning you barely noticed last time earns its keep. |
| Low cloud and wind | A loose shield swings back and one sightline fills with canes. | Hold the shield with the context action, or use the back angle. Nearby street signs stay legible. |
| New snow | One exposed cover needs clearing. Another can be read from its shoveled side. Plow ridges and soft yards slow a crossing. | Take the cleared lane, wear boots, or cut fresh tracks. Prints make an *optional* clue easier to see. |
| Clear cold or thaw | A cold spell raises use at electric-heated homes. Meltwater makes the low ravine path muddy. | Confirm a real high, or take the dry spur path. The meter face and keypad stay steady and readable. |

Every ten-call sheet still has ten reachable or estimable accounts. Weather adds at most one extra clearing action beyond the sheet’s normal obstacles. Sound, small animations and residents carry most of the change. A reader can watch the snow fall for a minute without acquiring a new chore.

## What the reader earns

Experience lives in the town. Biscuit remembers a calm visit or a biscuit and eventually walks the fence with you. A penciled gate note saves a trip around the block. The tool shelf changes how you approach a real meter. Career credit comes from docking paid sheets, including honest estimates. None of it depends on visiting 1117.

| Available | Equipment or privilege | Difference on the next route |
| --- | --- | --- |
| First morning | Handheld, paper maps, basic light, one box of biscuits | Tap a dial to magnify it. Try the street or alley approach. Kneel at a low face with a single context action. |
| After one sheet | Issued 4× fence scope | Read a front-facing meter through a fence without waking a dog. You still find the serial and enter the digits yourself. A face turned away needs another approach. |
| After two sheets | Issued district key ring | A tagged service entrance opens from the alley. The same key works on every visit. A missed key pickup stays on the hook. |
| From the first payslip | Biscuits $2, gloves $8, clip-on headlamp $12, winter boots $20 | Gloves make clearing wet glass a single motion. The lamp leaves both hands free under a cover. Boots recover the lost pace in soft snow. The first check can cover all three comforts. Pick what suits that week. |
| After five sheets | Relief board and a wax pencil for the map | Choose either of the next two available sheets and mark a gate, entrance or sheltered path. Deferred sheets stay on the board. |
| After eight sheets | Issued inspection mirror | Read the serial at the back of a paired box or a register recessed under a sill. The image is reversed in the mirror. Tap to steady it and compare against the plate diagram. Walking around still works. |
| After twelve sheets | Make up your own district sheet | Take the dispatched ten as usual or trade up to two eligible accounts in the same ward. Put the day sleeper, a favorite dog or a tricky re-read on a route you know. The dispatch slip names the morning’s fixed call before you select the other nine. |
| After fifteen sheets | Bid for a regular book | Pick the district you want your name on. Dale replaces RELIEF with your name on its binder. This earns the work ending. You can keep that round, take cover shifts, or pick up Arne’s card for the first time. |

The supply prices are game values. The important late reward is being trusted with a book and making it easier for the next reader. An ignored career bid waits alongside the next paid shift.

## The vacant service at 1117 Oak

*The rest of this section gives away the case.*

The warmest place on the freight platform is a little waiting room with six hooks, a bench and a heater. Mill workers wait there between the end of a shift and their lift home. On Oak the footpath dips below alley grade. A door is set into the ravine bank beneath the sumac. From the sidewalk you can look straight over the lintel and see an empty lot. People waiting for a lift on Oak use this door. The iron service lid sits on the higher ground beside the path. They hang their coats on the same six hooks. There is one room with two ordinary passenger doors that open several streets apart. Put your hand through either one and somebody at the other door can take it. Both of you can look out at the weather on your own street.

That is the one strange fact about Ashby. A person, heat, a pencil or the last cup of coffee put into the room through either entrance is there for everyone. From the street at Oak you see brush and open sky. From the bench, the floor over the Oak service hatch is the floor under your boots at the freight depot. The reason those particular doors meet can stay a mystery. A player can establish everything the room *does* in a single present-day experiment.

### Who pays for the heat

Arne and the other readers buy heating vouchers at the utility counter and give them to the freight attendant. She keeps the room open so the night shift has somewhere warm to wait. Gas & Light’s prepaid heater has two instruments. The older one at Oak looks like the electric clock meters you’ve been reading all week. Behind its little tin shield the register plate says **CREDIT LEFT**. The sealed meter at the freight end, 61084-02, says **HEAT DELIVERED**. Both use the same units. The heater itself is the load that turns the disc. The rest of the freight office has its own ordinary meter.

| What somebody does | Oak credit left | Freight heat delivered | What it establishes |
| --- | ---: | ---: | --- |
| Read both instruments before the first voucher | 0038 | 0184 | The face and the plate identify each starting value. |
| Apply a paid 16-unit voucher | 0054 | 0184 | Adding credit leaves the delivery meter still. |
| Apply a second 16-unit voucher | 0070 | 0184 | A second payment looks exactly like another family’s worth of usage if you read the wrong column. |
| Run the heater for 16 units | 0054 | 0200 | Sixteen units have been used once. The credit register spends them as the delivery register counts them. |

Those four readings come from the **settlement strip attached to the disputed draft**. Its four rows carry times, terminal codes and paired numbers. The attendant has the transaction stubs and the room’s heater log. The player lays these alongside the strip to identify which rows were payments and which was a run. The copies stay in the drawer until the dispute is settled. The player can arrive halfway through November, in any weather, and still reconstruct the example. A fresh field test uses the actual current readings and whatever fraction of a unit the heater consumes during it. Nobody waits for sixteen units to burn. On the glass, the stripe and the fractional movement respond as soon as the heater comes on.

The fault is in the new billing import. It treats an increase in the unclassified Oak register as delivered electricity and routes the unassigned line to the operator’s statement using the freight terminal ID. Oak has never had a household account. Here is one disputed line in isolation. Arne paid for voucher 214 at the counter. Its 16 units were issued to the room. The heater used them, and the freight statement correctly shows **16 delivered, 16 prepaid, $0 due**. The same account’s Oak supplement now asks for **16 more units’ worth of money** because the voucher took the balance from 0038 to 0054. The later decrease raises a low-reading exception. It never cancels the earlier charge automatically. Trish has held the disputed draft. Finding it on shift two or shift twenty carries the same stakes.

Arne spotted the false high and asked for drive-by work so he could get the freight terminal’s copy on the early run. He wrote **COUNT FROM ALLEY** because the field clerk needs a verified site and serial to reclassify the unnumbered post. Nobody can locate it by counting front doors. Ask him straight out and he’ll give you his half of the receipt. “I bought heat on Tuesday. On Friday she asked me if I could buy Tuesday again.” He needs a walking reader and a reader at the other end to establish what the two registers actually measure. Trish wants that proof before she takes a physical meter off the list of billable consumption registers.

You can also meet Noreen at the Birch washhouse when she closes up. Her lift runs twenty minutes later than her shift. If you ask who uses the room, walk over with her. She carries Lindqvist’s thermos down the bank and pours two cups. Her husband waves through the platform door. For her, the remarkable thing is that a stranger at the gas company buys her twenty warm minutes at the end of a wet day. The person who follows her gets a good look at both entrances. The person who asks the freight attendant for the key can discover the same thing on their own.

### How a player finds that out

Only looking, reading, asking, comparing or filing moves the case. A regular dispatch can tell you it will snow. It never announces that somebody used your reader ID before dawn. The first invitation is always the loose card. Open **Field notes** to put a penciled circle around one place you personally have reason to visit. Fold the card to clear the circle. The paid addresses stay in the handheld. If you want help, ask Dale “Where would you check?” and he gives a street, landmark and reason drawn from the evidence you have.

| Question | Something you can do | Evidence and the next choice |
| --- | --- | --- |
| Where is a service with no house? | Stand behind 1115 and 1119, count fence spaces, follow the drop, clear the sumac and physically read the post. Check its plate, 00037-17. | If Oak is the first site you file, the book adds supplement 37. An estimate leaves Arne’s loose card untouched. The small tin shield bears the freight-room emblem. You can take the serial to Trish, ask Lindqvist about the path, or cross town to look for the emblem. |
| Did someone take my handheld? | Use **Request source slip** on an observed plate. The copy shows a 05:12 posting under your ID from this morning, before your 7:30 pickup. Take it to the freight counter and ask who operated the terminal. Ray will run a second clearly marked query while your own handheld stays in your pocket. | Each morning at 05:12 the freight terminal sends its opening balance, including the last voucher. The source ticket identifies a balance check. Reprinting or polling it never applies the voucher again. The attendant signs the source copy. The dock adds the assigned reader’s ID to any exception posted against Book 14. Your ID appears again on the daytime copy. The time is real. The name describes who has the book, and you have proved it. |
| Who went into the sumac? | Follow the chipped right heel to the Oak entrance, or compare the print in the sheltered clay beside the Oak sill with the sole of Ray’s boot. He will put it on the service step for you. Ask him where he comes out. | Ray delivers the early vouchers on foot. His heel has a dime-sized nick. “I took Oak in. Came out on the platform. Walk it with me sometime.” Snow shows his walk to the waiting room. On dry days the clay on the Oak sill and his actual boot show the same nick. |
| Is this somebody’s house, or a second waiting room? | Accept Ray’s invitation or ask the attendant to open the access with her service key. The ward keys fit neither latch. Lift the three lids. The first shows dry joists, the second a porcelain check meter, the third the underside of the freight counter and the sound of its ticket printer. | Whichever plate you file second opens **38 OF 36**. On a freight-first run Depot is your 37 and Oak is 38. That also explains why Ray calls Depot Road *his* 37. The numbers count supplemental sites added to each copy of the master book. The lids are a way into one shallow service space. You can stand back up at Oak whenever you like. |
| Could a wire just be repeating what I see? | Set up at either door. Ray opens the other. Tear a corner from the bottom or the top of a blank slip, at your choice. Hand the torn part across the bench while both street signs are visible. Ray holds it against the part still in your hand. | The edges fit, with both doors open. Ray can hand it back immediately. A cable could carry a meter reading between these streets. It could never carry that piece of paper. From the bench, watch a worker enter from Mill Flats by the Oak path and leave through the freight door to meet her ride. |
| Is the falling number a bad read? | At the counter find Arne’s receipt and the settlement strip Trish held. Match voucher 214, the site plate and the 16 units. Notice which register moved when someone **added** credit. Ask the attendant to demonstrate the heater. | A swapped meter, a stuck dial and a vacant house with its lights on each fail a different part of the evidence. You have an explanation for the increase and a prediction for what will happen next. |
| Can I prove which amount to bill? | Bring Ray to the other face. With the heater off, apply the utility’s one-unit service credit. Ask Trish to preview that transaction with the old classification. The draft adds a unit of household use before the heater has even clicked on. Now ask the attendant for heat. Call which face should move at each step. Watch the register you chose and compare Ray’s carbon of the other. | First Oak rises alone. Then its disc runs down as the freight disc runs up. The office covers the service credit on its own test slip. If your prediction was wrong you can change sides, repeat, and look again. Your pay and the room’s credit are safe. |

Both register serials appear beside their terminal codes on the settlement strip. Matching the plates puts the right glass face beside each column of figures. Matching the torn paper establishes where the two doors open. The heater test tells the reader which figures belong on an invoice.

**Order and recovery.** A reader at Spur End can meet the attendant, inspect the freight plate and take the receipt before ever touching Oak. Opening the Oak card later connects the two records. Ray speaks plainly if you ask early. His knowledge saves searching but leaves the two-person experiment for you. The player needs both site identities, the witnessed room, the matched payment and the observed register test to file a supported correction. The ID investigation, the tracks and the three-lid approach are ways in. Walking through the passenger doors and identifying both faces also works. Looking twice makes one note. Every reached fact remains available, including from the opposite end.

The service key and test credit are free at the counter as soon as you ask about the equipment. Ray can meet you on the same shift, with a short cut to his arrival. The wagon lets you request the depot’s records copy while in the field. Office actions pause the clock. At dusk retain either half of a reading pair, the settled example and any completed experiment. If you need *simultaneous* readings on a return visit, start a fresh pair with Ray. An old figure never masquerades as a live one. A work-only player can start this whole sequence after getting a permanent book.

### Filing the correction

At the ordinary handheld, choose **Correct service record**. Put the two observed plates on one waiting-room service card. Assign the Oak face to **prepaid balance**, the freight face to **delivered heat**, and mark voucher 214 against the line it already paid. Trish returns an incomplete slip with one specific question, such as “Which instrument stayed still when she put the voucher in?” The supporting notes reopen alongside it. A player who knows the answer can make the correction in three pencil strokes.

Trish reruns the same draft in front of you. You can lay the two copies side by side. Reclassifying the register removes the spurious Oak lines for both top-ups. Compare voucher 214’s line to see exactly what changed. The heater usage, payment and operator are still on the freight copy. She sends the room a corrected statement and gives you a permanent service label. The optional last walk is to screw the label to the Oak post and take Lindqvist’s thermos back through whichever door you like. The attendant pours the last cup for a worker with her mittens on the radiator. If you put a hand on it, it’s warm. That was where the sixteen units went.

The case earns its own ending here. Later visits keep the correct labels, live balances and both doors. The thermal load and the ordinary bills continue. The family at dark 1213 Elm, the laundry at 1105 and Two-Tone watching the alley can have lives outside this case. Give each a small observation or familiar change. A player can leave a yard with a nice detail and a clean read.

## Length, presentation and finishing the game

### A four-hour playthrough

These are first-play targets to measure. A player can go straight at the evidence, or spend weeks doing relief work. The estimate is for someone who does a typical stretch of both.

| Activity | Budget in real minutes |
| --- | ---: |
| Fifteen ten-call sheets, including walking, finding faces, access and manual entry, at 8–10 minutes each | 120–150 |
| Fifteen dispatches and printouts at 1–2 minutes each | 15–30 |
| Six to eight voluntary trips or desk inquiries, including the paired tests and travel beyond the paid route | 45–70 |
| First-use teaching, filing the correction, bid and two short endings | 10–25 |
| **Both accomplishments** | **190–275 minutes (3h10–4h35), midpoint about 3h53** |

Count a walk that serves a paid stop and a clue once. The 1:30 field clock allows 17m20s between eight and 4:40. Nine minutes on a sheet leaves more than eight for a detour. One reader might spend seven short afternoons locating the post, walking with Noreen, checking the morning ticket, inspecting the service bay, meeting Ray at the two doors, reconciling the stubs, and running the heater test. A reader who sees the connection quickly can combine several visits. A reader who wants the whole afternoon for the case can choose estimates or resume on the next sheet. Finishing early always gives the player control over when they go home.

### Field instruments, art and sound

Build for Android touch first in Godot 4.7.2 with the Compatibility renderer, with the existing keyboard and mouse path on desktop. Keep walk and look under separate thumbs. The meter face, enlarged dial, four- or five-digit keypad and confirmation fit on one steady screen. Scope, mirror and lamp use the same context control as reading. Tap to brace a cover or leave an instrument raised. A player can spend the other hand entering digits. The paper map stays up long enough to read a house number, with the wagon and street landmarks on the correct sheet. Keep GPS off the route.

Render the November streets in the prototype’s low-resolution style and the instruments at screen resolution. Reserve warm window light and wet boot marks for places people use. At the final demonstration both doorways and their signs must fit in a single uninterrupted view. The dry joists should look like something you could knock your knuckles on. Give the heater a thermostat click, a slow hum and enough silence to hear when the fan stops. Use the same soft printer chatter for a routine slip and for the case that matters to Arne.

Every beep has a visible counterpart. Label the registers in words and show their motion with a stripe so color and sound carry no necessary proof. Subtitle short conversations. Keep the existing sensitivity, FOV, head movement and volume settings. **Continue shift** restores the sheet, location, time, cleared obstructions, gear, spending, dog trust, weather, paid results and specific evidence. Loading a printed report or a signed correction pays and files it once. Carry old prototype readers forward with their known notes and tools or trust where recorded. A completed Friday opens the relief board with credit for the five docked sheets. Keep witnessed observations as notes. A prototype depth or ending flag alone supplies no new inference about the room or a bill. Bring those readers to Trish with whatever evidence they actually gathered.

### What to build and playtest first

1. **One ordinary week.** Expand one familiar sheet across three conditions. Give a new reader a scope, a useful shortcut and a household that remembers a visit. Time from dispatch to last read, and time spent at the *face* separately. Aim for fluent entries under eight seconds. If the tenth meter is already a chore, fix legibility, spacing and the mix of dials before adding sheets.
2. **One afternoon that solves the case in greybox.** Use Oak, the freight counter, two visible streets, Ray, both working registers and a bill with one duplicate. Give cold readers the loose card. Ask them to predict what adding credit will do before the attendant demonstrates it, then explain the corrected bill. If their answer is “the game said it was haunted,” rework the physical evidence.
3. **Fifteen mornings with the file closed.** Finish the paid career, choose a regular book, and then start the case. In a second run, inspect freight first, break off halfway through the joint test, save, miss the snow, and return under clear skies. Compare with a reader who solves the case early and keeps working. Check pay, notes, both endings and the next shift in all three runs.
4. **A full, uncoached Android playthrough.** Check a recessed five-dial face, a wet gate, the paired-door demonstration, a suspended app and the final correction on a phone. Record real play time, how often a detour interrupted a run of ordinary stops, and which mornings the player remembers. If work runs long, shorten approaches or trade some dials for odometers. If the answer comes too cheaply, improve the experiment the player performs. Add hours only when there is something worth doing in them.
