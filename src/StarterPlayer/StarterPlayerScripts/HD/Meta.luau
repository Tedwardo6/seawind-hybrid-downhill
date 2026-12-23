--!nonstrict
-- Everything around the ride: goals, coins, upgrades, the daily hill, the shop screen and other players' flags.
-- Each piece only exists when its switch in Config.Features is on.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local HD = RS:WaitForChild("HD")
local K = require(RS.BAA.UIKit)
local Animals = require(RS.BAA.Animals)
local Config, Progress = require(HD.Config), require(HD.Progress)
local F = Config.Features
local Meta = {}
local SLOT = {head = "head", body = "body", legs = "legs", tail = "tail", headAcc = "head extra", backAcc = "back extra"}
local UP = {launch = {"LAUNCH POWER", "A longer protected start"}, tough = {"TOUGHNESS", "Survive more hits"}, repair = {"REPAIR", "Clean riding regrows a part"}}
local function comma(n) local s = tostring(math.floor(n)); while true do local r, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2"); s = r; if k == 0 then return s end end end
function Meta.partName(key) local slot, id = key:match("^([^:]+):(.+)$"); local an = Animals.byId[id]; return (an and an.name or id) .. " " .. SLOT[slot] end

function Meta.new(player, api)
	local hud, C = api.hud, K.Colors
	local mid = Vector2.new(0.5, 0)
	local goal = K.label(hud, "", {Name = "Goal", Size = UDim2.fromOffset(340, 20), Position = UDim2.new(0.5, 0, 0, 90), AnchorPoint = mid, StrokeThickness = 3, Visible = false})
	local reward = K.label(hud, "", {Name = "Reward", Size = UDim2.fromOffset(520, 28), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), StrokeThickness = 3, TextColor3 = C.yellow, Visible = false})
	local coins = K.label(hud, "", {Name = "Coins", Size = UDim2.fromOffset(190, 30), Position = UDim2.new(0.5, 0, 0, 212), AnchorPoint = mid, StrokeThickness = 3, TextColor3 = C.yellow, Visible = false})
	local warnL = K.label(hud, "", {Name = "SaveNote", Size = UDim2.fromOffset(420, 20), Position = UDim2.new(0.5, 0, 0, 114), AnchorPoint = mid, StrokeThickness = 3, TextColor3 = C.orange, Visible = false})
	local function saveNote()
		local t = player:GetAttribute("Loading") and "Loading your hybrids..." or player:GetAttribute("NotSaving") and "Your progress isn't loading. Nothing you do now is saved." or ""
		warnL.Text = t; warnL.Visible = t ~= ""
	end
	player:GetAttributeChangedSignal("Loading"):Connect(saveNote); player:GetAttributeChangedSignal("NotSaving"):Connect(saveNote); saveNote()

	-- one window at a time, over a dim sheet that swallows taps
	local dim = K.new("TextButton", hud, {Name = "Dim", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Visible = false, ZIndex = 40})
	local open
	local function close() local was = open; if open then open.Visible = false; open = nil end; dim.Visible = false; if was then api.focus() end end
	api.closeWindow = close
	function api.inWindow(o) return not open or o:IsDescendantOf(open) end
	function api.window() -- the first button in the open window, for a gamepad
		if not open then return nil end
		for _, n in ipairs({"Go", "Buy", "Close"}) do local b = open:FindFirstChild(n, true); if b then return b:FindFirstChild("Hit") end end
		return nil
	end
	dim.Activated:Connect(close)
	local function window(name, title, w, h)
		local f = K.new("TextButton", dim, {Name = name, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 16), BackgroundColor3 = C.panel, Visible = false, ZIndex = 41})
		K.corner(f, 16); K.stroke(f, 4)
		K.label(f, title, {Name = "Title", Size = UDim2.new(1, -90, 0, 32), Position = UDim2.fromOffset(18, 10), TextXAlignment = Enum.TextXAlignment.Left, StrokeThickness = 3, ZIndex = 42})
		K.button(f, {name = "Close", text = "X", color = C.red, size = UDim2.fromOffset(48, 48), position = UDim2.new(1, -6, 0, 4), anchor = Vector2.new(1, 0), z = 43, plain = true, onClick = close})
		return f
	end
	local function show(f) close(); f.Visible = true; dim.Visible = true; open = f; api.focus() end

	-- upgrades: they belong to the player, so changing the hybrid never costs progress
	local upWin, upRows = nil, {}
	if F.Upgrades then
		upWin = window("Upgrades", "UPGRADES", 520, 276)
		for i, k in ipairs(Progress.Upgrades) do
			local row = K.new("Frame", upWin, {Name = k, Size = UDim2.new(1, -28, 0, 66), Position = UDim2.fromOffset(14, 56 + (i - 1) * 71), BackgroundColor3 = C.card, ZIndex = 42})
			K.corner(row, 12)
			K.label(row, UP[k][1], {Size = UDim2.fromOffset(200, 26), Position = UDim2.fromOffset(12, 7), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43})
			K.label(row, UP[k][2], {Size = UDim2.fromOffset(200, 18), Position = UDim2.fromOffset(12, 38), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, StrokeThickness = 2})
			local lv = K.label(row, "", {Name = "Level", Size = UDim2.fromOffset(96, 22), Position = UDim2.fromOffset(222, 22), ZIndex = 43})
			local busy = false
			local b
			b = K.button(row, {name = "Buy", text = "", size = UDim2.fromOffset(150, 54), position = UDim2.new(1, -8, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 43, onClick = function()
				if busy then return end
				busy = true
				local ok, why = api.call:InvokeServer("buy", k)
				busy = false
				if ok then K.sound("buy") else K.sound("deny"); if why == "Not enough coins" then b.setText("Ride for more!"); task.delay(1, function() Meta.refresh() end) end end
			end})
			upRows[k] = {lv = lv, b = b}
		end
	end
	-- the shop is a picture until Ted makes the products
	local shopWin
	if F.Shop then
		shopWin = window("Shop", "SHOP", 560, 250)
		for i, n in ipairs({"Trails", "Paint", "More hybrid slots"}) do
			local c = K.new("Frame", shopWin, {Size = UDim2.fromOffset(168, 160), Position = UDim2.fromOffset(18 + (i - 1) * 178, 64), BackgroundColor3 = C.card, ZIndex = 42})
			K.corner(c, 12)
			K.label(c, n, {Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 34), ZIndex = 43})
			K.label(c, "Coming soon", {Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 92), TextColor3 = C.yellow, ZIndex = 43})
		end
	end
	-- the hill of the day
	local dayWin, dayList, dayPart, dayGo
	if F.Daily then
		dayWin = window("Daily", "TODAY'S HILL", 540, 300)
		dayPart = K.label(dayWin, "", {Size = UDim2.new(1, -36, 0, 20), Position = UDim2.fromOffset(18, 52), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, StrokeThickness = 2})
		dayList = K.new("Frame", dayWin, {Size = UDim2.fromOffset(300, 206), Position = UDim2.fromOffset(18, 80), BackgroundColor3 = C.card, ZIndex = 42}); K.corner(dayList, 12)
		dayGo = K.button(dayWin, {name = "Go", text = "", size = UDim2.fromOffset(186, 70), position = UDim2.new(1, -18, 1, -18), anchor = Vector2.new(1, 1), z = 43, onClick = function(b)
			b.setEnabled(false)
			local s = api.state()
			local ok = api.call:InvokeServer("track", s.daily and "main" or "daily")
			b.setEnabled(true)
			if ok then close() else K.sound("deny") end
		end})
	end
	local function openDaily()
		local s = api.state()
		dayGo.setText(s.daily and "BACK TO THE HILL" or "RIDE IT")
		dayPart.Text = s.dailyPart and "Today everyone can use: " .. Meta.partName(s.dailyPart) or "Same hill for everyone. Upgrades are off here."
		if s.daily then dayPart.Text = "Changes to your hybrid on this hill aren't kept." end
		show(dayWin)
		local list = api.call:InvokeServer("top")
		for _, c in ipairs(dayList:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end
		if type(list) ~= "table" or #list == 0 then K.label(dayList, "Nobody yet. Be the first!", {Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 90), ZIndex = 43}) return end
		for i, e in ipairs(list) do
			K.label(dayList, i .. ". " .. e.name, {Size = UDim2.fromOffset(200, 17), Position = UDim2.fromOffset(10, 4 + (i - 1) * 20), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43, StrokeThickness = 2})
			K.label(dayList, comma(e.dist), {Size = UDim2.fromOffset(70, 17), Position = UDim2.fromOffset(220, 4 + (i - 1) * 20), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 43, StrokeThickness = 2})
		end
	end
	local side = {}
	local function sideButton(name, text, color, onClick) table.insert(side, K.button(hud, {name = name, text = text, color = color, size = UDim2.fromOffset(132, 50), position = UDim2.new(0, 16, 1, -28 - #side * 58), anchor = Vector2.new(0, 1), onClick = onClick})) end
	if upWin then sideButton("UpgradesButton", "UPGRADES", C.orange, function() show(upWin) end) end
	if dayWin then sideButton("DailyButton", "DAILY HILL", C.purple, openDaily) end
	if shopWin then sideButton("ShopButton", "SHOP", C.yellow, function() show(shopWin) end) end

	local phase = "wait"
	function Meta.refresh()
		local s = api.state(); if not s then return end
		local calm = phase == "ready" or phase == "done"
		coins.Position = phase == "ready" and UDim2.new(0.5, 0, 1, -146) or UDim2.new(0.5, 0, 1, -138)
		coins.Visible = F.Coins and calm and s.runs > 0; coins.Text = comma(s.coins) .. " coins"
		for _, b in ipairs(side) do b.root.Visible = phase == "ready" and s.step >= 2 end
		if upWin and phase == "done" and s.step >= 2 and s.coins >= s.cost and math.min(s.up.launch, s.up.tough, s.up.repair) < Config.Economy.maxLevel then side[1].root.Visible = true end -- GO AGAIN skips the ramp
		local path = api.path()
		local g = ""
		if s.daily then g = "TODAY'S HILL"
		elseif F.Unlocks and s.zone < 3 then g = ("%s studs to the %s"):format(comma(math.max(1, path.length / 3 * s.zone - s.best)), Progress.Zones[s.zone + 1])
		elseif F.Unlocks then g = s.best >= path.length - 60 and "YOU REACHED THE FINISH!" or ("%s studs to the finish"):format(comma(math.max(1, path.length - s.best))) end
		goal.Text = g; goal.Visible = calm and g ~= "" and s.runs > 0
		if upWin then
			upWin.Title.Text = "UPGRADES   " .. comma(s.coins) .. " coins"
			for k, r in pairs(upRows) do
				local lv = s.up[k]
				r.lv.Text = "Level " .. lv
				if lv >= Config.Economy.maxLevel then r.b.setText("MAX"); r.b.setEnabled(false)
				else r.b.setText(comma(s.cost) .. " coins"); r.b.setColor(s.coins >= s.cost and C.green or C.grey) end
			end
		end
	end
	function api.onState() Meta.refresh() end
	local passed, zoneNow = {}, 1
	function api.onPhase(p)
		if p == "ride" and phase ~= "ride" then table.clear(passed); zoneNow = 1 end
		local moved = p ~= phase
		phase = p
		if moved and p ~= "ready" then close() end -- (a purchase repeats the phase: the window stays)
		if p ~= "done" then reward.Visible = false end
		Meta.refresh()
	end
	function api.onResult(r)
		if phase ~= "done" then return end
		local t = {}
		if r.newZone then table.insert(t, "YOU REACHED THE " .. Progress.Zones[r.newZone]:upper() .. "!") end
		if r.coins > 0 then table.insert(t, "+" .. comma(r.coins) .. " coins") end
		if #r.parts == 1 then table.insert(t, "New: " .. Meta.partName(r.parts[1])) elseif #r.parts > 1 then table.insert(t, #r.parts .. " new parts!") end
		reward.Text = table.concat(t, "   "); reward.Visible = #t > 0
		if r.newZone then K.sound("lucky") elseif r.coins > 0 then K.sound("coin") end
		Meta.refresh()
	end

	-- a flag where each other player in this server got to on the main hill
	local flags, folder = {}, Instance.new("Folder"); folder.Name = "HDFlags"; folder.Parent = workspace
	local function flag(p)
		if p == player then return end
		local best = p:GetAttribute("Best") or 0
		local path, track = api.path()
		local f = flags[p]
		if best < 100 or track ~= "HDHill" then if f then f:Destroy(); flags[p] = nil end return end
		if not f then
			f = Instance.new("Model"); f.Name = p.Name
			local function piece(n, size, color) local q = Instance.new("Part"); q.Name = n; q.Size = size; q.Color = color; q.Anchored = true; q.CanCollide = false; q.CanQuery = false; q.CanTouch = false; q.CastShadow = false; q.Material = Enum.Material.SmoothPlastic; q.Parent = f; return q end
			piece("Pole", Vector3.new(0.6, 14, 0.6), C.white); piece("Cloth", Vector3.new(6, 3.6, 0.3), C.yellow)
			local bb = K.new("BillboardGui", f.Cloth, {Size = UDim2.fromOffset(120, 24), StudsOffset = Vector3.new(0, 3.4, 0), MaxDistance = 260})
			K.label(bb, p.DisplayName, {Size = UDim2.fromScale(1, 1), StrokeThickness = 2})
			f.Parent = folder; flags[p] = f
		end
		local at = path:at(math.min(best, path.length))
		f.Pole.CFrame = CFrame.new(at + Vector3.new(34, 7, 0)); f.Cloth.CFrame = CFrame.new(at + Vector3.new(31, 12, 0))
	end
	local function watch(p) p:GetAttributeChangedSignal("Best"):Connect(function() flag(p) end); flag(p) end
	for _, p in ipairs(Players:GetPlayers()) do watch(p) end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p) if flags[p] then flags[p]:Destroy(); flags[p] = nil end end)
	player:GetAttributeChangedSignal("Daily"):Connect(function() for _, p in ipairs(Players:GetPlayers()) do flag(p) end end)
	Meta.flags = flags
	RunService.Heartbeat:Connect(function()
		if phase ~= "ride" then return end
		local me = api.get(); if not me then return end
		local path, track = api.path()
		local d = me.st.best
		local z = Progress.zoneAt(path.length, d)
		if z > zoneNow then zoneNow = z; api.cheer("THE " .. Progress.Zones[z]:upper() .. "!", 1.4) end
		if track == "HDHill" then
			for p in pairs(flags) do if not passed[p] and d > (p:GetAttribute("Best") or 1e9) then passed[p] = true; api.cheer("You passed " .. p.DisplayName .. "!", 1.4) end end
		end
	end)
	api.meta = Meta
	return Meta
end
return Meta
