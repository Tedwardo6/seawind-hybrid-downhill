--!nonstrict
-- The hill of the day: the same everywhere, from the UTC date alone.
local Config = require(script.Parent.Config)
local Path = require(script.Parent.Path)
local Stats = require(script.Parent.Stats)
local Progress = require(script.Parent.Progress)
local Daily = {}
local studio = game:GetService("RunService"):IsStudio()
-- (in Studio the Workspace attribute HD_DayShift moves the date, to test midnight)
function Daily.day(t) return math.floor((t or os.time()) / 86400) + (studio and workspace:GetAttribute("HD_DayShift") or 0) end
function Daily.seed(day) return (day * 2654435761 + 97) % 2147483647 end -- scrambled: plain dates have given equal days before
function Daily.path(day)
	local H = table.clone(Config.Hill)
	H.originX = (day % 2 == 0 and 1 or -1) * Config.Daily.origin -- today and tomorrow never stand in the same place
	return Path.generate(H, Daily.seed(day))
end
-- one part from beyond the starters that everybody may use today
function Daily.part(day)
	local keys = {}
	for slot, l in pairs(Stats.pool()) do for _, id in ipairs(l) do if Progress.animalZone(id) >= 2 and Progress.usable(id, slot) then table.insert(keys, slot .. ":" .. id) end end end
	table.sort(keys)
	return keys[Random.new(Daily.seed(day)):NextInteger(1, #keys)]
end
return Daily
