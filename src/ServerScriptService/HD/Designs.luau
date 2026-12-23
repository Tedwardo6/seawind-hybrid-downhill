--!nonstrict
-- Server check of a design: six known slots, animals that really have that part, and a body.
local HD = game:GetService("ReplicatedStorage").HD
local Stats = require(HD.Stats)
local Designs = {}
-- a silly ready-made first animal: round body, tiny legs, huge head
Designs.Starter = {body = "hippo", head = "elephant", legs = "duck", tail = "pig"}
local has
local function owns(id, slot)
	if not has then
		has = {}
		for s, l in pairs(Stats.pool()) do has[s] = {}; for _, a in ipairs(l) do has[s][a] = true end end
	end
	return has[slot][id] == true
end
-- returns a clean copy, or nil and why. allowed(id, slot) is optional (unlocks)
function Designs.validate(d, allowed)
	if type(d) ~= "table" then return nil, "bad design" end
	local out = {}
	for _, s in ipairs(Stats.Slots) do
		local id = d[s]
		if id ~= nil then
			if type(id) ~= "string" or #id > 40 or not owns(id, s) then return nil, "unknown part" end
			if allowed and not allowed(id, s) then return nil, "locked part" end
			out[s] = id
		end
	end
	if not out.body then return nil, "needs a body" end
	return out
end
return Designs
