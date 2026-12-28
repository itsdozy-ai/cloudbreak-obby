-- Small seeded random generator, so every build of the map comes out the same.
return function(seed: number)
	return function(): number
		seed = (seed * 48271) % 2147483647
		return seed / 2147483647
	end
end
