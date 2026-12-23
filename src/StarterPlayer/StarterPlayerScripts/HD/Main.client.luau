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

local hill = workspace:WaitForChild("HDHill")
while not hill:GetAttribute("Ready") do task.wait() end
local path = Path.generate(Config.Hill, hill:GetAttribute("Seed"))
Ride.setHill(hill)
local rigs = workspace:WaitForChild("HDRigs")

-- screen ---------------------------------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui"); gui.Name = "HDRide"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local input = Input.new(gui, K)
local hud = K.new("Frame", gui, {Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5})
local scale = K.new("UIScale", hud, {})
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
local again, change, launch, edit, action, toggle

-- state ----------------------------------------------------------------------------------------------------------------
local views, me = {}, nil -- me = {rig, st, view}
local control = Config.DefaultControl
local best, lastCause = 0, nil
local phase = "wait" -- wait, ready, ride, done
local shake, fov, camCF, endAt = 0, 70, nil, 0
local api = {onEdit = Instance.new("BindableEvent"), log = {}}

local function setPhase(p)
	phase = p
	launch.root.Visible = p == "ready"; edit.root.Visible = p == "ready"
	again.root.Visible = p == "done"; change.root.Visible = p == "done"
	line.Visible = p == "done"
	action.root.Visible = p == "ride" and control == "B"
	toggle.root.Visible = p == "ready"
	distText.Visible = p ~= "ready"
	if p ~= "done" then newBest.Visible = false end
	input.enable(p == "ride")
end
local WORD = {flap = "FLAP", hop = "HOP", ram = "RAM", tuck = "TUCK"}
local function popFx(v, slot, vel, max) if v:pop(slot, max, vel) > 0 then K.sound("shove", 0.5, 0.9 + math.random() * 0.3) end end

local function toRamp()
	if not me then return end
	me.view:restore()
	me.st.opts.control = control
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
	setPhase("done") -- the button is live from this very moment
	event:FireServer("end", e.cause)
	if e.cause == "finish" then K.sound("wow") else
		K.sound("hit", 0.8); shake = 1.6
		local vel = me.st.pv
		for _, s in ipairs({"head", "legs", "tail", "backAcc"}) do popFx(me.view, s, vel, 12) end
	end
end
again = K.button(hud, {name = "Again", text = "GO AGAIN", size = UDim2.fromOffset(230, 76), position = UDim2.new(0.5, 0, 1, -28), anchor = Vector2.new(0.5, 1), onClick = go})
change = K.button(hud, {name = "Change", text = "CHANGE SOMETHING", color = C.blue, size = UDim2.fromOffset(210, 54), position = UDim2.new(0.5, 130, 1, -28), anchor = Vector2.new(0, 1), onClick = function() toRamp(); api.onEdit:Fire(Ride.BLAME[lastCause or ""]) end})
launch = K.button(hud, {name = "Launch", text = "LAUNCH!", size = UDim2.fromOffset(260, 86), position = UDim2.new(0.5, 0, 1, -28), anchor = Vector2.new(0.5, 1), onClick = go})
edit = K.button(hud, {name = "Edit", text = "EDIT", color = C.blue, size = UDim2.fromOffset(130, 58), position = UDim2.new(0.5, 146, 1, -28), anchor = Vector2.new(0, 1), onClick = function() api.onEdit:Fire(nil) end})
toggle = K.button(hud, {name = "Controls", text = "CONTROLS: B", color = C.grey, plain = true, size = UDim2.fromOffset(130, 48), position = UDim2.new(1, -16, 0, 60), anchor = Vector2.new(1, 0), onClick = function(b)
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

local fenceParts = {}
for _, p in ipairs(hill.Obstacles:GetChildren()) do if p.Name == "fence" then fenceParts[p:GetAttribute("Id")] = p end end
local function smash(id)
	local p = fenceParts[id]; if not p or p.LocalTransparencyModifier == 1 then return end
	p.LocalTransparencyModifier = 1
	K.sound("smashWood", 0.6)
	for i = 1, 4 do
		local b = Instance.new("Part"); b.Size = Vector3.new(4, 1.2, 0.6); b.Color = p.Color; b.Material = Enum.Material.SmoothPlastic; b.CanCollide = false; b.CanQuery = false; b.CanTouch = false
		b.CFrame = p.CFrame * CFrame.new(-7.5 + i * 3, 0, 0); b.Parent = workspace
		b.AssemblyLinearVelocity = me.st.pv * 0.5 + Vector3.new(math.random(-20, 20), math.random(25, 45), 0)
		b.AssemblyAngularVelocity = Vector3.new(math.random(-9, 9), math.random(-9, 9), math.random(-9, 9))
		game:GetService("Debris"):AddItem(b, 2)
	end
	task.delay(4, function() p.LocalTransparencyModifier = 0 end)
end

RunService.PreSimulation:Connect(function(dt)
	if not me or not me.rig.Parent then return end
	local st = me.st
	local i = phase == "ride" and (input.auto and input.auto(st) or input.read(dt)) or {steer = 0, action = false}
	for _, e in ipairs(Ride.step(st, i, dt)) do
		if e.type == "pop" then event:FireServer("pop", e.slot); popFx(me.view, e.slot, st.pv, 12); shake = math.max(shake, 0.7); K.sound("hit", 0.4, 1.2)
		elseif e.type == "smash" then smash(e.id)
		elseif e.type == "action" then me.view.act = 0.5; K.sound(e.kind == "flap" and "drop" or "shove", 0.4, 1.3)
		elseif e.type == "end" then table.insert(api.log, e); crashed(e) end
	end
end)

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
	local p = me.view.root.Position
	local _, _, f = path:project(p)
	local flat = Vector3.new(f.X, 0, f.Z).Unit
	local sp = st.phase == "ride" and me.view.root.AssemblyLinearVelocity.Magnitude or 0
	local size = math.clamp(me.view.S.radius, 1.4, 4)
	local want
	if phase == "ready" or phase == "wait" then
		local a = math.rad(28)
		local side = (CFrame.Angles(0, a, 0) * flat)
		want = CFrame.lookAt(p + side * (9 + size * 3) + Vector3.new(0, 3 + size, 0), p + Vector3.new(0, size * 0.1, 0))
	else
		want = CFrame.lookAt(p - flat * (13 + size * 3.4) + Vector3.new(0, 7 + size * 1.5, 0), p + flat * 18 - Vector3.new(0, 7, 0))
	end
	if camCF then
		local k = 1 - math.exp(-dt * (phase == "done" and 3 or 14))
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
	if name == "result" then
		best = r.best
		if phase == "done" and r.ok then distText.Text = ("%d"):format(math.floor(r.dist)) end -- the server's number is the one that counts
		bestText.Text = best > 0 and ("BEST %d"):format(math.floor(best)) or ""
		if r.isBest and phase == "done" then newBest.Visible = true; K.sound("sparkleRise", 0.4) end
		api.lastResult = r
	end
end)
setPhase("wait")
for _, r in ipairs(rigs:GetChildren()) do task.spawn(addRig, r) end

-- hooks for Studio tests and for the editor
api.go, api.toRamp, api.call = go, toRamp, call
api.get = function() return me, phase, control, input end
function api.setDesign(d) return call:InvokeServer("design", d) end
shared.HDRide = api
if RunService:IsStudio() then -- lets a test drive the real client: set the attribute HD_Test on the player
	player:GetAttributeChangedSignal("HD_Test"):Connect(function()
		local n = tonumber(player:GetAttribute("HD_Test")) or 0
		if n <= 0 or api.testing then return end
		api.testing = true
		input.auto = function(st) return {steer = Ride.player(st), action = control == "B" and (st.t % 1.2) > 0.6} end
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
