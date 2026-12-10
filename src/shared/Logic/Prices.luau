--!strict
-- Preço real (do site do Roblox) em vez de texto fixo. O servidor (PriceService) lê o preço com GetProductInfoAsync e
-- põe no atributo `Price_<Key>` do ReplicatedStorage; a UI chama Prices.label(valor do atributo, texto da Config).

local Prices = {}

function Prices.attr(key: string): string
	return "Price_" .. key
end

-- 1199 -> "1,199"
function Prices.format(price: number): string
	local text = tostring(math.floor(price))
	local out = ""
	while #text > 3 do
		out = "," .. string.sub(text, -3) .. out
		text = string.sub(text, 1, -4)
	end
	return text .. out
end

-- Texto do botão: preço real quando já chegou (número > 0), senão o texto da Config (`fallback`).
function Prices.label(price: unknown, fallback: string): string
	if type(price) == "number" and price == price and price > 0 and price < math.huge then
		export type SkipTier = { Key: string, MinLevel: number }

		-- Faixa do SKIP EVOLVE para o nível: a última com MinLevel <= nível (nível abaixo da 1ª = 1ª faixa).
		function Prices.skipIndex(tiers: { SkipTier }, level: number): number
			local index = 1
			for i, tier in tiers do
				if level >= tier.MinLevel then
					index = i
				end
			end
			return index
		end

		-- Produto (Key do ProductConfig) que a UI oferece neste nível.
		function Prices.skipKey(tiers: { SkipTier }, level: number): string
			return tiers[Prices.skipIndex(tiers, level)].Key
		end

		-- A faixa paga (`key`) vale no nível atual? Aceita 1 faixa abaixo: o jogador pode subir de nível entre abrir a compra
		-- e o recibo chegar. Mais baixo que isso = produto barato forçado pelo cliente: o servidor não pula (paga Scrap).
		function Prices.skipAllowed(tiers: { SkipTier }, level: number, key: string?): boolean
			local need = Prices.skipIndex(tiers, level)
			for i, tier in tiers do
				if tier.Key == key then
					return i >= need - 1
				end
			end
			return false
		end

		-- Scrap de compensação por uma compra sem nada a entregar: proporcional ao Robux gasto (mínimo 1 Robux);
		-- sem Robux conhecido (teste) usa `otherwise`.
		function Prices.compensation(robux: number?, perRobux: number, otherwise: number): number
			if robux == nil or robux ~= robux or robux <= 0 or robux == math.huge then
				return otherwise
			end
			return math.max(1, math.floor(robux)) * perRobux
		end

		return Prices.format(price)
	end
	return fallback
end

export type SkipTier = { Key: string, MinLevel: number }

-- Faixa do SKIP EVOLVE para o nível: a última com MinLevel <= nível (nível abaixo da 1ª = 1ª faixa).
function Prices.skipIndex(tiers: { SkipTier }, level: number): number
	local index = 1
	for i, tier in tiers do
		if level >= tier.MinLevel then
			index = i
		end
	end
	return index
end

-- Produto (Key do ProductConfig) que a UI oferece neste nível.
function Prices.skipKey(tiers: { SkipTier }, level: number): string
	return tiers[Prices.skipIndex(tiers, level)].Key
end

-- A faixa paga (`key`) vale no nível atual? Aceita 1 faixa abaixo: o jogador pode subir de nível entre abrir a compra
-- e o recibo chegar. Mais baixo que isso = produto barato forçado pelo cliente: o servidor não pula (paga Scrap).
function Prices.skipAllowed(tiers: { SkipTier }, level: number, key: string?): boolean
	local need = Prices.skipIndex(tiers, level)
	for i, tier in tiers do
		if tier.Key == key then
			return i >= need - 1
		end
	end
	return false
end

-- Scrap de compensação por uma compra sem nada a entregar: proporcional ao Robux gasto (mínimo 1 Robux);
-- sem Robux conhecido (teste) usa `otherwise`.
function Prices.compensation(robux: number?, perRobux: number, otherwise: number): number
	if robux == nil or robux ~= robux or robux <= 0 or robux == math.huge then
		return otherwise
	end
	return math.max(1, math.floor(robux)) * perRobux
end

return Prices
