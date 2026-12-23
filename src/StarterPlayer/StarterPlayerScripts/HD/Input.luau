--!nonstrict
-- One thumb: hold the left or right side of the screen to steer. Keyboard and gamepad use the same actions.
local RS = game:GetService("ReplicatedStorage")
local Input = {}
function Input.new(gui, K)
	local ctx = Instance.new("InputContext"); ctx.Name = "HDRide"; ctx.Priority = 2000; ctx.Sink = false
	local function action(name, kind) local a = Instance.new("InputAction"); a.Name = name; a.Type = kind; a.Parent = ctx; return a end
	local function bind(a, props) local b = Instance.new("InputBinding"); for k, v in pairs(props) do b[k] = v end; b.Parent = a; return b end
	local L, R = action("Left", Enum.InputActionType.Bool), action("Right", Enum.InputActionType.Bool)
	local stick = action("Stick", Enum.InputActionType.Direction2D)
	local act = action("Action", Enum.InputActionType.Bool)
	bind(L, {KeyCode = Enum.KeyCode.A}); bind(L, {KeyCode = Enum.KeyCode.Left})
	bind(R, {KeyCode = Enum.KeyCode.D}); bind(R, {KeyCode = Enum.KeyCode.Right})
	bind(stick, {KeyCode = Enum.KeyCode.Thumbstick1})
	bind(act, {KeyCode = Enum.KeyCode.Space}); bind(act, {KeyCode = Enum.KeyCode.ButtonA})
	local zones = K.new("Frame", gui, {Name = "SteerZones", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1, Visible = false})
	local zl = K.new("TextButton", zones, {Name = "Left", Size = UDim2.fromScale(0.5, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Selectable = false})
	local zr = K.new("TextButton", zones, {Name = "Right", Size = UDim2.fromScale(0.5, 1), Position = UDim2.fromScale(0.5, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Selectable = false})
	bind(L, {UIButton = zl}); bind(R, {UIButton = zr})
	ctx.Parent = RS
	-- gamepad B goes back from the editor or a window
	local menu = Instance.new("InputContext"); menu.Name = "HDMenu"; menu.Priority = 2000; menu.Sink = false
	local back = Instance.new("InputAction"); back.Name = "Back"; back.Type = Enum.InputActionType.Bool; back.Parent = menu
	bind(back, {KeyCode = Enum.KeyCode.ButtonB})
	menu.Parent = RS
	local self = {zones = zones, context = ctx, back = back, soft = 0, auto = nil}
	function self.bindAction(button) bind(act, {UIButton = button}) end
	function self.enable(on) zones.Visible = on; ctx.Enabled = on end
	function self.read(dt)
		local s = (R:GetState() and 1 or 0) - (L:GetState() and 1 or 0)
		local v = stick:GetState()
		if typeof(v) == "Vector2" and math.abs(v.X) > 0.15 then s = v.X end
		self.soft += math.clamp(s - self.soft, -dt * 9, dt * 9) -- a tap nudges, a hold turns
		return {steer = self.soft, action = act:GetState() == true}
	end
	return self
end
return Input
