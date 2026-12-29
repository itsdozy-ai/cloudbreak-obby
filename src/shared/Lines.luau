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
	Meet = { "I have a clipboard and I am NOT afraid to use it!", "This concert was not approved by the committee. I AM the committee!", "Do you know what time it is? It is QUIET time!", "Nice sneakers. Mine cost more. Now turn it DOWN!" },
	Shoot = { "That's a citation!", "Noise violation!", "I can hear that bass through my EARPLUGS!", "Section four, paragraph nine: NO FUN!", "Get off my cloud!", "Your sneakers are too loud!" },
	Hurt = { "Paid in full!", "Sign here, please!", "Ha! That's going in the newsletter!", "And there's a late fee!", "Who do you think paid for this chain?" },
	Angry = { "That's IT. I'm writing a second letter!", "You scratched the mower. THE MOWER!", "Not the fur! That is DRY CLEAN ONLY!" },
	Chased = { "I'll be back with more paperwork!", "This mower has a WARRANTY!" },
	Fall = { "Littering! Now you're LITTERING!", "And stay down there, quietly!" },
} :: { [string]: { string } }

-- The story. {you} becomes whoever the player is. When somebody would be talking
-- to themselves, the next member of the crew says it instead.
export type Line = { string }
local GRUMBLEY = "Mr. Grumbley"

Lines.Chapters = {
	{
		{ "Kyree", "Big night, {you}. The whole neighborhood came out to hear the Golden Record." },
		{ "Damari", "The song we made right here on Cloud Court. It's also what keeps the stage in the air." },
		{ "Mike", "I built that stage, so trust me on that part." },
		{ GRUMBLEY, "NOT ON MY STREET! *SNAP* There. Eight pieces. Enjoy the silence!" },
		{ "Kyree", "Did he just break our RECORD?!" },
		{ "Damari", "No record by sunrise, no stage. Go get those pieces, {you}." },
		{ "Mike", "We'll keep the crowd moving. Start climbing!" },
	},
	{
		{ "Kyree", "One piece back! Hear that? The bass is waking up." },
		{ "Damari", "Next one's on The Block. Those are my turntables, so be nice to them." },
		{ "Kiko", Lines.Episodes[2].Hello },
	},
	{
		{ "Mike", "Two down. Now he's hiding them in a mall. Who hides things in a MALL?" },
		{ "Damari", "What does that man have against music, anyway?" },
		{ "Rosa", "He wasn't always like this. I carry his mail. Somebody still writes to him about a trombone." },
		{ "Kyree", "...A trombone?" },
	},
	{
		{ "Mike", "Toy Works! I know machines. Watch the timing and they'll let you through." },
		{ "Coach Dev", Lines.Episodes[4].Hello },
		{ "Damari", "Three pieces in and the crowd's getting bigger. Keep going, {you}." },
	},
	{
		{ "Sensei Bo", Lines.Episodes[5].Hello },
		{ "Kyree", "Sensei, what's the deal with Grumbley?" },
		{ "Sensei Bo", "The loudest 'no' is often hiding a very quiet 'yes'." },
	},
	{
		{ "Big Theo", Lines.Episodes[6].Hello },
		{ "Big Theo", "Also, I found this in the scrap pile. A trombone case. The name tag says GRUMBLEY." },
		{ "Mike", "Hold on. He PLAYED?" },
	},
	{
		{ "Juno", "You three weren't the first band on Cloud Court. He was in the first one." },
		{ "Juno", "One wrong note, one loud laugh from the crowd, and he never played again." },
		{ "Kyree", "One wrong note? I hit three before breakfast." },
		{ "Damari", "I'm starting to have an idea." },
	},
	{
		{ "Professor Lux", Lines.Episodes[8].Hello },
		{ "Mike", "Last piece. The stage is shaking, {you}. We need it soon." },
		{ "Kyree", "Go finish this. And bring that trombone case." },
	},
} :: { { Line } }

-- Right after each boss goes down.
Lines.Won = {
	{ { GRUMBLEY, "That was ONE piece! I have SEVEN more! I counted!" }, { "Damari", "That's one. The record's starting to shine." } },
	{ { GRUMBLEY, "You can't dance on my mower! Get DOWN from there!" }, { "Kyree", "The Block is OURS tonight!" } },
	{ { GRUMBLEY, "I'd like to speak to the manager! Wait. I AM the manager!" }, { "Mike", "Three pieces. The stage just stopped wobbling." } },
	{ { GRUMBLEY, "Who made these toys so LOUD?" }, { "Damari", "Halfway there. Listen to that crowd!" } },
	{ { GRUMBLEY, "I meant to fall off. It's called balance." }, { "Kyree", "Was he just... humming our song?" } },
	{ { GRUMBLEY, "Put that case back! It's PRIVATE!" }, { "Mike", "Six pieces. And he looked more sad than mad." } },
	{ { GRUMBLEY, "They laughed at me once. ONCE. Never again!" }, { "Damari", "One more. And I know what we do after that." } },
	{ { GRUMBLEY, "Fine. Take the last piece. Everyone laughs at me anyway." }, { "Kyree", "Nobody's laughing. Come up here, man. And bring your trombone." } },
} :: { { Line } }

Lines.Ending = {
	{ "Damari", "Eight pieces. One Golden Record. Dropping the needle." },
	{ "Mike", "She's holding! The stage is HOLDING!" },
	{ "Kyree", "CLOUD COURT! Make some noise for {you}!" },
	{ "Kyree", "And on trombone, for the first time in a long time... MR. GRUMBLEY!" },
	{ GRUMBLEY, "*one wrong note* ...oh no." },
	{ "Damari", "Keep going. That's how the good part starts." },
	{ GRUMBLEY, "*the best trombone solo this sky has ever heard*" },
	{ GRUMBLEY, "...Fine. The music can stay. Until NINE. All right, nine THIRTY." },
} :: { Line }

return Lines
