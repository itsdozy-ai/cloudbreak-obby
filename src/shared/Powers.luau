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

-- Dracos in hand.
function Powers.guns(stage: number): number
	return if Powers.unlocked("Double", stage) then 2 else if Powers.unlocked("Draco", stage) then 1 else 0
end

-- What one bullet takes off him.
function Powers.damage(stage: number): number
	return if Powers.unlocked("Gold", stage) then 2 else 1
end

function Powers.magazine(stage: number): number
	return if Powers.unlocked("Drum", stage) then Config.Draco.Drum else Config.Draco.Magazine
end

-- The quickest a boss could honestly be beaten, in seconds.
function Powers.quickest(stage: number): number
	local boss = Config.Bosses[stage]
	return if boss then boss.Hits / (Powers.guns(stage) * Powers.damage(stage)) * Config.Draco.Interval * 0.5 else 0
end

return Powers
