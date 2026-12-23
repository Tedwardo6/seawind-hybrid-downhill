--!nonstrict
-- The invisible physics animal: one assembly of at most 9 plain parts. The visible creature only follows it.
local Config = require(script.Parent.Config)
local Rig = {}
local V3, CF = Vector3.new, CFrame.new

local function mk(model, name, slot, size, at, mass, o)
	local p = Instance.new("Part")
	p.Name = name
	if o.ball then local d = o.ball; p.Shape = Enum.PartType.Ball; size = V3(d, d, d) end
	p.Size = size:Max(V3(0.4, 0.4, 0.4))
	p.CFrame = CF(at)
	p.Transparency = 1; p.CastShadow = false
	p.CanCollide = o.collide ~= false; p.CanTouch = false; p.CanQuery = false
	p.CollisionGroup = "HDHybrid"
	local fr = math.clamp(o.friction or 0.3, 0.1, 0.6)
	local dens = math.clamp(p:GetMass() > 0 and mass / (p:GetMass() / p.CurrentPhysicalProperties.Density) or 1, 0.0002, 90)
	p.CustomPhysicalProperties = PhysicalProperties.new(dens, fr, Config.Ride.elasticity, 100, 100)
	p:SetAttribute("Slot", slot)
	p:SetAttribute("Solid", p.CanCollide)
	p.Parent = model
	return p
end
-- S: stats. Returns the model; PrimaryPart is the body collider. offset = creature origin (at its feet) relative to the root.
function Rig.build(S, name)
	local R = Config.Ride
	local model = Instance.new("Model"); model.Name = name or "HDRig"
	local b = S.body.size * 0.9
	local root = mk(model, "Root", "body", b, S.body.at, S.body.mass, {ball = S.ball and (b.X + b.Y + b.Z) / 3 * 1.05 or nil, friction = S.ball and R.frictionBall or R.frictionBody})
	root.RootPriority = 100
	model.PrimaryPart = root
	local list = {root}
	for i, l in ipairs(S.legs) do
		local sz = V3(math.clamp(l.size.X * 0.6, 0.45, 1.6), l.size.Y, math.clamp(l.size.Z * 0.6, 0.45, 1.6))
		table.insert(list, mk(model, "Leg" .. i, "legs", sz, l.at, l.mass, {friction = R.frictionLeg}))
	end
	if S.head then
		local h = S.head.size
		table.insert(list, mk(model, "Head", "head", h, S.head.at, S.head.mass, {ball = math.min(h.X, h.Y, h.Z) * 0.95, friction = R.frictionBody}))
	end
	if S.tail then table.insert(list, mk(model, "Tail", "tail", V3(0.5, 0.5, 0.5), S.tail.at, S.tail.mass, {collide = false})) end
	if S.headAcc then table.insert(list, mk(model, "HeadAcc", "headAcc", V3(0.5, 0.5, 0.5), S.headAcc.at, S.headAcc.mass, {collide = false})) end
	if S.backAcc then
		local solid = S.back == "shell"
		table.insert(list, mk(model, "BackAcc", "backAcc", solid and S.backAcc.size * 0.8 or V3(0.5, 0.5, 0.5), S.backAcc.at, S.backAcc.mass, {collide = solid, friction = 0.2}))
	end
	for i = 2, #list do
		local w = Instance.new("WeldConstraint"); w.Part0 = root; w.Part1 = list[i]; w.Parent = list[i]
	end
	model:SetAttribute("Key", S.key)
	return model
end
function Rig.startCFrame(path, S, off, s) -- standing on the start pad, facing downhill
	s = s or 6
	local p, f = path:at(s)
	return CFrame.lookAt(p, p + V3(0, f.Y, f.Z)) * CF(off or 0, S.stand + 0.4, 0)
end
return Rig
