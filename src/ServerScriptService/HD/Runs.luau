--!nonstrict
-- The server's own record of each run. It reads the rig's position itself and never accepts a distance from a client.
local Runs = {}
Runs.__index = Runs
local MAX_AVG, WINDOW, START_ZONE, MIN_GAP = 220, 2, 60, 0.4
-- getPos() -> Vector3 or nil; path: Path; now() -> seconds. Injected so the checks can be tested without a player.
function Runs.new(path, getPos, now)
	return setmetatable({path = path, getPos = getPos, now = now, id = 0, state = "Ready", best = 0, lastBegin = -99, samples = {}}, Runs)
end
function Runs:begin()
	local t = self.now()
	if t - self.lastBegin < MIN_GAP then return false end
	self.lastBegin = t
	self.id += 1; self.state = "Riding"; self.armed = false; self.frozen = false; self.best = 0; self.t0 = t
	self.samples = {}
	return self.id
end
function Runs:sample() -- call four times a second
	if self.state ~= "Riding" or self.frozen then return end
	local p = self.getPos()
	if not p then return end
	if p.X ~= p.X or p.Y ~= p.Y or p.Z ~= p.Z or p.Magnitude > 1e6 then self.frozen = true return end
	local t = self.now()
	local s, off, _, ground = self.path:project(p)
	if not self.armed then -- wait until the animal is really back at the start
		if s < START_ZONE then self.armed = true; self.samples = {{t, s}} end
		return
	end
	table.insert(self.samples, {t, s})
	while #self.samples > 1 and t - self.samples[1][1] > WINDOW do table.remove(self.samples, 1) end
	local a = self.samples[1]
	-- (a quarter second of slack: network updates arrive in bunches)
	if s - a[2] > MAX_AVG * (t - a[1] + 0.25) then self.frozen = true return end
	if p.Y > ground + 150 then self.frozen = true return end -- nobody flies that high
	if p.Y > ground - 30 and math.abs(off) < self.path.H.edge + 10 then self.best = math.max(self.best, s) end
end
-- returns {id, dist, time, ok}, or nil when there is no run to finish
function Runs:finish()
	if self.state ~= "Riding" then return nil end
	self:sample()
	self.state = "Ended"
	return {id = self.id, dist = self.best, time = self.now() - self.t0, ok = self.armed and not self.frozen}
end
return Runs
