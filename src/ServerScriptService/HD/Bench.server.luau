--!nonstrict
-- Studio only. Runs many animals at once down the real hill, on the server, with the same Ride.step the player uses.
-- A job arrives as JSON in the attribute workspace.HD_Job; results go to the StringValues in ServerStorage.HD_Results.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Http = game:GetService("HttpService")
local HD = game:GetService("ReplicatedStorage"):WaitForChild("HD")
local SS = game:GetService("ServerStorage")
local function run(job)
	local Config, Path, Hill, Stats, Rig, Ride = require(HD.Config), require(HD.Path), require(HD.Hill), require(HD.Stats), require(HD.Rig), require(HD.Ride)
	for sec, t in pairs(job.config or {}) do for k, v in pairs(t) do Config[sec][k] = v end end
	if job.hard ~= nil then Config.Hill.hardForest = job.hard end
	local path = Path.generate(Config.Hill, job.hillSeed)
	local old = workspace:FindFirstChild("HDHill")
	local hill = old
	if not old or old:GetAttribute("Seed") ~= path.seed or (job.hard ~= nil and (old:GetAttribute("Hard") == true) ~= job.hard) or job.rebuild then if old then old:Destroy() end; hill = Hill.build(path, workspace); hill:SetAttribute("Hard", Config.Hill.hardForest) end
	Ride.setHill(hill)
	local out = SS:FindFirstChild("HD_Results") or Instance.new("Folder"); out.Name = "HD_Results"; out.Parent = SS
	out:ClearAllChildren()
	local rng = Random.new(job.seed or 1)
	local queue = {}
	if job.designs then for i, d in ipairs(job.designs) do for r = 1, job.reps or 1 do table.insert(queue, {d = d, id = i, rep = r}) end end
	else for i = 1, job.n do local d = Stats.random(rng); for r = 1, job.reps or 1 do table.insert(queue, {d = d, id = i, rep = r}) end end end
	for _, q in ipairs(queue) do q.off = (job.jitter or 0) * rng:NextNumber(-1, 1); q.rs = rng:NextInteger(1, 1e6) end
	if job.paired then for _, q in ipairs(queue) do local r = Random.new(q.rep * 7919 + (job.seed or 1)); q.off = (job.jitter or 0) * r:NextNumber(-1, 1); q.rs = r:NextInteger(1, 1e6) end end -- run k of every design gets the same luck
	local rows, live, total = {}, {}, #queue
	local holder = Instance.new("Folder"); holder.Name = "HDBench"; holder.Parent = workspace
	local function spawnOne()
		local q = table.remove(queue, 1); if not q then return end
		local ok, S = pcall(Stats.fromDesign, q.d)
		if not ok then table.insert(rows, {q.id, q.rep, "ERROR", tostring(S)}); total = total return end
		local m = Rig.build(S)
		m.Parent = holder
		m.PrimaryPart:SetNetworkOwner(nil)
		local st = Ride.new(m, path, S, {control = job.control or "B", off = q.off, launch = job.launch, tough = job.tough, stamina = job.stamina, hits = job.hits, shield = job.shield, repair = job.repair})
		if job.start then -- begin part way down
			st.start = Rig.startCFrame(path, S, q.off, job.start); Ride.hold(st); st.best = job.start; st.cleanFrom = job.start; st.markS = job.start
			while path.gates[st.fence] and path.gates[st.fence].s < job.start do st.fence += 1 end
		end
		Ride.launch(st)
		table.insert(live, {q = q, st = st, rng = Random.new(q.rs), rnd = 0, nextT = 0})
	end
	local bot = job.bot or "bot"
	local conn = RunService.PreSimulation:Connect(function(dt)
		for i = #live, 1, -1 do
			local L = live[i]; local st = L.st
			local input = {steer = 0, action = false}
			if bot == "bot" then input.steer = Ride.bot(st)
			elseif bot == "player" then input.steer = Ride.player(st)
			elseif bot == "human" then input.steer = Ride.human(st, L.rng)
			elseif bot == "random" then if st.t > L.nextT then L.rnd = L.rng:NextNumber(-1, 1); L.nextT = st.t + 0.5 end; input.steer = L.rnd end
			if st.opts.control ~= "A" then
				if bot == "player" then input.action = Ride.press(st)
				elseif bot == "human" then -- notices about two times in three
					local want = Ride.press(st)
					if want and not L.want then L.go = L.rng:NextNumber() < 0.67 end
					L.want = want; input.action = want and L.go == true
				end
			end
			local ok, ev = pcall(Ride.step, st, input, dt)
			if not ok then warn("HD step", ev); st.phase = "done"; st.cause = "ERROR" end
			if st.phase == "done" then
				local S = st.S
				table.insert(rows, {L.q.id, L.q.rep, st.cause, math.round(st.best), math.round(st.t * 100) / 100, math.round(st.airTotal * 100) / 100, math.round(st.spin / 6.283 * 10) / 10,
					math.round(st.upTime / math.max(st.t, 0.01) * 100), math.round(st.maxV), st.pops, st.exploded and 1 or 0, math.round(S.mass * 10) / 10, math.round(S.tip * 10) / 10, math.round(S.nose * 100) / 100, S.ball and 1 or 0, math.round(S.wing), S.key, table.concat(st.hits, ";")})
				st.model:Destroy(); table.remove(live, i)
			end
		end
	end)
	local t0 = os.clock(); local steps = 0
	local c2 = RunService.PostSimulation:Connect(function() steps += 1 end)
	local cap = job.cap or 40
	while #queue > 0 or #live > 0 do
		local k = 0
		while #live < cap and #queue > 0 and k < 4 do spawnOne(); k += 1 end
		workspace:SetAttribute("HD_Status", ("%d/%d done, %d live, %.0f fps"):format(#rows, total, #live, steps / (os.clock() - t0)))
		task.wait(0.1)
	end
	conn:Disconnect(); c2:Disconnect(); holder:Destroy()
	local lines = {}
	for _, r in ipairs(rows) do for i, v in ipairs(r) do r[i] = tostring(v) end; table.insert(lines, table.concat(r, ",")) end
	for i = 1, math.ceil(#lines / 500) do
		local v = Instance.new("StringValue"); v.Name = tostring(i); v.Value = table.concat(lines, "\n", (i - 1) * 500 + 1, math.min(i * 500, #lines)); v.Parent = out
	end
	workspace:SetAttribute("HD_Status", ("FINISHED %d in %.0fs"):format(#rows, os.clock() - t0))
end
workspace:GetAttributeChangedSignal("HD_Job"):Connect(function()
	local j = workspace:GetAttribute("HD_Job")
	if j and j ~= "" then
		workspace:SetAttribute("HD_Status", "starting")
		local ok, e = pcall(run, Http:JSONDecode(j))
		if not ok then workspace:SetAttribute("HD_Status", "FAILED " .. tostring(e)); warn(e) end
	end
end)
workspace:SetAttribute("HD_Status", "idle")
