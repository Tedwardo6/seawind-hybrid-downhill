--!nonstrict
-- Zones, part unlocks, coins and upgrades as plain functions over a saved-data table. No services, so it can be tested alone.
local Config = require(script.Parent.Config)
local Stats = require(script.Parent.Stats)
local P = {}
P.Zones = {"Backyard", "Farm", "Forest"}
P.Upgrades = {"launch", "tough", "repair"}
P.VERSION = 1

function P.defaults()
	return {
		v = P.VERSION, slots = {table.clone(Config.Start.design), table.clone(Config.Start.slot2), table.clone(Config.Start.slot3)}, slot = 1,
		best = 0, coins = 0, zone = 1, parts = {}, up = {launch = 0, tough = 0, repair = 0}, runs = 0, step = 0, daily = {day = 0, best = 0}, receipts = {}, funnel = 0,
	}
end
-- add what an older save is missing; never touch what is there
function P.fill(data)
	local d = P.defaults()
	for k, v in pairs(d) do if data[k] == nil then data[k] = v end end
	for k, v in pairs(d.up) do if data.up[k] == nil then data.up[k] = v end end
	return data
end

function P.zoneAt(length, s) return math.clamp(math.floor(s / (length / 3)) + 1, 1, 3) end

-- which zone each animal belongs to: the starters, then every other animal shared out in order.
-- A new animal from Mason joins by itself.
local zoneOf
local function zones()
	if zoneOf then return zoneOf end
	zoneOf = {}
	local start = {}
	for _, id in ipairs(Config.Start.animals) do start[id] = true end
	local BAA = game:GetService("ReplicatedStorage").BAA
	local Animals = require(BAA.Animals)
	local list, inPool = {}, {}
	for _, l in pairs(Stats.pool()) do for _, id in ipairs(l) do inPool[id] = true end end
	for _, an in ipairs(Animals.list) do if inPool[an.id] then table.insert(list, an.id); inPool[an.id] = nil end end
	local rest = {}
	for id in pairs(inPool) do table.insert(rest, id) end
	table.sort(rest)
	for _, id in ipairs(rest) do table.insert(list, id) end
	local n = 0
	for _, id in ipairs(list) do if not start[id] then n += 1 end end
	local i = 0
	for _, id in ipairs(list) do
		if start[id] then zoneOf[id] = 0 else zoneOf[id] = Config.ZoneOverride[id] or math.floor(i / n * 3) + 1; i += 1 end
	end
	return zoneOf
end
-- can the editor show it? An animal whose parts exist but which isn't in Mason's list yet can't be won
function P.usable(id, slot)
	local Animals = require(game:GetService("ReplicatedStorage").BAA.Animals)
	return Animals.byId[id] ~= nil and not Animals.isGeode(id) and Animals.hasSlot(id, slot) == true
end
function P.animalZone(id) return zones()[id] or 3 end
function P.owns(data, id, slot)
	return not Config.Features.Unlocks or P.animalZone(id) == 0 or data.parts[slot .. ":" .. id] == true
end
-- hand out up to n new parts from the zones reached, mostly from the newest one if this ride (which got to zone z) reached it
function P.gift(data, n, rng, z)
	local got = {}
	if not Config.Features.Unlocks then return got end
	local first = Config.Start.firstGift
	for _ = 1, n do
		if data.runs == 2 and #got == 0 and not data.parts[first] then data.parts[first] = true; table.insert(got, first) continue end
		local new, old = {}, {}
		for slot, l in pairs(Stats.pool()) do
			for _, id in ipairs(l) do
				local az = P.animalZone(id)
				if az > 0 and P.usable(id, slot) and az <= data.zone and (az < data.zone or z >= az) and not data.parts[slot .. ":" .. id] then table.insert(az == data.zone and new or old, slot .. ":" .. id) end
			end
		end
		local from = (#new > 0 and (#old == 0 or rng:NextNumber() < 0.7)) and new or old
		if #from == 0 then break end
		table.sort(from)
		local key = from[rng:NextInteger(1, #from)]
		data.parts[key] = true
		table.insert(got, key)
	end
	return got
end

function P.coins(dist, zone)
	local E = Config.Economy
	return math.floor(dist * E.perStud * (1 + E.zoneBonus * (zone - 1)))
end
function P.cost(data)
	local n = 0
	for _, k in ipairs(P.Upgrades) do n += data.up[k] end
	return math.floor(Config.Economy.firstCost * Config.Economy.costGrowth ^ n)
end
function P.buy(data, kind)
	if not Config.Features.Upgrades then return false, "off" end
	if not table.find(P.Upgrades, kind) then return false, "unknown" end
	if data.up[kind] >= Config.Economy.maxLevel then return false, "Maxed out!" end
	local c = P.cost(data)
	if data.coins < c then return false, "Not enough coins" end
	data.coins -= c
	data.up[kind] += 1
	return true
end
-- what the ride gets; plain = the daily hill, where upgrades are switched off
function P.boost(data, plain)
	local U, out = Config.Upgrade, {}
	for _, k in ipairs({"launch", "tough"}) do
		local lv = (Config.Features.Upgrades and not plain) and data.up[k] or 0
		local base = Config.Features.Upgrades and U[k][1] or 1
		if plain then base = 1 end
		out[k] = base + U[k][2] * lv
	end
	out.hits, out.shield, out.repair = 0, 0, 0
	if Config.Features.Upgrades and not plain then out.hits = U.hitsAtStart + math.floor(data.up.tough / U.levelsPerHit)
		out.shield = U.shield * data.up.launch
		if data.up.repair > 0 then out.repair = U.repairFrom - U.repairPer * (data.up.repair - 1) end
	end
	return out
end
-- settle a finished, accepted run on the daily hill: coins and today's best, no zones and no parts
function P.settleDaily(data, dist, length, day)
	data.runs += 1
	if day > data.daily.day then data.daily = {day = day, best = 0} end
	local mine = day == data.daily.day
	local out = {zone = P.zoneAt(length, dist), parts = {}, coins = 0, isBest = mine and dist > data.daily.best}
	if out.isBest then data.daily.best = dist end
	if Config.Features.Coins then out.coins = P.coins(dist, out.zone) end
	data.coins += out.coins
	data.step = math.max(data.step, math.min(data.runs, 2))
	return out
end
-- settle a finished, accepted run on the main hill
function P.settle(data, dist, length, rng)
	data.runs += 1
	local z = P.zoneAt(length, dist)
	local out = {zone = z, parts = {}, coins = 0, newZone = nil, isBest = dist > data.best}
	if out.isBest then data.best = dist end
	if Config.Features.Coins then out.coins = P.coins(dist, z) end
	local n = dist >= Config.Economy.giftFrom and 1 or 0
	if z > data.zone then
		data.zone = z; out.newZone = z; n = 2
		if Config.Features.Coins then out.coins += Config.Economy.newZone * z end
	end
	local gz = z
	if data.runs == 1 then data.owed = out.newZone and n or nil; n = 0 -- the first gift comes after the second run, with any parts for a zone reached on the first
	elseif data.owed then n = math.max(n, 1) + data.owed; data.owed = nil; gz = math.max(z, data.zone) end
	if data.runs == 2 then n = math.max(n, 1) end
	data.coins += out.coins
	out.parts = P.gift(data, n, rng, gz)
	data.step = math.max(data.step, math.min(data.runs, 2))
	return out
end
return P
