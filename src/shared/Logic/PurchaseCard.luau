--!strict
-- Texto da animação de compra: o cartão da Config + o que o servidor entregou de verdade (`text` do Grants.give).
local PurchaseCard = {}

export type Card = { Name: string, Sub: string, Icon: string, Color: string, Kind: string?, Band: boolean? }
export type Config = { Cards: { [string]: Card }, ScrapIcon: string, XpIcon: string }

-- how: "sent" = presente que saiu, "gift" = presente que chegou, outro = compra própria. nil = sem animação para a chave.
function PurchaseCard.of(cfg: Config, key: string?, text: string, how: string?): Card?
	local base = if key then cfg.Cards[key] else nil
	if base == nil then
		return nil
	end
	local card = table.clone(base)
	local got = (string.gsub(text, "^%+ ", ""))
	if how == "sent" then
		card.Sub = "GIFT SENT!"
		return card
	end
	-- compra que não tinha o que entregar virou Scrap ou tempo de XP: mostra isso, nunca o que não veio
	local scrap = string.match(got, "^(%d+) Scrap$")
	if (scrap and card.Kind ~= "Scrap") or string.find(got, "^[%d%.]+x XP for %d+ min$") then
		card.Name = if scrap then `+{scrap} SCRAP` else (string.gsub(string.upper(got), "X XP", "x XP"))
		card.Sub = "ADDED!"
		card.Icon = if scrap then cfg.ScrapIcon else cfg.XpIcon
		card.Kind = nil
		return card
	end
	if how == "gift" then
		card.Sub = "A GIFT FOR YOU!"
	elseif card.Kind == "Text" and got ~= "" then -- SKIP LVL e REVIVE & EVOLVE: nível ou forma a que chegou
		card.Sub = string.upper(got) .. "!"
	end
	return card
end

return PurchaseCard
