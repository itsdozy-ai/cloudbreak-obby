-- The opening: a short film with him in it, a hard cut, and the title he stands behind. What happens in the film is in
-- the logic (play/intro); this puts it on the screen and takes it off again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Intro = {}

--- film: false goes straight to the title.
function Intro.new(G, me, sounds, screen, film)
	local it = require(ReplicatedStorage.Logic.play.intro).createIntro(G)
	local scene, playing = {}, false
	local function cut()
		playing = false; screen.skip(false); screen.bars(false); it.title(); screen.title(true); sounds.slam()
	end
	if film then playing = true; screen.bars(true); screen.skip(true, function() if playing then cut() end end) else it.title(); screen.title(true) end
	--- One drawn frame; gives back what the camera sees.
	function scene.frame(dt, aspect)
		it.aspect = aspect; it.frame(dt); if it.over and playing then cut(); it.frame(0.001) end
		me.set(it.pose, it.wheel, 0); me.smile(it.smile); me.streak(false); return it.view
	end
	--- The player takes over.
	function scene.leave() playing = false; it.finish(); me.smile(0); screen.skip(false); screen.bars(false); screen.title(false) end
	return scene
end
return Intro
