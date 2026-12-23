--!nonstrict
-- Builds the hill, gives each player a rig their own device simulates, and keeps the run record.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local HD = RS:WaitForChild("HD")
local Config, Path, Hill, Stats, Rig = require(HD.Config), require(HD.Path), require(HD.Hill), require(HD.Stats), require(HD.Rig)
local Progress = require(HD.Progress)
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
local path = Path.generate(Config.Hill)
Hill.build(path, workspace)
net.Parent = HD

local P = {} -- [player] = {profile, data, stats, rig, runs}
local function giveRig(player)
	local d = P[player]; if not d then return end
	local design = d.data.slots[d.data.slot]
	local S = Stats.fromDesign(design)
	d.stats = S
	if d.rig then d.rig:Destroy() end
	local m = Rig.build(S, tostring(player.UserId))
	local lane = ((player.UserId % 7) - 3) * 5
	m:SetAttribute("Owner", player.UserId)
	m:SetAttribute("Design", Http:JSONEncode(design))
	m:SetAttribute("Lane", lane)
	m:PivotTo(Rig.startCFrame(path, S, lane))
	m.Parent = rigs
	m.PrimaryPart:SetNetworkOwner(player)
	d.rig = m
	player.ReplicationFocus = m.PrimaryPart
end
local function stateOf(d)
	local t = d.data
	return {slots = t.slots, slot = t.slot, best = t.best, coins = t.coins, zone = t.zone, parts = t.parts, up = t.up, runs = t.runs, step = t.step, boost = Progress.boost(t), cost = Progress.cost(t), saving = d.profile.canSave}
end
local function push(player)
	local d = P[player]; if not d then return end
	player:SetAttribute("Best", d.data.best); player:SetAttribute("Coins", d.data.coins); player:SetAttribute("Zone", d.data.zone)
	event:FireClient(player, "state", stateOf(d))
end
local handlers = {}
function handlers.hello(player) return stateOf(P[player]) end
function handlers.design(player, design)
	local d = P[player]
	local ok, why = Designs.validate(design, function(id, slot) return Progress.owns(d.data, id, slot) end)
	if not ok then return false, why end
	d.runs:finish()
	d.data.slots[d.data.slot] = ok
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
	local ok, why = Progress.buy(P[player].data, kind)
	if ok then push(player) end
	return ok, why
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
local SLOTS = {}; for _, s in ipairs(Stats.Slots) do SLOTS[s] = true end
local function endRun(player, d)
	local r = d.runs:finish()
	if not r then return end
	local w = r.ok and Progress.settle(d.data, r.dist, path.length, rng) or {coins = 0, parts = {}, isBest = false}
	push(player)
	event:FireClient(player, "result", {dist = r.dist, ok = r.ok, best = d.data.best, isBest = w.isBest, coins = w.coins, parts = w.parts, newZone = w.newZone, zone = w.zone})
end
event.OnServerEvent:Connect(function(player, name, arg)
	local d = P[player]
	if not d or not allowed(player, 1, 24) then return end
	if name == "launch" then
		endRun(player, d) -- (a quick GO AGAIN: settle the last run first)
		if d.runs:begin() and d.rig then d.rig:SetAttribute("Popped", ""); d.rig:SetAttribute("Run", d.runs.id) end
	elseif name == "pop" and SLOTS[arg] and d.rig then -- only so that others can see it
		d.rig:SetAttribute("Popped", (d.rig:GetAttribute("Popped") or "") .. arg .. ";")
	elseif name == "end" then
		local id = d.runs.id
		task.wait(0.12) -- the last bit of movement is still on its way
		if P[player] == d and d.runs.id == id then endRun(player, d) end
	end
end)
local loading = {}
local function add(player)
	if P[player] then return end
	budget[player] = {n = 12, t = os.clock()}
	if loading[player] then return end
	loading[player] = true
	local profile = store:load(player.UserId)
	loading[player] = nil
	if not player.Parent then store:save(profile, true) budget[player] = nil return end
	if not profile.canSave then warn("[HD] playing without saving:", profile.why); player:SetAttribute("NotSaving", true) end
	for i = 1, 3 do profile.data.slots[i] = Designs.validate(profile.data.slots[i]) or table.clone(Designs.Starter) end -- (a part that no longer exists)
	local d = {profile = profile, data = profile.data}
	d.runs = Runs.new(path, function() return d.rig and d.rig.PrimaryPart and d.rig.PrimaryPart.Position end, os.clock)
	P[player] = d
	giveRig(player); push(player)
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(p)
	local d = P[p]; P[p] = nil; budget[p] = nil
	if d then if d.rig then d.rig:Destroy() end; store:save(d.profile, true) end
end)
game:BindToClose(function()
	local n = 0
	for _, d in pairs(P) do n += 1; task.spawn(function() store:save(d.profile, true); n -= 1 end) end
	local t = os.clock()
	while n > 0 and os.clock() - t < 25 do task.wait() end
end)
task.spawn(function() -- every minute, so a crash loses little and the lock stays ours
	while true do
		task.wait(60)
		for _, d in pairs(P) do task.spawn(store.save, store, d.profile); task.wait(0.2) end
	end
end)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(add, p) end
while true do
	task.wait(0.25)
	for player, d in pairs(P) do
		if not d.rig or not d.rig.Parent or not d.rig.PrimaryPart then d.runs:finish(); giveRig(player) else d.runs:sample() end -- (fell out of the world: a new one)
	end
end
