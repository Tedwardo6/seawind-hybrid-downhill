--!nonstrict
-- The hybrid editor, adapted from Build a Hybrid's incubator (the original is untouched in ServerStorage.LAB_Backup_BuildAHybrid).
-- Taken out: fossils, digging, income, the Creator Pass, shaping and painting. Added: three saved hybrids, and ride labels.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Config = require(RS.BAA.Config)
local Rules = require(RS.BAA.Rules)
local Animals = require(RS.BAA.Animals)
local Recipes = require(RS.BAA.Recipes)
local Naming = require(RS.BAA.Naming)
local Assembly = require(RS.BAA.Assembly)
local Format = require(RS.BAA.Format)
local K = require(RS.BAA.UIKit)
local Look = require(RS.BAA.Look)
local LookEditor = require(script.Parent.LookEditor)
local HttpService = game:GetService("HttpService")

local D = {}
local V3 = Vector3.new
local FOSSIL_ICON = "rbxassetid://95510040166433" -- (the Index's fossil icon: counter, fuel row and CREATE all use it)
local TABS = {"head", "body", "legs", "tail", "headAcc", "backAcc"} -- (12-08: Extras = Creator Pass pieces)
local SLOTS = {"body", "head", "legs", "tail", "headAcc", "backAcc"}
local FILL_ORDER = {"body", "head", "legs", "tail", "headAcc", "backAcc"}
local SLOT_LABEL = {head = "Head", body = "Body", legs = "Legs", tail = "Tail", headAcc = "Head extra", backAcc = "Back extra", extras = "Extras"}
local PIECE = {head = "Head", body = "Body", tail = "Tail", headAcc = "HeadAcc", backAcc = "BackAcc"}
local SLOT_MODELS = {head = {"Head"}, body = {"Body", "UpperBody", "BodyStraight"}, tail = {"Tail"}, headAcc = {"HeadAcc"}, backAcc = {"BackAcc", "BackAccSpread"},
	legs = {"Limb_ShoulderL", "Limb_ShoulderR", "Limb_HipL", "Limb_HipR", "Limb_Front", "Limb_Back"}}
local GHOST = "_ghost"
local PICKED = Color3.fromRGB(255, 220, 70)
-- colours (Mason 12-06: gradients between real colours, no black or greys anywhere on this screen)
local INK = Color3.fromRGB(28, 36, 120) -- outlines and text strokes: deep blue, never black
local PANEL = Color3.fromRGB(70, 130, 245)
local TAB_OFF = ColorSequence.new(Color3.fromRGB(85, 155, 255), Color3.fromRGB(125, 95, 245))
local TAB_ON = ColorSequence.new(Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 145, 50))
local CARD_BASE = {common = Color3.fromRGB(225, 200, 150)} -- (common's grey would be the one desaturated colour here; 12-07: sand, since uncommon is green now)
local function grad(inst, a, b) return K.new("UIGradient", inst, {Rotation = 90, Color = typeof(a) == "ColorSequence" and a or ColorSequence.new(a, b)}) end
local function hsv(c, dh, ds, v) local h, s = c:ToHSV(); return Color3.fromHSV((h + dh) % 1, math.clamp(s + ds, 0, 1), v) end
local Z = 40
local LEFT_W = 494 -- tabs + palette, in Root units (the stage centres the creature in the space to the right of this)

-- part kits for the assembler -------------------------------------------------------------------------------------
local partsF = Instance.new("Folder"); partsF.Name = "BAA_DesignParts"
local function ghostKit()
	local f = Instance.new("Folder"); f.Name = GHOST
	local function piece(parent, name, size, atts, attrs)
		local m = Instance.new("Model"); m.Name = name
		local p = Instance.new("Part")
		p.Name = "Block"; p.Size = size; p.Color = Color3.new(1, 1, 1); p.Transparency = 0.45; p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true; p.CanCollide = false; p:SetAttribute("Ghost", true)
		p.Parent = m; m.PrimaryPart = p
		for n, pos in pairs(atts) do local a = Instance.new("Attachment"); a.Name = n; a.Position = pos; a.Parent = p end
		for k, v in pairs(attrs or {}) do m:SetAttribute(k, v) end
		m.Parent = parent
		return m
	end
	piece(f, "Body", V3(1.8, 1.5, 3.2), {
		Root = V3(0, 0, 0), Neck = V3(0, 0.4, -1.6), Tail = V3(0, 0.35, 1.6), Back = V3(0, 0.75, 0),
		ShoulderL = V3(-0.6, -0.75, -1.15), ShoulderR = V3(0.6, -0.75, -1.15), HipL = V3(-0.6, -0.75, 1.15), HipR = V3(0.6, -0.75, 1.15),
	}, {BodyPlan = "Quadruped", SocketRadius = 0.85})
	piece(f, "Head", V3(1.3, 1.2, 1.4), {Root = V3(0, -0.1, 0.7), HeadAcc = V3(0, 0.6, 0)})
	local legs = Instance.new("Folder"); legs.Name = "Legs"; legs.Parent = f
	for _, n in ipairs({"Front", "Back"}) do piece(legs, n, V3(0.5, 1.4, 0.5), {Root = V3(0, 0.7, 0), Foot = V3(0, -0.7, 0)}, {LimbStyle = "Paw"}) end
	piece(f, "Tail", V3(0.35, 0.35, 1.5), {Root = V3(0, 0, -0.75)})
	piece(f, "HeadAcc", V3(0.9, 0.35, 0.55), {Root = V3(0, -0.175, 0)})
	piece(f, "BackAcc", V3(1.3, 0.35, 1.7), {Root = V3(0, -0.175, 0)})
	f.Parent = partsF
end
local function ensureKit(id)
	if id == GHOST or partsF:FindFirstChild(id) then return end
	local src = RS.FossilParts:FindFirstChild(id)
	if not src then return end
	local f = Instance.new("Folder"); f.Name = id
	for _, c in ipairs(src:GetChildren()) do if c.Name ~= "Whole" and c.Name ~= "Fossil" then c:Clone().Parent = f end end
	f.Parent = partsF
end

-- one animal's piece for one part, as a loose model (for the cards and tab icons)
local function pieceOf(id, slot)
	local src = RS.FossilParts:FindFirstChild(id)
	if not src then return nil end
	local p
	if slot == "legs" then
		local lf = src:FindFirstChild("Legs")
		if not lf then return nil end
		p = lf:FindFirstChild("Front") or lf:FindFirstChild("Back") or lf:FindFirstChild("Tentacle")
		if not p then for _, c in ipairs(lf:GetChildren()) do if c:IsA("Model") or c:IsA("BasePart") then p = c break end end end
	else
		p = src:FindFirstChild(PIECE[slot])
	end
	if not p then return nil end
	local c = p:Clone()
	if c:IsA("BasePart") then local m = Instance.new("Model"); c.Parent = m; c = m end
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true elseif d:IsA("Script") or d:IsA("LocalScript") then d:Destroy() end
	end
	return c
end
-- a ViewportFrame showing a model centred, seen from the front-left like the pen view
local function showIn(vp, m, zoom)
	for _, c in ipairs(vp:GetChildren()) do if not c:IsA("Camera") then c:Destroy() end end
	if not m then return end
	local cam = vp.CurrentCamera
	if not cam then cam = Instance.new("Camera"); cam.FieldOfView = 30; cam.Parent = vp; vp.CurrentCamera = cam end
	local cf, sz = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() - cf.Position)
	m.Parent = vp
	local dist = math.max(sz.X, sz.Y, sz.Z) * (zoom or 1.5) + 0.3
	cam.CFrame = CFrame.lookAt(V3(dist * 0.66, dist * 0.34, -dist * 0.68), V3())
end
local function newVp(parent, props)
	local vp = K.new("ViewportFrame", parent, props)
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(165, 160, 155); vp.LightColor = Color3.fromRGB(230, 222, 205); vp.LightDirection = V3(-0.5, -1, -0.6)
	local cam = Instance.new("Camera"); cam.FieldOfView = 30; cam.Parent = vp; vp.CurrentCamera = cam
	return vp
end

function D.init(ctx)
	local Net, player = ctx.Net, ctx.player
	local Lighting = game:GetService("Lighting")
	local stageSaved = {}
	ghostKit()

	-- screen -----------------------------------------------------------------------------------------------------------
	local root = K.new("Frame", ctx.gui, {Name = "IncubatorScreen", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = Z})
	K.new("TextButton", root, {Name = "FreeMouse", Modal = true, BackgroundTransparency = 1, Text = "", Size = UDim2.fromOffset(1, 1), ZIndex = 1, Selectable = false})
	local panel = {root = root, isOpen = false}
	ctx.panels.DesignScreen = panel

	-- the stage: sky, grass and a pedestal, all inside one full-screen viewport
	-- the sky is its own frame behind the viewport: a UIGradient on the ViewportFrame itself would tint the creature
	-- (Mason 12-07) the stage used to render inside a ViewportFrame, which Roblox draws at a lower resolution, so the
	-- creature and set looked pixelated. Now the set is built high above the map (STAGE) and the real camera looks at it
	-- while the incubator is open: full resolution, real lighting and shadows, and the game's own sky. The ViewportFrame
	-- stays only to catch drag and tap input.
	local STAGE = CFrame.new(0, 6000, 0)
	local sky = K.new("Frame", root, {Name = "Sky", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = Z - 1, Visible = false})
	local vpf = K.new("ViewportFrame", root, {Name = "Stage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		Ambient = Color3.fromRGB(150, 146, 140), LightColor = Color3.fromRGB(235, 225, 205), LightDirection = V3(-0.45, -1, -0.55), ZIndex = Z, Active = true})
	K.new("UIGradient", sky, {Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 150, 255)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(135, 205, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(195, 240, 255))})})
	local world = Instance.new("Model"); world.Name = "BAA_IncubatorStage" -- (in Workspace only while the incubator is open)
	local cam = Instance.new("Camera"); cam.FieldOfView = 34 -- (the framing maths in stage space; the real camera follows it)
	-- The set: a meadow around a layered pedestal (top at y 0, radius SET_R), with flowers, grass, bones, mushrooms,
	-- bushes, rocks, an arc of trees, hills and clouds. Built once; the whole set is scaled to each creature.
	local set = Instance.new("Model"); set.Name = "Set"
	local SET_R = 3
	local rngSet = Random.new(20261206)
	local C3 = Color3.fromRGB
	-- Mason 12-06: the set matches the world now: checker grass tiles with alternating studs/inlets, a stepped block
	-- pedestal, cube trees and bushes, blocky stepped mountains with hanging grass, and block clouds.
	-- (Mason 12-06) no studs in here: the set is scaled to each creature but studs aren't, so they tiled badly and made
	-- the props look tiny. The checker colours carry the look.
	local SMOOTH = Enum.SurfaceType.Smooth
	local STUDS, INLET = SMOOTH, SMOOTH
	local function part(shape, size, cf, color, parent, top)
		local p = Instance.new("Part"); p.Anchored = true; p.CanCollide = false; p.CanQuery = false
		p.Material = Enum.Material.Plastic; p.TopSurface = top or STUDS; p.BottomSurface = INLET
		for _, f in ipairs({"FrontSurface", "BackSurface", "LeftSurface", "RightSurface"}) do p[f] = STUDS end
		p.Shape = shape or Enum.PartType.Block; p.Size = size; p.CFrame = cf; p.Color = color; p.Parent = parent or set
		return p
	end
	local function blk(lo, hi, color, top) return part(nil, hi - lo, CFrame.new((lo + hi) / 2), color, nil, top) end
	-- ang 0 = straight behind the creature (away from the camera), +/- pi = in front
	local function polar(r, ang, y) return CFrame.new(math.sin(ang) * r, y, -math.cos(ang) * r) end
	local G0 = -0.7 -- ground height
	local GRASS, GRASS2 = C3(110, 200, 70), C3(96, 182, 60)
	local DIRT, DIRT2 = C3(150, 100, 62), C3(124, 82, 52)
	local TG = 2 -- tile size
	-- near ground: one tile per cell, light tiles studded, dark tiles inlet
	local NEAR = 26
	for x = -NEAR, NEAR - TG, TG do
		for z = -NEAR, NEAR - TG, TG do
			local cx, cz = x + TG / 2, z + TG / 2
			if cx * cx + cz * cz <= NEAR * NEAR and not (math.abs(cx) < SET_R + 1.2 and math.abs(cz) < SET_R + 1.2) then
				local light = ((x / TG + z / TG) % 2 == 0)
				blk(V3(x, G0 - 0.6, z), V3(x + TG, G0, z + TG), light and GRASS or GRASS2, light and STUDS or INLET)
			end
		end
	end
	-- far ground: one plate with the world's checker texture
	local far = blk(V3(-700, G0 - 0.8, -700), V3(700, G0 - 0.05, 700), GRASS)
	local tex = Instance.new("Texture"); tex.Texture = "rbxassetid://135212090390359"; tex.Face = Enum.NormalId.Top
	tex.StudsPerTileU = TG * 2; tex.StudsPerTileV = TG * 2; tex.Transparency = 0.84; tex.Parent = far
	-- pedestal: stepped square plates (purple step, sky-blue drum, gold trim, cream top at y 0)
	local function plate(w, y0, y1, color, top) return blk(V3(-w, y0, -w), V3(w, y1, w), color, top) end
	plate(SET_R + 1.0, G0 - 0.6, G0 + 0.3, C3(130, 95, 240))
	plate(SET_R + 0.3, G0 + 0.3, -0.15, C3(80, 175, 255), SMOOTH)
	plate(SET_R + 0.45, -0.15, -0.03, C3(255, 205, 60), SMOOTH)
	plate(SET_R, -0.03, 0, C3(255, 232, 190), INLET)
	-- cube trees (round, pine and pink blossom) in an arc behind and beside the pedestal
	local function tree(cf, s, kind)
		local trunk = C3(175, 108, 60)
		part(nil, V3(0.8, 2.4, 0.8) * s, cf * CFrame.new(0, 1.2 * s, 0), trunk)
		if kind == "pine" then
			for i, w in ipairs({4, 3, 2, 1}) do
				part(nil, V3(w, 1.2, w) * s, cf * CFrame.new(0, (1.9 + i * 1.2) * s, 0), (i % 2 == 0) and C3(40, 178, 115) or C3(34, 160, 104))
			end
		else
			local leaf = (kind == "blossom") and C3(255, 150, 205) or ({C3(80, 205, 90), C3(60, 188, 105), C3(125, 222, 80)})[rngSet:NextInteger(1, 3)]
			part(nil, V3(3.6, 2.4, 3.6) * s, cf * CFrame.new(0, 3.6 * s, 0), leaf)
			part(nil, V3(2.4, 1.2, 2.4) * s, cf * CFrame.new(0, 5.4 * s, 0), leaf:Lerp(C3(255, 255, 160), 0.15))
			part(nil, V3(1.2, 1.2, 1.2) * s, cf * CFrame.new(1.2 * s, 4.2 * s, 1.2 * s), leaf:Lerp(C3(0, 60, 30), 0.12))
		end
	end
	for i = 1, 14 do
		local ang = -1.95 + (i - 1) / 13 * 3.9 + rngSet:NextNumber(-0.1, 0.1)
		local kind = (i % 4 == 0) and "blossom" or ((i % 3 == 0) and "pine" or "round")
		tree(polar(rngSet:NextNumber(38, 58), ang, G0) * CFrame.Angles(0, math.round(rngSet:NextNumber(0, 3)) * math.pi / 2 + ang, 0), rngSet:NextNumber(1.0, 1.5), kind)
	end
	-- cube bushes
	for i = 1, 10 do
		local ang, r, s = rngSet:NextNumber(-2.3, 2.3), rngSet:NextNumber(13, 22), rngSet:NextNumber(0.9, 1.5)
		local c = (i % 3 == 0) and C3(110, 220, 90) or C3(70, 196, 95)
		local at = polar(r, ang, G0) * CFrame.Angles(0, ang, 0)
		part(nil, V3(2, 1.6, 2) * s, at * CFrame.new(0, 0.8 * s, 0), c)
		part(nil, V3(1.2, 1, 1.2) * s, at * CFrame.new(1.4 * s, 0.5 * s, 0.4 * s), c:Lerp(C3(160, 235, 90), 0.35))
	end
	-- block rocks (lavender and periwinkle, never grey)
	for i = 1, 6 do
		local ang, r, s = rngSet:NextNumber(-2.6, 2.6), rngSet:NextNumber(8, 16), rngSet:NextNumber(0.4, 0.8)
		part(nil, V3(1.4, 0.8, 1) * s, polar(r, ang, G0 + 0.4 * s) * CFrame.Angles(0, ang, 0), (i % 2 == 0) and C3(175, 160, 240) or C3(140, 175, 250))
	end
	-- block mushrooms
	for _ = 1, 5 do
		local ang, r, s = rngSet:NextNumber(-2.8, 2.8), rngSet:NextNumber(6, 14), rngSet:NextNumber(0.5, 0.8)
		local base = polar(r, ang, G0) * CFrame.Angles(0, ang, 0)
		part(nil, V3(0.4, 0.7, 0.4) * s, base * CFrame.new(0, 0.35 * s, 0), C3(255, 244, 222))
		part(nil, V3(1.2, 0.4, 1.2) * s, base * CFrame.new(0, 0.9 * s, 0), C3(255, 80, 100))
		part(nil, V3(0.25, 0.1, 0.25) * s, base * CFrame.new(0.3 * s, 1.15 * s, 0.2 * s), C3(255, 248, 235), nil, SMOOTH)
	end
	-- block flowers
	local PETAL = {C3(255, 115, 185), C3(255, 215, 60), C3(175, 110, 255), C3(255, 145, 60), C3(90, 200, 255)}
	for i = 1, 30 do
		local ang, r, h = rngSet:NextNumber(0, 6.283), rngSet:NextNumber(5, 14), rngSet:NextNumber(0.3, 0.5)
		local base = polar(r, ang, G0)
		part(nil, V3(0.08, h, 0.08), base * CFrame.new(0, h / 2, 0), C3(70, 185, 70), nil, SMOOTH)
		part(nil, V3(0.28, 0.2, 0.28), base * CFrame.new(0, h + 0.05, 0), PETAL[(i % #PETAL) + 1], nil, SMOOTH)
	end
	-- block bones (it's a fossil game)
	local function bone(cf, s)
		local cream = C3(255, 238, 205)
		part(nil, V3(1.5, 0.26, 0.26) * s, cf, cream, nil, SMOOTH)
		for _, x in ipairs({-0.8, 0.8}) do for _, zz in ipairs({-0.14, 0.14}) do
			part(nil, V3(0.3, 0.3, 0.3) * s, cf * CFrame.new(x * s, 0.02, zz * s), cream, nil, SMOOTH)
		end end
	end
	bone(polar(5.6, 2.55, G0 + 0.15) * CFrame.Angles(0, 0.7, 0), 1)
	bone(polar(6.8, -2.35, G0 + 0.15) * CFrame.Angles(0, -0.5, 0), 0.8)
	-- blocky mountains behind (Claw for Animals' cliffs): dirt columns, grass caps, grass hanging down the front
	local MG = 8
	for x = -200, 200 - MG, MG do
		for z = -200, -60, MG do
			local cx, cz = x + MG / 2, z + MG / 2
			local d = math.sqrt(cx * cx + cz * cz)
			if d >= 70 and d <= 190 then
				local n = math.sin(cx * 0.05 + 1.3) * 0.6 + math.sin(cz * 0.07 + cx * 0.03) * 0.4
				local h = math.floor((4 + (d - 70) * 0.12 + n * 4) / 2) * 2
				if h > 2 then
					local light = ((x / MG + z / MG) % 2 == 0)
					blk(V3(x, G0 - 1, z), V3(x + MG, G0 + h - 2, z + MG), light and DIRT or DIRT2, SMOOTH)
					blk(V3(x, G0 + h - 2, z), V3(x + MG, G0 + h, z + MG), light and GRASS or GRASS2, light and STUDS or INLET)
					if rngSet:NextNumber() < 0.6 then
						local len = rngSet:NextInteger(1, 3) * 1.5
						blk(V3(x + 1, G0 + h - 2 - len, z + MG), V3(x + MG - 1, G0 + h - 2, z + MG + 0.4), C3(100, 190, 62), SMOOTH)
					end
				end
			end
		end
	end
	-- block clouds
	for i = 1, 6 do
		local ang = -1.3 + (i - 1) / 5 * 2.6 + rngSet:NextNumber(-0.15, 0.15)
		local at = polar(rngSet:NextNumber(170, 200), ang, rngSet:NextNumber(34, 46)) * CFrame.Angles(0, -ang, 0)
		part(nil, V3(24, 5, 10), at, C3(255, 255, 255), nil, SMOOTH)
		part(nil, V3(14, 5, 8), at * CFrame.new(rngSet:NextNumber(-4, 4), 5, 0), C3(255, 255, 255), nil, SMOOTH)
		part(nil, V3(8, 4, 8), at * CFrame.new(rngSet:NextNumber(6, 12), -1, 1), C3(245, 250, 255), nil, SMOOTH)
	end
	set.WorldPivot = CFrame.new()
	set.Parent = world
	local function placeSet(feetY, radius)
		local s = math.max(radius / SET_R, 0.2)
		if math.abs(set:GetScale() - s) > 1e-3 then set:ScaleTo(s) end
		set:PivotTo(STAGE * CFrame.new(0, feetY, 0))
	end
	placeSet(0, SET_R)

	-- look (Mason 12-06: clean and polished) ----------------------------------------------------------------------------
	-- Rules from UI best practice: one spacing scale (multiples of 8), a small set of corner radii (14/16/24), a 60-30-10
	-- colour split (white surfaces, indigo for structure and selection, green only for the one main action), soft coloured
	-- shadows instead of black outlines, two fonts (Fredoka for headings, Builder Sans for small text), and every control
	-- reacting to hover and press.
	local TS = game:GetService("TweenService")
	local TOP = (ctx.compact and ctx.compact()) and 106 or 80 -- (Ted 12-14) phones: lower, so Roblox's top-bar buttons don't cover the Parts / Shape / Paint tabs
	local M = 24 -- outer margin
	local WHITE = Color3.new(1, 1, 1)
	local INDIGO = Color3.fromRGB(92, 100, 240)
	local INDIGO_D = Color3.fromRGB(56, 62, 170)
	local TEXT = Color3.fromRGB(40, 44, 112)
	local TEXT_SOFT = Color3.fromRGB(112, 120, 196)
	local RAIL = Color3.fromRGB(236, 239, 255)
	local SHADOW = Color3.fromRGB(44, 52, 150)
	local HEAD_FONT = Enum.Font.FredokaOne
	local BODY_FACE = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
	local selectTab, setCreate
	-- light and dark themes (Mason 12-06: dark mode toggle). Dark keeps saturated deep indigos, never black or grey.
	local THEMES = {
		light = {surfaceTop = WHITE, surfaceBottom = Color3.fromRGB(240, 243, 255), rail = RAIL, text = TEXT, textSoft = TEXT_SOFT, shadow = SHADOW, shadowAlpha = 0.78, cardShadowAlpha = 0.84,
			cardBase = WHITE, mixTop = 0.84, mixBottom = 0.5, noneTop = WHITE, noneBottom = Color3.fromRGB(232, 236, 255), noneStroke = Color3.fromRGB(205, 212, 255), scroll = INDIGO,
			hintBg = WHITE, secTop = WHITE, secBottom = Color3.fromRGB(234, 238, 255), secDepth = Color3.fromRGB(190, 198, 255), secText = INDIGO},
		dark = {surfaceTop = Color3.fromRGB(44, 48, 104), surfaceBottom = Color3.fromRGB(30, 32, 78), rail = Color3.fromRGB(54, 60, 126), text = Color3.fromRGB(236, 239, 255), textSoft = Color3.fromRGB(162, 170, 236), shadow = Color3.fromRGB(14, 16, 60), shadowAlpha = 0.55, cardShadowAlpha = 0.6,
			cardBase = Color3.fromRGB(40, 44, 98), mixTop = 0.74, mixBottom = 0.45, noneTop = Color3.fromRGB(62, 68, 140), noneBottom = Color3.fromRGB(46, 50, 108), noneStroke = Color3.fromRGB(88, 96, 186), scroll = Color3.fromRGB(150, 160, 255),
			hintBg = Color3.fromRGB(44, 48, 104), secTop = Color3.fromRGB(70, 78, 160), secBottom = Color3.fromRGB(52, 58, 128), secDepth = Color3.fromRGB(26, 28, 76), secText = Color3.fromRGB(236, 239, 255)},
	}
	local dark = player:GetAttribute("IncubatorDark") ~= false -- (Mason 12-06) dark mode is the default
	local T = dark and THEMES.dark or THEMES.light
	local function tween(o, t, goal, style)
		local tw = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), goal)
		tw:Play()
		return tw
	end
	local function text(parent, str, props)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1; l.Text = str; l.TextScaled = true; l.TextColor3 = TEXT; l.Font = HEAD_FONT
		for k, v in pairs(props or {}) do if k ~= "body" then l[k] = v end end
		if props and props.body then l.FontFace = BODY_FACE end
		l.Parent = parent
		return l
	end
	local small = ctx.uiScale and ctx.uiScale() < 0.9 -- phones and tablets: bigger tabs, X, dark mode, Clear and Random
	local ROW = small and 40 or 0 -- the 1 2 3 row is this much taller
	-- a rounded white surface with a soft coloured drop shadow; returns the holder (place and size it) and the face (fill it)
	local function surface(parent, props, radius, shadowOffset, shadowAlpha)
		local holder = K.new("Frame", parent, {BackgroundTransparency = 1, BorderSizePixel = 0})
		for k, v in pairs(props or {}) do holder[k] = v end
		local z = holder.ZIndex
		local sh = K.new("Frame", holder, {Name = "Shadow", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, shadowOffset or 6), BackgroundColor3 = SHADOW, BackgroundTransparency = shadowAlpha or 0.8, BorderSizePixel = 0, ZIndex = z})
		K.corner(sh, radius)
		local face = K.new("Frame", holder, {Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z + 1})
		K.corner(face, radius)
		return holder, face, sh
	end
	-- hover grows, press shrinks; the invisible hit area covers the whole holder so it never slides out from under the pointer
	local function pressable(holder, onClick)
		local sc = Instance.new("UIScale"); sc.Parent = holder
		local hit = K.new("TextButton", holder, {Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = holder.ZIndex + 20})
		hit.MouseEnter:Connect(function() tween(sc, 0.12, {Scale = 1.04}) end)
		hit.MouseLeave:Connect(function() tween(sc, 0.15, {Scale = 1}) end)
		hit.MouseButton1Down:Connect(function() tween(sc, 0.06, {Scale = 0.95}) end)
		hit.MouseButton1Up:Connect(function() tween(sc, 0.2, {Scale = 1}, Enum.EasingStyle.Back) end)
		hit.Activated:Connect(function() if onClick then onClick() end end)
		return hit, sc
	end

	-- left panel: part rail + fossil grid --------------------------------------------------------------------------------
	local palHolder, palFace, palShadow = surface(root, {Name = "Palette", Position = UDim2.fromOffset(M, TOP), Size = UDim2.new(0, LEFT_W - M, 1, -TOP - M), ZIndex = Z + 2}, 24, 8, 0.78)
	local pal = palHolder
	local palGrad = grad(palFace, WHITE, Color3.fromRGB(240, 243, 255))
	-- the part tabs share the full height of the rail (no dead space under them)
	local rail = K.new("Frame", palFace, {Name = "Rail", Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, 120, 1, -16), BackgroundColor3 = RAIL, BorderSizePixel = 0, ZIndex = Z + 4})
	K.corner(rail, 16)
	K.new("UIPadding", rail, {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8)})
	K.new("UIListLayout", rail, {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder})
	local tabs = {}
	for i, slot in ipairs(TABS) do
		local holder = K.new("Frame", rail, {Name = "Tab_" .. slot, Size = UDim2.new(1, 0, 1 / 6, -40 / 6), LayoutOrder = i, BackgroundTransparency = 1, ZIndex = Z + 5})
		local fill = K.new("Frame", holder, {Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = Z + 5})
		K.corner(fill, 14)
		grad(fill, Color3.fromRGB(124, 134, 255), Color3.fromRGB(84, 90, 232))
		local vp = newVp(holder, {Name = "Icon", Size = UDim2.new(1, -12, 1, -36), Position = UDim2.fromOffset(6, 6), ZIndex = Z + 6})
		local plus = text(holder, "+", {Name = "Plus", Size = UDim2.new(1, 0, 1, -48), Position = UDim2.fromOffset(0, 10), ZIndex = Z + 6, TextColor3 = TEXT_SOFT, Visible = false})
		local lab = text(holder, SLOT_LABEL[slot], {Name = "Label", Size = UDim2.new(1, -8, 0, 22), Position = UDim2.new(0, 4, 1, -27), ZIndex = Z + 6, body = true})
		pressable(holder, function() selectTab(slot) end)
		tabs[slot] = {holder = holder, fill = fill, vp = vp, plus = plus, label = lab}
	end
	local palTitle = text(palFace, "", {Name = "Title", Position = UDim2.fromOffset(144, 64 + ROW), Size = UDim2.new(1, -160, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z + 4})
	local palCount = text(palFace, "", {Name = "Count", Position = UDim2.fromOffset(144, 70 + ROW), Size = UDim2.new(1, -160, 0, 20), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = Z + 4, TextColor3 = TEXT_SOFT, body = true})
	local grid = K.new("ScrollingFrame", palFace, {Name = "Grid", Position = UDim2.fromOffset(136, 104 + ROW), Size = UDim2.new(1, -144, 1, -112 - ROW), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 4, ScrollBarImageColor3 = INDIGO, ZIndex = Z + 4})
	K.new("UIPadding", grid, {PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 16)})
	K.new("UIGridLayout", grid, {CellSize = UDim2.new(1 / 3, -8, 0, 120), CellPadding = UDim2.fromOffset(8, 12), SortOrder = Enum.SortOrder.LayoutOrder})
	local emptyNote = text(palFace, "", {Name = "Empty", Size = UDim2.new(1, -160, 0, 48), Position = UDim2.fromOffset(144, 112 + ROW), ZIndex = Z + 5, TextColor3 = TEXT_SOFT, TextWrapped = true, Visible = false, body = true})

	-- name and chips (income, bonus), centred above the creature ----------------------------------------------------------
	local info = K.new("Frame", root, {Name = "Info", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, LEFT_W / 2, 0, 20), Size = UDim2.fromOffset(640, 166), ZIndex = Z + 2})
	local title = text(info, "", {Name = "Title", Size = UDim2.new(1, 0, 0, 56), ZIndex = Z + 3, TextColor3 = WHITE})
	local titleStroke = Instance.new("UIStroke"); titleStroke.Color = INDIGO_D; titleStroke.Thickness = 3; titleStroke.Transparency = 0.1; titleStroke.Parent = title
	local chips = K.new("Frame", info, {Name = "Chips", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 40), ZIndex = Z + 3})
	K.new("UIListLayout", chips, {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder})
	local function chip(name, c1, c2, order, textColor)
		local f = K.new("Frame", chips, {Name = name, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 40), BackgroundColor3 = WHITE, BorderSizePixel = 0, LayoutOrder = order, ZIndex = Z + 3})
		K.corner(f, 20); grad(f, c1, c2)
		K.new("UIPadding", f, {PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20)})
		local l = text(f, "", {AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 40), TextScaled = false, TextSize = 28, TextColor3 = textColor, ZIndex = Z + 4})
		return f, l
	end
	local chipOf = {}
	for i, d in ipairs({{"Weight", Color3.fromRGB(120, 190, 255), Color3.fromRGB(60, 120, 240)}, {"Balance", Color3.fromRGB(255, 200, 90), Color3.fromRGB(245, 140, 40)}, {"Glide", Color3.fromRGB(130, 226, 150), Color3.fromRGB(40, 170, 110)}}) do
		local f, l = chip(d[1], d[2], d[3], i, WHITE)
		l.TextSize = small and 21 or 24; l.TextWrapped = false
		if small then local pad = f:FindFirstChildOfClass("UIPadding"); pad.PaddingLeft = UDim.new(0, 12); pad.PaddingRight = UDim.new(0, 12) end
		local st = Instance.new("UIStroke"); st.Color = INDIGO_D; st.Thickness = 1.5; st.Transparency = 0.3; st.Parent = l
		chipOf[d[1]] = {f = f, l = l}
	end
	local canDo = text(info, "", {Name = "CanDo", Position = UDim2.fromOffset(0, 108), Size = UDim2.new(1, 0, 0, 28), TextColor3 = WHITE, ZIndex = Z + 3})
	do local st = Instance.new("UIStroke"); st.Color = INDIGO_D; st.Thickness = 2; st.Parent = canDo end
	local hint = K.new("Frame", root, {Name = "Hint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, LEFT_W / 2, 1, -136), Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = Z + 2})
	K.corner(hint, 20); K.new("UIPadding", hint, {PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20)})
	local hintLabel = text(hint, "Drag to spin  \u{00B7}  Tap a part to change it", {AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 40), TextScaled = false, TextSize = 20, ZIndex = Z + 3, body = true})

	-- close (top right)
	local closeH, closeF, closeSh = surface(root, {Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -M, 0, TOP), Size = UDim2.fromOffset(small and 80 or 56, small and 80 or 56), ZIndex = Z + 3}, small and 40 or 28, 4, 0.75)
	local closeX = text(closeF, "X", {Size = UDim2.fromScale(0.46, 0.46), Position = UDim2.fromScale(0.27, 0.27), ZIndex = Z + 5, TextColor3 = INDIGO})
	pressable(closeH, function() D.leave() end)

	-- slide the panel and name in when the screen opens
	root:GetPropertyChangedSignal("Visible"):Connect(function()
		if not root.Visible then return end
		palHolder.Position = UDim2.fromOffset(M - 64, TOP)
		tween(palHolder, 0.4, {Position = UDim2.fromOffset(M, TOP)})
		info.Position = UDim2.new(0.5, LEFT_W / 2, 0, -12)
		tween(info, 0.4, {Position = UDim2.new(0.5, LEFT_W / 2, 0, 20)})
	end)

	-- state --------------------------------------------------------------------------------------------------------------
	-- CREATIVITY (Mason 12-08): the look being made (RS.BAA.Look: shape per part, paint, extras), which panel is open
	-- (parts / shape / paint), and the animal being restyled when the screen was opened from My Animals ("edit")
	local look = {}
	local draftLook = nil
	local mode = "parts"
	local editRec = nil
	local needRebuild, lastBuild = false, 0
	local partDrag = nil -- {input, last} while dragging the open part on the creature
	local editor, modeBar
	local pick = {} -- slot -> animal id (12-07: the look; fossils are picked automatically as fuel)
	local draft = nil -- (Mason 12-07) a design you closed without creating: it's still there next time
	local dirty = false -- did the player change anything since opening? (an untouched random body isn't a draft)
	local seen, seenInit = {}, false -- discovered animals you've already seen in the palette (the rest get a NEW badge)
	local selected = "head"
	local model, rig
	local yaw, yawVel, pitch, zoom = math.pi / 2 + 0.5, 0, 0.22, 1
	local camDist, camC, fitR, fitH, feetY = 10, Vector3.zero, 2, 2, 0
	local spun = false
	local create
	-- (12-12) the editor only offers the animals whose fossils are in the incubator right now (12-15: every fossil of
	-- each animal the design uses is used up). Restyling an animal you already own (editRec) is not limited.
	local function inTray(id)
		return true
	end
	local function found(id)
		local b = Net.state.book
		return b and b.found and b.found[id] == true and Animals.byId[id] ~= nil and not Animals.isGeode(id)
	end
	-- every discovered animal that has this part, in book order (layer, then the order inside the layer)
	local ORDER = {}
	for i, an in ipairs(Animals.list) do ORDER[an.id] = i end
	local function palette(slot)
		local out = {}
		for id in pairs((Net.state.book and Net.state.book.found) or {}) do
			if found(id) and Animals.hasSlot(id, slot) and ctx.owns(id, slot) then table.insert(out, id) end
		end
		-- (Mason 12-07) rarest first, then book order
		table.sort(out, function(x, y)
			local rx, ry = Config.RarityOrder[Animals.byId[x].rarity] or 1, Config.RarityOrder[Animals.byId[y].rarity] or 1
			if rx ~= ry then return rx > ry end
			return (ORDER[x] or 9999) < (ORDER[y] or 9999)
		end)
		return out
	end
	local TOTAL = {} -- how many animals in the whole game have each part
	for _, slot in ipairs(TABS) do
		local n = 0
		for _, an in ipairs(Animals.list) do if not Animals.isGeode(an.id) and Animals.hasSlot(an.id, slot) then n += 1 end end
		TOTAL[slot] = n
	end
	local function initSeen()
		if seenInit or not Net.state.book then return end
		seenInit = true
		for id in pairs(Net.state.book.found or {}) do seen[id] = true end
	end
	local function design()
		local d = {}
		for slot, id in pairs(pick) do
			if found(id) and Animals.hasSlot(id, slot) and ctx.owns(id, slot) then d[slot] = {a = id, s = 1} else pick[slot] = nil end
		end
		return d
	end
	-- the fossils this design would use and how many it needs
	local function fuelOf(d)
		local ids = Rules.ids(d)
		-- (Ted 12-15) every fossil of each animal in the design (Rules.usedFossils, same as the server)
		return {}, 0, ids
	end
	-- first time: the animals of the fossils you hold (most valuable first), so the tutorial's creature is ready to go
	-- a random creature from everything you've discovered (extras left empty now and then)
	-- (Mason 12-10) always a whole animal (body, head, legs, tail); the extras only when you hold enough fossils to
	-- also pay for them, so a random pick is buildable whenever a 4-part animal is
	local function fillRandom()
		pick = {}
		-- (Ted 12-15) a part costs nothing extra once its animal is in the design (one fossil per animal), so a random
		-- creature can always fill every part from the fossils you hold (was capped by the fossil count)
		local spare = 99
		local cap = 99
		for _, slot in ipairs(FILL_ORDER) do
			if cap <= 0 then break end
			local opts = palette(slot)
			local extra = (slot == "headAcc" or slot == "backAcc")
			local skip = extra and (spare <= 0 or math.random() < 0.35)
			if #opts > 0 and not skip then
				pick[slot] = opts[math.random(#opts)]
				if extra then spare -= 1 end
				cap -= 1
			end
		end
	end
	local function place(a, slot)
		if not Animals.hasSlot(a, slot) or not found(a) or not ctx.owns(a, slot) then K.sound("deny") return false end
		seen[a] = true
		if pick[slot] == a then return true end
		pick[slot] = a
		dirty = true
		D.pickCount = (D.pickCount or 0) + 1 -- (12-14) the incubator walkthrough watches this to see a part being chosen
		return true
	end

	local function hasPass() return false end
	local function openPassPop() end
	-- creativity panels and the PARTS / SHAPE / PAINT switch -----------------------------------------------------------
	local function hasPart(slot)
		if slot == "legs" or slot == "body" or slot == "head" or slot == "tail" or slot == "headAcc" or slot == "backAcc" then return pick[slot] ~= nil end
		return true
	end
	local function changed() dirty = true; needRebuild = true end
	editor = LookEditor.new({
		parent = palFace, position = UDim2.fromOffset(136, 64), size = UDim2.new(1, -144, 1, -72), Z = Z, player = player,
		theme = function() return T end, getLook = function() return look end, getSlot = function() return selected end,
		hasPart = hasPart, changed = changed, palette = palette, pieceOf = pieceOf, showIn = showIn, newVp = newVp,
		inset = function() local sg = root:FindFirstAncestorOfClass("ScreenGui"); return (sg and sg.IgnoreGuiInset) and -GuiService:GetGuiInset().Y or 0 end,
		toast = function(t, k) if ctx.Hud then ctx.Hud.toast(t, k) end end,
		buyPass = function(from) openPassPop(from or "locked") end,
	})
	modeBar = K.new("Frame", palFace, {Name = "Modes", Position = UDim2.fromOffset(136, 8), Size = UDim2.new(1, -144, 0, 48 + ROW), BackgroundColor3 = RAIL, BorderSizePixel = 0, ZIndex = Z + 4})
	K.corner(modeBar, 16)
	local modeBtns = {}
	local MODES = {{1, "1"}, {2, "2"}, {3, "3"}}
	local function setMode(md)
		if md == ctx.slot() then return end
		K.sound("click", 0.35)
		if not ctx.setSlot(md, design()) then return end
		pick = table.clone(ctx.current()); dirty = false
		if not found(pick[selected] or "") then selected = selected end
		D.refresh()
	end
	for i, mdef in ipairs(MODES) do
		local b = K.new("TextButton", modeBar, {Name = "Slot" .. mdef[1], Text = "", AutoButtonColor = false, Position = UDim2.new((i - 1) / 3, 4, 0, 4), Size = UDim2.new(1 / 3, -8, 1, -8), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = Z + 5})
		K.corner(b, 12)
		local g = K.new("UIGradient", b, {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(124, 134, 255), INDIGO)})
		local l = text(b, mdef[2], {Size = UDim2.new(1, -12, 0.6, 0), Position = UDim2.new(0, 6, 0.2, 0), ZIndex = Z + 6})
		b.Activated:Connect(function() setMode(mdef[1]) end)
		modeBtns[mdef[1]] = {b = b, l = l}
	end
	local function refreshModes()
		for _, mdef in ipairs(MODES) do
			local mb = modeBtns[mdef[1]]
			local on = ctx.slot() == mdef[1]
			mb.b.BackgroundTransparency = on and 0 or 1
			mb.l.TextColor3 = on and WHITE or T.text
		end
		modeBar.BackgroundColor3 = T.rail
	end

	-- preview --------------------------------------------------------------------------------------------------------------
	-- (12-22, Ted: the sliders flickered and moved the animal, so you couldn't tell what you were changing) While you
	-- shape a part: the creature holds one still pose (it used to restart in a random pose on every slider step, even
	-- mid-flight), the parts on screen are resized instead of replaced (Assembly.adopt), and the camera keeps its frame
	-- unless the creature outgrows it once you let go.
	local poseSeed = 1
	local framed = false
	local function shaping() return mode == "shape" or selected == "extras" end
	local function poseTime() return shaping() and 0 or os.clock() end
	local function rebuildPreview(d)
		if not d.body then
			if model then model:Destroy(); model = nil; rig = nil end
			framed = false
			return
		end
		local ids, real = {}, {}
		for _, slot in ipairs(SLOTS) do
			local id = d[slot] and d[slot].a
			if id then real[slot] = id; ensureKit(id)
			elseif slot == selected then id = GHOST end -- the open tab's empty part shows a white placeholder
			ids[slot] = id
		end
		local combo = Recipes.match(real) or false
		if look.x then for _, e in ipairs(look.x) do if type(e.a) == "string" then ensureKit(e.a) end end end
		local ok, m, r = pcall(Assembly.build, ids, {parts = partsF, combo = combo, look = look, seed = poseSeed})
		if not ok then warn("[BAA] preview failed: " .. tostring(m)) return end
		local oldModel = model
		model, rig = m, r
		local painted = Look.paint(model, look, rig)
		-- restyling a gem animal: show the gem unless "gem animals show my paint" is on
		local mat = editRec and type(editRec.m) == "table" and editRec.m.mat
		if mat and not (painted and look.g) and ctx.Visuals and ctx.Visuals.applyMaterial then pcall(ctx.Visuals.applyMaterial, model, mat, rig) end
		rig.still = shaping()
		local kept = oldModel and Assembly.adopt(oldModel, model, rig)
		if kept then
			model, rig = oldModel, kept
		else
			framed = false
		end
		do
			for _, c in ipairs(model:GetChildren()) do
				local sl = Look.slotOfTag(c.Name)
				local on = (selected == "extras" and sl == "extra" and c.Name == "Extra_" .. tostring(editor.selExtra)) or (selected ~= "extras" and sl == selected and mode == "shape")
				local had = c:FindFirstChild("PartOutline")
				if had and not on then had:Destroy() end
				if on and not had then
					local h = Instance.new("Highlight"); h.Name = "PartOutline"; h.FillTransparency = 1; h.OutlineColor = Color3.fromRGB(255, 220, 70); h.OutlineTransparency = 0; h.DepthMode = Enum.HighlightDepthMode.Occluded; h.Parent = c
				end
			end
		end
		for _, p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") then p.CanQuery = true end end -- (for tapping parts)
		Assembly.update(rig, STAGE * CFrame.Angles(0, yaw, 0), poseTime(), 0)
		model.Parent = world
		if oldModel and oldModel ~= model then oldModel:Destroy() end
		-- (12-11, Ted: changing the head or back extra "changes the whole overall size of the animal drastically") The
		-- camera and the set used to fit the box round everything, so a pair of dragon wings as a back extra (14 studs on
		-- a 4-stud chicken) pulled the camera ~3x further out and made the animal look a third the size. Now they fit the
		-- creature itself (Assembly.coreBox); extras can widen the frame by a fifth at most, and zoom shows the rest.
		local _, full = model:GetBoundingBox()
		local core, ccf = Assembly.coreBox(model)
		local coreR, fullR = math.max(core.X, core.Z) * 0.5, math.max(full.X, full.Z) * 0.5
		local newR, newH = math.min(fullR, coreR * 1.2) + 0.2, math.min(full.Y, core.Y * 1.2)
		if shaping() and framed then
			if editor.dragging() or partDrag then return end
			if newR <= fitR * 1.2 and newH <= fitH * 1.2 then return end
		end
		framed = shaping()
		feetY = ccf.Position.Y - STAGE.Y - core.Y / 2
		fitR, fitH = newR, newH
		placeSet(feetY, coreR * 0.84 + 0.5)
	end

	-- tap a piece of the creature -> its tab
	local function slotAtScreen(screen)
		if not model then return nil end
		local ray = workspace.CurrentCamera:ViewportPointToRay(screen.X, screen.Y) -- (screen is in viewport pixels)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = {model}
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
		if not hit then return nil end
		local inst = hit.Instance
		while inst and inst.Parent ~= model do inst = inst.Parent end
		if not inst then return nil end
		if string.sub(inst.Name, 1, 6) == "Extra_" then return "extras", tonumber(string.sub(inst.Name, 7)) end
		for slot, names in pairs(SLOT_MODELS) do for _, n in ipairs(names) do if inst.Name == n then return slot end end end
		return nil
	end

	local cards = {}
	local refreshPalette, preload
	local function refreshTabs()
		for _, slot in ipairs(TABS) do
			local tb = tabs[slot]
			local on = slot == selected
			tween(tb.fill, 0.18, {BackgroundTransparency = on and 0 or 1})
			tb.label.TextColor3 = on and WHITE or T.text
			tb.plus.TextColor3 = on and WHITE or T.textSoft
			local a = pick[slot]
			if a then
				showIn(tb.vp, pieceOf(a, slot), (slot == "head") and 1.65 or 1.35)
				tb.plus.Visible = false
			else
				showIn(tb.vp, nil)
				tb.plus.Visible = true
			end
		end
	end

	function D.refresh()
		initSeen()
		local d = design()
		rebuildPreview(d)
		local ids = Rules.ids(d)
		if d.body then
			local name = Naming.name(ids)
			title.Text = name
			local info2 = ctx.labels(ids)
			for k, c in pairs(chipOf) do c.f.Visible = true; c.l.Text = k .. ": " .. info2[k] end
			canDo.Text = info2.Lane
		else
			title.Text = "Pick a body"
			for _, c in pairs(chipOf) do c.f.Visible = false end
			canDo.Text = ""
		end
		refreshTabs()
		refreshPalette()
		setCreate()
	end

	-- palette cards for the open tab ---------------------------------------------------------------------------------
	local function card(order, colorTop, colorBottom, strokeColor, strokeW)
		local cell = K.new("Frame", grid, {BackgroundTransparency = 1, LayoutOrder = order, ZIndex = Z + 5})
		local sh = K.new("Frame", cell, {Name = "Shadow", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 4), BackgroundColor3 = T.shadow, BackgroundTransparency = T.cardShadowAlpha, BorderSizePixel = 0, ZIndex = Z + 5})
		K.corner(sh, 14)
		local face = K.new("Frame", cell, {Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = Z + 6})
		K.corner(face, 14); grad(face, colorTop, colorBottom)
		K.stroke(face, strokeW, strokeColor)
		return cell, face
	end
	local function badge(face, str, c1, c2)
		local b = K.new("Frame", face, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 22), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = Z + 8})
		K.corner(b, 11); grad(b, c1, c2)
		K.new("UIPadding", b, {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)})
		text(b, str, {AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 22), TextScaled = false, TextSize = 16, TextColor3 = WHITE, ZIndex = Z + 9, body = true})
	end
	local function addCard(cell, onClick, i)
		local _, sc = pressable(cell, onClick)
		-- a quick staggered pop-in
		sc.Scale = 0.86
		task.delay(math.min(i, 18) * 0.012, function() if sc.Parent then tween(sc, 0.28, {Scale = 1}, Enum.EasingStyle.Back) end end)
		table.insert(cards, cell)
	end
	function refreshPalette()
		for _, c in ipairs(cards) do c:Destroy() end
		cards = {}
		refreshModes()
		-- SHAPE, PAINT and the Extras tab draw their own controls
		local own = (mode ~= "parts") or selected == "extras"
		grid.Visible = not own; palTitle.Visible = not own; palCount.Visible = not own
		editor.mode = mode
		editor.frame.Position = (selected == "extras") and UDim2.fromOffset(136, 16) or UDim2.fromOffset(136, 64)
		editor.frame.Size = (selected == "extras") and UDim2.new(1, -144, 1, -24) or UDim2.new(1, -144, 1, -72)
		editor.show(own)
		if own then emptyNote.Visible = false; editor.refresh() return end
		palTitle.Text = SLOT_LABEL[selected]
		local order = {}
		for _, id in ipairs(palette(selected)) do table.insert(order, {a = id}) end
		palCount.Text = #order .. " / " .. (TOTAL[selected] or #order)
		local cur = pick[selected]
		-- optional parts can be left empty
		if selected ~= "body" then
			local on = cur == nil
			local cell, face = card(0, T.noneTop, T.noneBottom, on and INDIGO or T.noneStroke, on and 3 or 2)
			local ring = K.new("Frame", face, {Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), BackgroundTransparency = 1, ZIndex = Z + 7})
			K.corner(ring, 20); K.stroke(ring, 3, T.textSoft)
			K.new("Frame", ring, {Size = UDim2.new(1.1, 0, 0, 3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = -45, BackgroundColor3 = T.textSoft, BorderSizePixel = 0, ZIndex = Z + 7})
			text(face, "None", {Size = UDim2.new(1, -12, 0, 18), Position = UDim2.new(0, 6, 1, -32), ZIndex = Z + 7, TextColor3 = T.text, body = true})
			if on then badge(face, "Using", Color3.fromRGB(124, 134, 255), INDIGO) end
			addCard(cell, function()
				if pick[selected] then pick[selected] = nil; dirty = true; K.sound("click"); D.refresh() end
			end, 0)
		end
		for i, g in ipairs(order) do
			local an = Animals.byId[g.a]
			local rc = CARD_BASE[an.rarity] or Config.RarityColor[an.rarity]
			local on = g.a == cur
			-- pale tint of the rarity colour fading into a stronger pastel; the outline and bottom bar carry the rarity
			local cell, face = card(i, rc:Lerp(T.cardBase, T.mixTop), hsv(rc, 0.02, -0.1, 1):Lerp(T.cardBase, T.mixBottom), on and (dark and Color3.fromRGB(170, 178, 255) or INDIGO) or hsv(rc, 0, -0.15, 1):Lerp(T.cardBase, 0.3), on and 3 or 2)
			local bar = K.new("Frame", face, {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -24, 0, 4), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = Z + 7})
			K.corner(bar, 2)
			K.new("UIGradient", bar, {Color = ColorSequence.new(hsv(rc, -0.03, 0, 1), hsv(rc, 0.05, 0.1, 0.92))})
			local vp = newVp(face, {Size = UDim2.new(1, -8, 1, -40), Position = UDim2.fromOffset(4, 4), ZIndex = Z + 7})
			showIn(vp, pieceOf(g.a, selected), (selected == "head") and 1.8 or 1.45) -- (12-07) heads got cropped: a bit further back
			text(face, an.name, {Size = UDim2.new(1, -12, 0, 18), Position = UDim2.new(0, 6, 1, -32), ZIndex = Z + 7, TextColor3 = T.text, body = true})
			if on then badge(face, "Using", Color3.fromRGB(124, 134, 255), INDIGO)
			elseif not seen[g.a] then badge(face, "NEW!", Color3.fromRGB(255, 120, 170), Color3.fromRGB(255, 70, 110)) end
			addCard(cell, function()
				if place(g.a, selected) then K.sound("click"); D.refresh() end
			end, i)
		end
		-- parts you don't have yet: a dark shape and where it comes from
		local n = #order
		for _, an in ipairs(Animals.list) do
			if found(an.id) and Animals.hasSlot(an.id, selected) and not ctx.owns(an.id, selected) then
				n += 1
				local cell, face = card(n, T.noneTop, T.noneBottom, T.noneStroke, 2)
				local vp = newVp(face, {Size = UDim2.new(1, -8, 1, -40), Position = UDim2.fromOffset(4, 4), ZIndex = Z + 7, ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.45})
				showIn(vp, pieceOf(an.id, selected), (selected == "head") and 1.8 or 1.45)
				text(face, ctx.lock(an.id), {Size = UDim2.new(1, -8, 0, 18), Position = UDim2.new(0, 4, 1, -30), ZIndex = Z + 7, TextColor3 = T.text, body = true})
				addCard(cell, function() K.sound("deny"); ctx.Hud.toast(ctx.lock(an.id) .. "!", "warn") end, n)
			end
		end
		emptyNote.Visible = n == 0
		if #order == 0 then
			emptyNote.Text = "No " .. string.lower(SLOT_LABEL[selected]) .. " yet. Ride farther to win one!"
			emptyNote.Position = UDim2.fromOffset(144, selected ~= "body" and 248 or 112)
		end
	end

	function selectTab(slot)
		if selected == slot then return end
		selected = slot
		K.sound("click", 0.35)
		D.refresh()
	end

	-- bottom buttons: one pill shape in two weights (green CREATE is the only strong colour on the screen) ---------------
	local function pill(name, label, size, pos, onClick)
		local holder = K.new("Frame", root, {Name = name, AnchorPoint = Vector2.new(1, 1), Position = pos, Size = size, BackgroundTransparency = 1, ZIndex = Z + 3})
		local r = math.floor(size.Y.Offset / 2)
		local depth = K.new("Frame", holder, {Name = "Depth", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 6), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = Z + 3})
		K.corner(depth, r)
		local face = K.new("Frame", holder, {Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = Z + 4})
		K.corner(face, r)
		local fg = grad(face, WHITE, WHITE)
		local l = text(face, label, {Size = UDim2.new(1, -32, 0.46, 0), Position = UDim2.new(0, 16, 0.27, 0), ZIndex = Z + 5})
		local stroke = Instance.new("UIStroke"); stroke.Thickness = 2; stroke.Parent = l
		pressable(holder, onClick)
		local b = {holder = holder, label = l, face = face}
		function b.style(c1, c2, depthColor, textColor, strokeColor)
			fg.Color = ColorSequence.new(c1, c2)
			depth.BackgroundColor3 = depthColor
			l.TextColor3 = textColor
			stroke.Color = strokeColor or textColor
			stroke.Transparency = strokeColor and 0.2 or 1
		end
		return b
	end
	create = pill("Create", "DONE", UDim2.fromOffset(280, 80), UDim2.new(1, -M, 1, -M - 6), function()
		D.done()
	end)
	function D.done()
		if create.kind ~= "go" then K.sound("deny") return end
		K.sound("click")
		local sent = {}
		for s, d in pairs(design()) do sent[s] = d.a; seen[d.a] = true end
		local ok, why = ctx.apply(sent)
		if ok then dirty = false; panel.close() else K.sound("deny"); ctx.Hud.toast(why or "Couldn't use that", "warn") end
	end
	-- X keeps what you made, like DONE. Only an animal without a body is dropped, because it can't ride.
	function D.leave() if dirty and pick.body then D.done() else panel.close() end end
	ctx.leave = D.leave; ctx.selected = function() return selected end
	local rnd = pill("Random", "Random", UDim2.fromOffset(152, small and 80 or 64), UDim2.new(1, -M - 296, 1, -M - 6), function()
		K.sound("click"); fillRandom(); dirty = true; D.refresh()
	end)
	-- (Mason 12-10) CLEAR: empty every slot, to build your own from scratch (next to RANDOM)
	local clr = pill("Clear", "Clear", UDim2.fromOffset(124, small and 80 or 64), UDim2.new(1, -M - 296 - 152 - 12, 1, -M - 6), function()
		K.sound("click"); pick = {}; dirty = true; selected = "body"; D.refresh()
	end)
	clr.style(Color3.fromRGB(255, 140, 140), Color3.fromRGB(230, 80, 90), Color3.fromRGB(160, 40, 55), WHITE, Color3.fromRGB(130, 30, 45))

	-- dark mode toggle (left of the close button): a moon in light mode, a sun in dark mode
	local modeH, modeF, modeSh = surface(root, {Name = "DarkMode", AnchorPoint = Vector2.new(1, 0), Position = small and UDim2.new(1, -M, 0, TOP + 92) or UDim2.new(1, -M - 56 - 12, 0, TOP), Size = UDim2.fromOffset(small and 80 or 56, small and 80 or 56), ZIndex = Z + 3}, small and 40 or 28, 4, 0.75)
	local orb = K.new("Frame", modeF, {Name = "Orb", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = Color3.fromRGB(255, 200, 60), BorderSizePixel = 0, ZIndex = Z + 5})
	K.corner(orb, 13)
	local bite = K.new("Frame", modeF, {Name = "Bite", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 8, 0.5, -6), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = Z + 6})
	K.corner(bite, 11)
	local rays = K.stroke(orb, 3, Color3.fromRGB(255, 150, 60))
	local function applyTheme()
		palGrad.Color = ColorSequence.new(T.surfaceTop, T.surfaceBottom)
		for _, sh in ipairs({palShadow, closeSh, modeSh}) do sh.BackgroundColor3 = T.shadow; sh.BackgroundTransparency = T.shadowAlpha end
		rail.BackgroundColor3 = T.rail
		palTitle.TextColor3 = T.text; palCount.TextColor3 = T.textSoft; emptyNote.TextColor3 = T.textSoft
		grid.ScrollBarImageColor3 = T.scroll
		hint.BackgroundColor3 = T.hintBg; hintLabel.TextColor3 = T.text
		closeF.BackgroundColor3 = T.surfaceTop; closeX.TextColor3 = dark and T.text or INDIGO
		modeF.BackgroundColor3 = T.surfaceTop
		bite.BackgroundColor3 = T.surfaceTop
		bite.Visible = not dark -- moon in light mode
		rays.Transparency = dark and 0 or 1 -- sun (with a ring) in dark mode
		for _, b in ipairs({rnd}) do b.style(T.secTop, T.secBottom, T.secDepth, T.secText, nil) end
	end
	pressable(modeH, function()
		dark = not dark
		T = dark and THEMES.dark or THEMES.light
		player:SetAttribute("IncubatorDark", dark)
		K.sound("click")
		applyTheme()
		D.refresh()
	end)
	applyTheme()

	ctx.dev.incDark = function(on) if on ~= nil and on ~= dark then dark = on; T = dark and THEMES.dark or THEMES.light; applyTheme(); D.refresh() end return dark end
	function setCreate()
		if not pick.body then
			create.kind = "nobody"; create.label.Text = "Add a body"
			create.style(Color3.fromRGB(200, 206, 255), Color3.fromRGB(166, 174, 246), Color3.fromRGB(126, 134, 222), WHITE, Color3.fromRGB(104, 112, 200))
		else
			create.kind = "go"; create.label.Text = "DONE"
			create.style(Color3.fromRGB(122, 236, 112), Color3.fromRGB(38, 188, 90), Color3.fromRGB(26, 138, 70), WHITE, Color3.fromRGB(22, 118, 60))
		end
	end

	-- spin, tilt, zoom and tap on the stage --------------------------------------------------------------------------
	local function pointerPos(input)
		if input and input.UserInputType == Enum.UserInputType.Touch then
			return Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset()
		end
		return UIS:GetMouseLocation()
	end
	local spin -- {input, last, moved}
	vpf.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		if spin or partDrag then return end
		local p = pointerPos(input)
		if rig and (mode == "shape" or selected == "extras") then
			local sl, xi = slotAtScreen(p)
			local lim = sl and Look.LIMIT[sl]
			if sl == selected and ((sl == "extras" and xi and xi == editor.selExtra) or (lim and lim.y)) then
				partDrag = {input = input, last = p, moved = 0, xi = xi}
				return
			end
			if sl == "extras" and xi and selected == "extras" then editor.selExtra = xi; editor.refresh(); needRebuild = true end
		end
		spin = {input = input, last = p, moved = 0}
		yawVel = 0
	end)
	vpf.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			zoom = math.clamp(zoom - input.Position.Z * 0.1, 0.6, 1.7)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if partDrag and rig then
			local isMove = input.UserInputType == Enum.UserInputType.MouseMovement or (input.UserInputType == Enum.UserInputType.Touch and input == partDrag.input)
			if not isMove then return end
			local p = pointerPos(input)
			local d = p - partDrag.last
			partDrag.last = p
			partDrag.moved += d.Magnitude
			-- screen pixels -> stage studs at the creature's distance -> the creature's own frame -> socket radii
			local vy = workspace.CurrentCamera.ViewportSize.Y
			local wpp = 2 * (camDist or 10) * math.tan(math.rad(cam.FieldOfView) / 2) / math.max(vy, 1)
			local wd = cam.CFrame.RightVector * (d.X * wpp) - cam.CFrame.UpVector * (d.Y * wpp)
			local ld = CFrame.Angles(0, yaw, 0):VectorToObjectSpace(wd) / math.max(rig.SR or 1, 0.05) * 0.6 -- (playtest: full speed felt twitchy)
			if selected == "extras" then
				local e = look.x and look.x[partDrag.xi]
				if e then
					local L = Look.EXTRA_LIMIT
					e.x = math.clamp((e.x or 0) + ld.X, L.x[1], L.x[2]); e.y = math.clamp((e.y or 0) + ld.Y, L.y[1], L.y[2]); e.z = math.clamp((e.z or 0) - ld.Z, L.z[1], L.z[2])
				end
			else
				local lim = Look.LIMIT[selected]
				look.t = look.t or {}; look.t[selected] = look.t[selected] or {}
				local t = look.t[selected]
				t.y = math.clamp((t.y or 0) + ld.Y, lim.y[1], lim.y[2])
				t.z = math.clamp((t.z or 0) - ld.Z, lim.z[1], lim.z[2])
			end
			dirty = true; needRebuild = true
			return
		end
		if not spin then return end
		local isMove = input.UserInputType == Enum.UserInputType.MouseMovement or (input.UserInputType == Enum.UserInputType.Touch and input == spin.input)
		if not isMove then return end
		local p = pointerPos(input)
		local d = (p - spin.last) / math.max(ctx.uiScale(), 0.01)
		spin.last = p
		spin.moved += d.Magnitude
		yaw += d.X * 0.011
		yawVel = d.X * 0.011
		pitch = math.clamp(pitch + d.Y * 0.005, 0.02, 0.8)
		if spin.moved > 12 and not spun then spun = true; hint.Visible = false end
	end)
	UIS.InputEnded:Connect(function(input)
		if partDrag then
			if input.UserInputType == Enum.UserInputType.MouseButton1 or (input.UserInputType == Enum.UserInputType.Touch and input == partDrag.input) then
				partDrag = nil
				editor.refresh() -- (the sliders catch up)
			end
			return
		end
		if not spin then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or (input.UserInputType == Enum.UserInputType.Touch and input == spin.input) then
			local sp = spin
			spin = nil
			if sp.moved < 10 then
				yawVel = 0
				local slot = slotAtScreen(pointerPos(input))
				if slot then selectTab(slot) end
			end
		end
	end)
	local pinch0
	UIS.TouchPinch:Connect(function(_, scale, _, state)
		if not panel.isOpen then return end
		if state == Enum.UserInputState.Begin then pinch0 = zoom
		elseif pinch0 then zoom = math.clamp(pinch0 / math.max(scale, 0.05), 0.6, 1.7) end
		if state == Enum.UserInputState.End then pinch0 = nil end
	end)

	-- load the meshes of every animal you've discovered, so the cards don't pop in empty the first time
	local preloaded = {}
	function preload()
		local list = {}
		for id in pairs((Net.state.book and Net.state.book.found) or {}) do
			if not preloaded[id] and found(id) then
				preloaded[id] = true
				local src = RS.FossilParts:FindFirstChild(id)
				if src then table.insert(list, src) end
			end
		end
		if #list > 0 then task.spawn(function()
			pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
			if panel.isOpen then refreshPalette(); refreshTabs() end
		end) end
	end

	-- open / close ---------------------------------------------------------------------------------------------------
	function panel.open()
		if panel.isOpen then return end
		panel.isOpen = true
		root.Visible = true
		-- (12-07) take the real camera to the stage (restored on close)
		local rc = workspace.CurrentCamera
		stageSaved = {camType = rc.CameraType, fov = rc.FieldOfView, cf = rc.CFrame, clock = Lighting.ClockTime}
		world.Parent = workspace
		pcall(function() GuiService.TouchControlsEnabled = false end) -- (the phone jump button would sit on CREATE)
		-- (12-06) the custom Hotbar is hidden below with the side buttons
		-- (Mason 12-06) the HUD's side buttons could be clicked through the incubator: hide them while it's open
		D.hiddenHud = {}
		local sg = root:FindFirstAncestorOfClass("ScreenGui")
		for _, n in ipairs({"ShopButton", "IndexButton", "DailyButton", "AnimalsButton", "Hotbar"}) do
			local b = sg and sg:FindFirstChild(n, true)
			if b and b:IsA("GuiObject") and b.Visible then b.Visible = false; table.insert(D.hiddenHud, b) end
		end
		-- (12-07) the stage is the real 3D view now, not an opaque frame, so hide the rest of the HUD layers behind it
		-- (backpack count, depth meter, music button...); toasts stay so warnings still show
		for _, c in ipairs(root.Parent:GetChildren()) do
			if c ~= root and c.Name ~= "Toasts" and c:IsA("GuiObject") and c.Visible then c.Visible = false; table.insert(D.hiddenHud, c) end
		end
		K.sound("open")
		initSeen()
		-- (Mason 12-07) an unfinished design comes back; otherwise start from a random body (the very first time, the
		-- tutorial's fossils are already placed so it's one press)
		pick = table.clone(ctx.current()); look = {}; mode = "parts"; dirty = false
		preload()
		selected = ctx.startSlot or "head"
		ctx.opened(true)
		yaw, yawVel, pitch, zoom = math.pi / 2 + 0.5, 0, 0.22, 1
		D.refresh()
		camDist = nil
	end
	function panel.close()
		if not panel.isOpen then return end
		panel.isOpen = false
		root.Visible = false
		partDrag = nil
		pcall(function() GuiService.TouchControlsEnabled = true end)
		for _, b in ipairs(D.hiddenHud or {}) do b.Visible = true end
		D.hiddenHud = nil
		spin = nil
		K.sound("close")
		if model then model:Destroy(); model = nil; rig = nil end
		world.Parent = nil
		local rc = workspace.CurrentCamera
		rc.CameraType = (stageSaved.camType ~= Enum.CameraType.Scriptable) and stageSaved.camType or Enum.CameraType.Custom
		rc.FieldOfView = stageSaved.fov or 70
		if stageSaved.cf then rc.CFrame = stageSaved.cf end
		if stageSaved.clock then Lighting.ClockTime = stageSaved.clock end
		ctx.opened(false)
	end
	ctx.dev.place = function(a, slot) local ok = place(a, slot); D.refresh(); return ok end
	ctx.dev.pick = function() return table.clone(pick) end
	ctx.dev.tab = function(slot) if slot then selected = slot; D.refresh() end return selected end
	ctx.dev.refresh = function() D.refresh() end
	ctx.dev.palette = palette
	ctx.dev.random = function() fillRandom(); D.refresh() end
	D.panel = panel
	ctx.dev.markNew = function(id) seen[id] = nil end
	RunService.RenderStepped:Connect(function(dt)
		if not panel.isOpen then return end
		if not spin and math.abs(yawVel) > 0.0005 then
			yaw += yawVel
			yawVel *= math.exp(-dt * 5)
		end
		local hatching = false
		local draggingNow = editor.dragging() or partDrag ~= nil
		if D.wasDragging and not draggingNow then needRebuild = true end -- (let go: check the creature still fits the view)
		D.wasDragging = draggingNow
		if needRebuild and not hatching and os.clock() - lastBuild > 0.06 then -- (look edits rebuild the preview at most ~16 times a second)
			needRebuild = false; lastBuild = os.clock()
			rebuildPreview(design())
		end
		if rig then rig.still = shaping(); Assembly.update(rig, STAGE * CFrame.Angles(0, yaw, 0), poseTime(), 0) end
		if Lighting.ClockTime ~= 11.4 then stageSaved.clock = Lighting.ClockTime; Lighting.ClockTime = 11.4 end -- (always daytime in here)
		-- frame the creature in the space right of the palette, a little low so the name above stays clear
		local realCam = workspace.CurrentCamera
		local size = realCam.ViewportSize
		if size.X < 1 or size.Y < 1 then return end
		local t = math.tan(math.rad(cam.FieldOfView) / 2)
		local leftPx = hatching and 0 or math.clamp(pal.AbsolutePosition.X + pal.AbsoluteSize.X + GuiService:GetGuiInset().X, 0, size.X * 0.6)
		local free = math.max(size.X - leftPx, 1)
		local aspectFree = free / size.Y
		local need = math.max(fitR / (t * aspectFree * 0.8), (fitH * 0.5 + 0.4) / (t * 0.6)) * 1.1 + 0.6
		local goal = need * zoom
		if not camDist then camDist = goal end
		local a = math.min(1, dt * 9)
		camDist += (goal - camDist) * a
		local target = V3(0, feetY + fitH * 0.5, 0)
		camC = camC:Lerp(target, a)
		local look = CFrame.lookAt(camC + V3(0, math.sin(pitch), math.cos(pitch)) * camDist, camC)
		local ox = ((leftPx + size.X) / 2) / size.X * 2 - 1
		local oy = hatching and 0.3 or -0.04 -- (the hatch screen has its buttons along the bottom: the creature sits higher)
		cam.CFrame = look + look.RightVector * (-ox * t * (size.X / size.Y) * camDist) + look.UpVector * (-oy * t * camDist)
		realCam.CameraType = Enum.CameraType.Scriptable
		realCam.FieldOfView = cam.FieldOfView
		realCam.CFrame = STAGE * cam.CFrame
	end)
end

return D
