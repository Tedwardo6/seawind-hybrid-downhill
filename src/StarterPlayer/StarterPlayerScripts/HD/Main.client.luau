--!nonstrict
-- The player's side of a run: simulate the rig, follow it, show the crash, go again.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local HD = RS:WaitForChild("HD")
RS:WaitForChild("BAA"); RS:WaitForChild("FossilParts")
local net = HD:WaitForChild("Net")
local Config, Path, Ride, Stats = require(HD.Config), require(HD.Path), require(HD.Ride), require(HD.Stats)
local K = require(RS.BAA.UIKit)
local View, Input = require(script.Parent.RigView), require(script.Parent.Input)
local player = Players.LocalPlayer
local call, event = net:WaitForChild("Call"), net:WaitForChild("Event")

local Progress = require(HD.Progress)
-- the hill this player is on: the main one or the hill of the day
local path, fenceParts, trackName = nil, {}, nil
local function setTrack(name)
	if trackName == name then return end
	local hill = workspace:WaitForChild(name)
	while not hill:GetAttribute("Ready") do task.wait() end
	local H = table.clone(Config.Hill); H.originX = hill:GetAttribute("OriginX")
	local function count() local n = 0; for _, f in ipairs(hill:GetChildren()) do n += #f:GetChildren() end return n end
	while count() < hill:GetAttribute("Pieces") do task.wait() end
	path = Path.generate(H, hill:GetAttribute("Seed"))
	fenceParts = {}
	for _, p in ipairs(hill.Gates:GetChildren()) do if p.Name == "fence" then local id = p:GetAttribute("Id"); fenceParts[id] = fenceParts[id] or {}; table.insert(fenceParts[id], p) end end
	Ride.setHill(hill)
	trackName = name
end
setTrack("HDHill")
local rigs = workspace:WaitForChild("HDRigs")

-- screen ---------------------------------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui"); gui.Name = "HDRide"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local input = Input.new(gui, K)
local hud = K.new("Frame", gui, {Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5})
local scale = K.new("UIScale", hud, {})
-- a thumb needs about 44 pixels: grow the unseen touch area of any smaller button (56 units is 44 pixels on a small phone)
hud.DescendantAdded:Connect(function(h)
	if h.Name ~= "Hit" or not h:IsA("GuiButton") then return end
	task.defer(function()
		local b = h.Parent; if not b then return end
		h.AnchorPoint = Vector2.new(0.5, 0.5); h.Position = UDim2.fromScale(0.5, 0.5)
		h.Size = UDim2.new(1, math.max(0, 56 - b.Size.X.Offset), 1, math.max(0, 56 - b.Size.Y.Offset))
	end)
end)
local function fit()
	local v = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min(v.X / 844, v.Y / 390), 0.72, 1.7)
	hud.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit); fit()
local C = K.Colors
local distText = K.label(hud, "0", {Name = "Distance", Size = UDim2.fromOffset(260, 52), Position = UDim2.new(0.5, 0, 0, 14), AnchorPoint = Vector2.new(0.5, 0), StrokeThickness = 4})
local bestText = K.label(hud, "", {Name = "Best", Size = UDim2.fromOffset(220, 22), Position = UDim2.new(0.5, 0, 0, 64), AnchorPoint = Vector2.new(0.5, 0), StrokeThickness = 3, TextColor3 = C.yellow})
local line = K.label(hud, "", {Name = "Line", Size = UDim2.fromOffset(520, 50), Position = UDim2.fromScale(0.5, 0.3), AnchorPoint = Vector2.new(0.5, 0.5), StrokeThickness = 4, Visible = false})
local newBest = K.label(hud, "NEW BEST!", {Name = "NewBest", Size = UDim2.fromOffset(300, 34), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), StrokeThickness = 4, TextColor3 = C.yellow, Visible = false})
local cheer = K.label(hud, "", {Name = "Cheer", Size = UDim2.fromOffset(300, 40), Position = UDim2.fromScale(0.5, 0.26), AnchorPoint = Vector2.new(0.5, 0.5), StrokeThickness = 4, TextColor3 = C.yellow, Visible = false})
local cheerId = 0
local again, change, launch, edit, action, toggle
-- a second quick tap must not land on whatever just appeared under the finger
local shade = K.new("ScreenGui", player.PlayerGui, {Name = "HDShade", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50, Enabled = false})
K.new("TextButton", shade, {Name = "Sheet", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)})
local shadeId, editorAt = 0, -9
local function calm(t) shadeId += 1; local id = shadeId; shade.Enabled = true; task.delay(t, function() if id == shadeId then shade.Enabled = false end end) end

-- state ----------------------------------------------------------------------------------------------------------------
local views, me = {}, nil -- me = {rig, st, view}
local control = Config.DefaultControl
local best, lastCause = 0, nil
local state = nil -- the server's last word: slots, slot, step, coins, upgrades
local editing, gift = false, nil
local phase = "wait" -- wait, ready, ride, done
local shake, fov, camCF, endAt = 0, 70, nil, 0
local api = {log = {}, newParts = {}}

-- Roblox's chat window and player list swallow taps in the top corners: away while riding and editing
local function corners()
	local on = not editing and phase ~= "ride"
	for _, k in ipairs({Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList}) do pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(k, on) end) end
end
-- gamepad: there is always a chosen button in a menu, and none during a ride (A is the action button there)
local UIS, GuiService = game:GetService("UserInputService"), game:GetService("GuiService")
local function pad() return UIS.PreferredInput == Enum.PreferredInput.Gamepad or (RunService:IsStudio() and player:GetAttribute("HD_Pad") == true) end -- (HD_Pad: to test without a controller)
local function onScreen(o) -- still there to press, in the menu that is open now
	if not o or (api.inWindow and not editing and not api.inWindow(o)) then return false end
	while o and o:IsA("GuiObject") do if not o.Visible then return false end o = o.Parent end
	return o ~= nil and o:IsA("ScreenGui") and o.Enabled and (o.Name == "HDEditor") == editing
end
local function focus()
	local want = nil
	if pad() and phase ~= "ride" and phase ~= "wait" and onScreen(GuiService.SelectedObject) then return end
	if pad() and phase ~= "ride" and phase ~= "wait" then
		if editing then want = api.host and api.host.focus()
		else want = api.window and api.window() or (phase == "ready" and launch.hit or again.hit) end
	end
	GuiService.SelectedObject = want
end
api.focus = focus
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(focus)
player:GetAttributeChangedSignal("HD_Pad"):Connect(focus)
GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function() -- the chosen card was rebuilt
	if GuiService.SelectedObject == nil and phase ~= "ride" and pad() then task.defer(function() if GuiService.SelectedObject == nil then focus() end end) end
end)
input.back.Pressed:Connect(function()
	if editing then api.host.leave() elseif api.closeWindow then api.closeWindow() end
end)
local function setPhase(p)
	phase = p
	corners()
	-- a new player sees one button at a time: LAUNCH, then GO AGAIN, and CHANGE after the second run
	local open = state ~= nil and (state.step >= 2 or gift ~= nil)
	launch.root.Visible = p == "ready"; edit.root.Visible = p == "ready" and open
	again.root.Visible = p == "done"; change.root.Visible = p == "done" and open
	change.setText(gift and "NEW PART! TRY IT" or "CHANGE SOMETHING")
	line.Visible = p == "done"
	action.root.Visible = p == "ride" and control == "B"
	toggle.root.Visible = p == "ready" and open
	if api.onPhase then api.onPhase(p) end
	distText.Visible = p ~= "ready"
	if p ~= "done" then newBest.Visible = false end
	input.enable(p == "ride")
	focus()
end
local WORD = {flap = "FLAP", hop = "HOP", ram = "RAM", tuck = "TUCK"}
local function popFx(v, slot, vel, max) if v:pop(slot, max, vel) > 0 then K.sound("shove", 0.5, 0.9 + math.random() * 0.3) end end

local function toRamp()
	if not me then return end
	me.park = nil; me.fell = nil; me.lastP = nil
	me.view:restore()
	me.st.opts.control = control
	if state then for k, v in pairs(state.boost) do me.st.opts[k] = v end end
	Ride.reset(me.st)
	camCF = nil
	setPhase("ready")
end
local function go()
	if not me or phase == "ride" then return end
	if phase ~= "ready" then toRamp() end
	me.st.opts.control = control
	event:FireServer("launch")
	Ride.launch(me.st)
	K.sound("shove", 0.6, 0.8)
	setPhase("ride")
end
local function crashed(e)
	endAt = os.clock()
	lastCause = e.cause
	line.Text = Ride.LINES[e.cause] or "Splat!"
	distText.Text = ("%d"):format(math.floor(e.dist))
	cheerId += 1; cheer.Visible = false
	setPhase("done") -- the button is live from this very moment
	event:FireServer("end", e.cause)
	if e.cause == "finish" then K.sound("wow") else
		K.sound("hit", 0.8); shake = 1.6
		local vel = me.st.pv
		for _, s in ipairs({"head", "legs", "tail", "backAcc"}) do popFx(me.view, s, vel, 12) end
	end
end
again = K.button(hud, {name = "Again", text = "GO AGAIN", size = UDim2.fromOffset(230, 76), position = UDim2.new(0.5, 0, 1, -28), anchor = Vector2.new(0.5, 1), onClick = go})
change = K.button(hud, {name = "Change", text = "CHANGE SOMETHING", color = C.blue, size = UDim2.fromOffset(210, 54), position = UDim2.new(0.5, 130, 1, -28), anchor = Vector2.new(0, 1), onClick = function() if os.clock() - endAt < 0.5 then return end toRamp(); api.openEditor(gift and gift:match("^[^:]+") or Ride.BLAME[lastCause or ""]) end})
launch = K.button(hud, {name = "Launch", text = "LAUNCH!", size = UDim2.fromOffset(260, 86), position = UDim2.new(0.5, 0, 1, -28), anchor = Vector2.new(0.5, 1), onClick = go})
edit = K.button(hud, {name = "Edit", text = "EDIT", color = C.blue, size = UDim2.fromOffset(130, 58), position = UDim2.new(0.5, 146, 1, -28), anchor = Vector2.new(0, 1), onClick = function() api.openEditor(nil) end})
toggle = K.button(hud, {name = "Controls", text = "CONTROLS: B", color = C.grey, plain = true, size = UDim2.fromOffset(122, 46), position = UDim2.new(1, -14, 1, -28), anchor = Vector2.new(1, 1), onClick = function(b)
	if os.clock() - editorAt < 1.2 then return end -- (DONE was in the same place)
	control = control == "A" and "B" or "A"; b.setText("CONTROLS: " .. control)
end})
action = K.button(hud, {name = "Action", text = "HOP", color = C.orange, size = UDim2.fromOffset(112, 112), radius = 56, textScale = 0.34, position = UDim2.new(1, -26, 1, -26), anchor = Vector2.new(1, 1)})
input.bindAction(action.hit)

-- rigs -----------------------------------------------------------------------------------------------------------------
local function addRig(rig)
	local root = rig.PrimaryPart or rig:WaitForChild("Root")
	while not (rig.PrimaryPart and rig:GetAttribute("Design")) do task.wait() end
	-- every piece the stats say this rig has must have arrived before the ride starts
	local own = rig:GetAttribute("Owner") == player.UserId
	local v = View.new(rig, own)
	if not rig.Parent then v:destroy() return end
	views[rig] = v
	local want = 1 + #v.S.legs + (v.S.head and 1 or 0) + (v.S.tail and 1 or 0) + (v.S.headAcc and 1 or 0) + (v.S.backAcc and 1 or 0)
	while #rig:GetChildren() < want and rig.Parent do task.wait() end
	if own then
		setTrack(rig:GetAttribute("Track"))
		if not rig.Parent then return end
		me = {rig = rig, view = v, st = Ride.new(rig, path, v.S, {control = control, off = rig:GetAttribute("Lane")})}
		toRamp()
	else
		local seen = 0
		rig:GetAttributeChangedSignal("Popped"):Connect(function()
			local s = rig:GetAttribute("Popped") or ""
			if s == "" then v:restore(); seen = 0 return end
			local far = (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude > 400
			for slot in s:sub(seen + 1):gmatch("[^;]+") do if far then v.gone[slot] = true; v:hide(slot, true) else v:pop(slot, 4, root.AssemblyLinearVelocity) end end
			seen = #s
		end)
	end
end
rigs.ChildAdded:Connect(addRig)
rigs.ChildRemoved:Connect(function(rig)
	if views[rig] then views[rig]:destroy(); views[rig] = nil end
	if me and me.rig == rig then me = nil end
end)

local CHEER = {rock = {action = "SMASH!"}, fence = {part = "HORNS!", action = "SMASH!"}, log = {part = "LONG LEGS!", action = "SMASH!"}, bramble = {part = "TOUGH!", action = "TUCKED!"}}
local function gate(e)
	if e.kind == "fence" and e.by ~= "over" then
		K.sound("smashWood", 0.6)
		for i, p in ipairs(fenceParts[e.id] or {}) do
			p.LocalTransparencyModifier = 1
			local b = p:Clone(); b.Anchored = false; b.LocalTransparencyModifier = 0; b.Size = Vector3.new(math.min(b.Size.X, 8), b.Size.Y, b.Size.Z); b.Parent = workspace
			b.AssemblyLinearVelocity = me.st.pv * 0.6 + Vector3.new(math.random(-20, 20), math.random(20, 45), 0)
			b.AssemblyAngularVelocity = Vector3.new(math.random(-9, 9), math.random(-9, 9), math.random(-9, 9))
			game:GetService("Debris"):AddItem(b, 2)
			task.delay(4, function() p.LocalTransparencyModifier = 0 end)
		end
	end
	local word = e.by == "over" and "OVER IT!" or e.by and CHEER[e.kind][e.by]
	if word then api.cheer(word) end
end
function api.cheer(word, t)
	cheerId += 1; local id = cheerId
	cheer.Text = word; cheer.Visible = true
	K.sound("sparkleRise", 0.3)
	task.delay(t or 0.9, function() if cheerId == id then cheer.Visible = false end end)
end

RunService.PreSimulation:Connect(function(dt)
	if not me or not me.rig.Parent then return end
	local st = me.st
	if phase == "done" then -- the wreck tumbles, slows to a stop on the hill, and is parked so it can't leave the world
		local root = me.rig.PrimaryPart
		local _, off, _, ground = path:project(root.Position)
		local fell = root.Position.Y < ground - 12 or math.abs(off) > path.H.edge + 6
		if fell then me.fell = me.fell or me.lastP or root.Position -- the camera stays on the hill and watches it drop
		elseif not me.fell then
			me.lastP = root.Position
			if os.clock() - endAt > 0.35 then local k = math.exp(-dt * 3.5); root.AssemblyLinearVelocity *= k; root.AssemblyAngularVelocity *= k end
		end
		if not me.park and ((not me.fell and os.clock() - endAt > 3) or root.Position.Y < ground - 400) then me.park = root.CFrame end
		if me.park then root.CFrame = me.park; root.AssemblyLinearVelocity = Vector3.zero; root.AssemblyAngularVelocity = Vector3.zero end
	end
	local i = phase == "ride" and (input.auto and input.auto(st) or input.read(dt)) or {steer = 0, action = false}
	for _, e in ipairs(Ride.step(st, i, dt)) do
		if e.type == "pop" then event:FireServer("pop", e.slot); popFx(me.view, e.slot, st.pv, 12); shake = math.max(shake, 0.7); K.sound("hit", 0.4, 1.2)
		elseif e.type == "gate" then gate(e)
		elseif e.type == "bump" then shake = math.max(shake, 0.5); K.sound("thud", 0.4)
		elseif e.type == "shield" then K.sound("ping", 0.5); shake = math.max(shake, 0.4); api.cheer("PROTECTED!", 0.6)
		elseif e.type == "repair" then K.sound("shimmer", 0.5); if e.slot then me.view:heal(e.slot, st.popped.headAcc) end; api.cheer("GOOD AS NEW!")
		elseif e.type == "net" then K.sound("wow", 0.5); api.cheer("BOING!")
		elseif e.type == "action" then me.view.act = 0.5; K.sound(e.kind == "flap" and "drop" or "shove", 0.4, 1.3)
		elseif e.type == "end" then table.insert(api.log, e); crashed(e) end
	end
end)

-- rolling or sliding loop, silent until Config.Sounds has an id
local loop
local function rideSound(st, speed)
	local id = Config.Sounds[me.view.S.ball and "roll" or "slide"]
	if id == "" then return end
	if not loop then loop = Instance.new("Sound"); loop.Name = "HDLoop"; loop.Looped = true; loop.Parent = game:GetService("SoundService") end
	if loop.SoundId ~= id then loop.SoundId = id; loop:Play() end
	loop.Volume = (phase == "ride" and st.grounded) and math.clamp(speed / 300, 0, 0.35) * K.Volume or 0
	loop.PlaybackSpeed = 0.7 + math.clamp(speed / 200, 0, 0.8)
end
-- camera: behind and above, always looking down the hill, never rolling with the animal
RunService.RenderStepped:Connect(function(dt)
	for rig, v in pairs(views) do
		if rig.Parent and v.root.Parent then
			local sp = v.root.AssemblyLinearVelocity.Magnitude
			local mine = me and me.rig == rig
			v:step(dt, sp, mine and me.st.air > 0.15, sp > 3)
		end
	end
	if not me or api.cameraOff then return end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local st = me.st
	local p = phase == "done" and me.fell or me.view.root.Position
	local _, _, f = path:project(p)
	local flat = Vector3.new(f.X, 0, f.Z).Unit
	local sp = st.phase == "ride" and me.view.root.AssemblyLinearVelocity.Magnitude or 0
	local size = math.clamp(me.view.S.radius, 1.4, 4)
	rideSound(st, sp)
	local want
	if phase == "ready" or phase == "wait" then
		local a = math.rad(28)
		local side = (CFrame.Angles(0, a, 0) * flat)
		want = CFrame.lookAt(p + side * (9 + size * 3) + Vector3.new(0, 3 + size, 0), p + Vector3.new(0, size * 0.1, 0))
	else
		want = CFrame.lookAt(p - flat * (13 + size * 3.4) + Vector3.new(0, 7 + size * 1.5, 0), p + flat * 18 - Vector3.new(0, 7, 0))
	end
	if camCF then
		local k = 1 - math.exp(-dt * (phase == "done" and 6 or 14))
		camCF = CFrame.new(camCF.Position:Lerp(want.Position, phase == "ride" and 1 - math.exp(-dt * 22) or k)) * camCF.Rotation:Lerp(want.Rotation, k)
	else camCF = want end
	fov += ((70 + math.clamp(sp / 140, 0, 1) * 18) - fov) * math.min(1, dt * 4)
	cam.FieldOfView = fov
	shake = math.max(0, shake - dt * 2.6)
	local s = player:GetAttribute("NoShake") and 0 or shake * shake
	cam.CFrame = camCF * CFrame.new((math.random() - 0.5) * s, (math.random() - 0.5) * s, 0)
	cam.Focus = CFrame.new(p)
	if phase == "ride" then
		distText.Text = ("%d"):format(math.floor(st.best))
		action.setText(WORD[Ride.action(st)])
		action.setEnabled(st.stamina >= 1)
	end
end)
event.OnClientEvent:Connect(function(name, r)
	if name == "state" then
		state = r
		best = r.best
		bestText.Text = best > 0 and ("BEST %d"):format(math.floor(best)) or ""
		if me and phase == "ready" then toRamp() else setPhase(phase) end
		if api.onState then api.onState(r) end
	elseif name == "result" then
		best = r.best
		if phase == "done" and r.ok then distText.Text = ("%d"):format(math.floor(r.dist)) end -- the server's number is the one that counts
		bestText.Text = best > 0 and ("BEST %d"):format(math.floor(best)) or ""
		if r.isBest and phase == "done" then newBest.Visible = true; K.sound("sparkleRise", 0.4) end
		api.lastResult = r
		if #r.parts > 0 then gift = r.parts[1]; for _, k in ipairs(r.parts) do table.insert(api.newParts, k) end; setPhase(phase) end
		if api.onResult then api.onResult(r) end
	end
end)
api.hud, api.call, api.event = hud, call, event
api.get = function() return me, phase, control, input end
api.path = function() return path, trackName end
function api.state() return state end
require(script.Parent.Meta).new(player, api)
setPhase("wait")
for _, r in ipairs(rigs:GetChildren()) do task.spawn(addRig, r) end

-- hooks for Studio tests and for the editor
api.go, api.toRamp, api.call = go, toRamp, call
function api.setDesign(d) return call:InvokeServer("design", d) end
shared.HDRide = api
task.spawn(function() local s = call:InvokeServer("hello"); if s and not state then state = s; setPhase(phase); if api.onState then api.onState(s) end end end)
function api.setEditing(on) editing = on; editorAt = os.clock(); calm(0.4); corners(); api.cameraOff = on; hud.Visible = not on; camCF = nil; focus() end
local host
function api.openEditor(slot)
	if editing or not state then return end
	event:FireServer("editor")
	if phase ~= "ready" then toRamp() end
	if not host then host = require(script.Parent.EditorHost).new(player, api, function() return state end); api.host = host end
	gift = nil
	setPhase(phase)
	host.open(slot)
end
if RunService:IsStudio() then -- lets a test drive the real client: set the attribute HD_Test on the player
	-- HD_Edit = n: swap every slot n times through the real editor, DONE each time
	player:GetAttributeChangedSignal("HD_Edit"):Connect(function()
		local n = tonumber(player:GetAttribute("HD_Edit")) or 0
		if n <= 0 or api.testing then return end
		api.testing = true
		local bad, done, worst = 0, 0, 0
		for i = 1, n do
			for _, slot in ipairs(Stats.Slots) do
				api.openEditor(slot)
				local dev = api.host.ctx.dev
				local list = dev.palette(slot)
				local id = list[math.random(#list)]
				local ok = dev.tab() == slot and dev.place(id, slot)
				local want = dev.pick()
				local t = os.clock()
				local sent = api.host.ctx.apply(want)
				api.host.close()
				while os.clock() - t < 5 and not (me and phase == "ready" and me.rig.Parent and me.rig:GetAttribute("Design") and game:GetService("HttpService"):JSONDecode(me.rig:GetAttribute("Design"))[slot] == id) do task.wait() end
				local took = os.clock() - t
				if not ok or not sent or took >= 5 or #rigs:GetChildren() ~= 1 then bad += 1 else done += 1; worst = math.max(worst, took) end
				task.wait(0.17)
			end
		end
		local views2 = 0; for _ in pairs(views) do views2 += 1 end
		player:SetAttribute("HD_EditLog", ("swaps %d good, %d bad, slowest %.2f s, rigs %d, views %d, copies %d, workspace children %d"):format(done, bad, worst, #rigs:GetChildren(), views2, #View.copies, #workspace:GetChildren()))
		api.testing = false
	end)
	player:GetAttributeChangedSignal("HD_Test"):Connect(function()
		local n = tonumber(player:GetAttribute("HD_Test")) or 0
		if n <= 0 or api.testing then return end
		api.testing = true
		input.auto = function(st) return {steer = Ride.player(st), action = Ride.press(st)} end
		local times, errs = {}, 0
		for i = 1, n do
			if phase == "done" then local t0 = endAt; go(); table.insert(times, os.clock() - t0) else go() end
			local t = os.clock()
			while phase == "ride" and os.clock() - t < 130 do task.wait() end
			task.wait(player:GetAttribute("HD_Wait") or 0.6)
			local parts, mass = 0, 0
			if me then for _, p in ipairs(me.rig:GetChildren()) do if p:IsA("BasePart") then parts += 1; mass += p.Mass end end end
			player:SetAttribute("HD_Log", (player:GetAttribute("HD_Log") or "") .. ("%d,%s,%d,%d,%.2f,%d,%.1f\n"):format(i, tostring(lastCause), me and me.st.best or -1, parts, mass, #View.copies, api.lastResult and api.lastResult.dist or -1))
		end
		table.sort(times)
		player:SetAttribute("HD_Log", (player:GetAttribute("HD_Log") or "") .. ("DONE relaunch mid %.2f max %.2f"):format(times[math.ceil(#times / 2)] or 0, times[#times] or 0))
		input.auto = nil; api.testing = false
	end)
end
