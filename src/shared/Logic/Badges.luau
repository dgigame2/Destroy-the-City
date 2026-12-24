--!strict
-- Quais badges o jogador já merece (puro, testável no Lune). Entrega em server/BadgeAwards.

local Badges = {}

-- `value` lê um atributo do jogador; `done` = já entregues ou já tidas (por BadgeId).
function Badges.due(badges: { any }, value: (string) -> any, done: { [number]: boolean }): { any }
	local out = {}
	for _, badge in badges do
		local v = value(badge.Attribute)
		local number = if v == true then 1 elseif type(v) == "number" then v else 0
		if badge.BadgeId ~= 0 and not done[badge.BadgeId] and number >= badge.Min then
			table.insert(out, badge)
		end
	end
	return out
end

return Badges
