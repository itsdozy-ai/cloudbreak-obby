--!strict
-- Everything anybody says. {you} becomes the name of whoever you are playing as,
-- and {pal} the name of your partner at the table.
--
-- In a scene, "1", "2" and "3" are the three friends you are not playing as, in
-- order, and "You" is you.

export type Line = { string }

local Lines = {}

-- The opening: the four of them in the car, then on foot. "Front" and "Back" say which
-- half of the car the camera is on.
Lines.Cruise = {
	{ "Kyree", "Man, I been looking forward to this all week.", "Front" },
	{ "Damari", "Cards, snacks and the lake? That's a perfect night, bro.", "Back" },
	{ "Mike", "I'm just happy to get out the house. Turn that up, that's my song!", "Back" },
	{ "Raman", "Nobody touch my radio. And get your feet off my seats!", "Front" },
	{ "Kyree", "Raman, your gas light is on.", "Front" },
	{ "Raman", "It's been on since Tuesday. Relax, I'll get us a Swoop home.", "Front" },
} :: { Line }
Lines.Parked = {
	{ "Raman", "Look at that. Perfect parking." },
	{ "Mike", "Bro, you took up two spots." },
} :: { Line }
Lines.Walk = {
	{ { "Damari", "It feels good out here tonight." }, { "Kyree", "For real. No phones, no stress. Just us, some cards, and good talks." } },
	{ { "Mike", "Loser carries the cooler home." }, { "Raman", "If that goose shows up again, I'm leaving." } },
	{ { "Kyree", "There it is! Best gazebo in Centreville!" } },
} :: { { Line } }
-- Why nobody runs for the car they came in.
Lines.Gas = { "Raman, get to your car!", "It's got no gas! I called a Swoop, it's at the front gate! Go!" }
Lines.Sat = { { "Mike", "Ahh, finally. Who's dealing?" } } :: { Line }

-- Walking up to the gazebo.
Lines.Arrive = {
	{ "1", "There go {you}! Took you long enough." },
	{ "2", "We been out here. Come sit down before the snacks gone." },
	{ "3", "Cards already shuffled. Pull up a seat." },
} :: { Line }

Lines.Waiting = {
	Kyree = { "It's nice out here tonight, I can't even lie.", "Look at that fountain. That's a movie right there.", "Somebody turn the speaker up a little." },
	Damari = { "I'm not even stressed about nothing right now.", "The lake look good at night, bro.", "Who drank all the grape soda?" },
	Mike = { "Hurry up, I'm trying to win something.", "Y'all remember when that goose chased Raman?", "I brought the good chips. You're welcome." },
	Raman = { "Nobody talk about the goose.", "I got us a ride home already, just saying.", "This gazebo is undefeated." },
} :: { [string]: { string } }

-- Before the first deal. (The brand is made up, and so is the goose. Probably.)
Lines.Snack = {
	{ "Raman", "Hold on, before we start. Anybody want one of these? They're from China." },
	{ "Mike", "What are they?" },
	{ "Raman", "Sesame crisps. Angry Goose brand. The good stuff." },
	{ "Damari", "Why is there a goose on the bag, Raman? After what happened?" },
	{ "Kyree", "Nah, these are actually good. Pass that bag back." },
	{ "Raman", "One each! That bag cost me my whole allowance." },
} :: { Line }

Lines.Deal = {
	{ "1", "Aight, spades. Me and {you} can't be on the same team, that's not fair to them." },
	{ "2", "{pal} got you. How many books, {you}?" },
} :: { Line }
Lines.Deal2 = { { "2", "Run it back! Same teams, deal 'em." } } :: { Line }

-- Table talk, by who is talking.
Lines.Table = {
	Win = {
		Kyree = { "That's a book! Put it over there.", "Too easy. Next." },
		Damari = { "Yup. I'll take that.", "Smooth like butter." },
		Mike = { "Gimme that book!", "Y'all not ready for me tonight." },
		Raman = { "And that is mine, thank you.", "Told you. I count cards. In my heart." },
	},
	Cut = {
		Kyree = { "Cut! You thought!", "Not with that weak king." },
		Damari = { "Sorry, bro. Spades is spades.", "Snip snip." },
		Mike = { "Boom! Cut that!", "Sit down somewhere!" },
		Raman = { "Chopped!", "Oh no. Was that your ace?" },
	},
	Praise = {
		Kyree = { "That's my partner!", "Okay {you}, I see you!" },
		Damari = { "Nice one, {you}.", "Let's go, partner." },
		Mike = { "Yes sir! That's what I'm talking about!", "Keep feeding me like that!" },
		Raman = { "Beautiful. Beautiful card.", "We're cooking, {you}." },
	},
} :: { [string]: { [string]: { string } } }
Lines.Made = { { "2", "We made it! Count them books!" }, { "1", "Y'all got lucky. Deal again." } } :: { Line }
Lines.Missed = { { "1", "Y'all got set! Ha!" }, { "2", "It's cool, it's cool. Run it back." } } :: { Line }

-- Out of nowhere.
Lines.Snitch = {
	{ "Neighbor", "Hello, police? Yes. There are four people in the gazebo." },
	{ "Neighbor", "They are laughing. And they have cards! At this hour!" },
} :: { Line }
Lines.Notice = {
	{ "3", "Hold up. Whose light just came on?" },
	{ "1", "Nah. Tell me somebody ain't just snitch on us." },
} :: { Line }
Lines.Police = {
	{ "Officer", "Police! Lake's closed! Stay right there!" },
} :: { Line }
Lines.Freeze = {
	{ "3", "Nobody move. Maybe they just want to play." },
	{ "1", "They sent three cars, bro! Three whole cars!" },
} :: { Line }
Lines.Charge = { { "Officer", "They're about to run! Get 'em!" } } :: { Line }
Lines.Scatter = { { "2", "Go, go, go! The ride is out front!" } } :: { Line }

-- During the run.
Lines.Run = {
	Start = { "Run!", "Move, move, move!", "Go! Go!" },
	Lake = { "Stay on the path!", "Do not fall in that lake!", "My chips! I left my chips!" },
	Street = { "Cut through the courts!", "Left! Go left!" },
	Court = { "Through the court! Through the court!", "Watch the ball rack!", "No time to hoop, keep running!" },
	Bridge = { "Between the lakes! We almost there!", "The ride is two minutes away!", "I should have stretched!" },
	Gate = { "I see it! I see the ride!", "Right there! Right there!" },
	Trip = { "Get up, {you}! They right behind us!", "Come on, {you}!", "Watch your feet!" },
	Clean = { "Shook 'em!", "They falling back!" },
	Goose = { "Not the goose again!", "Goose! Goose!" },
} :: { [string]: { string } }
-- When Kyree goes down on the hill: as him, and with him up ahead of you.
Lines.Slip = {
	{ "Officer", "Ooh! You okay, kid?" },
	{ "Kyree", "I'm good! I'm good! Nobody saw that!" },
} :: { Line }
Lines.SlipFriend = {
	{ "Kyree", "Whoa, whoa, whoa!" },
	{ "Kyree", "I'm good! I'm good! Nobody saw that!" },
} :: { Line }
Lines.Chasing = { "Stop right there!", "We just want to talk!", "Hey! Slow down!", "I am too old for this!", "Which one of you has the cards?" }

Lines.GetIn = {
	{ "Driver", "Swoop for four? Why are y'all sweating?" },
	{ "1", "Drive! Drive! Drive!" },
} :: { Line }
-- In the car, with the cops getting into theirs.
Lines.Flee = {
	{ "Mike", "They're getting in their cars! They're still coming!" },
	{ "Raman", "We can't go home. They know where we stay!" },
	{ "Damari", "My cousin's house! Nobody knows about it. That's the safe house." },
	{ "Driver", "Safe house? I thought this was a regular pickup!" },
	{ "Kyree", "Just drive! I'll tip you, I promise!" },
} :: { Line }
-- On the road out of town.
Lines.Road = {
	First = { "Wait. Are they throwing DONUTS at us?" },
	Toss = { "Red donut! Move!", "Here comes another one!", "Swerve! Swerve!", "It's following us! Go the other way!" },
	Dodge = { "Missed us!", "Ooh, that was close!", "Yo, you can drive!" },
	Splat = { "It's strawberry! It's everywhere!", "Aw man, there's icing in my hair!", "They hit us with a donut, bro!" },
	Bump = { "Watch the road!", "My neck!", "Sorry about that, sir!" },
	Works = { "Right lane's closed! Get over!" },
} :: { [string]: { string } }
Lines.Train = {
	{ "Mike", "Train. TRAIN!" },
	{ "Driver", "I can make it!" },
} :: { Line }
Lines.Beat = {
	{ "Officer", "Aw, come on! How long is this train?" },
	{ "Officer", "And we threw all the donuts." },
} :: { Line }
Lines.Busted = {
	{ "Officer", "Nobody outruns a jelly donut." },
	{ "Officer", "License, registration, and a napkin, please." },
} :: { Line }
Lines.Safe = {
	{ "2", "Oh my goodness. We made it." },
	{ "3", "Dap me up! Dap me up!" },
} :: { Line }
Lines.Yay = "Yaaaay!"
Lines.After = {
	{ "1", "Same time tomorrow?" },
	{ "Driver", "I am giving y'all five stars." },
} :: { Line }
Lines.Hide = {
	{ "Damari", "Right here! Pull in the garage, quick!" },
	{ "Raman", "Shut the door! Shut the door!" },
} :: { Line }
Lines.Patrol = {
	{ "Officer", "I know they came this way." },
	{ "Officer", "Forget it. Let's go get more donuts." },
} :: { Line }
-- On the couch at the safe house.
Lines.Home = {
	{ "Mike", "So whose deal was it?" },
	{ "Raman", "We threw the cards at the cops, bro." },
	{ "Damari", "Y'all can stay as long as you want. Just don't eat my cousin's cereal." },
	{ "Kyree", "Best game night ever." },
} :: { Line }
Lines.Caught = {
	{ "Officer", "Alright, that's enough cardio for one night." },
	{ "Officer", "Gotcha! Who was winning, though?" },
	{ "Officer", "The lake closes at dark. Y'all know this." },
} :: { Line }

return Lines
