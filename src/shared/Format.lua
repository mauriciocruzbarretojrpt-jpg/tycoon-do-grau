local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

-- 1234 -> "$1.2K"
function Format.Cash(n)
	n = math.floor(tonumber(n) or 0)
	local negative = n < 0
	n = math.abs(n)
	local i = 1
	local value = n
	while value >= 1000 and i < #SUFFIXES do
		value = value / 1000
		i = i + 1
	end
	local text
	if i == 1 then
		text = tostring(n)
	elseif value >= 100 then
		text = string.format("%d%s", math.floor(value), SUFFIXES[i])
	else
		text = string.format("%.1f%s", math.floor(value * 10) / 10, SUFFIXES[i])
	end
	return (negative and "-$" or "$") .. text
end

function Format.Time(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

return Format
