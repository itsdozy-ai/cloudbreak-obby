--!strict
-- Everything anybody says, and the title of each episode. One episode per zone.

export type Episode = { Title: string, Neighbour: string, Hello: string, Fall: { string }, Nice: { string } }

local Lines = {}

Lines.Episodes = {
	{
		Title = "Noise After Nine",
		Neighbour = "Auntie Opal",
		Hello = "Baby, the show is UP there. And here comes that man on his lawnmower.",
		Fall = { "You good? You bounced twice.", "Shoes tied? Then try again.", "The lawn broke your fall. Now the lawn needs help." },
		Nice = { "That's what I'm talking about!", "Go on then, I see you!" },
	},
	{
		Title = "Turn It Up",
		Neighbour = "Kiko",
		Hello = "Welcome to The Block. The records spin, so don't stand still.",
		Fall = { "I got that on video. Sorry.", "The record scratched and so did you.", "Eight out of ten. Lost points on the landing." },
		Nice = { "Okay, that was smooth.", "Run that back, that was clean!" },
	},
	{
		Title = "Everything Must Go",
		Neighbour = "Rosa",
		Hello = "I deliver to this mall every day. Watch out for the doughnuts. I'm serious.",
		Fall = { "Return to sender!", "That's a fragile sticker for you.", "Express delivery. Straight down." },
		Nice = { "Signed, sealed, delivered on time!", "First class!" },
	},
	{
		Title = "Batteries Not Included",
		Neighbour = "Coach Dev",
		Hello = "Listen up! It's just toys. Very big toys. That punch.",
		Fall = { "Walk it off! Well, float it off.", "Good hustle, bad footing.", "We're calling that a warm-up." },
		Nice = { "THAT'S the drill!", "Gold star. I have stickers." },
	},
	{
		Title = "The Way of the Snack",
		Neighbour = "Sensei Bo",
		Hello = "Be like water. Water does not get hit by a log.",
		Fall = { "To fall is to learn. You are learning a lot.", "The log was patient. You were not.", "Breathe. Then jump. In that order." },
		Nice = { "Hm. Acceptable.", "The student snacks tonight." },
	},
	{
		Title = "Too Hot to Handle",
		Neighbour = "Big Theo",
		Hello = "Safety briefing: if it glows, don't.",
		Fall = { "What did I say about the glowing stuff?", "That's another form I have to fill in.", "Medium rare. You'll be fine." },
		Nice = { "Zero accidents! New record!", "Cool under pressure. Unlike the floor." },
	},
	{
		Title = "Head in the Clouds",
		Neighbour = "Juno",
		Hello = "Clear skies, except for the angry clouds. They have eyebrows.",
		Fall = { "We are experiencing some turbulence.", "Nice view on the way down?", "Next time, pack a parachute." },
		Nice = { "Smooth flying!", "Tower says you're cleared for awesome." },
	},
	{
		Title = "The Final Citation",
		Neighbour = "Professor Lux",
		Hello = "Fun fact: there is no sound in space. Nobody has told that man.",
		Fall = { "Gravity: still undefeated.", "Fascinating. Do it again, but higher.", "You fell for four light-seconds." },
		Nice = { "Statistically, you should not be here!", "Stellar. That's a science joke." },
	},
} :: { Episode }

-- What Mr. Grumbley has to say about all this.
Lines.Villain = {
	Meet = { "I have a clipboard and I am NOT afraid to use it!", "This concert was not approved by the committee. I AM the committee!", "Do you know what time it is? It is QUIET time!" },
	Shoot = { "That's a citation!", "Noise violation!", "I can hear that bass through my EARPLUGS!", "Section four, paragraph nine: NO FUN!", "Get off my cloud!", "Your sneakers are too loud!" },
	Hurt = { "Paid in full!", "Sign here, please!", "Ha! That's going in the newsletter!", "And there's a late fee!" },
	Angry = { "That's IT. I'm writing a second letter!", "You scratched the mower. THE MOWER!" },
	Chased = { "I'll be back with more paperwork!", "This mower has a WARRANTY!" },
	Beaten = { "This will be in the MINUTES!", "I just waxed that mower!", "I'm calling a MEETING!" },
	Fall = { "Littering! Now you're LITTERING!", "And stay down there, quietly!" },
} :: { [string]: { string } }

return Lines
