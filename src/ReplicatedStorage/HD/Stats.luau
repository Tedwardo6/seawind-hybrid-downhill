--!nonstrict
-- Turns a design into ride numbers by measuring the built creature. Nothing is typed in per animal.
local RS = game:GetService("ReplicatedStorage")
local Assembly = require(RS.BAA.Assembly)
local Config = require(script.Parent.Config)
local Stats = {}
Stats.Slots = {"head", "body", "legs", "tail", "headAcc", "backAcc"}
Stats.Override = {} -- optional: [animalId] = {slot = {massMul = 1}}
local V3 = Vector3.new

-- What an extra does, from the Kind tag Mason's kit already carries. An unknown kind is decoration, never an error.
local function backClass(kind)
	kind = kind or ""
	if kind:find("wing") then return "wings" end
	if kind == "shell" or kind == "armor" or kind == "wool" or kind:find("hump") then return "shell" end
	if kind:find("spine") or kind:find("plate") or kind == "scutes" or kind == "sail" or kind == "fin" then return "spikes" end
	return kind ~= "" and "other" or nil
end
local function hornClass(kind)
	kind = kind or ""
	return kind:find("horn") ~= nil or kind:find("tusk") ~= nil or kind == "antlers" or kind == "frill" or kind == "pincers"
end
Stats.backClass, Stats.hornClass = backClass, hornClass

function Stats.box(model, frame, all) -- size and centre of the visible parts, in frame
	local lo, hi = V3(1, 1, 1) * math.huge, V3(1, 1, 1) * -math.huge
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and (all or p.Transparency < 0.99) then
			local cf, s = frame:ToObjectSpace(p.CFrame), p.Size
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local h = V3(math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z, math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z, math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2
			lo, hi = lo:Min(cf.Position - h), hi:Max(cf.Position + h)
		end
	end
	if lo.X == math.huge then return nil end
	return hi - lo, (lo + hi) / 2
end
local function mass(size, mul)
	local C = Config.Stats
	local v = size.X * size.Y * size.Z
	return math.clamp(C.massScale * (v / C.massRef) ^ C.massPow, C.slotMassMin, C.slotMassMax) * (mul or 1)
end
local cache, cacheN = {}, 0
function Stats.key(d)
	local t = {}
	for i, s in ipairs(Stats.Slots) do t[i] = d[s] or "-" end
	return table.concat(t, "|")
end
function Stats.fromDesign(design)
	local key = Stats.key(design)
	if cache[key] then return cache[key] end
	local C = Config.Stats
	local m, rig = Assembly.build(design, {seed = 1})
	local S = {key = key, parts = {}, legs = {}, plan = rig.plan}
	local frame = CFrame.identity
	local legBoxes = {}
	for _, c in ipairs(m:GetChildren()) do
		if c:IsA("Model") then
			local size, at = Stats.box(c, frame, c.Name == "BackAccSpread")
			local n = c.Name
			if size then
				if n == "Body" then S.body = {size = size, at = at}
				elseif n:sub(1, 5) == "Limb_" then table.insert(legBoxes, {size = size, at = at, name = n})
				elseif n == "Head" then S.head = {size = size, at = at}
				elseif n == "HeadAcc" then S.headAcc = {size = size, at = at, kind = c:GetAttribute("Kind")}
				elseif n == "Tail" then S.tail = {size = size, at = at}
				elseif n == "BackAcc" then S.backAcc = {size = size, at = at, kind = c:GetAttribute("Kind")}
				elseif n == "BackAccSpread" then S.spread = {size = size, at = at, kind = c:GetAttribute("Kind")} end
			end
		end
	end
	Assembly.rigs[m] = nil; m:Destroy()
	assert(S.body, "design has no body: " .. key)
	local b = S.body.size
	local function ov(slot) local o = Stats.Override[design[slot] or ""]; return o and o[slot] and o[slot].massMul end
	S.body.mass = mass(b * 0.9, ov("body"))
	S.round = math.min(b.X, b.Y, b.Z) / math.max(b.X, b.Y, b.Z)
	S.ball = S.round >= C.ballRoundness and rig.plan ~= "Serpentine"
	for _, k in ipairs({"head", "tail"}) do if S[k] then S[k].mass = mass(S[k].size * 0.8, ov(k)) end end
	if S.headAcc then S.headAcc.mass = mass(S.headAcc.size * 0.6, ov("headAcc")) * 0.6; S.horn = hornClass(S.headAcc.kind) end
	if S.backAcc then S.backAcc.mass = mass(S.backAcc.size * 0.6, ov("backAcc")) * 0.6; S.back = backClass(S.backAcc.kind) end
	-- legs: keep the widest-apart four
	table.sort(legBoxes, function(p, q) return p.at.X ^ 2 + p.at.Z ^ 2 > q.at.X ^ 2 + q.at.Z ^ 2 end)
	local low = math.huge
	for i, l in ipairs(legBoxes) do low = math.min(low, l.at.Y - l.size.Y / 2); if i <= C.maxLegs then table.insert(S.legs, l) end end
	local belly = S.body.at.Y - b.Y / 2
	S.legLen = #S.legs > 0 and math.max(0, belly - low) or 0
	local legMass = 0
	local hx = b.X * 0.35
	for _, l in ipairs(S.legs) do l.mass = mass(l.size * 0.7, ov("legs")) * 0.5; legMass += l.mass; hx = math.max(hx, math.abs(l.at.X)) end
	-- totals
	local M, com = S.body.mass, S.body.at * S.body.mass
	local function add(x) if x and x.mass then M += x.mass; com += x.at * x.mass end end
	add(S.head); add(S.tail); add(S.headAcc); add(S.backAcc)
	for _, l in ipairs(S.legs) do add(l) end
	S.mass, S.com = M, com / M
	local ground = math.min(low, belly)
	S.ground = ground
	S.stand = S.body.at.Y - ground
	S.tip = (S.com.Y - ground) / math.max(0.4, hx)
	S.nose = S.head and S.head.mass / S.body.mass or 0
	S.tailLen = S.tail and S.tail.size.Z or 0
	local w = S.back == "wings" and (S.spread or S.backAcc)
	S.wing = w and math.min(w.size.X * w.size.Z, 60) or 0
	S.radius = math.max(b.X, b.Y, b.Z) / 2
	-- wind: how much front the animal shows for its weight
	local front = b.X * b.Y * 0.8 + (S.head and S.head.size.X * S.head.size.Y * 0.3 or 0) + S.legLen * 0.8
	S.windage = math.clamp((front / S.mass ^ 0.67 / C.frontRef) ^ 0.8, 0.7, 1.4)
	if cacheN >= 400 then cache = {}; cacheN = 0 end
	cache[key] = S; cacheN += 1
	return S
end
-- Plain words for the editor
function Stats.labels(S)
	return { -- (S.wing: open wing area)
		Weight = S.mass < 12 and "Light" or S.mass < 24 and "Medium" or "Heavy",
		Balance = S.tip < 2.6 and "Steady" or S.tip < 4.4 and "Wobbly" or "Tippy",
		Glide = S.wing <= 0 and "None" or S.wing < 40 and "Some" or "Lots",
	}
end
local cached
function Stats.pool() -- slot -> list of animal ids that have it
	if cached then return cached end
	local F = RS.FossilParts
	local P = {head = "Head", body = "Body", legs = "Legs", tail = "Tail", headAcc = "HeadAcc", backAcc = "BackAcc"}
	local out = {}
	for slot, piece in pairs(P) do
		out[slot] = {}
		for _, a in ipairs(F:GetChildren()) do if a:FindFirstChild(piece) then table.insert(out[slot], a.Name) end end
		table.sort(out[slot])
	end
	cached = out
	return out
end
function Stats.random(rng, extra)
	local P, d = Stats.pool(), {}
	for _, s in ipairs(Stats.Slots) do
		if (s ~= "headAcc" and s ~= "backAcc") or rng:NextNumber() < (extra or 0.5) then d[s] = P[s][rng:NextInteger(1, #P[s])] end
	end
	return d
end
return Stats
