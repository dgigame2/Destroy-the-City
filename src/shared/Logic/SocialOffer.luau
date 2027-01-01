--!strict
-- Quais compras aparecem para os outros no banner "fulano just bought" (client/Ui/SocialBanner).
local SocialOffer = {}

-- fora: eventos ADMIN (já têm aviso próprio), Forever 3x para cima, presentes e o que só dá para comprar numa
-- situação (morte, orb no chão)
local HIDDEN = { "^Admin", "^Gift", "^Revive", "^Buff", "^AllGifts$" }

function SocialOffer.shareable(key: string): boolean
	for _, pattern in HIDDEN do
		if string.find(key, pattern) then
			return false
		end
	end
	return string.find(key, "^Forever") == nil or key == "Forever2"
end

return SocialOffer
