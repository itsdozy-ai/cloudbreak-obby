--!strict
-- Formats a run time in seconds as m:ss.cc (or h:mm:ss.cc for long runs).

return function(seconds: number): string
	local hundredths = math.floor(math.max(seconds, 0) * 100 + 0.5)
	local whole = hundredths // 100
	local hours, minutes, secs = whole // 3600, (whole % 3600) // 60, whole % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d.%02d", hours, minutes, secs, hundredths % 100)
	end
	return string.format("%d:%02d.%02d", minutes, secs, hundredths % 100)
end
