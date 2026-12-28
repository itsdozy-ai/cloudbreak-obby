--!strict
-- What a player has unlocked. It depends only on the stage they have reached,
-- so powers come back with a saved run and are earned again on a new one.

local Config = require(script.Parent.Config)

local Powers = {}

function Powers.unlocked(key: string, stage: number): boolean
	for _, power in Config.Powers do
		if power.Key == key then
			return stage >= power.Stage
		end
	end
	return false
end

-- The power handed out at this checkpoint, if there is one.
function Powers.at(stage: number): Config.Power?
	for _, power in Config.Powers do
		if power.Stage == stage then
			return power
		end
	end
	return nil
end

-- Acorns thrown per shot.
function Powers.acorns(stage: number): number
	return if Powers.unlocked("Triple", stage) then 3 else 1
end

-- The quickest a boss could honestly be beaten, in seconds.
function Powers.quickest(stage: number): number
	local boss = Config.Bosses[stage]
	return if boss then boss.Hits / Powers.acorns(stage) * Config.Squirrel.AcornCooldown * 0.6 else 0
end

return Powers
