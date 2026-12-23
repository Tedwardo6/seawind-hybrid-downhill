--!nonstrict
-- Builds the hill, gives each player a rig their own device simulates, and keeps the run record.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local HD = RS:WaitForChild("HD")
local Config, Path, Hill, Stats, Rig = require(HD.Config), require(HD.Path), require(HD.Hill), require(HD.Stats), require(HD.Rig)
local Progress, Daily = require(HD.Progress), require(HD.Daily)
local Analytics, Board, Receipts = require(script.Parent.Analytics), require(script.Parent.Board), require(script.Parent.Receipts)
local Designs, Runs, Store = require(script.Parent.Designs), require(script.Parent.Runs), require(script.Parent.Store)
local RunService = game:GetService("RunService")
local rng = Random.new()
-- Studio never touches real data. HD_Players_v1 is new: it is not the live game's store.
local backend
if RunService:IsStudio() then backend = Store.mock() else
	local ok, ds = pcall(function() return game:GetService("DataStoreService"):GetDataStore("HD_Players_v1") end)
	backend = ok and ds or Store.mock(function() return true end)
end
local store = Store.new(backend, {job = game.JobId ~= "" and game.JobId or Http:GenerateGUID(false), now = os.time, wait = task.wait, fill = Progress.fill})

Players.CharacterAutoLoads = false
local net = Instance.new("Folder"); net.Name = "Net"
local call = Instance.new("RemoteFunction"); call.Name = "Call"; call.Parent = net
local event = Instance.new("RemoteEvent"); event.Name = "Event"; event.Parent = net
local rigs = Instance.new("Folder"); rigs.Name = "HDRigs"; rigs.Parent = workspace
local main = {name = "HDHill", path = Path.generate(Config.Hill)}
main.hill = Hill.build(main.path, workspace, main.name)
local daily -- today's track
local leaveHill -- moves everyone off a hill (set below)
local function newDay()
	local day = Daily.day()
	if not Config.Features.Daily or (daily and daily.day == day) then return end
	local t = {name = "HDDaily" .. day, path = Daily.path(day), day = day, part = Daily.part(day)}
	t.hill = Hill.build(t.path, workspace, t.name)
	local old = daily
	daily = t
	if old then task.delay(Config.Daily.keepOld, function() leaveHill(old); task.wait(3); old.hill:Destroy() end) end
end
newDay()
net.Parent = HD

local boards = Board.new(function(day)
	if RunService:IsStudio() then return Board.mock() end
	return game:GetService("DataStoreService"):GetOrderedDataStore("HD_Daily_v1", "day" .. day)
end, function(id) return Players:GetNameFromUserIdAsync(id) end)

local P = {} -- [player] = {profile, data, stats, rig, runs, track, slots}
local function setTrack(d, track)
	d.track = track
	-- on the daily hill you edit copies, so the part of the day never ends up in a saved hybrid
	local slots = {}
	if track.day then for i = 1, 3 do slots[i] = table.clone(d.data.slots[i]) end else slots = d.data.slots end
	d.slots = slots
	local id = d.runs and d.runs.id or 0
	d.runs = Runs.new(track.path, function() return d.rig and d.rig.PrimaryPart and d.rig.PrimaryPart.Position end, os.clock)
	d.runs.id = id
end
local function giveRig(player)
	local d = P[player]; if not d or not player.Parent then return end
	if d.track.day and d.track ~= daily then setTrack(d, daily or main) end -- (midnight has passed)
	local design = d.slots[d.data.slot]
	local S = Stats.fromDesign(design)
	d.stats = S
	if d.rig then d.rig:Destroy() end
	local m = Rig.build(S, tostring(player.UserId))
	local lane = ((player.UserId % 7) - 3) * 5
	m:SetAttribute("Owner", player.UserId)
	m:SetAttribute("Design", Http:JSONEncode(design))
	m:SetAttribute("Lane", lane)
	m:SetAttribute("Track", d.track.name)
	m:PivotTo(Rig.startCFrame(d.track.path, S, lane))
	m.Parent = rigs
	m.PrimaryPart:SetNetworkOwner(player)
	d.rig = m
	player.ReplicationFocus = m.PrimaryPart
end
local function stateOf(d)
	local t = d.data
	local day = d.track.day
	return {slots = d.slots, slot = t.slot, best = day and (t.daily.day == day and t.daily.best or 0) or t.best, coins = t.coins, zone = t.zone, parts = t.parts, up = t.up, runs = t.runs, step = t.step,
		boost = Progress.boost(t, day ~= nil), cost = Progress.cost(t), saving = d.profile.canSave, daily = day, dailyPart = day and d.track.part or nil}
end
local function push(player)
	local d = P[player]; if not d then return end
	player:SetAttribute("Best", d.data.best); player:SetAttribute("Coins", d.data.coins); player:SetAttribute("Zone", d.data.zone); player:SetAttribute("Daily", d.track.day ~= nil)
	event:FireClient(player, "state", stateOf(d))
end
leaveHill = function(track)
	for player, d in pairs(table.clone(P)) do if d.track == track then pcall(function() d.runs:finish(); giveRig(player); push(player) end) end end
end
local handlers = {}
function handlers.hello(player) Analytics.step(player, P[player].data, 2); return stateOf(P[player]) end
function handlers.design(player, design)
	local d = P[player]
	local ok, why = Designs.validate(design, function(id, slot) return Progress.owns(d.data, id, slot) or (d.track.day ~= nil and d.track.part == slot .. ":" .. id) end)
	if not ok then return false, why end
	d.runs:finish()
	local was, changed = d.slots[d.data.slot], nil
	for _, s in ipairs(Stats.Slots) do if was[s] ~= ok[s] then changed = changed and "several" or s end end
	d.slots[d.data.slot] = ok
	if changed then d.changed = true; Analytics.step(player, d.data, 7); Analytics.event(player, "design_changed", 1, "Slot - " .. changed, d.hinted and "Hint - yes" or "Hint - no") end
	giveRig(player); push(player)
	return true
end
function handlers.slot(player, n)
	local d = P[player]
	if n ~= 1 and n ~= 2 and n ~= 3 then return false, "no such hybrid" end
	if n == d.data.slot then return true end
	d.runs:finish()
	d.data.slot = n
	giveRig(player); push(player)
	return true
end
function handlers.buy(player, kind)
	local data = P[player].data
	local had = data.coins
	local ok, why = Progress.buy(data, kind)
	if ok then if data.up.launch + data.up.tough + data.up.repair == 1 then Analytics.event(player, "first_upgrade", data.runs, "Kind - " .. kind) end; Analytics.coins(player, false, had - data.coins, data.coins, "upgrade", kind); push(player) end
	return ok, why
end
function handlers.track(player, want) -- "daily" or "main"
	local d = P[player]
	if want == "daily" then
		if not daily then return false, "off" end
		if d.track == daily then return true end
		d.runs:finish(); setTrack(d, daily)
		Analytics.event(player, "daily_started", 1)
	elseif want == "main" then
		if d.track == main then return true end
		d.runs:finish(); setTrack(d, main)
	else return false, "no such hill" end
	giveRig(player); push(player)
	return true
end
local topList, topDay, topAt = {}, 0, -1e9
function handlers.top()
	if not daily then return {} end
	if topDay ~= daily.day or os.clock() - topAt > Config.Daily.boardEvery then
		topDay, topAt = daily.day, os.clock()
		topList = boards:top(daily.day, Config.Daily.boardSize) or topList
	end
	return topList
end
local budget = {}
local function allowed(player, cost, max)
	local b = budget[player]; if not b then return false end
	local t = os.clock()
	b.n = math.min(max, b.n + (t - b.t) * max / 2); b.t = t
	if b.n < cost then return false end
	b.n -= cost
	return true
end
call.OnServerInvoke = function(player, name, ...)
	if not P[player] or type(name) ~= "string" or not handlers[name] or not allowed(player, 1, 12) then return false, "busy" end
	return handlers[name](player, ...)
end
local CAUSES = {}; for c in pairs(require(HD.Ride).LINES) do CAUSES[c] = true end
local SLOTS = {}; for _, s in ipairs(Stats.Slots) do SLOTS[s] = true end
local function endRun(player, d)
	local r = d.runs:finish()
	if not r then return end
	local day = d.track.day
	local w = not r.ok and {coins = 0, parts = {}, isBest = false} or day and Progress.settleDaily(d.data, r.dist, d.track.path.length, day) or Progress.settle(d.data, r.dist, d.track.path.length, rng)
	d.endedAt = os.clock(); d.hinted = #w.parts > 0
	Analytics.step(player, d.data, 4)
	if r.ok then
		if day and w.isBest then task.spawn(function() boards:submit(day, player.UserId, r.dist) end) end
		Analytics.event(player, "run_end", math.floor(r.dist), "Cause - " .. (d.cause or "other"), day and "Hill - daily" or "Hill - main", "Zone - " .. w.zone)
		Analytics.coins(player, true, w.coins, d.data.coins, "run")
		if w.newZone then Analytics.event(player, "zone_reached", w.newZone, "Ride - " .. (d.data.runs <= 1 and "first" or d.data.runs < 10 and "2 to 9" or "10 or more")) end
	end
	push(player)
	event:FireClient(player, "result", {dist = r.dist, ok = r.ok, best = day and d.data.daily.best or d.data.best, isBest = w.isBest, coins = w.coins, parts = w.parts, newZone = w.newZone, zone = w.zone})
end
event.OnServerEvent:Connect(function(player, name, arg)
	local d = P[player]
	if not d or not allowed(player, 1, 24) then return end
	if name == "launch" then
		endRun(player, d) -- (a quick GO AGAIN: settle the last run first)
		if d.track.day and d.track ~= daily then giveRig(player); push(player) return end -- a new day: the next launch is on the new hill
		if d.runs:begin() and d.rig then
			Analytics.step(player, d.data, d.data.runs == 0 and 3 or 5)
			if d.changed then Analytics.step(player, d.data, 8); d.changed = false end
			if d.endedAt then Analytics.event(player, "relaunch", math.floor(math.min(os.clock() - d.endedAt, 600)), d.data.runs < 5 and "Runs - under 5" or "Runs - 5 or more"); d.endedAt = nil end
			d.rig:SetAttribute("Popped", ""); d.rig:SetAttribute("Run", d.runs.id)
		end
	elseif name == "editor" then Analytics.step(player, d.data, 6)
	elseif name == "pop" and SLOTS[arg] and d.rig then -- only so that others can see it
		d.rig:SetAttribute("Popped", (d.rig:GetAttribute("Popped") or "") .. arg .. ";")
	elseif name == "end" then
		d.cause = CAUSES[arg] and arg or "other"
		local id = d.runs.id
		task.wait(0.12) -- the last bit of movement is still on its way
		if P[player] == d and d.runs.id == id then endRun(player, d) end
	end
end)
local loading = {}
local function add(player)
	if P[player] or loading[player] then return end
	budget[player] = {n = 12, t = os.clock()}
	if loading[player] then return end
	loading[player] = true
	local profile
	task.spawn(function() profile = store:load(player.UserId) end)
	local t0 = os.clock()
	while not profile and os.clock() - t0 < 3 do task.wait() end
	if not profile and player.Parent then -- slow: ride a starter meanwhile, and nothing from it is saved
		local d = {player = player, profile = {userId = player.UserId, data = Progress.defaults(), canSave = false}, joined = os.clock(), waiting = true}
		d.data = d.profile.data; d.data.funnel = 99
		setTrack(d, main); P[player] = d
		player:SetAttribute("Loading", true)
		giveRig(player); push(player)
		while not profile do task.wait(0.2) end
		while player.Parent and d.runs.state == "Riding" do task.wait(0.2) end
		player:SetAttribute("Loading", nil)
	end
	while not profile do task.wait(0.2) end
	loading[player] = nil
	if not player.Parent then P[player] = nil; budget[player] = nil; store:save(profile, true) return end
	if not profile.canSave then warn("[HD] playing without saving:", profile.why); player:SetAttribute("NotSaving", true) end
	for i = 1, 3 do profile.data.slots[i] = Designs.validate(profile.data.slots[i]) or table.clone(Designs.Starter) end -- (a part that no longer exists)
	local d = {player = player, profile = profile, data = profile.data, joined = os.clock()}
	d.rig = P[player] and P[player].rig
	setTrack(d, main)
	P[player] = d
	Analytics.step(player, d.data, 1)
	giveRig(player); push(player)
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(p)
	local d = P[p]; P[p] = nil; budget[p] = nil
	if d then
		local t = os.clock() - d.joined
		if t < 180 and d.data.runs < 20 then Analytics.event(p, "left_early", math.floor(t), "Step - " .. d.data.funnel, t < 60 and "Time - under 60" or "Time - 61 to 180") end
		if d.rig then d.rig:Destroy() end
		store:save(d.profile, true)
	end
end)
game:BindToClose(function()
	local list = {}
	for _, d in pairs(P) do table.insert(list, d.profile) end
	for _, p in ipairs(list) do if p.canSave and not store.saving[p.userId] then task.spawn(store.save, store, p, true) end end
	local t = os.clock()
	while store:busy() and os.clock() - t < 27 do task.wait() end -- (also the saves of players who had just left)
end)
task.spawn(function() -- every minute, so a crash loses little and the lock stays ours
	while true do
		task.wait(60)
		local list = {}
		for _, d in pairs(P) do table.insert(list, d) end -- (a copy: players come and go while this waits)
		for _, d in ipairs(list) do if P[d.player] == d then task.spawn(store.save, store, d.profile) end; task.wait(0.2) end
	end
end)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(add, p) end
if Config.Features.Shop and next(Config.Products) then -- never true until Ted makes products
	game:GetService("MarketplaceService").ProcessReceipt = Receipts.handler(Config.Products, function(id) local pl = Players:GetPlayerByUserId(id); return pl and P[pl] and P[pl].profile end, function(p) return store:save(p) end)
end
task.spawn(function() while true do task.wait(20); newDay() end end)
while true do
	task.wait(0.25)
	local list = table.clone(P)
	for player, d in pairs(list) do
		-- each player's turn is protected: one fault must not stop everybody's distance
		local ok, e = pcall(function() if P[player] ~= d or not player.Parent then return end
		if not d.rig or not d.rig.Parent or not d.rig.PrimaryPart then d.runs:finish(); giveRig(player) else d.runs:sample() end -- (fell out of the world: a new one)
		end)
		if not ok and os.clock() - (d.warned or -99) > 10 then d.warned = os.clock(); warn("[HD] player turn", e) end
	end
end
