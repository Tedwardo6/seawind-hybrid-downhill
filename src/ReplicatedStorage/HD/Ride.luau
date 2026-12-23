--!nonstrict
-- The one ride function. The player's client and the benchmark both call Ride.step once per physics step.
-- Forces are accelerations in the hill's frame ("right" is across the hill), applied as impulses at the centre of mass.
local Config = require(script.Parent.Config)
local Rig = require(script.Parent.Rig)
local Ride = {}
local V3 = Vector3.new
local UP = V3(0, 1, 0)

local overlap = OverlapParams.new()
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
overlap.FilterType = Enum.RaycastFilterType.Include
function Ride.setHill(...) -- one or more hills
	local a, b = {}, {}
	for _, hill in ipairs({...}) do table.insert(a, hill.Ground); table.insert(a, hill.Obstacles); table.insert(b, hill.Obstacles) end
	ray.FilterDescendantsInstances = a
	overlap.FilterDescendantsInstances = b
end

-- opts: control "A"/"B", off (sideways start), launch / tough / stamina multipliers
function Ride.new(model, path, S, opts)
	opts = opts or {}
	local st = {model = model, root = model.PrimaryPart, path = path, S = S, opts = opts, parts = {}, popped = {}, phase = "hold"}
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") then
			local slot = p:GetAttribute("Slot")
			st.parts[slot] = st.parts[slot] or {}
			table.insert(st.parts[slot], p)
		end
	end
	st.mass = S.mass
	st.start = Rig.startCFrame(path, S, opts.off)
	local r = math.clamp(S.radius, 1, 4)
	st.inertia = st.mass * r * r * 0.45
	Ride.reset(st)
	return st
end
local function setGroup(st, g)
	if st.group == g then return end
	st.group = g
	for _, l in pairs(st.parts) do for _, p in ipairs(l) do p.CollisionGroup = g end end
end
function Ride.reset(st)
	for slot, l in pairs(st.parts) do for _, p in ipairs(l) do p.CanCollide = p:GetAttribute("Solid") == true end end
	table.clear(st.popped)
	st.phase, st.t, st.best, st.dist, st.off = "hold", 0, 0, 0, 0
	st.pv, st.pa, st.pdt = Vector3.zero, Vector3.zero, 1 / 60
	st.hp = Config.Ride.hits + (st.opts.hits or 0) + (st.S.back == "shell" and Config.Ride.shellHits or 0)
	st.air, st.airTotal, st.spin, st.upTime, st.slow, st.popCd, st.hopCd, st.actCd = 0, 0, 0, 0, 0, 0, 0, 0
	st.stamina = Config.Ride.stamina * (st.opts.stamina or 1)
	st.ram, st.tuck, st.maxV, st.cause, st.pops, st.lastHeld, st.fence = 0, 0, 0, nil, 0, false, 1 -- (fence: next gate)
	st.bumps, st.ghost, st.lost, st.cleanFrom, st.maxHp, st.fits = 0, false, {}, 0, st.hp, 0
	st.grounded = true; st.flip, st.wrigCd = 0, 0; st.markS, st.markT = 0, 0; st.hits = {}
	setGroup(st, "HDHybrid")
	Ride.hold(st)
end
function Ride.hold(st)
	st.root.CFrame = st.start
	st.root.AssemblyLinearVelocity = Vector3.zero
	st.root.AssemblyAngularVelocity = Vector3.zero
end
function Ride.launch(st, power)
	local _, f = st.path:at(6)
	local v = f * Config.Ride.launchSpeed * (st.opts.launch or 1) * (power or 1)
	st.phase = "ride"; st.t = 0
	st.root.AssemblyLinearVelocity = v
	st.pv, st.pa = v, Vector3.zero
end
-- which action the button does for this animal right now
function Ride.action(st)
	local S, P = st.S, st.popped
	if S.wing > 0 and not P.backAcc then return "flap" end
	if S.horn and not P.headAcc then return "ram" end
	if S.legLen > 0.9 and not P.legs then return "hop" end
	return "tuck"
end
-- the three lanes: who gets through without doing anything, and which action clears what
function Ride.passes(st, kind)
	local S, P = st.S, st.popped
	if kind == "fence" then return S.horn == true and not P.headAcc end
	if kind == "log" then return S.legLen >= Config.Ride.legStep and not P.legs and st.root.CFrame.UpVector.Y > 0.3 end
	return S.ball or (S.back == "shell" and not P.backAcc)
end
local CLEARS = {flap = {fence = true, log = true, bramble = true}, hop = {log = true, bramble = true}, ram = {fence = true, log = true, rock = true}, tuck = {bramble = true}}
Ride.CLEARS = CLEARS
local GATE_H = {fence = 8, log = 2, bramble = 2.4}
local POP_ORDER = {
	obstacle = {"headAcc", "head", "legs", "backAcc", "tail"},
	landing = {"legs", "tail", "backAcc", "headAcc", "head"},
	tumble = {"tail", "backAcc", "headAcc", "legs", "head"},
}
function Ride.pop(st, why)
	for _, slot in ipairs(POP_ORDER[why] or POP_ORDER.tumble) do
		if st.parts[slot] and not st.popped[slot] then
			st.popped[slot] = true; st.pops += 1; table.insert(st.lost, slot)
			for _, p in ipairs(st.parts[slot]) do p.CanCollide = false end
			return slot
		end
	end
	return nil
end
local LINES = {
	bramble = "Ouch! Brambles!",
	rock = "Rock 1, you 0!", ramp = "Stuck on a ramp!", tree = "Hugged a tree!", log = "Tripped on a log!", fence = "Fence won!", bump = "Took off, landed badly!",
	landing = "Hard landing!", legs = "Legs too long!", head = "Head too heavy!", tumble = "Too tippy!",
	gap = "Mind the gap!", edge = "Fell off the hill!", stopped = "Ran out of steam!", time = "Time's up!", finish = "You made it!",
}
Ride.LINES = LINES
local BLAME = {bramble = "backAcc", legs = "legs", landing = "legs", log = "legs", gap = "backAcc", head = "head", tumble = "body", stopped = "body", rock = "headAcc", ramp = "legs", tree = "tail", fence = "headAcc", bump = "legs", edge = "tail"}
Ride.BLAME = BLAME
local function finish(st, cause, ev)
	st.phase = "done"; st.cause = cause
	table.insert(ev, {type = "end", cause = cause, dist = st.best, time = st.t})
end
-- one hit: lose a part, and after the last one the ride is over. Returns true when it ended.
local function hurt(st, cause, why, ev, hard)
	st.cleanFrom = st.best
	if st.best < (st.opts.shield or 0) then st.popCd = Config.Ride.popCooldown; table.insert(ev, {type = "shield"}) return false end -- the protected start
	st.hp -= 1
	st.popCd = Config.Ride.popCooldown
	local slot = Ride.pop(st, why)
	if slot then table.insert(ev, {type = "pop", slot = slot, cause = cause}) end
	if st.hp <= 0 or hard then finish(st, cause, ev) return true end
	return false
end
local function hitWhat(st, pos)
	for _, p in ipairs(workspace:GetPartBoundsInRadius(pos, st.S.radius + 3.5, overlap)) do return p.Name end
	return nil
end

-- input: {steer = -1..1, action = held}. Returns a list of events.
function Ride.step(st, input, dt)
	local ev = {}
	if st.phase == "hold" then Ride.hold(st) return ev end
	if st.phase ~= "ride" then return ev end
	local R, S, root = Config.Ride, st.S, st.root
	local pos, vel, w = root.Position, root.AssemblyLinearVelocity, root.AssemblyAngularVelocity
	local M = root.AssemblyMass
	local g = workspace.Gravity
	st.t += dt
	local s, off, fwd, ground = st.path:project(pos)
	st.dist, st.off = s, off
	local speed = vel.Magnitude
	if speed ~= speed or speed > 400 then st.exploded = true; finish(st, "tumble", ev) return ev end
	if s > st.best then st.best = s end
	if st.best > st.markS + 12 then st.markS, st.markT = st.best, st.t end
	st.maxV = math.max(st.maxV, speed)
	st.spin += w.Magnitude * dt
	local upY = root.CFrame.UpVector.Y
	if upY > 0.6 then st.upTime += dt end
	st.popCd -= dt; st.hopCd -= dt; st.actCd -= dt; st.ram -= dt; st.tuck -= dt
	local P = st.popped

	-- on the ground?
	local hit = workspace:Raycast(pos, V3(0, -(S.stand + 1.6), 0), ray)
	local wasAir = st.air
	st.grounded = hit ~= nil
	if hit then st.air = 0; st.stamina = math.min(R.stamina * (st.opts.stamina or 1), st.stamina + R.staminaRefill * dt)
	else st.air += dt; st.airTotal += dt end

	-- crash: velocity change that gravity and our own forces don't explain
	local lift = Vector3.zero -- one-off velocity changes
	local jolt = (vel - (st.pv + (st.pa - V3(0, g, 0)) * st.pdt)).Magnitude
	local onFeet = upY > 0.6 and wasAir > 0.05
	local soft = 1
	if not P.legs then soft += R.legSoak * math.min(S.legLen, 2) end -- legs and open wings soften a landing
	if S.wing > 0 and not P.backAcc then soft *= R.wingSoak end
	local limit = (onFeet and R.landAt * soft or R.popAt) * (st.tuck > 0 and 1.3 or 1) * (st.opts.tough or 1)
	if jolt > R.popAt * (st.opts.tough or 1) and st.popCd <= 0 then
		local what = hitWhat(st, pos)
		if what == "ramp" then what = nil end
		if what == "rock" and st.ram > 0 then st.popCd = 0.3; table.insert(ev, {type = "gate", kind = "rock", by = "action"}) end
		if st.popCd <= 0 and (what == "rock" or what == "tree" or jolt > limit) then
			local cause = what
			if not cause then
				local i = select(5, st.path:project(pos))
				if st.path.gap[i] or st.path.gap[i - 1] then cause = "gap"
				elseif onFeet or wasAir > 0.3 then cause = "landing"
				elseif S.legLen > 1.8 and S.tip > 3 and not P.legs then cause = "legs"
				elseif S.nose > 0.8 and not P.head then cause = "head"
				else cause = "tumble" end
			end
			table.insert(st.hits, ("%d:%s:%d:%d"):format(s, cause, jolt, upY * 100))
			table.insert(ev, {type = "hit", jolt = jolt, cause = cause})
			local free = false
			if jolt <= R.endAt then
				if cause == "landing" and onFeet and jolt < R.landHard then free = true
				elseif (cause == "rock" or cause == "bump") and st.bumps < R.freeBumps then free = true; st.bumps += 1 end
			end
			if free then -- costs speed, not a hit
				st.hits[#st.hits] = nil
				st.popCd = R.popCooldown; lift -= vel * R.landCost
				table.insert(ev, {type = "bump", cause = cause})
			elseif hurt(st, cause, what and "obstacle" or cause == "landing" and "landing" or "tumble", ev, jolt > R.endAt) then return ev end
		end
	end

	if st.ghost and (pos.Y > ground + S.stand + 1 or (vel.Y < 0 and st.t - st.net > 0.1)) then -- above the ground again: solid once more
		st.ghost = false
		for slot, l in pairs(st.parts) do for _, p in ipairs(l) do p.CanCollide = not P[slot] and p:GetAttribute("Solid") == true end end
	end
	-- repair: enough clean studs bring back the last lost part and one hit
	local rep = st.opts.repair or 0
	local byGate = st.fits >= R.gateHeal
	if st.hp < st.maxHp and not st.ghost and (byGate or rep > 0 and st.best - st.cleanFrom >= rep) then
		if byGate then st.fits = 0 else st.cleanFrom = st.best end
		st.hp += 1
		local slot = table.remove(st.lost)
		if slot then P[slot] = nil; for _, p in ipairs(st.parts[slot]) do p.CanCollide = p:GetAttribute("Solid") == true end end
		table.insert(ev, {type = "repair", slot = slot})
	end
	-- the other ways a run ends
	if pos.Y < ground - 22 then
		local _, _, _, _, i = st.path:project(pos)
		local gap = st.path.gap[i] or st.path.gap[i - 1] or st.path.gap[i + 1]
		if gap and math.abs(off) < st.path.H.edge and st.hp > 1 then
			if not st.ghost then -- the net: one hit, and back up through the gap
				table.insert(st.hits, ("%d:gap:0:%d"):format(s, upY * 100))
				if hurt(st, "gap", "tumble", ev) then return ev end
				st.popCd = R.netGrace; st.ghost = true; st.net = st.t
				for _, l in pairs(st.parts) do for _, p in ipairs(l) do p.CanCollide = false end end
				local v = fwd * R.netForward; v = V3(v.X, R.netUp, v.Z)
				root.AssemblyLinearVelocity = v; root.AssemblyAngularVelocity *= 0.3
				st.pv, st.pa, st.pdt = v, Vector3.zero, dt
				table.insert(ev, {type = "net"})
				return ev
			elseif vel.Y > 0 then st.pv, st.pa, st.pdt = vel, Vector3.zero, dt return ev end
		end
		finish(st, (math.abs(off) < st.path.H.edge and gap) and "gap" or "edge", ev) return ev
	end
	if math.abs(off) > st.path.H.edge then finish(st, "edge", ev) return ev end
	if s >= st.path.length - 1 then finish(st, "finish", ev) return ev end
	st.slow = speed < R.stopSpeed and st.slow + dt or 0
	if st.slow > R.stopTime or st.t - st.markT > R.noProgress then finish(st, hitWhat(st, pos) or "stopped", ev) return ev end
	if st.t > R.maxTime then finish(st, "time", ev) return ev end

	-- action button
	local held = input.action == true
	if held and not st.lastHeld and st.opts.control ~= "A" and st.actCd <= 0 and st.stamina >= 1 then
		local a = Ride.action(st)
		local did = true
		if a == "flap" then lift = V3(0, R.flapUp, 0) + fwd * R.flapForward
		elseif a == "hop" then if st.grounded then lift = V3(0, R.hopUp, 0) else did = false end
		elseif a == "ram" then st.ram = R.ramTime
		else st.tuck = R.tuckTime end
		if did then st.stamina -= 1; st.actCd = R.actionCooldown; table.insert(ev, {type = "action", kind = a}) end
	end
	st.lastHeld = held
	-- springy legs bounce out of a landing
	if hit and wasAir > 0.25 and S.legLen > 0.6 and not P.legs and st.hopCd <= 0 and -st.pv.Y > R.hopLanding and upY > 0.4 then
		lift += V3(0, R.hopImpulse * math.clamp(S.legLen / 2, 0.4, 1.3), 0); st.hopCd = R.hopCooldown
	end

	-- on its back or side: wriggle, a small kick that rolls it toward its feet
	st.wrigCd -= dt
	st.flip = (upY < 0.35 and not (S.ball and (S.legLen < 1 or P.legs))) and st.flip + dt or 0
	local kick = Vector3.zero
	if st.flip > R.wriggleAfter and hit and st.wrigCd <= 0 then
		st.wrigCd = R.wriggleEvery
		lift += V3(0, R.wriggleUp, 0)
		local axis = root.CFrame.UpVector:Cross(UP)
		axis = axis.Magnitude > 0.2 and axis.Unit or root.CFrame.LookVector
		kick = axis * R.wriggleTurn
		table.insert(ev, {type = "wriggle"})
	end

	-- the three-lane rows
	local gates = st.path.gates
	while gates[st.fence] and gates[st.fence].s < s - 1 do
		local o = gates[st.fence]
		st.fence += 1
		if math.abs(off - o.off) <= o.half or (o.off > o.half and off > o.off) or (o.off < -o.half and off < o.off) then -- (the outer lanes reach the edge)
			local over = pos.Y - ground - S.stand > GATE_H[o.kind]
			local free = Ride.passes(st, o.kind)
			local by = over and "over" or free and "part" or (st.ram > 0 and CLEARS.ram[o.kind] or st.tuck > 0 and CLEARS.tuck[o.kind]) and "action" or nil
			table.insert(ev, {type = "gate", id = o.id, kind = o.kind, by = by})
			if by == "part" then st.fits += 1 end
			if not by then
				lift -= vel * R.missCost
				table.insert(st.hits, ("%d:%s:0:%d"):format(s, o.kind, upY * 100))
				if hurt(st, o.kind, "obstacle", ev) then return ev end
			end
		end
	end

	-- steady forces
	local acc = Vector3.zero
	local vf = vel:Dot(fwd)
	local flat = V3(fwd.X, 0, fwd.Z).Unit
	local right = V3(-flat.Z, 0, flat.X)
	local heavy = (R.massRef / M)
	acc -= vel * speed * R.drag * S.windage * (st.tuck > 0 and R.tuckDrag or 1)
	local grip = (S.back == "spikes" and not P.backAcc) and R.spikeGrip or 1
	local steerA = R.steer * math.clamp(heavy ^ 0.25, 0.7, 1.25) * grip * (speed > R.steerFade and R.steerFade / speed or 1) * (st.grounded and 1 or R.airSteer)
	acc += right * math.clamp(input.steer or 0, -1, 1) * steerA
	if st.grounded then acc -= right * vel:Dot(right) * R.sideDrag * grip end
	if st.ram > 0 then acc += fwd * R.ramAccel end
	if st.grounded and vf < R.boostTo and st.path.boost[select(5, st.path:project(pos))] then acc += fwd * R.boostAccel end -- orange boost strip before a gap
	if S.wing > 0 and not P.backAcc and upY > 0.2 and vf > 0 then
		local L = math.min(R.lift * S.wing / 40 * vf * vf * (heavy ^ 0.5) * upY, R.liftCap * g)
		if st.grounded then L *= 0.5 end
		acc += V3(0, L, 0) - vel.Unit * L * R.liftDrag
	end
	local imp = acc * dt + lift
	root:ApplyImpulse(imp * M)

	-- turning: weak self-righting, nose follows travel, tails calm the spin
	local rolling = S.ball and (S.legLen < 1 or P.legs)
	local I = st.inertia
	local tail = P.tail and 0 or math.clamp(S.tailLen / 4, 0, 1)
	local cf = root.CFrame
	local tq = Vector3.zero
	if not rolling then
		local nUp = (UP + flat * 0.32).Unit -- the hill's own up
		local k = R.upright * (0.45 + 0.8 * tail) * math.clamp(3.5 / S.tip, 0.5, 1.4) * (st.grounded and 1 or 0.6)
		tq += cf.UpVector:Cross(nUp) * k
		if not P.head and not st.grounded and S.nose > R.noseFrom then tq -= right * math.min(S.nose - R.noseFrom, 1) * R.noseDive end -- a big head pulls the front down
		if speed > 10 then tq += UP * cf.LookVector:Cross(vel.Unit).Y * R.yawAlign end
		tq -= w * (R.uprightDamp + R.tailDamp * tail)
	else
		tq -= (w - right * w:Dot(right)) * 2 -- a ball may roll forward freely but not spin like a top
	end
	if st.tuck > 0 then tq -= w * 1.5 end
	root:ApplyAngularImpulse((tq * dt + kick) * I)
	st.pv, st.pa, st.pdt = vel, imp / dt, dt
	return ev
end
-- a plain driver for tests: aims for the centre line, ignores obstacles
function Ride.bot(st)
	local fwd = select(3, st.path:project(st.root.Position))
	local flat = V3(fwd.X, 0, fwd.Z).Unit
	local right = V3(-flat.Z, 0, flat.X)
	return math.clamp(-st.off * 0.07 - st.root.AssemblyLinearVelocity:Dot(right) * 0.06, -1, 1)
end
-- a driver closer to a person: sees about a second ahead and steers round what would hurt
-- the lane this animal is best suited to at the next row, if it is close enough to see
local function nextChoice(st, look)
	for _, c in ipairs(st.path.choices) do
		local d = c.s - st.dist
		if d > look then return nil end
		if d > 0 then return c, d end
	end
	return nil
end
local function laneFor(st, c)
	local best, bestD
	local act = st.opts.control ~= "A" and CLEARS[Ride.action(st)] or {}
	for _, l in ipairs(c.lanes) do
		local kind, off = l.kind, l.off
		local d = math.abs(off - st.off) + (Ride.passes(st, kind) and 0 or act[kind] and 60 or 200)
		if not bestD or d < bestD then best, bestD = off, d end
	end
	return best
end
-- should the action button go down now? Used by test drivers only.
function Ride.press(st)
	if st.opts.control == "A" or st.stamina < 1 or st.actCd > 0 then return false end
	local a = Ride.action(st)
	local v = st.root.AssemblyLinearVelocity
	local ahead = math.max(v.Magnitude, 30)
	local g = st.path.gates[st.fence]
	while g and g.s < st.dist do g = nil end
	for i = st.fence, math.min(st.fence + 2, #st.path.gates) do
		local o = st.path.gates[i]
		local d = o.s - st.dist
		if d > 0 and d < ahead * 0.24 and math.abs(o.off - st.off) <= o.half and not Ride.passes(st, o.kind) and CLEARS[a][o.kind] then return true end
	end
	local i = select(5, st.path:project(st.root.Position))
	if a == "flap" and st.path.gap[i] and v.Y < -10 then return true end
	if a == "hop" or a == "flap" then
		for _, o in ipairs(st.path.obstacles) do
			local d = o.s - st.dist
			if d > ahead * 0.3 then break end
			if d > ahead * 0.1 and o.kind == "rock" and math.abs(o.off - st.off) < o.half + 3 then return true end
		end
	end
	return false
end
function Ride.player(st)
	local tgt = 0
	local choice = nextChoice(st, math.clamp(st.root.AssemblyLinearVelocity.Magnitude * 1.6, 60, 170))
	local look = math.clamp(st.root.AssemblyLinearVelocity.Magnitude * 1.1, 40, 130)
	if choice then tgt = laneFor(st, choice) end
	for _, o in ipairs(choice and {} or st.path.obstacles) do
		local d = o.s - st.dist
		if d > look then break end
		if d > 4 and o.kind ~= "ramp" and o.kind ~= "bump" and math.abs(o.off - st.off) < o.half + 6 then
			local l, r = o.off - o.half - 8, o.off + o.half + 8
			tgt = (math.abs(l - st.off) < math.abs(r - st.off) and l > -31 or r > 31) and l or r
			break
		end
	end
	local fwd = select(3, st.path:project(st.root.Position))
	local flat = V3(fwd.X, 0, fwd.Z).Unit
	local right = V3(-flat.Z, 0, flat.X)
	return math.clamp((tgt - st.off) * 0.1 - st.root.AssemblyLinearVelocity:Dot(right) * 0.07, -1, 1)
end
-- a careless person: decides about three times a second, aims badly, sometimes misses what is coming
function Ride.human(st, rng)
	if st.t >= (st.nextLook or 0) or st.t < 0.02 then
		st.nextLook = st.t + rng:NextNumber(0.25, 0.45)
		st.wish = rng:NextNumber() < 0.15 and rng:NextNumber(-0.6, 0.6) or math.clamp(Ride.player(st) * 1.3 + rng:NextNumber(-0.35, 0.35), -1, 1)
	end
	return st.wish or 0
end
return Ride
