--!nonstrict
-- Builds the greybox hill from a Path. Same path in, same hill out.
local Hill = {}
local V3, CF = Vector3.new, CFrame.new
local COL = {
	{Color3.fromRGB(126, 196, 98), Color3.fromRGB(116, 186, 90)},
	{Color3.fromRGB(214, 190, 112), Color3.fromRGB(204, 180, 102)},
	{Color3.fromRGB(92, 150, 104), Color3.fromRGB(84, 141, 96)},
}
local function part(parent, name, size, cf, color, group)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Anchored = name, size, cf, color, true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0.1, 0.01, 0.01) -- the animal's own friction decides
	p.CastShadow = name ~= "Slab"
	if group then p.CollisionGroup = group end
	p.Parent = parent
	return p
end
function Hill.build(path, parent, name)
	local H = path.H
	local model = Instance.new("Model"); model.Name = name or "HDHill"; model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local ground = Instance.new("Folder"); ground.Name = "Ground"; ground.Parent = model
	local obs = Instance.new("Folder"); obs.Name = "Obstacles"; obs.Parent = model
	local rails = Instance.new("Folder"); rails.Name = "Rails"; rails.Parent = model
	-- One slab per stretch of equal slope. Fast parts sink in a little and would catch on a slab's front edge, so a
	-- flatter slab starts well under the one before it, and a steeper one is overhung by it.
	local i = 0
	while i < path.n do
		if path.gap[i] then i += 1 continue end
		local j = i
		while j + 1 < path.n and path.slope[j + 1] == path.slope[i] and not path.gap[j + 1] do j += 1 end
		local lo, hi = math.huge, -math.huge
		for k = i, j + 1 do lo, hi = math.min(lo, path.x[k]), math.max(hi, path.x[k]) end
		local a, b = V3(0, path.y[i], -i * path.dz), V3(0, path.y[j + 1], -(j + 1) * path.dz)
		local dir = (b - a).Unit
		if i > 0 and not path.gap[i - 1] and path.slope[i] < path.slope[i - 1] then a -= dir * 16 end
		if j + 1 < path.n and not path.gap[j + 1] and path.slope[j + 1] > path.slope[i] then b += dir * 1 end
		if i == 0 then a -= dir * 0.5 end
		local mid = (a + b) / 2
		local st = (i < path.n / 3) and 1 or (i < path.n * 2 / 3) and 2 or 3
		part(ground, "Slab", V3(H.width + hi - lo, H.thick, (b - a).Magnitude), CFrame.lookAt(mid, mid + dir) * CF((lo + hi) / 2, -H.thick / 2, 0), path.boost[i] and Color3.fromRGB(255, 150, 90) or path.kick[i] and Color3.fromRGB(235, 90, 90) or COL[st][i % 2 + 1])
		i = j + 1
	end
	for i = 0, path.n - 1 do
		if not path.gap[i] then
			local a, b = V3(path.x[i], path.y[i], -i * path.dz), V3(path.x[i + 1], path.y[i + 1], -(i + 1) * path.dz)
			for _, side in ipairs({-1, 1}) do
				local ra, rb = a + V3(side * H.rail, 0.9, 0), b + V3(side * H.rail, 0.9, 0)
				part(rails, "Rail", V3(2.4, 2.4, (rb - ra).Magnitude + 0.6), CFrame.lookAt((ra + rb) / 2, rb), Color3.fromRGB(245, 245, 240))
			end
		end
	end
	local gi = 0
	while gi < path.n do -- a net under every gap
		if path.gap[gi] then
			local e = gi
			while path.gap[e + 1] do e += 1 end
			local a, b = V3(path.x[gi], path.y[gi], -gi * path.dz), V3(path.x[e + 1], path.y[e + 1], -(e + 1) * path.dz)
			local net = part(rails, "Net", V3(H.width, 1, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b) - V3(0, 25, 0), Color3.fromRGB(90, 200, 255))
			net.CanCollide, net.CanQuery, net.CanTouch, net.Transparency = false, false, false, 0.25
			gi = e
		end
		gi += 1
	end
	-- run-out at the bottom and a pad at the top
	local e = V3(path.x[path.n], path.y[path.n], -path.n * path.dz)
	part(ground, "Slab", V3(H.width, H.thick, 260), CF(e + V3(0, -H.thick / 2, -130)), Color3.fromRGB(235, 240, 245))
	part(ground, "Slab", V3(H.width, H.thick, 60), CF(path.x[0], path.y[0] - H.thick / 2, 30), Color3.fromRGB(235, 240, 245))
	for _, o in ipairs(path.obstacles) do
		local p, f = path:at(o.s)
		local base = CFrame.lookAt(p, p + V3(0, f.Y, f.Z)) * CF(o.off, 0, 0)
		local q
		if o.kind == "rock" then local d = 6 + o.k * 5; q = part(obs, "rock", V3(d, d, d), base * CF(0, d * 0.08, 0), Color3.fromRGB(150, 150, 158)); q.Shape = Enum.PartType.Ball
		elseif o.kind == "bump" then q = part(obs, "bump", V3(H.rail * 2, 26, 26), base * CF(0, -11.4 + o.k * 0.8, 0), Color3.fromRGB(110, 170, 86)); q.Shape = Enum.PartType.Cylinder
		elseif o.kind == "ramp" then
			local len, h = 38, 5 + o.k * 1.6
			q = Instance.new("WedgePart"); q.Name = "ramp"; q.Anchored = true; q.Size = V3(24, h, len)
			q.CFrame = base * CF(0, h / 2 - 0.15, 0) * CFrame.Angles(0, math.pi, 0)
			q.Color = Color3.fromRGB(255, 150, 90); q.Material = Enum.Material.SmoothPlastic
			q.CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0.1, 0.01, 0.01); q.Parent = obs
		elseif o.kind == "tree" then q = part(obs, "tree", V3(18, 3.6, 3.6), CF(base.Position + V3(0, 7, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(120, 82, 56)); q.Shape = Enum.PartType.Cylinder
		end
		q:SetAttribute("Id", o.id)
	end
	-- the three-lane rows are only pictures: Ride decides who gets through
	local gates = Instance.new("Folder"); gates.Name = "Gates"; gates.Parent = model
	local PAINT = {fence = Color3.fromRGB(235, 80, 80), log = Color3.fromRGB(240, 170, 60), bramble = Color3.fromRGB(150, 90, 220)}
	local function prop(id, name, size, cf, color, shape)
		local q = part(gates, name, size, cf, color)
		q.CanCollide, q.CanQuery, q.CanTouch = false, false, false
		if shape then q.Shape = shape end
		q:SetAttribute("Id", id)
		return q
	end
	for _, g in ipairs(path.gates) do
		local p, f = path:at(g.s)
		local base = CFrame.lookAt(p, p + V3(0, f.Y, f.Z)) * CF(g.off + (g.off > 1 and 4 or g.off < -1 and -4 or 0), 0, 0)
		local w = g.half * 2 - 1.5 + (math.abs(g.off) > 1 and 8 or 0)
		if g.kind == "fence" then
			for _, y in ipairs({1.4, 3.4}) do prop(g.id, "fence", V3(w, 1, 0.6), base * CF(0, y, 0), Color3.fromRGB(240, 236, 224)) end
			for k = -1, 1 do prop(g.id, "fence", V3(1, 5, 1), base * CF(k * (w / 2 - 0.5), 2.3, 0), Color3.fromRGB(225, 215, 195)) end
		elseif g.kind == "log" then
			for k = 0, 1 do prop(g.id, "log", V3(w, 2.4, 2.4), base * CF(0, 1, -k * 6), Color3.fromRGB(140, 96, 62), Enum.PartType.Cylinder) end
		else
			for k = 0, 8 do
				local d = 2.6 + (k % 3) * 0.5
				prop(g.id, "bramble", V3(d, d, d), base * CF(-w / 2 + 1.4 + k * (w - 2.8) / 8, 0.8, (k % 2) * -3) * CFrame.Angles(k, k * 2, k * 0.7), k % 2 == 0 and Color3.fromRGB(92, 60, 130) or Color3.fromRGB(70, 120, 70))
			end
		end
		for k = 1, 4 do -- painted chevrons leading in, so the lane reads from far away
			local a, af = path:at(math.max(0, g.s - 14 - k * 22))
			prop(g.id, "paint", V3(g.half * 1.1, 0.1, 5), CFrame.lookAt(a, a + V3(0, af.Y, af.Z)) * CF(g.off, 0.06, 0), PAINT[g.kind])
		end
	end
	model:SetAttribute("Seed", path.seed)
	model:SetAttribute("OriginX", path.ox)
	model:SetAttribute("Pieces", #ground:GetChildren() + #obs:GetChildren() + #rails:GetChildren() + #gates:GetChildren()) -- a client waits for all of them
	model:SetAttribute("Ready", true)
	model.Parent = parent
	return model
end
return Hill
