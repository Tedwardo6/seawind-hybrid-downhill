--!nonstrict
-- The incubator's creativity panels (Mason 2026-12-08): SHAPE (size / move / tilt the open part), PAINT (Main, Second
-- and Accent colours for the whole animal or just the open part) and EXTRAS (Creator Pass: more horns, wings, spikes and
-- tails placed anywhere). DesignScreen owns the look table and the preview; this module draws controls into the palette
-- panel, edits the look in place and calls env.changed() after every change (the preview rebuilds, throttled).
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Config = require(RS.BAA.Config)
local Animals = require(RS.BAA.Animals)
local Look = require(RS.BAA.Look)
local K = require(RS.BAA.UIKit)

local E = {}
local LABEL = {s = "Size", y = "Up / down", z = "Back / forward", x = "Spread", p = "Tilt", w = "Turn", r = "Lean"}
local EXTRA_LABEL = {x = "Left / right", y = "Up / down", z = "Back / forward", s = "Size", p = "Tilt", w = "Turn", r = "Lean"}
local ORDER = {"s", "y", "z", "x", "p", "w", "r"}
local SLOT_NAME = {head = "Head", body = "Body", legs = "Legs", tail = "Tail", headAcc = "Head extra", backAcc = "Back extra"}
local KIND_NAME = {headAcc = "Head extra", backAcc = "Back extra", tail = "Tail"}
local WHITE = Color3.new(1, 1, 1)
local INDIGO = Color3.fromRGB(92, 100, 240)
local GREEN1, GREEN2 = Color3.fromRGB(122, 236, 112), Color3.fromRGB(38, 188, 90)
local GOLD1, GOLD2 = Color3.fromRGB(255, 222, 90), Color3.fromRGB(255, 160, 50)
local HEAD_FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local BODY_FACE = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)

function E.new(env)
	local Z, player = env.Z, env.player
	local ed = {mode = "shape", target = "all", channel = "m", selExtra = nil, wheel = false}
	local frame = K.new("ScrollingFrame", env.parent, {Name = "LookEditor", Position = env.position, Size = env.size, BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 4, ScrollBarImageColor3 = INDIGO, Visible = false, ZIndex = Z + 4})
	K.new("UIPadding", frame, {PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 28)})
	K.new("UIListLayout", frame, {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder})
	ed.frame = frame
	local items, order = {}, 0
	local function T() return env.theme() end
	local function hasPass() return player:GetAttribute("Pass_creator") == true end
	local function look() return env.getLook() end
	local function nextOrder() order += 1; return order end
	local function row(h)
		local f = K.new("Frame", frame, {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h), LayoutOrder = nextOrder(), ZIndex = Z + 5})
		table.insert(items, f)
		return f
	end
	local function label(parent, str, props)
		local l = K.new("TextLabel", parent, {BackgroundTransparency = 1, Text = str, TextColor3 = T().text, FontFace = BODY_FACE, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Z + 6, Size = UDim2.fromScale(1, 1)})
		for k, v in pairs(props or {}) do l[k] = v end
		return l
	end
	local function header(str)
		local f = row(34)
		label(f, str, {FontFace = HEAD_FONT, TextSize = 26})
		return f
	end
	local function note(str, h)
		local f = row(h or 44)
		label(f, str, {TextWrapped = true, TextColor3 = T().textSoft, TextSize = 18, TextYAlignment = Enum.TextYAlignment.Top})
		return f
	end
	-- a pill button; style "go" (green), "gold", "on" (indigo, selected) or "off" (soft)
	local function button(parent, str, style, props, onClick)
		local b = K.new("TextButton", parent, {AutoButtonColor = false, Text = "", BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = Z + 6})
		for k, v in pairs(props or {}) do b[k] = v end
		K.corner(b, 14)
		local c1, c2, tc
		if style == "go" then c1, c2, tc = GREEN1, GREEN2, WHITE
		elseif style == "gold" then c1, c2, tc = GOLD1, GOLD2, Color3.fromRGB(110, 50, 8)
		elseif style == "on" then c1, c2, tc = Color3.fromRGB(124, 134, 255), INDIGO, WHITE
		else c1, c2, tc = T().secTop, T().secBottom, T().secText end
		K.new("UIGradient", b, {Rotation = 90, Color = ColorSequence.new(c1, c2)})
		label(b, str, {TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = tc, TextSize = 19, ZIndex = Z + 7, TextWrapped = true})
		local sc = Instance.new("UIScale"); sc.Parent = b
		b.MouseButton1Down:Connect(function() sc.Scale = 0.95 end)
		b.MouseButton1Up:Connect(function() sc.Scale = 1 end)
		b.MouseLeave:Connect(function() sc.Scale = 1 end)
		b.Activated:Connect(function() K.sound("click", 0.4); onClick() end)
		return b
	end

	-- drags (sliders and the colour wheel) ----------------------------------------------------------------------------
	local drag -- {input, fn}
	UIS.InputChanged:Connect(function(input)
		if not drag then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or (input.UserInputType == Enum.UserInputType.Touch and input == drag.input) then drag.fn(input.Position) end
	end)
	UIS.InputEnded:Connect(function(input)
		if not drag then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or (input.UserInputType == Enum.UserInputType.Touch and input == drag.input) then
			local d = drag; drag = nil
			if d.done then d.done() end
		end
	end)
	local function startDrag(hit, fn, done)
		hit.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			drag = {input = input, fn = fn, done = done}
			fn(input.Position)
		end)
	end
	ed.dragging = function() return drag ~= nil end

	-- a slider: label and value on top, a track with a centre mark (the default) and a knob
	local function fmt(k, v)
		if k == "s" then return string.format("x%.2f", v) end
		if k == "pct" then return string.format("%d%%", math.floor(v * 100 + 0.5)) end
		if k == "p" or k == "w" or k == "r" then return string.format("%+d\u{00B0}", math.floor(v + 0.5)) end
		return string.format("%+d", math.floor(v * 100 + 0.5))
	end
	local function slider(name, k, lo, hi, def, get, set)
		local f = row(62)
		label(f, name, {Size = UDim2.new(1, -90, 0, 24)})
		local val = label(f, fmt(k, get()), {Size = UDim2.new(0, 86, 0, 24), Position = UDim2.new(1, -86, 0, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T().textSoft})
		local track = K.new("Frame", f, {Position = UDim2.new(0, 14, 0, 38), Size = UDim2.new(1, -28, 0, 10), BackgroundColor3 = T().rail, BorderSizePixel = 0, ZIndex = Z + 6})
		K.corner(track, 5)
		local defFrac = (def - lo) / (hi - lo)
		local mark = K.new("Frame", track, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(defFrac, 0.5), Size = UDim2.fromOffset(4, 20), BackgroundColor3 = T().textSoft, BorderSizePixel = 0, ZIndex = Z + 7})
		K.corner(mark, 2)
		local knob = K.new("Frame", track, {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = Z + 8})
		K.corner(knob, 14); K.stroke(knob, 3, INDIGO)
		local function show(v)
			knob.Position = UDim2.fromScale((v - lo) / (hi - lo), 0.5)
			val.Text = fmt(k, v)
		end
		show(get())
		local hit = K.new("TextButton", f, {Text = "", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 24), Size = UDim2.new(1, 0, 0, 38), ZIndex = Z + 9})
		startDrag(hit, function(pos)
			local a = track.AbsolutePosition.X
			local fr = math.clamp((pos.X - a) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			if math.abs(fr - defFrac) < 0.035 then fr = defFrac end -- (snaps to the default)
			local v = lo + fr * (hi - lo)
			v = math.floor(v * 100 + 0.5) / 100
			set(v); show(v)
		end)
	end

	-- SHAPE ---------------------------------------------------------------------------------------------------------------
	local function shapePanel(slot)
		local lim = Look.LIMIT[slot]
		header(SLOT_NAME[slot])
		if not env.hasPart(slot) then note("Pick a " .. string.lower(SLOT_NAME[slot]) .. " in PARTS first, then shape it here.") return end
		local function get(k) local t = look().t and look().t[slot]; return (t and t[k]) or ((k == "s") and 1 or 0) end
		local function set(k, v)
			local L = look(); L.t = L.t or {}; L.t[slot] = L.t[slot] or {}
			L.t[slot][k] = v
			env.changed()
		end
		for _, k in ipairs(ORDER) do
			local r = lim[k]
			if r then slider(LABEL[k], k, r[1], r[2], (k == "s") and 1 or 0, function() return get(k) end, function(v) set(k, v) end) end
		end
		local f = row(52)
		button(f, "Reset " .. string.lower(SLOT_NAME[slot]), "off", {Size = UDim2.new(1, 0, 1, 0)}, function()
			local L = look(); if L.t then L.t[slot] = nil end
			env.changed(); ed.refresh()
		end)
		if lim.y then note("Tip: drag the " .. string.lower(SLOT_NAME[slot]) .. " on the creature to move it.") end
	end

	-- PAINT ---------------------------------------------------------------------------------------------------------------
	local function curHex(key, ch)
		local c = look().c
		return c and c[key] and c[key][ch]
	end
	local function setHex(key, ch, hex)
		local L = look(); L.c = L.c or {}
		L.c[key] = L.c[key] or {}
		L.c[key][ch] = hex
		if not next(L.c[key]) then L.c[key] = nil end
		if not next(L.c) then L.c = nil end
		env.changed()
	end
	local function hsvPicker(key)
		local f = row(250)
		local h0, s0, v0 = 0, 1, 1
		local cur = Look.toColor(curHex(key, ed.channel) or "")
		if cur then h0, s0, v0 = cur:ToHSV() end
		local sv = K.new("Frame", f, {Size = UDim2.new(1, -60, 0, 230), BackgroundColor3 = Color3.fromHSV(h0, 1, 1), BorderSizePixel = 0, ZIndex = Z + 6})
		K.corner(sv, 12)
		local white = K.new("Frame", sv, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = Z + 7})
		K.corner(white, 12)
		K.new("UIGradient", white, {Transparency = NumberSequence.new(0, 1)})
		local black = K.new("Frame", sv, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = Z + 8})
		K.corner(black, 12)
		K.new("UIGradient", black, {Rotation = 90, Transparency = NumberSequence.new(1, 0)})
		local dot = K.new("Frame", sv, {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1, ZIndex = Z + 10})
		K.corner(dot, 11); K.stroke(dot, 3, WHITE)
		local hue = K.new("Frame", f, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 44, 0, 230), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = Z + 6})
		K.corner(hue, 12)
		local keys = {}
		for i = 0, 6 do table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6) % 1, 1, 1))) end
		K.new("UIGradient", hue, {Rotation = 90, Color = ColorSequence.new(keys)})
		local bar = K.new("Frame", hue, {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(1, 8, 0, 6), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = Z + 7})
		K.corner(bar, 3); K.stroke(bar, 2, INDIGO)
		local h, s, v = h0, s0, v0
		local function show()
			sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
			dot.Position = UDim2.fromScale(s, 1 - v)
			bar.Position = UDim2.fromScale(0.5, h)
		end
		show()
		local function commit() setHex(key, ed.channel, Look.toHex(Color3.fromHSV(h, s, v))) end
		local hit1 = K.new("TextButton", sv, {Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 11})
		startDrag(hit1, function(pos)
			s = math.clamp((pos.X - sv.AbsolutePosition.X) / math.max(sv.AbsoluteSize.X, 1), 0, 1)
			v = 1 - math.clamp((pos.Y - sv.AbsolutePosition.Y - env.inset()) / math.max(sv.AbsoluteSize.Y, 1), 0, 1)
			show(); commit()
		end, function() ed.refresh() end)
		local hit2 = K.new("TextButton", hue, {Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = Z + 11})
		startDrag(hit2, function(pos)
			h = math.clamp((pos.Y - hue.AbsolutePosition.Y - env.inset()) / math.max(hue.AbsoluteSize.Y, 1), 0, 0.999)
			show(); commit()
		end, function() ed.refresh() end)
	end
	local function paintPanel(slot)
		header("Paint")
		-- whole animal or just the open part
		local f = row(48)
		local key = (ed.target == "all") and "all" or slot
		button(f, "Whole animal", ed.target == "all" and "on" or "off", {Size = UDim2.new(0.5, -4, 1, 0)}, function() ed.target = "all"; ed.refresh() end)
		button(f, "Only " .. string.lower(SLOT_NAME[slot]), ed.target == "part" and "on" or "off", {Size = UDim2.new(0.5, -4, 1, 0), Position = UDim2.new(0.5, 4, 0, 0)}, function() ed.target = "part"; ed.refresh() end)
		-- Main / Second / Accent, each with its colour
		local f2 = row(58)
		for i, ch in ipairs(Look.CHANNELS) do
			local b = button(f2, Look.CHANNEL_NAME[ch], ed.channel == ch and "on" or "off", {Size = UDim2.new(1 / 3, -6, 1, 0), Position = UDim2.new((i - 1) / 3, (i - 1) * 3, 0, 0)}, function() ed.channel = ch; ed.refresh() end)
			local l = b:FindFirstChildOfClass("TextLabel"); if l then l.Size = UDim2.new(1, -24, 1, 0); l.Position = UDim2.fromOffset(24, 0) end
			local hx = curHex(key, ch) or (key ~= "all" and curHex("all", ch))
			local dot = K.new("Frame", b, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = Look.toColor(hx or "") or WHITE, BorderSizePixel = 0, ZIndex = Z + 8})
			K.corner(dot, 10); K.stroke(dot, 2, WHITE)
			if not hx then label(dot, "?", {TextXAlignment = Enum.TextXAlignment.Center, TextSize = 14, TextColor3 = INDIGO, ZIndex = Z + 9}) end
		end
		-- the free swatches
		local cur = curHex(key, ed.channel)
		local cols = 6
		local rows = math.ceil(#Look.PALETTE / cols)
		local grid = row(rows * 50)
		K.new("UIGridLayout", grid, {CellSize = UDim2.new(1 / cols, -8, 0, 42), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder})
		for i, hex in ipairs(Look.PALETTE) do
			local sw = K.new("TextButton", grid, {Text = "", AutoButtonColor = false, BackgroundColor3 = Look.toColor(hex), BorderSizePixel = 0, LayoutOrder = i, ZIndex = Z + 6})
			K.corner(sw, 12)
			K.stroke(sw, (cur == hex) and 4 or 2, (cur == hex) and INDIGO or WHITE)
			sw.Activated:Connect(function() K.sound("click", 0.4); setHex(key, ed.channel, hex); ed.refresh() end)
		end
		local f3 = row(48)
		button(f3, "Original", "off", {Size = UDim2.new(0.5, -4, 1, 0)}, function() setHex(key, ed.channel, nil); ed.refresh() end)
		button(f3, hasPass() and (ed.wheel and "Hide wheel" or "Colour wheel") or "\u{1F512} Any colour", hasPass() and "off" or "gold", {Size = UDim2.new(0.5, -4, 1, 0), Position = UDim2.new(0.5, 4, 0, 0)}, function()
			if not hasPass() then env.buyPass("colourWheel") return end
			ed.wheel = not ed.wheel; ed.refresh()
		end)
		if ed.wheel and hasPass() then hsvPicker(key) end
		-- gems: the gem look wins unless you choose to show your paint
		local L = look()
		if L.c or L.pt then
			local f4 = row(48)
			button(f4, (L.g and "\u{2714} " or "") .. "Gem animals show my paint", L.g and "on" or "off", {Size = UDim2.new(1, 0, 1, 0)}, function()
				L.g = (not L.g) or nil; env.changed(); ed.refresh()
			end)
		end
		local f5 = row(48)
		button(f5, "Clear all paint", "off", {Size = UDim2.new(1, 0, 1, 0)}, function() local L2 = look(); L2.c = nil; if not L2.pt then L2.g = nil end; env.changed(); ed.refresh() end)

		-- PATTERN (draft, Mason 12-08): spots, patches and stripes are tiles laid on the coat; fade and socks recolour it
		header("Pattern")
		local P = look().pt
		local kinds = {"none"}
		for _, k in ipairs(Look.PATTERN_ORDER) do table.insert(kinds, k) end
		local pg = row(math.ceil(#kinds / 3) * 52)
		K.new("UIGridLayout", pg, {CellSize = UDim2.new(1 / 3, -6, 0, 44), CellPadding = UDim2.fromOffset(6, 8), SortOrder = Enum.SortOrder.LayoutOrder})
		for i, k in ipairs(kinds) do
			local on = (k == "none" and not P) or (P and P.k == k)
			local b = button(pg, (k == "none") and "None" or Look.PATTERN_NAME[k], on and "on" or "off", {LayoutOrder = i}, function()
				local L2 = look()
				if k == "none" then L2.pt = nil
				else
					L2.pt = L2.pt or {d = 0.5, z = 1, s = math.random(1, 9999)}
					L2.pt.k = k
				end
				env.changed(); ed.refresh()
			end)
		end
		if P then
			note("Pattern colour", 24)
			local cols = 8
			local pc = row(math.ceil((#Look.PALETTE + 1) / cols) * 40)
			K.new("UIGridLayout", pc, {CellSize = UDim2.new(1 / cols, -6, 0, 32), CellPadding = UDim2.fromOffset(6, 8), SortOrder = Enum.SortOrder.LayoutOrder})
			-- "auto": a darker shade of the coat
			local auto = K.new("TextButton", pc, {Text = "Auto", TextSize = 12, FontFace = BODY_FACE, TextColor3 = INDIGO, AutoButtonColor = false, BackgroundColor3 = WHITE, BorderSizePixel = 0, LayoutOrder = 0, ZIndex = Z + 6})
			K.corner(auto, 10); K.stroke(auto, P.h == nil and 4 or 2, P.h == nil and INDIGO or T().noneStroke)
			auto.Activated:Connect(function() P.h = nil; env.changed(); ed.refresh() end)
			for i, hex in ipairs(Look.PALETTE) do
				local sw = K.new("TextButton", pc, {Text = "", AutoButtonColor = false, BackgroundColor3 = Look.toColor(hex), BorderSizePixel = 0, LayoutOrder = i, ZIndex = Z + 6})
				K.corner(sw, 10)
				K.stroke(sw, (P.h == hex) and 4 or 2, (P.h == hex) and INDIGO or WHITE)
				sw.Activated:Connect(function() K.sound("click", 0.4); P.h = hex; env.changed(); ed.refresh() end)
			end
			slider("Amount", "pct", 0, 1, 0.5, function() return P.d or 0.5 end, function(v) P.d = v; env.changed() end)
			if P.k == "spots" or P.k == "patches" or P.k == "stripes" then
				slider("Size", "s", 0.5, 2, 1, function() return P.z or 1 end, function(v) P.z = v; env.changed() end)
				local f6 = row(48)
				button(f6, "Shuffle", "off", {Size = UDim2.new(1, 0, 1, 0)}, function() P.s = math.random(1, 9999); env.changed() end)
			end
		end
	end

	-- EXTRAS (Creator Pass) ------------------------------------------------------------------------------------------------
	local function extrasPanel()
		local L = look()
		L.x = L.x or {}
		local cap = (Config.Creator and Config.Creator.maxExtras) or 5
		header("Extras  " .. #L.x .. " / " .. cap)
		local locked = not hasPass()
		if locked then
			note("Add more horns, wings, spikes and tails anywhere on your creature, and paint with any colour.", 72)
			local f = row(56)
			button(f, "\u{1F512} Get the Creator Pass", "gold", {Size = UDim2.new(1, 0, 1, 0)}, function() env.buyPass("extrasPanel") end)
		end
		if not locked and #L.x == 0 then note("Tap a piece below to add it. Then move it with the sliders.") end
		-- the extras you've added
		if #L.x > 0 then
			local f = row(48)
			for i, e in ipairs(L.x) do
				local an = Animals.byId[e.a]
				button(f, tostring(i) .. ". " .. (an and an.name or e.a), ed.selExtra == i and "on" or "off",
					{Size = UDim2.new(1 / math.max(#L.x, 3), -6, 1, 0), Position = UDim2.new((i - 1) / math.max(#L.x, 3), 0, 0, 0)}, function() ed.selExtra = i; ed.refresh() end)
			end
		end
		local e = ed.selExtra and L.x[ed.selExtra]
		if e then
			for _, k in ipairs({"x", "y", "z", "s", "p", "w", "r"}) do
				local r = Look.EXTRA_LIMIT[k]
				slider(EXTRA_LABEL[k], k, r[1], r[2], (k == "s") and 1 or 0, function() return e[k] or ((k == "s") and 1 or 0) end, function(v) e[k] = v; env.changed() end)
			end
			local f = row(48)
			button(f, e.on == "head" and "On the head" or "On the back", "off", {Size = UDim2.new(0.5, -4, 1, 0)}, function()
				e.on = (e.on == "head") and "body" or "head"; e.x, e.y, e.z = 0, 0, 0; env.changed(); ed.refresh()
			end)
			button(f, "Mirror copy", "off", {Size = UDim2.new(0.5, -4, 1, 0), Position = UDim2.new(0.5, 4, 0, 0)}, function()
				if #L.x >= cap then K.sound("deny") return end
				local c = table.clone(e)
				c.x = -(e.x or 0); c.w = -(e.w or 0); c.r = -(e.r or 0)
				table.insert(L.x, c); ed.selExtra = #L.x; env.changed(); ed.refresh()
			end)
			local f2 = row(48)
			button(f2, "Remove", "off", {Size = UDim2.new(1, 0, 1, 0)}, function()
				table.remove(L.x, ed.selExtra); ed.selExtra = nil; env.changed(); ed.refresh()
			end)
		end
		-- add a piece
		header("Add a piece")
		for _, kind in ipairs({"headAcc", "backAcc", "tail"}) do
			local list = env.palette(kind)
			if #list > 0 then
				note(KIND_NAME[kind] .. "s", 26)
				local cols = 3
				local g = row(math.ceil(#list / cols) * 108)
				K.new("UIGridLayout", g, {CellSize = UDim2.new(1 / cols, -8, 0, 100), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder})
				for i, id in ipairs(list) do
					local cell = K.new("TextButton", g, {Text = "", AutoButtonColor = false, BackgroundColor3 = T().surfaceBottom, BorderSizePixel = 0, LayoutOrder = i, ZIndex = Z + 6})
					K.corner(cell, 12); K.stroke(cell, 2, T().noneStroke)
					local vp = env.newVp(cell, {Size = UDim2.new(1, -8, 1, -26), Position = UDim2.fromOffset(4, 2), ZIndex = Z + 7})
					env.showIn(vp, env.pieceOf(id, kind), 1.5)
					label(cell, (Animals.byId[id] and Animals.byId[id].name) or id, {Size = UDim2.new(1, -8, 0, 20), Position = UDim2.new(0, 4, 1, -22), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = Z + 8})
					if locked then
						local lk = K.new("Frame", cell, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(255, 200, 70), BorderSizePixel = 0, ZIndex = Z + 9})
						K.corner(lk, 14)
						label(lk, "\u{1F512}", {TextXAlignment = Enum.TextXAlignment.Center, TextSize = 16, ZIndex = Z + 10})
					end
					cell.Activated:Connect(function()
						if locked then env.buyPass("extrasPiece") return end
						if #L.x >= cap then K.sound("deny"); if env.toast then env.toast("You can add up to " .. cap .. " extras.", "warn") end return end
						K.sound("click", 0.4)
						table.insert(L.x, {a = id, k = kind, on = (kind == "headAcc") and "head" or "body", x = 0, y = (kind == "headAcc") and 0.25 or 0.2, z = 0, s = 1, p = 0, w = 0, r = 0})
						ed.selExtra = #L.x
						env.changed(); ed.refresh()
						frame.CanvasPosition = Vector2.new(0, 0)
					end)
				end
			end
		end
	end

	function ed.refresh()
		if drag then return end -- (never rebuild the controls under a finger)
		for _, c in ipairs(items) do c:Destroy() end
		items, order = {}, 0
		local slot = env.getSlot()
		if slot == "extras" then extrasPanel()
		elseif ed.mode == "paint" then paintPanel(slot)
		else shapePanel(slot) end
	end
	function ed.show(on) frame.Visible = on end
	return ed
end

return E
