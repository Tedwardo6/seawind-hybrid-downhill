--!nonstrict
-- Builds the hill, gives each player a rig their own device simulates, and keeps the run record.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local HD = RS:WaitForChild("HD")
local Config, Path, Hill, Stats, Rig = require(HD.Config), require(HD.Path), require(HD.Hill), require(HD.Stats), require(HD.Rig)
local Designs, Runs = require(script.Parent.Designs), require(script.Parent.Runs)

Players.CharacterAutoLoads = false
local net = Instance.new("Folder"); net.Name = "Net"
local call = Instance.new("RemoteFunction"); call.Name = "Call"; call.Parent = net
local event = Instance.new("RemoteEvent"); event.Name = "Event"; event.Parent = net
local rigs = Instance.new("Folder"); rigs.Name = "HDRigs"; rigs.Parent = workspace
local path = Path.generate(Config.Hill)
Hill.build(path, workspace)
net.Parent = HD

local P = {} -- [player] = {design, stats, rig, runs, best}
local function giveRig(player)
	local d = P[player]; if not d then return end
	local S = Stats.fromDesign(d.design)
	d.stats = S
	if d.rig then d.rig:Destroy() end
	local m = Rig.build(S, tostring(player.UserId))
	local lane = ((player.UserId % 7) - 3) * 5
	m:SetAttribute("Owner", player.UserId)
	m:SetAttribute("Design", Http:JSONEncode(d.design))
	m:SetAttribute("Lane", lane)
	m:PivotTo(Rig.startCFrame(path, S, lane))
	m.Parent = rigs
	m.PrimaryPart:SetNetworkOwner(player)
	d.rig = m
	player.ReplicationFocus = m.PrimaryPart
end
local handlers = {}
function handlers.hello(player) local d = P[player]; return {design = d.design, best = d.best} end
function handlers.design(player, design)
	local d = P[player]
	local ok, why = Designs.validate(design)
	if not ok then return false, why end
	d.runs:finish()
	d.design = ok
	giveRig(player)
	return true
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
event.OnServerEvent:Connect(function(player, name, arg)
	local d = P[player]
	if not d or not allowed(player, 1, 24) then return end
	if name == "launch" then
		if d.runs:begin() and d.rig then d.rig:SetAttribute("Popped", ""); d.rig:SetAttribute("Run", d.runs.id) end
	elseif name == "pop" and SLOTS[arg] and d.rig then -- only so that others can see it
		d.rig:SetAttribute("Popped", (d.rig:GetAttribute("Popped") or "") .. arg .. ";")
	elseif name == "end" then
		local r = d.runs:finish()
		if r then
			local isBest = r.ok and r.dist > d.best
			if isBest then d.best = r.dist end
			player:SetAttribute("Best", d.best)
			event:FireClient(player, "result", {dist = r.dist, ok = r.ok, best = d.best, isBest = isBest})
		end
	end
end)
local function add(player)
	if P[player] then return end
	budget[player] = {n = 12, t = os.clock()}
	local d = {design = table.clone(Designs.Starter), best = 0}
	d.runs = Runs.new(path, function() return d.rig and d.rig.PrimaryPart and d.rig.PrimaryPart.Position end, os.clock)
	P[player] = d
	giveRig(player)
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(function(p) local d = P[p]; P[p] = nil; budget[p] = nil; if d and d.rig then d.rig:Destroy() end end)
for _, p in ipairs(Players:GetPlayers()) do add(p) end
while true do
	task.wait(0.25)
	for _, d in pairs(P) do d.runs:sample() end
end
