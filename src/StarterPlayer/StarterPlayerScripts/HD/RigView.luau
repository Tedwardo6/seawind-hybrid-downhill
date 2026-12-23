--!nonstrict
-- The animal you see: Mason's parts, posed by Assembly and carried by the invisible rig. Local to each device.
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Http = game:GetService("HttpService")
local HD = RS:WaitForChild("HD")
local Assembly = require(RS.BAA.Assembly)
local Stats = require(HD.Stats)
local View = {}
View.__index = View
local folder = Instance.new("Folder"); folder.Name = "HDViews"; folder.Parent = workspace
local copies = {} -- thrown parts now alive, oldest first
View.copies = copies

local function slotOf(name)
	if name:sub(1, 5) == "Limb_" then return "legs" end
	if name == "BackAcc" or name == "BackAccSpread" then return "backAcc" end
	if name == "HeadAcc" or name:sub(1, 5) == "Extra" then return "headAcc" end
	return ({Head = "head", Tail = "tail", Body = "body"})[name]
end
function View.new(rig, own)
	local design = Http:JSONDecode(rig:GetAttribute("Design"))
	local self = setmetatable({rig = rig, root = rig.PrimaryPart, own = own, S = Stats.fromDesign(design), gone = {}, t = math.random() * 10, walk = 0, act = 0}, View)
	local m, r = Assembly.build(design, {cframe = self.root.CFrame, seed = 1})
	r.hasWings = false -- (Assembly makes winged animals hover on their own; here the physics decides)
	self.model, self.pose = m, r
	self.slots = {}
	for _, c in ipairs(m:GetChildren()) do
		local s = c:IsA("Model") and slotOf(c.Name)
		if s then self.slots[s] = self.slots[s] or {}; table.insert(self.slots[s], c) end
	end
	for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.CastShadow = p.Transparency < 0.5 end end
	m.Parent = folder
	self.offset = CFrame.new(-self.S.body.at)
	self:showWings(false)
	return self
end
function View:showWings(open)
	local ws = self.pose.wingSwap
	if ws then ws.period = 1; ws.dur = open and 2 or -1 end
end
function View:step(dt, speed, air, legsGo)
	if not self.root.Parent then return end
	self.t += dt * (0.6 + math.clamp(speed / 40, 0, 2.2))
	self.act = math.max(0, self.act - dt)
	self:showWings((air or self.act > 0) and not self.gone.backAcc)
	Assembly.update(self.pose, self.root.CFrame * self.offset, self.t, legsGo and 1 or 0)
end
function View:hide(slot, on)
	for _, m in ipairs(self.slots[slot] or {}) do
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") or p:IsA("Decal") then p.LocalTransparencyModifier = on and 1 or 0 end end
	end
end
-- throw a local copy of a part and hide the real one
function View:pop(slot, max, vel)
	if self.gone[slot] then return 0 end
	self.gone[slot] = true
	if slot == "head" and not self.gone.headAcc then self:pop("headAcc", max, vel) end
	local n = 0
	for _, src in ipairs(self.slots[slot] or {}) do
		local visible = {}
		for _, p in ipairs(src:GetDescendants()) do if p:IsA("BasePart") and p.Transparency < 0.95 then table.insert(visible, p) end end
		if #visible > 0 and not (src.Name == "BackAccSpread" and #self.slots[slot] > 1) then
			while #copies >= max do local old = table.remove(copies, 1); old:Destroy() end
			local g = Instance.new("Model"); g.Name = "Bit"
			local first
			for _, p in ipairs(visible) do
				local c = p:Clone()
				for _, x in ipairs(c:GetChildren()) do if not (x:IsA("Decal") or x:IsA("SurfaceAppearance") or x:IsA("SpecialMesh")) then x:Destroy() end end
				c.Anchored = false; c.Massless = false; c.CanCollide = first == nil; c.CanTouch = false; c.CanQuery = false; c.CollisionGroup = "HDHybrid"
				c.Parent = g
				if first then local w = Instance.new("WeldConstraint"); w.Part0 = first; w.Part1 = c; w.Parent = c else first = c end
			end
			g.Parent = folder
			first.AssemblyLinearVelocity = vel * 0.55 + Vector3.new(math.random(-26, 26), math.random(30, 55), math.random(-14, 14))
			first.AssemblyAngularVelocity = Vector3.new(math.random(-14, 14), math.random(-14, 14), math.random(-14, 14))
			table.insert(copies, g); n += 1
			task.delay(3, function() local i = table.find(copies, g); if i then table.remove(copies, i) end; g:Destroy() end)
		end
	end
	self:hide(slot, true)
	return n
end
function View:heal(slot, keepAcc)
	self.gone[slot] = nil; self:hide(slot, false)
	if slot == "head" and not keepAcc and self.gone.headAcc then self.gone.headAcc = nil; self:hide("headAcc", false) end
end
function View:restore()
	for s in pairs(self.gone) do self:hide(s, false) end
	table.clear(self.gone)
end
function View:destroy()
	Assembly.rigs[self.model] = nil
	self.model:Destroy()
end
return View
