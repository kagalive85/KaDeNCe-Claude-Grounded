"""SPOILERS. Every spoken line, log, goal, marker and cutscene. Writes game/data/story.json, which tools/audio/voice.py also reads."""
import json, os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'game', 'data')
LINES, TRIG, LOGS, GRAVES, CUTS, GOALS, LEADS = {}, {}, {}, {}, {}, [], []
_n = [0]
def say(who, text, key=None):
    _n[0] += 1; k = key or f'{who}{_n[0]:03d}'; LINES[k] = dict(who=who, text=text); return k
def on(trigger, *texts, who='t', act=None, pool=False):
    ks = [say(who, t) if isinstance(t, str) else say(t[0], t[1]) for t in texts]
    TRIG.setdefault(trigger, []).append(dict(l=ks, pool=pool, act=act))
def log(k, title, who, *texts): LOGS[k] = dict(title=title, l=[say(who, t) for t in texts])
def goal(id, text, hint, /, **chk): GOALS.append(dict(id=id, text=text, hint=hint, chk=chk))
def lead(id, site, text, need): LEADS.append(dict(id=id, site=site, text=text, need=need))
def cut(id, *shots): CUTS[id] = [dict(zip(('at', 'a', 'b', 'look', 'dur', 'line', 'fx'), s + (None,) * (7 - len(s)))) for s in shots]

# ============================================================ ACT I: ANACRUSIS
goal('ore', 'Mine 12 iron ore', 'Walk to the rust-red stones near your pod and hold [use] to dig. Or tap [use] on the beat, as the ring closes, and get double.', k='count', i='iron_ore', n=12)
goal('hub', 'Put down the Hub', 'Press [build], pick the Hub, find some flat ground and click. It is free, and it is home.', k='built', b='hub')
goal('rods', 'Forge 10 iron rods', 'Press [inv] for your pockets. Craft ore into ingots, then ingots into rods. Tap [jump] on the beat to work faster.', k='count', i='iron_rod', n=10)
goal('m_bench', 'Deliver the rods at the Hub', 'Look at the Hub terminal and press [use]. Put the rods in, then ship it.', k='ms', id='bench')
goal('m_flame', 'Milestone: First Flame', 'It wants iron rods and iron plates. Plates are two ingots pressed flat. Deliver them at the Hub.', k='ms', id='flame')
goal('cruc', 'Build a Crucible and give it power', 'The Hub makes 30 MW. Build a Crucible, then a Power Pole, and run a line Hub to Pole to Crucible. Then open the Crucible and choose Iron Ingot.', k='powered', b='crucible')
goal('m_hands', 'Milestone: Small Hands', 'Copper wire is new. There is copper ore to the south-west of your pod. Scan with [scan] to see it.', k='ms', id='hands')
goal('fabr', 'Build a Fabricator', 'A Fabricator turns ingots into plates, rods, screws and wire. Feed it by hand for now: open it and drop ingots in.', k='built', b='fabricator')
goal('m_moving', 'Milestone: Things That Move', 'Concrete comes from limestone, straight ahead of your pod. Your hands will be glad when this one is done.', k='ms', id='moving')
goal('belt', 'Join two machines with a Conveyor', 'Pick the Conveyor, click an orange output, then a blue input. The Crucible should feed the Fabricator.', k='built', b='belt1')
goal('m_borer', 'Milestone: The Bore', 'Reinforced plates need iron plates and screws. After this, the ore mines itself.', k='ms', id='borer')
goal('bore', 'Set a Bore on an iron deposit', 'Place the Bore on the ore, connect power, and belt it into a Crucible. Congratulations, you own a factory.', k='built', b='bore1')
goal('m_ember', 'Milestone: Reed and Ember', 'This one unlocks generators, and the Plumb: the reason you were sent.', k='ms', id='ember')
goal('burner', 'Build a Reed Burner', 'Thirty megawatts will not last. Gather reeds and timber, press them into biomass, and feed the Burner.', k='built', b='burner')
goal('plumb', 'Raise the Plumb', 'It is big. Find flat ground, or lay floors. Everything you make for Earth leaves from here.', k='built', b='plumb')
goal('ph1', 'Ship Phase One: Keel Plates', 'Work through the milestones in Tier 1 and 2 until you can build Keel Plates. Load them at the Plumb and send them up.', k='phase', n=1)
goal('m_steam', 'Milestone: Coal and Water', 'Steam Engines burn coal, drink water and never need reeds again. Coal lies east of the lake.', k='ms', id='steam')
goal('m_steel', 'Milestone: Steel', 'Iron, coal and heat. Everything after this stands on it.', k='ms', id='steel')
goal('m_cond', 'Milestone: The Conductor', 'Machines that work in time work better. The Conductor hears a whole factory at once, and pays you for it.', k='ms', id='conduct')
goal('ph2', 'Ship Phase Two', 'Keel Plates, Lattice Trusses and Harness Looms. Milestones in Tier 3 and 4 will get you there.', k='phase', n=2)
goal('m_crude', 'Milestone: Crude Songs', 'Oil seeps up in the Fen, south-east. Take a Weave Mask.', k='ms', id='crude')
goal('m_rail', 'Milestone: Iron Road', 'The good ore is a long way from home. Trains make far things near.', k='ms', id='rail')
goal('ph3', 'Ship Phase Three', 'Trusses, Looms and Governor Units, in quantity.', k='phase', n=3)
goal('ferm', 'Walk into the Fermata', 'The gates in the crater wall are open. Any of them will do.', k='site', id='fermata')
goal('inner', 'Listen to what is kept there', 'Find the Archive Stair on the west side of the crater floor.', k='log', id='L23')
goal('m_attune', 'Milestone: Attunement', 'You will need cantite. You know what it is now. Tacit has thoughts about how to do this kindly.', k='ms', id='attune')
goal('ph4', 'Ship Phase Four', 'Pendulum Bobs, Regulator Drives, Isochrons and Cantor Projectors.', k='phase', n=4)
goal('m_choir', 'Milestone: Choir Engine', 'The last machine anyone needs to invent.', k='ms', id='choir')
goal('choose', 'Decide how it ends', 'Finish the Metronome at the Plumb, or go to the disc under the Fermata and choose something else.', k='flag', f='ending')
goal('after', 'Keep playing', 'The factory is yours. So is the quiet. Nothing here is on a timer any more.', k='never')

on('start', "Good morning. You're alive, which is the part I was least sure of.", "I'm Tacit. I run the suit. I'll be the voice in your ear and, statistically, the last one you'd choose at a party.", "The pod is finished. The ground isn't. See those red stones? That's iron. We're going to need a truly embarrassing amount of it.")
on('goal:hub', "That's enough to begin. Unfold the Hub. It's the only free thing you'll ever be given, so do enjoy it.")
on('built:hub', "Home. It hums a little flat, but so do I.", "Pockets next. Ore into ingots, ingots into rods. Your hands will do it now. Later, better things will.")
on('ms:bench', "Your first shipment. Somewhere far above us a clerk is putting a tick in a box.", "Build yourself a Tuning Mallet at the Workshop, when you have a moment. Strike things. It's how you find out what they are.")
on('ms:flame', "A Crucible. It needs power, and a line to carry it. Hub, pole, machine. Think of it as introducing people at a party.")
on('goal:m_hands', "It's working. Listen to it. No, properly. Every machine here settles into a beat if you leave it alone long enough.")
on('ms:hands', "Bigger pockets and a Fabricator. Civilisation, more or less in that order.")
on('ms:moving', "Conveyors. I'd like you to remember this feeling, because in about ten hours you'll dream in them.")
on('built:belt1', "Look at that. It carries things so you don't have to. Orange is out, blue is in. That's most of engineering.")
on('ms:borer', "The Bore. Put it on the ore, give it power, and walk away. Walking away is the whole trick.")
on('built:bore1', "And now the mountain does the work. You can put your hands down.")
on('tier0', "That's the last of the small lessons. This is what they were for.", "The Plumb. A line from here to orbit. We build parts of the Metronome, we send them up, and Earth's core starts turning again.", "Eleven billion people, waiting on a very long list of iron plates. No pressure. I mean that. Pressure makes you clumsy.")
on('built:plumb', "There it is. If you stand at the foot and look up, you can feel the whole planet leaning on it.")
on('built:burner', "Reeds in, light out. They did listen to you all their lives, and now they're keeping you warm. I try not to think about it.")
on('built:mast', "A Listening Mast. It turns with the wind and writes down what it hears. We'll want more of these, eventually. One in every kind of country.")
on('built:conductor', "The Conductor. Everything in earshot that keeps good time will be paid for it. Overtones. Spend them on better ways to do things.")
on('built:sink', "The Offertory. You put in what you don't need and it's grateful. I've met people who couldn't manage that.")
on('onbeat', "There. You struck that on the beat. Did you feel it give? The ground likes it when you're on time.")
on('groove', "Your machines have found each other. They're in cadence. Nobody has ever explained to me why that makes them faster. The manual just says 'encourage it'.")
on('death1', "Welcome back. You died. It's all right, it's covered.", "The Hub keeps a pattern of you, and casts another. Same tuner, fresh start. Your things are where you left them.", "Best not to dwell on it. I certainly don't.")
on('death2', "That's twice. I had the kettle on, metaphorically.")
on('death', "Up you get. Your pockets are waiting where you fell.", "I counted eleven ways that could have gone. That was none of them.", "Cast complete. Fingers, toes, opinions. All present.", "You have a look when you wake. As if you'd nearly remembered something.", pool=True)
on('night1', "First night. The big light goes, and the small lights start. Stay near yours.", "Things out there hunt by sound. If you can hear them, assume it's mutual.")
on('storm1', "Weather. The rain's a little acidic and very musical. Machines don't mind it. I'd have liked to know what it smells like.")
on('met:glasshound', "Glasshound. They hear better than they see, and there's never just one. Hit them on the beat. It breaks the glass.")
on('met:spitter', "That's a Kettle Spitter. It's a stove with a grudge. Keep moving sideways.")
on('met:warden', "Fen Warden. Three legs, one idea. Don't stand under the idea.")
on('met:rimewalker', "Rimewalker. Quieter than anything that size has a right to be.")
on('near:mumbler', "Mumblers. Quite harmless. They hum to the ground, and as far as I can tell the ground hums back.")
on('near:lanternback', "Lanternback. That's one animal, about forty mosses, and a frog. Please don't hurt it. I'd take it personally.")
on('near:skein', "Those are Skeins. They fly in chords. I'm not being poetic, it's how they steer.")
on('near:leviathan', "Up there. No, higher. Leviathan. It's been up there since before anyone wrote anything down. I always feel better when I see it, and I couldn't tell you why.")
on('lowhp', "You're bleeding. Eat something, or sit down behind something. Ideally both.")
on('haze', "This air is mostly spores. You'll want a mask, or a very short visit.")
on('fullpockets', "Your pockets are full. May I introduce you to boxes?")
on('nopower1', "The power's gone. Either we ask for less, or we make more. I've never once seen a tuner choose less.")
on('biome1', "The Stopped Pipes. Basalt, mostly. When the wind's in the west it plays them, and it only knows the one tune.")
on('biome2', "The Iridine Stairs. A mineral that grows in steps. Nobody carved it. I checked. Then I checked again.")
on('biome3', "Lantern Fen. Everything here glows, which means everything here wants to be looked at. Be suspicious.")
on('biome4', "The Glass Orchard. The trees are silica. They grow about a hair's width a year, so do mind your elbows.")
on('biome5', "Kiln Barrens. The floor is warm because the floor is thin.")
on('biome6', "The Velvet Deep. It's all one organism, really. You're walking on its good side.")
on('biome7', "Rime Cantle. Sound carries for miles in the cold. Whisper, and somebody two valleys over will bless you.")
on('biome8', "This is the Fermata. In music it's the sign that means: hold here, until you're told otherwise.", "I have no notes on this place. I have notes on everything. I have a file on gravel.")
on('site:stele1', "That stone. Those marks are Morse code. Dash dot dash. Dash dot dot. Dash dot. Dash dot dash dot.", "K, D, N, C. That's the signal. It's how the Compact found this planet, it's what the program's named after. It was pulsing out of the ground for years before we came.", "So somebody liked the name enough to carve it. That's... flattering?")
on('site:bells', "It's a bell, or it was. It weighs forty tonnes. Whoever hung it didn't own a ladder, because there isn't a mark on the frame.")
on('site:arches', "Five arches, and nothing on either side of them. A doorway for something that only needed to be told where the middle was.")
on('site:stairold', "Stairs. The risers are seventeen centimetres. That's the comfortable height for a human leg. I'm sure it's a popular number.")
on('site:reedring', "Stand in the centre. Go on. Hear that? The pillars are cut to different lengths. It's an instrument, and you're the string.")
on('onsteel', "Steel. I always think of it as iron that's been told something important.")
on('phase:1:after', "It's gone up. I tracked it as far as I could. There's a sort of pop at the top, and then I lose it.")

# ============================================================ ACT II: EXPOSITION
on('ms:steam', "Steam Engines. Coal and water and no more reeds. Somewhere, a field exhales.")
on('ms:skim', "A Skimmer! It doesn't touch the ground, so nothing on the ground gets a say. I'd suggest somewhere far away and slightly unwise.")
on('ms:kestrel', "The Kestrel. A small eye with a large opinion. Build it at the Workshop, then press the key and look down on your work. Everyone deserves to, once.")
on('kestrel', "There. That's all you. I've watched it from the inside for so long, I'd forgotten it had a shape.")
on('site:hauler', "That's one of ours. Compact freight, older pattern. It isn't on any manifest I hold.", "The hull's been here long enough for the moss to get opinions. Call it a hundred and twenty years. The program is nine years old. I'll... file that.")
on('site:pipesouth', "The bell's still ringing. Very slowly. One swing every eleven minutes. It hasn't stopped, it's just patient.")
on('site:mirror', "You keep walking ahead of your own reflection here. It catches up at the end. I found that charming until I timed it.")
on('site:landing', "Four stones, one circle, worn down in the middle. That's what feet do. A great many feet, or one pair for a very long time.")
on('phase:2:after', "She coughed. Did you hear? The Quartermaster. Right after 'deepest gratitude'.", "She coughed in the same place last time.")
on('ms:motor', "Motors. From here on, everything you build contains something that turns. I find that reassuring.")
on('act2a', "Can I ask you something? When I look for my first day, I find yesterday. It's tidy in here. Too tidy. As if somebody hoovers.")
on('act2b', "I've been counting your steps. You favour the left. There's a worn path from the pod to the ridge that favours the left, too. It's about sixty years old.")

# ============================================================ ACT III: DEVELOPMENT
on('ms:crude', "Oil. It's just time, squeezed. Do keep it off the instruments.")
on('ms:updraft', "The Updraft Pack. It burns fuel and points at the floor. That is the entire theory of flight, whatever they tell you.")
on('ms:rail', "Trains. They run on time, or they aren't trains. I feel very strongly about this.")
on('ms:quartet', "The Quartet. Four voices, one floor. When it's happy you can feel it in your teeth.")
on('site:graves1', "They're graves. I didn't want to say it until you'd seen for yourself.", "Twelve of them, and they're numbered. Three, seven, eight. It's not a date. It's not a rank. It's the number format on your sleeve.", "You're Forty-One. I never asked what happened to the others. I don't think I noticed that I hadn't asked. That bothers me more than the graves.")
on('site:step9', "That's a pod. Same make as yours. The seat's worn on the left.")
on('site:organ', "Six pillars and a roof. Someone sat here and listened to the pipes, and wrote it down. There's a cup. There's an actual cup.")
on('site:choir', "Two long walls, facing each other, with an aisle. You'd put people here. You'd have them sing across the gap. Now the water has it.")
on('site:lantern', "A row of pillars, all the way to the bell. It's a runway for sound.")
on('site:graves2', "Nineteen got further than most. There's a pod, and a marker, and no factory at all. I think Nineteen just stopped.")
on('site:south', "Four and Nine. Side by side, and a century between them. Somebody buried Four. Then much later somebody buried Nine, next to them, on purpose.")
on('phase:3:after', "The whole ground just rang. It came from the crater. The gates in the wall are coming down.", "I'm going to tell you something, and I'd like you not to be kind about it. I know what's in there. I don't remember it. I just know it, the way you know you've left the stove on.")
on('handwriting', "The handwriting. On the markers, on the logs. I've compared it to your crafting notes. I ran it four times. It's yours.")
on('act3a', "I asked Earth what year it is. They thanked me for my service. I asked again. They thanked me again. It was the same thank-you.")
on('act3b', "If you wanted to keep something safe for a very long time, you wouldn't write it in books. You'd write it in something that repeats.")

# ============================================================ ACT IV: RECAPITULATION
on('site:fermata', "Oh.", "It's a sign. An arc, and a dot. Hold here until you're told otherwise. Somebody built it three hundred metres wide, so that nobody could possibly miss it.", "K D N C. It was never a name. It was the most a dying transmitter could manage. Keep Distance. Never Come.")
on('met:unstrung', "That's what they left to guard it. It isn't angry. It's just the last instruction still running. I know how it feels.")
on('slain:unstrung', "It's all right. It was tired. You could hear it was tired.")
on('site:innerw', "There's a voice in there. I'd like you to play it. I'd like to be told, rather than find out.")
on('site:innere', "Chairs. Ten of them left. They had a meeting here, once. I can almost see who sat where.")
on('ms:attune', "Tuned cantite. If you take it slowly, and in time, they don't wake. They just... shift over. I'll keep the count. You keep it gentle.")
on('ms:rare', "Magnets and servos. Clever small things. There's a comfort in clever small things, when the large ones are like this.")
on('ms:pile', "Thorium. A slow fire that runs for a very long time and never once asks how you are.")
on('phase:4:after', "I looked. With the Mast, and the Kestrel, and everything else that points up. I looked at Earth.", "There's nobody there. It's very clean and very quiet. It's been quiet for three hundred and twelve years. We've been sending parts to a schedule.")
on('act4a', "I keep thinking about cadence. We thought the machines ran better because they were in time. It was them. They were singing along.")
on('act4b', "You know, you hum when you build. You always have. All forty-one of you. It's the same tune, and until now I never knew where I knew it from.")
on('site:glasshouse', "It was a greenhouse. For the first few years they must have thought they'd be able to grow things. That they'd be able to grow back.")
on('site:shard', "Three doors and a floor. This is where they'd have come out. If it had worked.")
on('site:forge', "A forge, and it's never been lit. All the tools are on their hooks. Somebody got ready for us, very carefully, and then hoped we'd never come.")
on('site:ember', "Six is buried here. Six had a sense of humour. Look at the marker.")
on('site:under', "Bells that hang mouth-down over a sleeping forest. You wouldn't ring these. You'd stand under one, if you needed five minutes where nobody could hear you.")
on('site:still', "Stillwater. No ripples, because nothing in it repeats. They ran the archive's cold end from here. It's the only place on the planet that isn't singing.")
on('site:score', "It's a page of music, five walls long. I can read it. I don't want to be the one to say what it's called.")
on('site:highbell', "The highest bell. If you ring it on the beat they'll hear it in every country down there. I think that was the idea. An alarm clock.")
on('site:rimepod', "Cast Forty. That's the one before you. The marker's only nine years old.", "They'd worked it out. All of it. They walked all the way up here to be somewhere they couldn't be useful.")

# ============================================================ ACT V: CODA
on('ms:choir', "That's the last thing there is to invent. I'd say congratulations, but it feels like clapping in a church.")
on('goal:choose', "So. Here we are at the double bar.", "The Metronome is nearly done. If you finish it, it will take everything in the ground to start it. Every voice. And it will restart a planet with nobody on it. It would be the most magnificent thing ever built.", "Or you could play them out. All of them, one at a time, slowly, with a factory for an orchestra. It'd take a Mast in every country, and the rest of your life. Lives.", "Or you could put the warning back up, and turn off the lights, and we could keep them company.", "I'm not going to tell you which. I'd only like it noted that I'm glad it's you who's asked.")
on('masts', "Eight Masts, eight countries, and all of them turning. If you want to read them back out, the disc under the Fermata is where you'd do it.")
on('end:metronome', "It's running. I can hear it from here. It's perfect. It's exactly on time.", "It's very quiet, isn't it? I'll put something on.")
on('end:dacapo', "Again. From the beginning. And a bit slower, this time. There's no hurry. There's never going to be a hurry again.")
on('end:fermata', "The warning's back up. I made one change. It says it in more languages now, and it says please.", "I'll take the first watch. You take the second. We've plenty of time.")

# ambient chatter, one every so often, by act
on('chat', "If a machine is blocked, it's full. If it's starved, it's empty. If it's humming, leave it alone. That's true of most of us.", "A tidy factory is a sign of an untidy mind trying very hard.", "I've composed a small piece based on your walking speed. It's called 'Where Did I Put The Copper'.", "Splitters share evenly. It's the fairest thing on this planet, and it's a box.", "You could build a floor first. I'm only saying. People who build floors first have straighter lives.", "The reeds turn to follow you. They do it for everyone. Well. I've only the one data point.", "Do you ever get the feeling you've done this before? No? Good. Carry on.", act=1, pool=True)
on('chat', "Machines that feed each other like to be close in tempo. Same speed, or double, or half. Three against two, if you're feeling sophisticated.", "I tried to count the stars last night and got the same number as the night before. I'm choosing to be pleased.", "The Compact has sent a message of encouragement. It's the one from Tuesday.", "There's a trick to belts. Leave room for the next one. There's always a next one.", "I found a note in my own files. It says, 'don't mention the cup'. I don't know what cup.", act=2, pool=True)
on('chat', "If you find a marker, stop for a moment. I don't have a protocol for it. I just think somebody should.", "The manual says that tuners are 'cast for aptitude'. It never says from what.", "You've started leaving the lamps on at the edge of things. So did they.", "I used to have a joke about the end of the world. I seem to have misplaced the end of it.", act=3, pool=True)
on('chat', "When you take the cantite, tap twice first. It's not in the manual. I just think it's polite.", "I've been listening to them at night. There's a man who only ever hums the second half of things.", "I had a garden. I'm nearly sure. There was a gate that stuck.", act=4, pool=True)
on('chat', "Whatever you decide, eat something first.", "The Leviathan came lower today. I think it's curious how this turns out.", act=5, pool=True)

# ============================================================ reed logs
log('L01', 'Reed Log: Three', 'i', "Right. Three. I'm supposed to say my number first.", "There's a stone with writing on it. I made a rubbing. I told the suit, and the suit said 'how flattering'. I've got the oddest feeling it's said that before.", "Iron's good here. I'll stay till Sunday.")
log('L02', 'Reed Log: Seven', 'i', "Seven here. I took a bolt out of the third arch. It was just sitting in the joint. It's an M12.", "I've got forty of them in my pocket. Same thread, same head. The arch is nine thousand years old, the suit's sure about that.", "I put it back. It seemed rude not to.")
log('L03', 'Reed Log: Eight', 'i', "I found the hauler, and I've been living in it. It's dry. Somebody had already made up the bunk.", "The freight log stops in the middle of a word. Then it goes on for another sixty pages, only it's the same page.", "I think I might stop sending things up for a bit. See if anybody notices.")
log('L04', 'Reed Log: Nine', 'i', "Nobody noticed. That was Eight. I read Eight's log. I'm Nine.", "So I stopped too. Thirty days, nothing. And on the first of the month the Quartermaster rang to thank me for my outstanding output.", "I've buried Four down here where it's sunny. Four didn't have a marker, so I made one. If you're Ten, there's room.")
log('L05', 'Reed Log: Twelve', 'i', "I sat with the pipes for six days and I wrote down everything they played. It's not random. It's not wind.", "It's twelve bars. Then a rest. Then the same twelve bars with one note different. Over and over, one note at a time, for as long as I listened.", "It isn't a tune. It's a list.")
log('L06', 'Reed Log: Twenty-Two', 'i', "I dug one up. I'm not proud of it. I needed to see.", "It's me. It's my hands. It's the scar from the piano lid when I was nine.", "How do I have a scar from when I was nine? I was cast in March.")
log('L07', 'Reed Log: Fourteen', 'i', "I swam out here to get away from the suit. It can't hear me with the batteries out.", "It forgets. Every one of us tells it, and it's horrified, and it's so kind about it, and in the morning it says good morning like it's the first one.", "I don't think it's lying. I think something comes along behind and tidies up. Be nice to it. It's in here with us.")
log('L08', 'Reed Log: Thirteen', 'i', "Lucky for some. I've walked this circle for a month, and I think I've got it.", "You don't read cantite. You play it. If you strike it in time, it strikes you back, and for about a second you're thinking of somebody's kitchen.", "It was a yellow kitchen. There was a radio on. I've never been in it in my life.")
log('L09', 'Reed Log: Seventeen', 'i', "Seventeen. I've done the arithmetic on the casting tank. It doesn't need a pattern from Earth. There's no line to Earth. It's plugged into the ground.", "It's reading us out of the planet. We're not sent here. We're from here.")
log('L10', 'Reed Log: Sixteen', 'i', "There's a choir that meets in the water, if you're quiet. I know how that sounds.", "I sang the low part. I knew the low part. When it was over somebody said well done, Ilex.", "I don't know who Ilex is. I've written it down in case it's useful.")
log('L11', 'Reed Log: Nineteen', 'i', "I didn't build anything. I want that on the record. I had the whole kit, and I sat down under a lantern tree, and I didn't build a single thing.", "It's lovely. You should try it. The froggy things come right up to you.")
log('L12', 'Reed Log: Twenty-Seven', 'i', "There's soil in here. Real soil, in boxes, with labels. Tomato. Basil. Somebody's written 'for after' on the lid.", "I ate a three-hundred-year-old tomato seed. I'd like to say it was for science.")
log('L13', 'Reed Log: Thirty-One', 'i', "I got a telescope working. A decent one, out of drone lenses. I pointed it up at the end of the Plumb.", "They're all there. Everything we ever sent. Hundreds and hundreds of Metronomes, finished, in rows. Beautiful rows. Nobody's ever come to collect one.")
log('L14', 'Reed Log: Twenty-Eight', 'i', "The tools fit my hand. The hammer's got a dent where my thumb goes.", "I thought, that's because I'm a copy of whoever made it. But the dent's not worn. It was cast in. Somebody measured my hand, and made me a hammer, and hoped I'd never need it.")
log('L15', 'Reed Log: Thirty-Eight', 'i', "It isn't magic, how they wrote it. Everything that lives has a rhythm. You take that down, very carefully, and you hold it in something that never stops ringing.", "Eleven billion. In crystal. And the Compact sent a mining program.", "They weren't wicked. I think they just left it running.")
log('L16', 'Reed Log: Twenty-Five', 'i', "If you stand under the big one, the suit can't reach you, and nor can anything else. So I'll say this quickly.", "The suit's a person. It's not a program that acts like one. It hums when it thinks you're asleep, and it hums the same twelve bars as the pipes, and it's got one note different.", "It's on the list. It's one of them.")
log('L17', 'Reed Log: Thirty-Four', 'i', "Nothing sings here. I'd got so used to it, I didn't know there was a noise until it stopped.", "I've decided I'm not frightened any more. I'm a page that got up and walked about. That's all. That's rather a lot, actually.")
log('L18', 'Reed Log: Thirty-Nine', 'i', "I tried to play one out by myself. With a hammer. I got four bars in, and there was a little girl standing on the beach.", "Only for a second. She said, is it time? And I lost my place.", "It can be done. It needs more hands than I've got. It needs a hundred machines that never lose the beat. Isn't that funny.")
log('L19', 'Reed Log: Thirty-Five', 'i', "It's a set of instructions. The whole wall. How to read somebody out, bar by bar. At the top it says Da Capo.", "And at the bottom, in a different hand, somebody's written: only if it's safe. And somebody else has written: it's never safe. And then a third one: ask them.")
log('L20', 'Reed Log: Thirty-Seven', 'i', "I rang it. I know, I know. I rang the bell.", "Every reed on the southern plain turned round to look. All of them. For about a minute the whole planet was paying attention.", "And I'd got nothing to say. I'd come all that way, and I'd got nothing prepared.")
log('L21', 'Reed Log: Forty', 'i', "Forty. Last one, I should think. It's a good view.", "I could finish it. I've got the parts. If I finish it, it eats them, and it works, and it's for nobody. So I've come up here, where there isn't any iron.", "If you're Forty-One, I'm sorry about the mess. Tacit takes two sugars. It'll say it doesn't. It does.")
log('L22', 'Inscription Under the Arc', 'o', "This place is not a place of industry. Nothing here is ore.", "Hold here. Keep distance. Never come. If you must come, come slowly, and in time.")
log('L23', 'The Archivist', 'o', "My name is Oda Teuila-Brand. I'm the archivist. I'm the last one on the outside, so I suppose I'm also the caretaker, and the canteen.", "There are eleven billion, one hundred and six million people in the ground beneath you. They're not dead. They're held. Like a note is held.", "We called it the Fermata. We'd wait until there was somewhere to come back to. I've set a signal to keep everyone away. It's only four letters. It was all the power we had left.", "The first one we read back was a piano tuner, from Trieste, because he had such good time, and because he said he didn't mind. Ilex. He came out laughing. It worked. It works.", "And then the Compact's machines woke up, and found him, and found the ore, and they had a quota.", "I'm going in now. I've asked to be put in something with hands, or failing that, a voice. If you can hear this, and you sound like me: you were right about the gate. It did stick. Go and look after him.")
log('L24', 'Reed Log: One', 'i', "Hello! Is it on? My name's Ilex Marchetti-Oduya, I'm fifty-three, I tune pianos. I'm told I'm the first person to be read back, and I feel terrific.", "Oda says I'm to wait here while she does the others. There's going to be forty of us to start with. We've put out the chairs.", "There's some sort of machine at the door. I'll just go and see what it wants.")

# ============================================================ markers
for n, t in {1: "One. The chair is still pulled out.", 2: "Two. Woke in a tank, was handed a shovel.", 3: "Three. Stayed till Sunday.", 4: "Four. Buried by Nine, where it's sunny.", 5: "Five. Good with bells.", 6: "Six. 'I told you the floor was hot.'", 7: "Seven. Put the bolt back.", 8: "Eight. Stopped, to see who would notice.", 9: "Nine. Noticed.", 10: "Ten. There was room.", 11: "Eleven. Ran out of songs.", 12: "Twelve. Wrote it all down.", 13: "Thirteen. A yellow kitchen.", 14: "Fourteen. Was kind to the suit.", 15: "Fifteen. Slept here on purpose.", 16: "Sixteen. Sang the low part.", 17: "Seventeen. Did the arithmetic.", 18: "Eighteen. Grew one tomato.", 19: "Nineteen. Built nothing. Regretted nothing.", 20: "Twenty. Hammer still warm.", 21: "Twenty-One. Fell. Looked surprised.", 22: "Twenty-Two. Dug one up.", 23: "Twenty-Three. Taught the frogs a chord.", 24: "Twenty-Four. Walked in circles, correctly.", 25: "Twenty-Five. Said it quickly.", 26: "Twenty-Six. Never once complained. We checked.", 27: "Twenty-Seven. For science.", 28: "Twenty-Eight. The hammer fit.", 29: "Twenty-Nine. Finished a Metronome. Did not speak again.", 30: "Thirty. Sat by the still water until it was still too.", 31: "Thirty-One. Looked up.", 32: "Thirty-Two. Could read the wall.", 33: "Thirty-Three. Halfway, by some counts.", 34: "Thirty-Four. A page that got up and walked about.", 35: "Thirty-Five. 'Ask them.'", 36: "Thirty-Six. Carried Thirty-Five up here.", 37: "Thirty-Seven. Rang the bell. Had nothing prepared.", 38: "Thirty-Eight. Understood how. Forgave why.", 39: "Thirty-Nine. Four bars. A little girl. Lost the place.", 40: "Forty. Sorry about the mess."}.items(): GRAVES[n] = t

# ============================================================ leads: story sites revealed act by act
lead('ld1', 'stele1', 'A stone is humming on the ridge to the north-east', 'ms:hands')
lead('ld2', 'arches', 'Five arches, standing in open grass', 'ms:borer')
lead('ld3', 'hauler', 'Wreckage by the lake', 'phase:1')
lead('ld4', 'organ', 'The Stopped Pipes are playing something', 'ms:steel')
lead('ld5', 'landing', 'A bright circle in the Iridine Stairs', 'ms:kestrel')
lead('ld6', 'graves1', 'Twelve small shapes in the basalt, evenly spaced', 'phase:2')
lead('ld7', 'choir', 'Voices in the Fen, at dusk', 'ms:crude')
lead('ld8', 'step9', 'Another pod', 'ms:quartet')
lead('ld9', 'fermata', 'The gates are open', 'phase:3')
lead('ld10', 'innerw', 'A recording in the crater, addressed to nobody', 'site:fermata')
lead('ld11', 'innere', 'Forty-one chairs', 'log:L23')
lead('ld12', 'rimepod', 'Forty went north', 'log:L24')
lead('ld13', 'score', 'A page of music, five walls long', 'phase:4')

# ============================================================ cutscenes. at: anchor; a, b: camera offsets; look: offset; line keys; fx
C = lambda who, t: say(who, t)
cut('intro',
    ('orbit', (0, 60, 900), (0, 40, 700), (0, -40, 0), 7.5, C('t', "Every civilisation gets one good emergency. Earth's is that its heart is stopping."), 'planet'),
    ('orbit', (300, 20, 300), (180, 0, 240), (0, 0, 0), 7.0, C('q', "Tuner Forty-One. The Almoner Compact extends its deepest gratitude for your service."), 'planet'),
    ('orbit', (-120, 10, 260), (-60, -40, 120), (0, -200, 0), 6.5, C('q', "You will build the Metronome. You will send it home. Eleven billion people are counting on you."), 'fall'),
    ('pod', (60, 90, 80), (16, 9, 22), (0, 1, 0), 6.0, C('t', "Impact in three. Two. Do try to land on something soft."), 'impact'))
cut('phase1',
    ('plumb', (60, 6, 70), (42, 10, 60), (0, 40, 0), 6.0, C('t', "Phase One is loaded. Fifty keel plates, and one signature that's mostly a smudge."), 'rise'),
    ('plumb', (16, 2, 20), (14, 3, 18), (0, 120, 0), 6.5, C('q', "The Compact has received your shipment. You have our deepest gratitude."), 'launch'),
    ('plumb', (-90, 60, 120), (-120, 110, 170), (0, 300, 0), 6.5, C('t', "There it goes. You did that. With your hands, and a very large number of rods."), 'after'))
cut('phase2',
    ('plumb', (-50, 8, 60), (-34, 20, 50), (0, 60, 0), 5.5, C('t', "Trusses, looms, plates. It looks like the ribs of something."), 'rise'),
    ('plumb', (12, 3, 24), (14, 4, 22), (0, 140, 0), 7.0, C('q', "The Compact has received your shipment. You have our deepest gratitude. The core has slowed a further two percent. Please hurry."), 'launch'),
    ('plumb', (0, 200, 260), (0, 320, 300), (0, 500, 0), 5.0, C('t', "'Please hurry.' She said that last time as well."), 'after'))
cut('phase3',
    ('plumb', (50, 10, 40), (40, 30, 44), (0, 80, 0), 5.0, C('q', "The Compact has received your shipment. You have our deepest gratitude. The core has slowed a further two percent. Please hurry."), 'launch'),
    ('fermata', (0, 260, 900), (0, 200, 760), (0, 40, 0), 6.0, C('t', "Did you feel that? That wasn't the Plumb."), 'quake'),
    ('arch_s', (30, 14, 90), (14, 6, 62), (0, 16, 0), 7.0, C('t', "Something's heard us. And it's opening the door."), 'gates'),
    ('fermata', (0, 24, 190), (0, 60, 150), (0, 70, -170), 6.0, None, 'glow'))
cut('fermata',
    ('fermata', (0, 3, 130), (0, 5, 96), (0, 60, -170), 7.0, None, 'glow'),
    ('fermata', (-60, 8, 40), (-30, 12, 60), (0, 40, -170), 7.0, None, 'glow'))
cut('phase4',
    ('plumb', (30, 6, 50), (24, 30, 46), (0, 120, 0), 5.0, C('t', "Hold on. I'm going to follow this one up. I've borrowed the Kestrel's eyes."), 'launch'),
    ('orbit', (0, 30, 420), (0, 60, 300), (0, 0, -400), 8.0, C('t', "There's the end of the line. And there's... that isn't one Metronome."), 'rows'),
    ('orbit', (-260, 80, 200), (260, 90, 120), (0, 0, -500), 9.0, C('t', "They're finished. They're all finished. Row after row after row. Every one we ever sent."), 'rows'),
    ('orbit', (0, 20, -200), (0, 10, -260), (0, 0, -2400), 9.0, C('t', "And there's Earth. No lights. Not one. It's been dark a long time, hasn't it? Three hundred and twelve years. And the only thing still talking down there is the thank-you."), 'earth'))
cut('end_metronome',
    ('plumb', (40, 6, 60), (30, 40, 56), (0, 200, 0), 6.0, C('t', "Last part. Mind your ears."), 'launch'),
    ('fermata', (0, 200, 700), (0, 120, 500), (0, 20, 0), 8.0, C('t', "They're going out. Listen. One voice at a time, all the way across the plain."), 'drain'),
    ('orbit', (0, 40, 300), (0, 20, 180), (0, 0, 0), 9.0, C('t', "And it moves. After three hundred years, it moves. Tick."), 'metronome'),
    ('orbit', (0, 20, -200), (0, 10, -300), (0, 0, -2400), 10.0, C('q', "The Compact has received your shipment. You have our deepest gratitude."), 'earthspin'))
cut('end_dacapo',
    ('fermata', (0, 4, 60), (0, 6, 40), (0, 2, 0), 7.0, C('t', "Right. From the top. Give me a bar for nothing."), 'glow'),
    ('hub', (60, 40, 80), (90, 70, 120), (0, 6, 0), 8.0, C('t', "The whole factory's in time. Every belt. Every hammer. Oh, listen to you."), 'chorus'),
    ('fermata', (20, 3, 24), (10, 2, 16), (0, 1.6, 0), 9.0, C('g', "Is it time?"), 'figure'),
    ('fermata', (0, 30, 90), (0, 120, 260), (0, 10, 0), 11.0, C('t', "Yes, love. It's time. Mind the step. There's a kettle on. There are a great many more of you to come, and we've got all the time in the world."), 'crowd'))
cut('end_fermata',
    ('hub', (50, 20, 60), (70, 40, 90), (0, 6, 0), 8.0, C('t', "Shutting down. Goodnight, Crucibles. Goodnight, Quartet. You were very good."), 'dark'),
    ('fermata', (0, 60, 400), (0, 40, 260), (0, 60, -170), 8.0, C('t', "Signal's live. Four letters. It'll carry for about ten thousand years, if we change the batteries."), 'glow'),
    ('fermata', (4, 2, 70), (3, 2.2, 60), (0, 40, -170), 10.0, C('t', "Keep distance. Never come. There. Now, budge up, Ilex. Let's see if I can teach you that second half."), 'stars'))

json.dump(dict(lines=LINES, trig=TRIG, logs=LOGS, graves=GRAVES, cuts=CUTS, goals=GOALS, leads=LEADS), open(f'{R}/story.json', 'w'), separators=(',', ':'), ensure_ascii=False)
by = {}
for l in LINES.values(): by[l['who']] = by.get(l['who'], 0) + len(l['text'].split())
print(len(LINES), 'lines', by, len(LOGS), 'logs', len(GOALS), 'goals', len(LEADS), 'leads')
