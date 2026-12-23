--!nonstrict
-- Purchases, SWITCHED OFF. Nothing here runs unless Config.Features.Shop is on and Config.Products has ids that Ted made.
-- A receipt is granted once: the purchase id is saved together with what it bought, and only then confirmed.
local Receipts = {}
-- products: [id] = {grant = function(data)}; profileOf(userId) -> profile or nil; save(profile) -> true when it was written
function Receipts.handler(products, profileOf, save)
	return function(info)
		local product, profile = products[info.ProductId], profileOf(info.PlayerId)
		if not product or not profile or not profile.canSave then return Enum.ProductPurchaseDecision.NotProcessedYet end
		local r = profile.data.receipts
		if not table.find(r, info.PurchaseId) then
			product.grant(profile.data)
			table.insert(r, info.PurchaseId)
			while #r > 100 do table.remove(r, 1) end
		end
		-- (a repeat still saves: the first save may have failed)
		return save(profile) and Enum.ProductPurchaseDecision.PurchaseGranted or Enum.ProductPurchaseDecision.NotProcessedYet
	end
end
return Receipts
