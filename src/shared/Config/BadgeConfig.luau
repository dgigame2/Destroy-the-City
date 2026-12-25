--!strict
-- Badges do Roblox (server/BadgeAwards entrega). BadgeId = 0: ainda não criada no site, nada acontece.
-- Ganha quando o atributo do jogador chega em Min (true conta como 1). Imagens: assets/loja_roblox/badges.
-- Name/Description = o que está no site (criar badge: 5 grátis por dia).

export type Badge = {
	Key: string,
	BadgeId: number,
	Attribute: string,
	Min: number,
	Name: string,
	Description: string,
}

local badges: { Badge } = {
	{
		Key = "Welcome",
		BadgeId = 811623732643879,
		Attribute = "TornadoLevel",
		Min = 1,
		Name = "Welcome, Tornado!",
		Description = "Join Disaster Evolution for the first time.",
	},
	{
		Key = "FirstDestruction",
		BadgeId = 2958936121980043,
		Attribute = "TutorialFirstDestroy",
		Min = 1,
		Name = "First Destruction",
		Description = "Destroy your first building.",
	},
	{
		Key = "Tornado",
		BadgeId = 551783440778899,
		Attribute = "FormBest", -- número da forma em TornadoConfig.Forms (3 = Tornado)
		Min = 3,
		Name = "Real Tornado",
		Description = "Evolve into the Tornado (Level 8).",
	},
	{
		Key = "FirstRebirth",
		BadgeId = 2973976967146976,
		Attribute = "Rebirths",
		Min = 1,
		Name = "First Rebirth",
		Description = "Rebirth for the first time.",
	},
	{
		Key = "FirstTakedown",
		BadgeId = 4422862479184695,
		Attribute = "SessionKills", -- Leaderboards.addKill
		Min = 1,
		Name = "First Takedown",
		Description = "Defeat another player's tornado.",
	},
	{
		Key = "Hurricane",
		BadgeId = 65614578968838,
		Attribute = "FormBest",
		Min = 5,
		Name = "Hurricane",
		Description = "Evolve into the Hurricane (Level 15).",
	},
	{
		Key = "VoidStorm",
		BadgeId = 3560367342038797,
		Attribute = "FormBest",
		Min = 12,
		Name = "Void Storm",
		Description = "Evolve into the Void Storm (Level 22).",
	},
	{
		Key = "Rebirth5",
		BadgeId = 103302792979789,
		Attribute = "Rebirths",
		Min = 5,
		Name = "Rebirth Expert",
		Description = "Reach Rebirth 5.",
	},
	{
		Key = "MagmaTitan",
		BadgeId = 165966491044474,
		Attribute = "FormBest",
		Min = 14,
		Name = "Magma Titan",
		Description = "Evolve into the final form (Level 24).",
	},
	{
		Key = "Rebirth10",
		BadgeId = 51623513693130,
		Attribute = "Rebirths",
		Min = 10,
		Name = "Rebirth Master",
		Description = "Reach Rebirth 10.",
	},
}

for _, badge in badges do
	table.freeze(badge)
end

return table.freeze(badges)
