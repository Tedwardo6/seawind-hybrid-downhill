--!nonstrict
-- Every event the game reports, in one place, server only. In Studio nothing is sent: Analytics.log shows what would be.
local RunService = game:GetService("RunService")
local Service = game:GetService("AnalyticsService")
local A = {log = {}, live = not RunService:IsStudio()}
A.Steps = {"Joined", "Controls ready", "First launch", "First crash", "Second launch", "Editor opened", "Part changed", "Launch after change"}
-- The funnel ends there: Roblox counts every earlier step as done when a later one is logged, and a good first ride reaches the Farm.
local F = Enum.AnalyticsCustomFieldKeys
local function send(player, text, fn)
	table.insert(A.log, text)
	if #A.log > 400 then table.remove(A.log, 1) end
	if not A.live then -- readable from outside while testing
		local v = game:GetService("ServerStorage"):FindFirstChild("HD_Events") or Instance.new("StringValue")
		v.Name = "HD_Events"; v.Value = table.concat(A.log, "\n"); v.Parent = game:GetService("ServerStorage")
	end
	if A.live then local ok, e = pcall(fn); if not ok then warn("[HD] analytics", e) end end
end
-- each step once per player, for ever, and never backwards
function A.step(player, data, n)
	if n <= data.funnel then return end
	data.funnel = n
	send(player, "step " .. n .. " " .. A.Steps[n], function() Service:LogOnboardingFunnelStepEvent(player, n, A.Steps[n]) end)
end
function A.event(player, name, value, a, b, c)
	local f = {[F.CustomField01.Name] = a, [F.CustomField02.Name] = b, [F.CustomField03.Name] = c}
	send(player, ("event %s %s %s %s %s"):format(name, tostring(value), a or "", b or "", c or ""), function() Service:LogCustomEvent(player, name, value or 1, f) end)
end
function A.coins(player, gained, amount, balance, why, sku)
	if amount <= 0 then return end
	send(player, ("coins %s%d = %d %s %s"):format(gained and "+" or "-", amount, balance, why, sku or ""), function()
		Service:LogEconomyEvent(player, gained and Enum.AnalyticsEconomyFlowType.Source or Enum.AnalyticsEconomyFlowType.Sink, "Coins", amount, balance,
			(gained and Enum.AnalyticsEconomyTransactionType.Gameplay or Enum.AnalyticsEconomyTransactionType.Shop).Name, sku)
	end)
end
return A
