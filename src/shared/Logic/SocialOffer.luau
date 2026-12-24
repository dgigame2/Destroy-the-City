--!strict
-- Quais compras aparecem para os outros no banner "fulano just bought" (client/Ui/SocialBanner).
local SocialOffer = {}

-- fora: eventos ADMIN (já têm aviso próprio), Forever 3x para cima, presentes e o que só dá para comprar numa
-- situação (morte, orb no chão, meta do dia)
local HIDDEN = { "^Admin", "^Gift", "^Revive", "^Buff", "^Storm$", "^AllGifts$", "^GoalReroll$" }

function SocialOffer.shareable(key: string): boolean
	for _, pattern in HIDDEN do
		if string.find(key, pattern) then
			return false
		end
	end
	return string.find(key, "^Forever") == nil or key == "Forever2"
end

return SocialOffer
