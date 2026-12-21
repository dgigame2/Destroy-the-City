--!strict
-- Saldo real e proporção do medidor; nil é indisponível, não estoque cheio.
local BundleInventory = {}

function BundleInventory.count(value: unknown): number?
	if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge or value < 0 then
		return nil
	end
	return math.floor(value)
end

function BundleInventory.remaining(limit: number, sold: unknown): number?
	local count = BundleInventory.count(sold)
	return if limit > 0 and count then math.clamp(limit - count, 0, limit) else nil
end

function BundleInventory.bar(limit: number, left: unknown, checked: boolean): (number?, string?)
	if limit <= 0 then
		return nil, nil
	end
	local count = BundleInventory.count(left)
	if count == nil then
		return nil, if checked then "STOCK UNAVAILABLE" else "CHECKING STOCK"
	end
	local remaining = math.min(count, limit)
	local status = if remaining == 0 then "SOLD OUT" else "LEFT"
	return remaining / limit, string.format("%d / %d %s", remaining, limit, status)
end

return BundleInventory
