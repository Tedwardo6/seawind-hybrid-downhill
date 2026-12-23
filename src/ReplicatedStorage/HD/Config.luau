--!nonstrict
-- Hybrid Downhill: every tuning number lives here. Starting values; see research/ride-benchmark.md for what was measured.
local C = {
	-- all off until Ted says so. To try one in Studio, add a true attribute HD_Unlocks (or HD_Coins ...) to Workspace.
	Features = {Coins = false, Unlocks = false, Upgrades = false, Daily = false, Shop = false},
	Start = { -- a new player's animals and three ready-made hybrids
		animals = {"hippo", "elephant", "duck", "pig"}, firstGift = "backAcc:dragon",
		design = {body = "hippo", head = "elephant", legs = "duck", tail = "pig"},
		slot2 = {body = "pig", head = "duck", legs = "elephant", tail = "hippo"},
		slot3 = {body = "duck", head = "hippo", legs = "pig", tail = "elephant"},
	},
	Daily = {origin = 1500, keepOld = 130, boardEvery = 60, boardSize = 10}, -- where the daily hill stands, how long yesterday's stays up
	Sounds = {roll = "", slide = ""}, -- silent slots for the loop of a round and of a flat body: Ted picks the sounds
	Products = {}, -- EMPTY on purpose. Ted creates products; none of Build a Hybrid's ids belong here.
	ZoneOverride = {}, -- animal id = 1, 2 or 3
	Economy = {perStud = 0.03, zoneBonus = 0.2, newZone = 100, firstCost = 60, costGrowth = 1.30, maxLevel = 20, giftFrom = 500},
	Upgrade = {launch = {0.8, 0.035}, tough = {1, 0.02}, shield = 45, repairFrom = 1500, repairPer = 45, hitsAtStart = -1, levelsPerHit = 3}, -- launch, tough: multiplier at level 0, added per level. Toughness also adds a hit every few levels.
	-- shield: studs of protected start per Launch level. repair: clean studs that bring a part back, at level 1 and less per level.
	DefaultControl = "B", -- A: steer only. B: steer plus one action button.
	Hill = {
		seed = 7, dz = 20, segments = 336, startY = 2560, width = 104, thick = 8,
		rail = 37, edge = 46, -- studs from the centre line
		slope = 18, slopeWave = 3,
		curveA = 30, curveAPeriod = 1000, curveB = 12, curveBPeriod = 450,
		straight = 260,
		gapEvery = 800, gapFrom = 1100, gapTo = 6200, boostShare = 0.5, -- half the gaps have a boost strip; the others are longer and need speed or wings
		zoneLanes = {{"fence", "log", "bramble"}, {"fence", "fence", "bramble"}, {"log", "log", "bramble"}}, -- Backyard, Farm, Forest
		hardForest = false, hardEvery = 200, hardGap = 110, hardSpacing = 0.5, -- true: gate rows in the Forest stand this close to each other and to a gap, and trees and rocks this much closer. Ted tries both and picks (Studio: the Workspace attribute HD_HardForest)
		choiceFrom = 480, choiceEvery = 400, lane = 24, -- three lanes: fences, logs, brambles
		firstObstacle = 190, logEvery = 260, bumpClear = 130, spacingStart = 130, spacingEnd = 60,
	},
	Stats = {
		massScale = 6, massRef = 8, massPow = 0.6, slotMassMin = 0.6, slotMassMax = 22,
		ballRoundness = 0.58, frontRef = 1.5, maxLegs = 4,
	},
	Ride = {
		launchSpeed = 55,
		drag = 0.0017, massRef = 16,
		steer = 45, steerFade = 120, airSteer = 0.5, sideDrag = 0.8,
		yawAlign = 14, yawDamp = 5,
		upright = 48, uprightDamp = 3.4, tailDamp = 2.5,
		lift = 0.0105, liftCap = 0.85, liftDrag = 0.10,
		frictionBody = 0.28, frictionBall = 0.12, frictionLeg = 0.15, elasticity = 0.15,
		boostTo = 95, boostAccel = 200, popAt = 52, landAt = 64, endAt = 170, spikeGrip = 1.35, popCooldown = 0.7,
		hits = 3, shellHits = 0, -- how many hits a ride survives before the last one
		legStep = 1.3, -- legs at least this long step over logs
		noseFrom = 0.4, noseDive = 45, legSoak = 0.2, wingSoak = 1.4,
		hopLanding = 22, hopImpulse = 26, hopCooldown = 0.6,
		missCost = 0.35,
		gateHeal = 2, -- this many gates cleared by the animal's own part bring back a hit and a part
		landHard = 130, landCost = 0.2, freeBumps = 1, -- a landing on the feet costs speed, not a hit; so does the first rock or bump of a ride
		netUp = 108, netForward = 50, netGrace = 1.8, -- the net under a gap throws you back up, for one hit
		wriggleAfter = 0.55, wriggleUp = 24, wriggleTurn = 9, wriggleEvery = 1.0,
		noProgress = 5, stopSpeed = 4, stopTime = 1.5, maxTime = 120,
		stamina = 3, staminaRefill = 0.35,
		flapUp = 48, flapForward = 14, hopUp = 52, ramTime = 0.8, ramAccel = 60, tuckTime = 1.2, tuckDrag = 0.4, actionCooldown = 0.45,
	},
}
if game:GetService("RunService"):IsStudio() then
	for k in pairs(C.Features) do local v = workspace:GetAttribute("HD_" .. k); if v ~= nil then C.Features[k] = v == true end end
	if workspace:GetAttribute("HD_HardForest") ~= nil then C.Hill.hardForest = workspace:GetAttribute("HD_HardForest") == true end
end
return C
