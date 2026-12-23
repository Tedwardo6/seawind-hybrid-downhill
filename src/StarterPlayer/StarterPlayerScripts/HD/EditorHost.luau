--!nonstrict
-- Puts the adapted editor on the screen and gives it what it asks for.
local RS = game:GetService("ReplicatedStorage")
local HD = RS:WaitForChild("HD")
local K = require(RS.BAA.UIKit)
local Animals = require(RS.BAA.Animals)
local Stats, Progress, Config = require(HD.Stats), require(HD.Progress), require(HD.Config)
local Editor = require(script.Parent.Editor)
local Host = {}
local WORD = {flap = "FLAP", hop = "HOP", ram = "RAM", tuck = "TUCK"}

-- one line on what this hybrid can get through
function Host.lane(S)
	local t = {}
	if S.horn then table.insert(t, "breaks fences") end
	if S.legLen >= Config.Ride.legStep then table.insert(t, "steps over logs") end
	if S.ball or S.back == "shell" then table.insert(t, "shrugs off brambles") end
	local a = S.wing > 0 and "flap" or S.horn and "ram" or S.legLen > 0.9 and "hop" or "tuck"
	local s = #t > 0 and table.concat(t, ", ") or "no free lane"
	return s:sub(1, 1):upper() .. s:sub(2) .. "  \u{00B7}  Button: " .. WORD[a]
end
-- api: Main's hooks; getState() returns the server's last word on this player
function Host.new(player, api, getState)
	local gui = Instance.new("ScreenGui"); gui.Name = "HDEditor"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 5
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; gui.Enabled = false; gui.Parent = player.PlayerGui
	local rootF = K.new("Frame", gui, {Name = "Root", BackgroundTransparency = 1})
	local sc = K.new("UIScale", rootF, {})
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		sc.Scale = math.clamp(math.min(v.X / 1400, v.Y / 700), 0.55, 1)
		rootF.Size = UDim2.fromOffset(v.X / sc.Scale, v.Y / sc.Scale)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit); fit()
	local note = K.label(gui, "", {Name = "Note", Size = UDim2.fromOffset(420, 34), Position = UDim2.new(0.6, 0, 0.75, 0), AnchorPoint = Vector2.new(0.5, 0.5), StrokeThickness = 3, Visible = false, ZIndex = 90})
	local found = {}
	for _, an in ipairs(Animals.list) do found[an.id] = true end
	local ctx = {player = player, gui = rootF, panels = {}, dev = {}, Net = {state = {book = {found = found}}}}
	ctx.uiScale = function() return sc.Scale end
	ctx.compact = function() return workspace.CurrentCamera.ViewportSize.Y < 560 end
	ctx.closePanels = function() end
	local nid = 0
	ctx.Hud = {toast = function(t) nid += 1; local id = nid; note.Text = t; note.Visible = true; task.delay(2, function() if id == nid then note.Visible = false end end) end}
	ctx.owns = function(id, slot) return Progress.owns(getState(), id, slot) or getState().dailyPart == slot .. ":" .. id end
	ctx.lock = function(id) local z = Progress.animalZone(id); return z > getState().zone and "Reach the " .. Progress.Zones[z] or "Ride to win it" end
	ctx.slot = function() return getState().slot end
	ctx.current = function() local s = getState(); return s.slots[s.slot] end
	ctx.labels = function(ids) local S = Stats.fromDesign(ids); local l = Stats.labels(S); l.Lane = Host.lane(S); return l end
	ctx.apply = function(ids)
		local ok, why = api.call:InvokeServer("design", ids)
		if ok then local s = getState(); s.slots[s.slot] = ids end
		return ok, why
	end
	ctx.setSlot = function(n, ids) -- keep what is on the pedestal, then switch
		if ids.body then local out = {}; for k, d in pairs(ids) do out[k] = d.a end
			local ok, why = ctx.apply(out)
			if not ok then ctx.Hud.toast(why or "Couldn't switch", "warn") return false end
		end
		if api.call:InvokeServer("slot", n) then getState().slot = n return true end
		ctx.Hud.toast("Couldn't switch", "warn") return false
	end
	ctx.opened = function(on) gui.Enabled = on; api.setEditing(on) end
	Editor.init(ctx)
	Host.ctx = ctx
	function Host.open(slot)
		ctx.startSlot = slot
		ctx.panels.DesignScreen.open()
		if #api.newParts > 0 then
			for _, k in ipairs(api.newParts) do ctx.dev.markNew(k:match(":(.+)$")) end
			api.newParts = {}
			ctx.dev.refresh()
		end
	end
	function Host.leave() ctx.leave() end
	function Host.focus() local t = rootF:FindFirstChild("Tab_" .. (ctx.selected and ctx.selected() or "head"), true); return t and t:FindFirstChild("Hit") end
	function Host.close() ctx.panels.DesignScreen.close() end
	return Host
end
return Host
