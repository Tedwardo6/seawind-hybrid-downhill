--!nonstrict
-- Saved data with one owner at a time. If a load fails the player can still play and nothing is written.
local Http = game:GetService("HttpService")
local Store = {}
Store.__index = Store
local LOCK_FOR = 150 -- seconds a server may keep a profile without refreshing it
local function copy(t) return Http:JSONDecode(Http:JSONEncode(t)) end

-- a stand-in for a data store, for Studio and for tests. fail() returning true makes the call error.
function Store.mock(fail)
	local m = {raw = {}, writes = 0}
	function m:UpdateAsync(key, fn)
		if fail and fail() then error("mock: request failed") end
		local old = m.raw[key]
		local new = fn(old and Http:JSONDecode(old) or nil)
		if new == nil then return nil end
		m.raw[key] = Http:JSONEncode(new); m.writes += 1
		return copy(new)
	end
	return m
end
-- opts: job (this server's id), now(), wait(seconds), fill(data), tries
function Store.new(backend, opts)
	return setmetatable({b = backend, job = opts.job, now = opts.now, wait = opts.wait, fill = opts.fill, tries = opts.tries or 5, open = {}}, Store)
end
local function key(userId) return "User_" .. userId end
function Store:load(userId)
	local why
	for i = 1, self.tries do
		local busy = false
		local ok, res = pcall(function()
			return self.b:UpdateAsync(key(userId), function(old)
				local s = old or {}
				if s.lock and s.lock.job ~= self.job and self.now() - s.lock.t < LOCK_FOR then busy = true return nil end
				busy = false
				s.lock = {job = self.job, t = self.now()}
				s.data = self.fill(s.data or {})
				return s, {userId}
			end)
		end)
		if ok and res and not busy then
			local p = {userId = userId, data = res.data, canSave = true}
			self.open[userId] = p
			return p
		end
		why = ok and "busy" or tostring(res)
		if i < self.tries then self.wait(busy and 6 or 2 * i) end
	end
	local p = {userId = userId, data = self.fill({}), canSave = false, why = why}
	self.open[userId] = p
	return p
end
-- release = true gives the profile up. Returns true when it was written.
function Store:save(p, release)
	if not p.canSave then return false end
	local lost = false
	local snap = copy(p.data)
	local ok, err = pcall(function()
		self.b:UpdateAsync(key(p.userId), function(old)
			if not old or not old.lock or old.lock.job ~= self.job then lost = true return nil end
			lost = false
			old.data = snap
			old.lock = not release and {job = self.job, t = self.now()} or nil
			return old, {p.userId}
		end)
	end)
	if lost then p.canSave = false end -- another server has it now: never overwrite
	if release and ok then p.canSave = false; if self.open[p.userId] == p then self.open[p.userId] = nil end end
	if not ok then warn("[HD] save failed", err) end
	return ok and not lost
end
return Store
