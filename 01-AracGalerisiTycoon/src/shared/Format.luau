-- Number formatting shared by server and client.
local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx" }

function Format.money(n: number): string
	n = math.floor(n)
	local v, i = n, 1
	while math.abs(v) >= 1000 and i < #SUFFIXES do
		v /= 1000
		i += 1
	end
	if i == 1 then
		return "$" .. tostring(n)
	end
	local s = string.format("%.2f", v):gsub("%.?0+$", "")
	return "$" .. s .. SUFFIXES[i]
end

return Format
