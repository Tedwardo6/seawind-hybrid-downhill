--!nonstrict
-- The hill as numbers: surface height, centre line, gaps and obstacles. Travel is toward -Z; "right" is always +X.
-- Slabs never turn, only tilt, so neighbouring top edges meet exactly and nothing catches on a seam.
local Path = {}
Path.__index = Path
local V3 = Vector3.new

function Path.generate(H, seed)
	local self = setmetatable({}, Path)
	local rng = Random.new(seed or H.seed)
	self.seed = seed or H.seed
	local n, dz = H.segments, H.dz
	self.n, self.dz, self.H = n, dz, H
	self.x, self.y, self.s, self.gap = {}, {}, {}, {}
	local ph1, ph2 = rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28)
	local function cx(z)
		local k = math.clamp((z - H.straight) / 300, 0, 1)
		return k * (H.curveA * math.sin(z * 2 * math.pi / H.curveAPeriod + ph1) + H.curveB * math.sin(z * 2 * math.pi / H.curveBPeriod + ph2))
	end
	-- gaps: a kicker segment, then one missing segment
	local kick = {}
	local z = H.gapFrom + 60
	while z < H.gapTo do
		local i = math.floor(z / dz)
		kick[i] = true; self.gap[i + 1] = true
		z += H.gapEvery * rng:NextNumber(0.85, 1.15)
	end
	self.kick = kick
	self.slope = {}
	local y, s = H.startY, 0
	-- long stretches of one slope: few joints, each with a clear change of angle (see Hill)
	local sec, left, up = H.slope, 0, false
	self.x[0], self.y[0], self.s[0] = cx(0), y, 0
	for i = 1, n do
		if left <= 0 then
			left = rng:NextInteger(5, 8); up = not up
			sec = H.slope + (up and 1 or -1) * H.slopeWave * rng:NextNumber(0.6, 1.2)
		end
		left -= 1
		local slope = sec
		if kick[i - 1] then slope = 5 elseif self.gap[i - 1] then slope = 27 elseif self.gap[i - 2] or self.gap[i - 3] then slope = 28 end
		self.slope[i - 1] = slope
		y -= math.tan(math.rad(slope)) * dz
		self.x[i], self.y[i] = cx(i * dz), y
		s += (V3(self.x[i], y, i * dz) - V3(self.x[i - 1], self.y[i - 1], (i - 1) * dz)).Magnitude
		self.s[i] = s
	end
	self.length = s
	-- obstacles
	self.obstacles, self.fences = {}, {}
	local d = H.firstObstacle
	local lastLog, lastBump = -999, -999
	while d < s - 60 do
		local t = d / s
		local stretch = (t < 1 / 3) and 1 or (t < 2 / 3) and 2 or 3
		local r = rng:NextNumber()
		local kind
		if stretch == 1 then kind = r < 0.3 and "rock" or r < 0.7 and "ramp" or r < 0.9 and "fence" or "tree"
		elseif stretch == 2 then kind = r < 0.15 and "bump" or r < 0.45 and "ramp" or r < 0.65 and "log" or r < 0.82 and "rock" or "fence"
		else kind = r < 0.32 and "tree" or r < 0.54 and "rock" or r < 0.7 and "fence" or r < 0.84 and "log" or "ramp" end
		local i = self:index(d)
		local clear = true -- nothing from two segments before a kicker to seven after the gap
		for k = -8, 3 do if self.gap[i + k] then clear = false end end
		if kind == "ramp" then -- never land a jump on ground that suddenly flattens
			for k = 0, 8 do if (self.slope[i + k] or 0) < self.slope[i] - 1 then kind = "rock" end end
		end
		if kind == "log" and d - lastLog < H.logEvery then kind = "rock" end -- one log at a time
		if d - lastBump < H.bumpClear then clear = false end -- room to land after a bump
		if clear then
			if kind == "log" then lastLog = d elseif kind == "bump" then lastBump = d end
			local o = {id = #self.obstacles + 1, kind = kind, s = d, off = rng:NextNumber(-26, 26), k = rng:NextNumber()}
			if kind == "bump" then o.off = 0 end
			table.insert(self.obstacles, o)
			o.half = (kind == "rock" and 3 + o.k * 2.5) or (kind == "tree" and 1.8) or (kind == "log" and 6 + o.k * 4) or 12
			if kind == "fence" then o.half = 9; table.insert(self.fences, o) end
		end
		d += (H.spacingStart + (H.spacingEnd - H.spacingStart) * t) * rng:NextNumber(0.75, 1.25)
	end
	return self
end

function Path:index(s) -- segment holding distance s
	local lo, hi = 0, self.n - 1
	while lo < hi do
		local m = (lo + hi + 1) // 2
		if self.s[m] <= s then lo = m else hi = m - 1 end
	end
	return lo
end
-- position on the surface, forward direction
function Path:at(s)
	local i = self:index(math.clamp(s, 0, self.length))
	local a = V3(self.x[i], self.y[i], -i * self.dz)
	local b = V3(self.x[i + 1], self.y[i + 1], -(i + 1) * self.dz)
	local f = (s - self.s[i]) / (self.s[i + 1] - self.s[i])
	return a:Lerp(b, f), (b - a).Unit
end
-- distance along, offset sideways (+ is right), forward direction, surface height, segment
function Path:project(p)
	local u = math.clamp(-p.Z / self.dz, 0, self.n - 1e-4)
	local i = math.floor(u); local f = u - i
	local a = V3(self.x[i], self.y[i], -i * self.dz)
	local b = V3(self.x[i + 1], self.y[i + 1], -(i + 1) * self.dz)
	return self.s[i] + (self.s[i + 1] - self.s[i]) * f, p.X - (a.X + (b.X - a.X) * f), (b - a).Unit, a.Y + (b.Y - a.Y) * f, i
end
return Path
