--!nonstrict
-- The daily top list: one ordered store per day, written only when a player beats their own best.
local Board = {}
Board.__index = Board
function Board.mock(fail)
	local m = {raw = {}, writes = 0}
	function m:UpdateAsync(k, fn) if fail and fail() then error("mock: request failed") end; local v = fn(m.raw[k]); if v ~= nil then m.raw[k] = v; m.writes += 1 end; return v end
	function m:GetSortedAsync(_, n)
		local l = {}
		for k, v in pairs(m.raw) do table.insert(l, {key = k, value = v}) end
		table.sort(l, function(a, b) return a.value > b.value end)
		while #l > n do table.remove(l) end
		return {GetCurrentPage = function() return l end}
	end
	return m
end
-- open(day) returns the ordered store of that day
function Board.new(open, nameOf) return setmetatable({open = open, nameOf = nameOf, stores = {}, names = {}, wait = task.wait}, Board) end
function Board:store(day)
	if not self.stores[day] then self.stores[day] = self.open(day) end
	return self.stores[day]
end
function Board:submit(day, userId, dist)
	local v, ok = math.floor(dist), false
	for i = 1, 3 do -- keep the higher score, and try again when a write fails
		ok = pcall(function() self:store(day):UpdateAsync(tostring(userId), function(old) return (not old or v > old) and v or nil end) end)
		if ok then break end
		self.wait(2 * i)
	end
	return ok
end
function Board:top(day, n)
	local ok, list = pcall(function()
		local out = {}
		for i, e in ipairs(self:store(day):GetSortedAsync(false, n):GetCurrentPage()) do
			if not self.names[e.key] then local good, name = pcall(self.nameOf, tonumber(e.key)); self.names[e.key] = good and name or "Player" end
			out[i] = {name = self.names[e.key], dist = e.value}
		end
		return out
	end)
	return ok and list or nil
end
return Board
