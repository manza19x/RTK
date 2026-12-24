--!strict
local Format = {}
local S = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

function Format.corto(n: number): string
	if n ~= n or n < 0 then
		return "0"
	end
	if n < 1000 then
		return if n % 1 == 0 or n >= 100 then tostring(math.floor(n)) else (string.gsub(string.format("%.1f", n), "%.0$", ""))
	end
	local i = 1
	while n >= 999.5 and i < #S do
		n /= 1000
		i += 1
	end
	local t = string.format(if n < 10 then "%.2f" elseif n < 100 then "%.1f" else "%.0f", n)
	if string.find(t, "%.") then
		t = string.gsub(string.gsub(t, "0+$", ""), "%.$", "")
	end
	return t .. S[i]
end

function Format.miles(n: number): string
	local t = tostring(math.floor(math.max(0, n) + 0.5))
	return (string.gsub(string.gsub(string.reverse(t), "(%d%d%d)", "%1."), "%.$", "") :: any):reverse()
end

return Format
