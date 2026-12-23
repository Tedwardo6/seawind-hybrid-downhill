--!nonstrict
-- Hybrid Downhill: every tuning number lives here. Starting values; see research/ride-benchmark.md for what was measured.
return {
	Features = {Coins = false, Unlocks = false, Upgrades = false, Daily = false, Shop = false},
	DefaultControl = "B", -- A: steer only. B: steer plus one action button.
	Hill = {
		seed = 7, dz = 20, segments = 270, startY = 2060, width = 104, thick = 8,
		rail = 37, edge = 46, -- studs from the centre line
		slope = 18, slopeWave = 3,
		curveA = 30, curveAPeriod = 1000, curveB = 12, curveBPeriod = 450,
		straight = 260,
		gapEvery = 420, gapFrom = 1200, gapTo = 4600,
		firstObstacle = 190, logEvery = 260, bumpClear = 130, spacingStart = 95, spacingEnd = 34,
	},
	Stats = {
		massScale = 6, massRef = 8, massPow = 0.6, slotMassMin = 0.6, slotMassMax = 22,
		ballRoundness = 0.58, maxLegs = 4,
	},
	Ride = {
		launchSpeed = 55,
		drag = 0.0017, massRef = 16,
		steer = 45, steerFade = 120, airSteer = 0.5, sideDrag = 0.8,
		yawAlign = 14, yawDamp = 5,
		upright = 48, uprightDamp = 3.4, tailDamp = 2.5,
		lift = 0.0105, liftCap = 0.85, liftDrag = 0.10,
		frictionBody = 0.22, frictionBall = 0.18, frictionLeg = 0.16, elasticity = 0.15,
		boostTo = 95, boostAccel = 200, popAt = 46, endAt = 96, feetFirst = 1.35, shellTough = 1.12, logStep = 1.6, spikeGrip = 1.35, popCooldown = 0.3, maxPops = 3,
		hopLanding = 22, hopImpulse = 26, hopCooldown = 0.6,
		breakSpeed = 32, breakCost = 0.35, hornCost = 0.05,
		wriggleAfter = 0.55, wriggleUp = 24, wriggleTurn = 9, wriggleEvery = 1.0,
		noProgress = 5, stopSpeed = 4, stopTime = 1.5, maxTime = 120,
		stamina = 3, staminaRefill = 0.35,
		flapUp = 48, flapForward = 14, hopUp = 52, ramTime = 0.8, ramAccel = 60, tuckTime = 1.2, tuckDrag = 0.4, actionCooldown = 0.45,
	},
}
