"""All of the KAALVANSH plan's lists, in one place. `python3 build.py` turns them into content.json, stories.md,
mysteries.md and the published page. Edit here, not in the generated files."""

LANDS = [  # name, levels, hour, one line, [ "title|hook" ... ]
("Kalapur", 1, "III", "The city of rain where the clock stopped.", """The call at 3:17|A dead phone rings, and the voice knows your childhood name.
The room locked from inside|The tenant is gone, the bolt is shut, and the tea is still hot.
The day that never happened|A tea seller remembers a Tuesday that nobody else has.
The man with your face|Someone has been living as you, and living better.
The door at 3:17|A door that is only there for one minute.
The ship with no crew|It docks by itself, with food still warm on the table.
Forty umbrellas|Forty people opened black umbrellas on a dry night. One did not.
The honest smuggler|He admits to everything except the one thing you asked.
The drowned bell|A bell rings from under the harbour whenever someone lies.
The cargo with a heartbeat|One container is warm, and it is not on any list.
The seller of memories|A stall sells the memories of people who have died. One of them is yours.
The song with a wrong note|Every singer in the market makes the same mistake.
The auction of stolen things|The owner is in the room, bidding for his own watch.
Two crimes, one night|Two cases share every clue, and only one answer fits each.
The market that moved|At midnight every stall is one step to the left.
The vault of clocks|A bank keeps no money, only clocks, and all are running.
The lift to minus seven|The building has no basement. The lift disagrees.
The banker who never ages|His photograph from 1924 was taken last week.
Everyone confessed|Fifty people admit to the same theft. Nothing is missing.
The crime you committed|The camera shows you. You were asleep.
The guard who guards nothing|He has stood at an empty wall in the old fort for years.
The portrait with one face too many|Your family had six people. The painting has seven.
The letter to tomorrow|A note in your own handwriting, dated next week.
The witness is the clock|Everything the clock saw is still inside it.
Who stopped the clock|Someone who loved you did it. Now turn the last key."""),
("The Himavat crossing", 26, "the seam", "New mountains, still growing. No roads, no maps.", """The last bus|One seat, two people, and a flood behind them.
The rope of ten|Ten strangers on one rope, and one of them is cutting it.
The first migration|Somebody crossed here long ago, and left warnings that disagree.
The village of statues|Everyone is frozen at dinner. One plate is still being eaten from.
The lake that listens|The ice holds only while nobody speaks.
The false guide|He knows the way perfectly. That is the problem.
The peak behind the peak|You reach the top and find the real one.
The gate that takes a memory|It opens if you leave one behind. You choose which.
The one who moved|A Stopped man is ten steps from where he was.
The far side|The people waiting for you say you arrived yesterday."""),
("Al Sahra", 36, "IV", "A cold desert with palaces under the sand.", """The city under the dune|A chimney in the sand is smoking.
The well that answers|Shout a question. The echo says something else.
The caravan that circles|It has passed your camp four times, one camel fewer each time.
The map drawn by liars|Three gangs sell the same map with three different wells.
The glass garden|Lightning turned the sand to glass, and something is inside it.
The tax collector|He collects one hour from every home, and people thank him.
The salt bride|A wedding dress is found whole in a storm that ruins steel.
The palace of closed eyes|Every statue here has shut its eyes against the same thing.
The water thief|The wells drop every night, and the sand stays dry.
The merchant of shade|He sells shadows. Yours is on the shelf.
The nine towers|Only eight can be counted from any one place.
The sleepless guard|He has not slept for a year, and he is terrified of it.
The buried train|There are tracks under the desert, and they are polished.
The king who left a chair|Whoever sits in it is obeyed for exactly one hour.
The storm with a door|One corridor through the storm is perfectly still.
The scholar's last page|The ending has been cut out of every copy.
The two suns|Someone painted a sun that nobody alive has seen.
The poisoned kindness|A stranger feeds the poor. The poor are vanishing.
The heir of dust|Seven people prove they are the lost heir. All seven are right.
The clock without hands|It is still keeping time for somebody.
The quiet market|Everything is bought in silence, and one word costs a life.
The footprints that begin|They start in the middle of nowhere.
The friend who sold you|The buyer shows you the receipt.
The hour store|A cellar with thousands of stolen hours in jars.
The keeper of Al Sahra|The second keeper has been waiting for you, and is very tired."""),
("The Ashfall Rift", 61, "the seam", "Black rock, falling ash and rivers of fire.", """The black snow|Ash falls in a pattern, like writing.
The miner's lamp|It burns below, where no one could have survived.
The bridge of cooled fire|It is safe for as long as one song lasts.
The breathing cave|It breathes in every eleven minutes. Be outside when it breathes out.
The glass footprints|Someone walked here while the rock was liquid.
The town that would not leave|They voted to stay. The votes do not add up.
The second shadow|Near the fire you have two. One is late.
The ember post|Letters arrive half burnt, always the important half.
The iron door|It is cold, in the hottest place on earth.
The ferryman of ash|He asks the same question at both shores."""),
("Port Verona", 71, "VII", "Canals, masks and quiet murders.", """The masked ball|Everyone wears the same mask, and one of them has no face under it.
The gondola of flowers|It delivers a wreath before each death.
The opera with an extra act|The audience never remembers it.
The bridge of whispers|What is said on one side is heard on the other a day later.
The painter of endings|His portraits show people as they will die.
The flooded library|The books are dry.
The duel at the mirror|One of the duellists has no reflection.
The violin that remembers|It plays the last thing it heard.
The mayor's gardener|He plants keys, and they grow.
The house with one wall|Families live on both sides and have never met.
The perfumer's alibi|The scent proves that he was there an hour before himself.
The silent bell tower|It fell silent the night you were born.
The doll maker's order|Fifty dolls, one for every player on this island.
The drowned courtroom|The jury is still sitting.
The thief of names|Victims wake up and nobody knows them.
The glassblower's secret|One bottle holds a voice.
The carnival of debts|Whoever is caught owes one honest answer.
The canal that runs backwards|Follow it, and you follow the night backwards.
The twin letters|Two love letters, the same hand, two different men.
The invisible guest|A place is laid every night, and the plate comes back empty.
The clockmaker's widow|She buried an empty box and never told anyone.
The last mask|It fits you exactly.
The trial of your partner|The evidence against them is real.
The account of hours|The Hourless keep perfect books. Your name is on page one.
The keeper of Verona|She will give you the hour, if you can prove she is alive."""),
("The Drowned Shelf", 96, "the seam", "The bottom of the sea, lifted into the air.", """The tide's hour|Once a month the last water leaves, for one hour.
The ship that is still sailing|It lies on dry ground, and its wheel is turning.
The lamp at the bottom|Somebody has been keeping it lit.
The diver's note|"Do not trust the people who can breathe."
The bones of the bridge|It once joined two islands. It was cut, not broken.
The wreck with your name|It sank ninety years ago.
The coral city|It has streets, doors and house numbers.
The salt orchestra|The wind plays the wrecks, and one of them is out of tune.
The captain's last lie|He wrote it down so that he would be found out.
The returning sea|It is coming back early, and somebody knew."""),
("Shinrai", 106, "XI", "Rain alleys, bullet trains and a city that never blinks.", """The train that arrives early|By exactly one day.
The vending machine|It sells one thing that has not been invented.
The apartment that shrinks|A few centimetres every night.
The girl on every screen|She has never been filmed.
The umbrella exchange|You always get back a stranger's. This one has a map inside.
The office on the thirteenth floor|Five hundred people work there, and none can say what they do.
The perfect witness|He remembers everything, including what did not happen.
The arcade champion|She has been playing the same game since before the arcade opened.
The missing minute|Every camera in the city loses the same sixty seconds.
The noodle shop at the end|It serves only people who are about to disappear.
The copied street|Two streets, the same in every detail but one.
The polite stranger|He asks permission before every terrible thing.
The archive of dreams|Someone has checked yours out.
The bullet train heist|Four hundred kilometres an hour, one carriage, no doors.
The robot that hums|Nobody taught it to.
The rooftop garden|Flowers here spell messages when seen from one window.
The last payphone|It rings for whoever is lying.
The hacker who hacked himself|He wants you to find out why.
The city without mirrors|They were all removed in one night.
The midnight class|The students are Stopped. The teacher is not.
The song everyone hums|No one has ever heard it played.
The choice of two doors|Your partner is behind one, and the truth is behind the other.
The founder of the Hourless|They have your eyes.
The hour that was stolen from you|You remember everything, all at once.
The keeper of Shinrai|A child has kept the eleventh hour. The child is very old."""),
("The Twelfth Hour", 131, "XII", "The last island. It has no night and no day.", """The island with no shadow|Nothing here is touched by light.
The people who never slept|They have been waiting for the end of one sentence.
The mirror of all choices|Every partner you betrayed or saved is here.
The first keeper|The Kaalvansh began with a theft.
The court of the Stopped|They wake to ask you one question each.
The Hourless make an offer|You could live for ever. It is an honest offer.
The betrayal|Someone you trust takes it.
The clock from inside|You walk through the machine that runs the world.
The missing gear|You have carried it since level 1.
The eleventh truth|Every island told you one lie. Put them together.
The night of all islands|Every player who has got this far stands on one shore.
The father's workshop|He left the light on.
The mother's voice|She made the first call. She is making it now.
The seventh face|The extra person in the painting looks up.
The debt of life|Everyone you saved comes back, once.
The unsolved case|One question here has never been answered by anyone.
The last hour before dawn|Every light on every island goes out.
The hand on the clock|It is your own.
The choice|Start time, keep the night, or break the clock.
The morning after|What you chose is waiting outside your door."""),
]

IDEAS = [  # group, build wave note, ideas
("Time and the watch", ["Borrowed minute: go back 60 seconds once a night, but someone else loses a minute","Your own echo: see yourself from last week doing something you don't remember","Future photo: a picture of tonight's crime before it happens","Aging room: each step inside is one year","Frozen bullet: hanging in the air since 3:17; find who fired it","Message to yesterday: a note another player finds in their past","Two clocks: one lies","Missing hour: everyone loses one hour of memory","Slow lane: a street where time crawls","Birthday clock: a secret that opens only on your birthday"]),
("Mysteries", ["You're the suspect: all the evidence points to you","The victim is alive and paying you to stop","A crime without a crime: everyone confesses, nothing happened","Smell clues: your character says \"jasmine\"; find where it grows","The song: one wrong note is the code","Shadow evidence: the shadow doesn't match the person","Dog witness: follow what a street dog fears","Reverse case: you know the criminal, find the crime","The honest liar: never lies, always leaves something out","A clue made by you: something you dropped weeks ago"]),
("Fighting", ["Fight in total darkness, by sound","Mirror hall: the wrong reflection gives you away","One gun, two players: one aims, one fires","Borrowed gun: it remembers its last owner's shots","Umbrella duel in heavy rain","Kitchen fight: steam, oil and pans","Fight on a ferry that tilts with everyone's weight","Silent fight: a child sleeps nearby","Jammed gun: hit it, clear it or throw it","Surrender trick: hands up, pin already pulled"]),
("Robbery and money", ["Rob the robbers while they count","Fake cash in every big haul","Marked notes: spending them brings police","Inside man: work in the bank before you rob it","Steal a whole shop by loading it on a truck","Reverse robbery: put something back unseen","Honour among thieves: return a stolen thing, gain an ally","A safe with a heartbeat: opens only when you are calm","Auction of stolen goods: the owner is bidding too","The perfect alibi: be seen somewhere else"]),
("Trust and betrayal", ["Secret orders: your partner got one too","Swap bodies for five minutes","Handcuffed to an enemy","Trust bridge: one looks, one walks blind","A letter opened only if you're betrayed","Debt of life: one favour, one day","Shared heartbeat: you hear your partner's fear","Split map: each half lies a little","Final vote: who carries the treasure","Forgiveness: forgive in public, gain respect"]),
("World and weather", ["Fog that shows buildings that no longer stand","Lightning camera: each flash shows someone closer","Upside-down flood: walk on the ceilings","Wind carries voices far away","Salt storm that ruins guns","A lake that is frozen only while nobody speaks","Birds rise where someone hides","Island tide: the sea floor opens for an hour","Avalanche made by players","A tree that grows for every night you came through"]),
("Fear", ["An extra person: five shadows, four people","Knock pattern: the wrong answer says you're home","A room that differs at every blink","Your own voice calls from downstairs","The polite ghost: never say yes twice","A Stopped person moved while nobody watched","Lift to floor minus 7","The lost child in photos from 100 years ago","Candle rule: when yours goes out, don't run","The seat beside you on the empty bus is warm"]),
("Shelter and life", ["A secret room others can discover","The previous tenant left something in the wall","Neighbours who warn you of thieves","Cook real recipes: a hot meal steadies your hands","A street dog that chooses you, never bought","A diary that writes itself","Repair, don't replace","A rooftop garden that hides messages","A home on a boat, train or lighthouse","Guest book: everyone who entered, even thieves"]),
("Migration", ["Rope of ten strangers","Carry the old man: slow, heavy, and he knows the way","The last bus: one seat, two people","Bones of the first migration","Choose one memory to leave behind","Campfire truth: one true story, one false","Wolves that learn your habits","A bridge built by all 50, or nobody crosses","False peak","Leave a flag that later players thank"]),
("The living city", ["People gossip about what you really did","The newspaper prints a bad sketch of your face","A child copies you","City mood: too much crime and doors stay shut","Impostor: someone uses your name","Trial by players","Shopkeepers remember thieves","Statues for heroes chosen by players","Rumour market: buy, sell or invent","Quiet minute: the city stops and one thing changes"]),
("Beyond a normal game", ["Weather twin: rain in your city, rain in Kalapur","Headphone chapter: a black screen, played by ear","Two-phone mystery: each sees half a room","A whispered password opens a door","Tilt your phone to pour, balance or pick a lock","A short film of your year","Player-made mysteries, checked first","Letters to strangers who start a year later","The unsolved case nobody has cracked","The last night: everyone's choice decides the sunrise"]),
]
FIRST = [11, 29, 52, 61, 62]
CARE = {10:"ask only day and month, optional",42:"both must agree; no chat in the other's name",54:"only voices of people who turned nearby voice on",96:"in-game acts only; fixed penalties; moderators can stop it",101:"optional; city only, never exact location",104:"the word is checked on the phone; sound never leaves it",107:"checked for safety and for one answer before others play",108:"fixed phrases or checked text"}

# epic, [ (id, title, done when, hard case handled, step 1..6, have: 0 new,1 part,2 built) ]
EPICS = [
("Island night", "A player drops into a living island with up to 50 people, or alone.", [
("Enter the island alone, with friends or with 50","I pick one of three and am walking within 15 s","The 51st player goes to a new island; friends always stay together",1,1),
("A night has a start, a rise and an end","A night lasts about 40 minutes and ends at a safe place","Leaving early keeps stored things and the case",1,1),
("Bots fill empty places","49 bots live, rob, flee and hold clues","A bot can hand over to a real player without a visible jump",1,1),
("My world comes with me","Shelter, case, map and things load on any island server","Two people own the same plot: the later one gets the nearest free plot",3,0),
("Drop and return","Back in my seat within 90 s after a network loss","The body stays in the world for 20 s, so quitting can't save anyone",3,2)]),
("Mystery engine", "No case is ever given twice, and every case can be solved.", [
("Build a case from pieces","108 million different cases from the first set of pieces","If a case fails the solvability check, the next one is tried",1,1),
("Never repeat","The server's ledger refuses a used case number","Two servers ask at once: the database gives each a different number",1,0),
("Difficulty ladder","Levels 1–25 follow the table; tests measure real solve rates","Too hard in play: the next case for that level is eased, never the current one",4,1),
("Accuse with proof","Name, reason and two proofs that hold","A lucky guess with no proof is refused and moves one clue",1,1),
("Clues in other people's pockets","At least one clue per case is on another person","They leave: the clue goes to the next living person nearby",1,0),
("Help when stuck","After 6 quiet minutes, Meera asks one useful question","Never says the answer, and never costs money",1,1),
("Second way to every clue","Losing any one clue still leaves one answer","Checked by the solver before the case is given",1,2)]),
("The 3:17 watch", "The family watch shows what happened in a spot at 3:17.", [
("See the past","Hold the watch: 8 seconds of the past, walked through in 3D","Someone attacks meanwhile: the past fades at once",1,0),
("See who robbed me","The watch replays the last 10 seconds before I was robbed","The robber wore a mask: I see build, walk and clothes, not a name",3,0),
("Private past","Only the owner sees their case's past","A friend beside me sees me holding the watch, nothing more",3,0)]),
("Staying alive", "Weather, clothes, food and light matter.", [
("Wet, cold and tired","Rain wets me; wet hands shake; a fire dries me","A bought suit gives no warmth; found clothes do",1,1),
("Find suitable clothes","Raincoat, jacket, boots and uniforms are found, traded or robbed","The premium look shows over the found clothes",1,1),
("Changing weather","A storm builds with signs at least 60 s before","Everyone on one island has the same weather",1,2),
("Floods close roads","Water rises in the low lanes and boats replace cars","Nobody is trapped: every flooded place has a dry exit",4,0)]),
("Taking from people", "Nothing lies on the road. It belongs to someone.", [
("Hold someone up","Aim, demand, and they give, bluff or fight","Aiming from behind cover gives no demand",1,0),
("Pickpocket","Close, slow and quiet; a slip is felt","The same person can't take from me twice in a night",3,0),
("Rob a place","Shop, cash van and bank need a plan, noise and an escape","Fake cash and marked notes are mixed in",3,1),
("Lose only what I carry","A knocked-out player drops part of what they carry","New players are safe until level 2",1,1),
("Bounty on the rich","The more taken, the bigger the reward for catching me","Friends can't farm each other's bounty",3,1),
("Honest money","Jobs, trade and returning stolen things pay too","Alone pays less, so it can't be farmed",4,2)]),
("Fighting", "Bullets are rare, noise has a price and every shot matters.", [
("Rare bullets","An average night has fewer than 40 bullets for me","A rich player can't carry more than the limit",1,1),
("Noise brings trouble","A shot is heard by distance, walls and rain","A silencer cuts distance, not to zero",1,1),
("Jams and wet guns","A wet or old gun can jam; I clear it by hand","Never two jams in one fight",1,0),
("Close fight","Shove, block, grab the gun","Lag: the server's timing decides, with a fair window",3,1),
("Each island fights differently","Ice cracks, sand hides, tide returns","The same rules for everyone on that island",5,0)]),
("Shelter", "From under a bridge to a home of my own.", [
("First shelter","I find a dry corner and it is mine tonight","Taken by another: share, trade or fight",1,1),
("Build for the weather","Low walls for sand, thick walls for cold, stilts for flood","Bad building fails slowly, with signs",5,0),
("Break-ins","Only when I am online, and with a trace left behind","My case board and bought things can't be taken",4,1),
("Moved safely","A home where the land breaks moves with everything inside","Neighbours stay neighbours where possible",5,0)]),
("The living map", "A torn paper that I draw by playing.", [
("Fog and discovery","Only what I walked, bought or saw is drawn","A bought map can lie; it is marked as bought",1,1),
("Islands merge","The paper tears, coasts join and mountains rise","My own progress decides it; my friends' maps don't change",5,0),
("Many floors","Tunnels, streets, houses and roofs as layers","A plain view is always one tap away",4,0),
("My history on it","Escapes, revenge and solved cases leave marks","Other people's homes are never shown",4,0)]),
("The migration", "Cross the new mountains with people you may not trust.", [
("Climb, slip, hold","Hands and feet find real holds; ropes join people","A dropped player's rope stays held",5,1),
("The Stopped","Still as statues until sound wakes them","A voice chat shout counts as sound only if nearby voice is on",5,0),
("Choose what to carry","Weight changes speed, warmth and noise","Things left behind wait in Kalapur",5,0),
("Arrive and begin","First night on Al Sahra needs a shelter before the cold","Arriving alone: a computer-led group takes me in",5,0)]),
("Content shelf", "New suits, guns, places and events without a new app.", [
("Add an item with a form","Name, type, price, dates and effects, with no code","The check refuses power, bad sizes and missing prices",2,1),
("Safe download","Packs resume, are checked and load only when needed","Missing on a phone: others see a simple version",2,2),
("Try before live","The owner sees it on a real phone first","A bad item is switched off within minutes; coins come back",2,1),
("The Clockmaker","Suit, gun and banner arrive through the shelf","Quiet robberies show no name in any banner",2,0),
("Suits that grow","Stages open by deeds, not by paying again","Moving to a new phone keeps the stage",4,0)]),
("Money", "Looks only, with every price clear.", [
("One checkout, many companies","Google Play, Apple and Razorpay behind one plug","Rules lock: a company not allowed there can't be turned on",4,1),
("Coins are added once","The server checks the payment and adds the coins once","Paid but no coins: found and fixed by the hourly check",4,1),
("The 3:17 Vault","Chances shown, a guaranteed item and no duplicates","Off by country, by age doubt and by spending limit",4,0),
("Subscription and season pass","Clear start, end and cancel","Cancelled: what was claimed stays",4,1),
("Spending limits","A monthly limit I can lower at once","Raising it waits 24 hours",4,0)]),
("Voice and people", "Talk like people standing in the rain.", [
("Team voice","Hold to talk or open mic, with mute and report","Poor network: voice drops before the game does",3,2),
("Nearby voice","Heard by distance, walls and weather","Off until I turn it on; an icon shows who can hear",3,0),
("Masked voice and phrases","I can change my voice, or tap a phrase in my language","A mask never hides a player from a report",3,0),
("Safe by default","One tap blocks, reports and separates us for ever","A blocked person never lands on my island again",3,2)]),
("My controls", "Every button, my way.", [
("Shape every button","Move, size, hide, shape and colour","Hiding Fire asks first; one tap brings back the default",1,2),
("Tap, hold or double tap","Each action has its own way","Two actions on one button never fire by themselves",4,0),
("Layouts for each moment","Fighting, driving, climbing; saved to my account","Another screen shape: buttons move into view",4,1),
("Test at once","A small range opens inside the editor","Leaving without saving asks once",4,0)]),
("Real and cinematic", "No boxes. Everything has a reason, an age and a mistake.", [
("One perfect lane","Passes close, street and far looks in rain, dark and light","A box outline fails, whatever the detail",1,1),
("People who live","Breathing, shivering, looking, limping","Far people are simpler, never plain dolls",1,1),
("Building rules","Structure first, then services, then wear","Same rules, different houses: no two outlines match in a street",4,0),
("Big moments in play","The camera helps for seconds; I keep control","Nobody can be hurt in those seconds",1,1),
("My night as a film","20 seconds to share, with my own face hidden if I wish","No other player's name or voice is in it",4,0)]),
("The hidden director", "Never dull, never unfair.", [
("Heartbeat of the night","Quiet, wrong, danger, escape, breath, bigger","No danger in the first 60 s after returning",1,0),
("Trouble when it's dull","After 90 quiet seconds something happens","It never spawns where a player is looking",1,0),
("Mercy","After two falls the night gives a breath","It never changes a fight that has begun",1,0),
("Find the dull spots","Tests mark where players stop, look away or quit","Counted only with consent, with no names",1,1)]),
("Plugs and settings", "Changing a company means changing settings.", [
("One plug per service","Storage, push, sign-in, payments and voice each have one","A test runs the same checks on every plug",2,1),
("Move house","The whole stack starts on a new host from one command","Copy first, compare, then switch, with a way back",3,2),
("Settings with undo","Every change is checked, recorded and undoable","A wrong value is clamped, never crashes",2,2),
("Daily backup","Restored on a clean machine every month as a test","A failed backup warns the owner",3,1)]),
("iPhone", "The same game and account on both.", [
("Build for iPhone","The first night runs on a real iPhone","Needs a Mac or a rented one, and a paid Apple account",6,0),
("Apple plugs","Payments, sign-in and push through Apple","Same account, same suits, same case",6,0),
("Play together","Android and iPhone on one island","An older app sees a clear \"please update\"",6,0)]),
]

EDGE = [
("Mystery","A tells B the answer","B's case has another answer, so the tip misleads"),
("Mystery","A tells B the method","The method is one of the parts that changes"),
("Mystery","Many players share cases to find a pattern","Numbers are mixed with a secret key; old cases don't predict new ones"),
("Mystery","A second account","It gets a new case too"),
("Mystery","Guessing again and again","Proof is needed; a wrong accusation moves a clue and costs time"),
("Mystery","Restarting to undo a mistake","Progress is saved on the server at every step"),
("Mystery","Opening the app's files","Answers are never sent to the phone"),
("Mystery","Asking an AI for help","It can't be stopped; clues are seen and heard, not only read"),
("Mystery","A game update during a case","A case keeps the version it was born with"),
("Mystery","A partner solves everything","Each sees different clues, and each must accuse"),
("Robbery","Robbed again and again","Not twice by the same person in a night"),
("Robbery","Quitting in the middle","The body stays for 20 seconds"),
("Robbery","A friend gives away wealth","Gifts have a daily limit and are recorded"),
("Robbery","Robbery used to harass","Block, report, never meet again"),
("Robbery","Everyone hides","Cold, hunger and the rising water push people out"),
("Robbery","Nobody has anything at the start","Gangs, shops and jobs bring in the first money"),
("World","Player 51","A new island opens; friends stay together"),
("World","Fewer than 50","Bots fill the places"),
("World","The server crashes","Saved every 60 seconds; the night resumes or ends without loss"),
("World","A player is on a cliff when the internet drops","The rope holds, and they return to the last safe hold"),
("World","The map changes under someone","A warning, then a safe step to the side"),
("World","Weak or hot phone","Fewer effects, the same rules"),
("Money","Paid, but no coins","The hourly check finds it and adds them"),
("Money","Tapped Pay twice","One order number, one charge"),
("Money","Internet lost while a vault opens","The server has already decided and saved the item"),
("Money","Refund after spending","The balance goes down and buying pauses until it is settled"),
("Money","A payment company is down","The next allowed one is offered"),
("Money","Someone may be under 18","Buying and vaults stay locked until it is clear"),
("People","Abuse by voice","Stranger voice is off by default; one tap mutes and reports"),
("People","Finding someone's real place","Real location is never shown or asked for"),
("People","Playing too long","A clear end to each night and an honest reminder"),
("Controls","Buttons on top of each other","A warning before saving"),
("Controls","Can't hear or see colours well","Every clue and danger has a second sign"),
("Content","A new item isn't downloaded","A simple version shows until it is"),
("Content","A wrong price","Limits, the owner's approval and undo"),
("Content","A banner reveals a quiet robbery","Quiet robberies show no name"),
]

EPISODES = [("The Great Flood","The sea enters Kalapur","Low lanes stay under water; boats replace cars"),("The Silent Train","It arrives with everyone frozen","A new station opens"),("Blackout","No light for the whole event","Players choose which district gets power back"),("The Royal Wedding","Fifty guests, one thief","The palace opens"),("The Clock Ticks","The ground starts to shake","Cracks run across the city"),("The Collision","A second island comes out of the fog","The mountains can be seen from everywhere"),("Night of Lanterns","Every lamp holds one memory","A lantern street that players filled"),("The Impostor","Someone wears famous players' names","The newspaper prints corrections for ever"),("The Long Winter","Snow falls on Kalapur","A frozen harbour that melts slowly"),("The Hourless Ball","The enemy invites you to dinner","A mansion stays open, half empty"),("The Bridge of Fifty Names","Nobody crosses alone","A bridge with real players' names"),("One Year at 3:17","The first call, from the other end","The first street clock runs")]

PIECES = {
 "who": ["Bela, the boat driver","Farid, the tea seller","Mrs D'Souza, the landlady","Tara, the lift operator","Inspector Wagle","Old Hari, the bell keeper","Naina, the singer","Kishore, the night guard","Dr Sen, the clinic doctor","Pinto, the fish trader","Rukmini, the tailor","Javed, the auto driver","Leela, the photographer","Anselm, the archivist","Gopi, the lamp lighter","Mira, the banker's daughter","Sohan, the porter","Zoya, the smuggler","Baba Kale, the watch mender","Dev, the newspaper boy"],
 "why": ["to hide a debt","for revenge, eleven years late","to protect a child","to take a dead man's name","because they were promised one more hour","to stop a wedding","to bury an older crime","out of love, for the wrong person","to win back a house","because they were paid not to ask","to silence the only witness","to make someone else look guilty"],
 "place": ["the lamp-post wall","the fish cold store","the third tram seat","the clock mender's stall","the flooded stairwell","the rooftop water tank","the lost luggage room","the old printing press","the ferry engine room","the puppet theatre","the bank's cloakroom","the fort's dry well"],
 "spot": ["behind a loose brick in","sewn into a coat at","under the floor of","inside a locked tin at","in a stranger's pocket near"],
 "how": ["match two voices","spot the clock that is wrong","follow wet footprints backwards","find the missing shadow","hear the wrong note in a song","compare two handwritings","notice who is not cold","trace a cut wire","read the tide mark","count the cups","catch the same lie told twice","line up two photographs","follow what the dog avoids","weigh a parcel","ask the question nobody answered"],
 "liar": ["the ticket clerk","the flower seller","your landlord","the pump attendant","the choir master","a grieving uncle","the harbour pilot","the pharmacist","a boy with a kite","your own informant"],
 "fake": ["a torn train ticket","a glove with initials","a muddy left shoe","a love letter","a broken pair of glasses","a bank slip","a matchbox from a closed hotel","a ring that doesn't fit","a map with one road missing","a photo with the date cut off"],
 "hour": ["11:40, before the rain","1:05, when the power failed","2:20, at low tide","3:16, one minute before","3:17 exactly"],
}

# Ideas that were only for mysteries, taken out on 24 December 2026 (D-1789)
OUT = [3, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 103, 107, 109]
